import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/carrier_label.dart';
import 'package:trackbatch/core/carriers/tracking_number.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_document_text.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_line_builder.dart';
import 'package:trackbatch/features/bill_import/data/recipient_name.dart';
import 'package:trackbatch/features/bill_import/domain/parsed_parcel.dart';

class PdfBillParseResult {
  const PdfBillParseResult({
    required this.parcels,
    required this.skippedRows,
    required this.pageCount,
    required this.emptyPages,
    required this.failedPages,
  });

  final List<ParsedParcel> parcels;
  final int skippedRows;
  final int pageCount;
  final List<int> emptyPages;
  final List<int> failedPages;

  bool get hasText => emptyPages.length + failedPages.length < pageCount;

  PdfBillParseResult withParcels(List<ParsedParcel> parcels) =>
      PdfBillParseResult(
        parcels: parcels,
        skippedRows: skippedRows,
        pageCount: pageCount,
        emptyPages: emptyPages,
        failedPages: failedPages,
      );
}

class BillPdfParser {
  const BillPdfParser({this.lineBuilder = const PdfLineBuilder()});

  final PdfLineBuilder lineBuilder;

  static final _recordStart = RegExp(r'^(\d{1,4})\s*[.)](?!\d)\s*\S');
  static final _run = RegExp(r'[A-Z0-9]+');
  static final _joinable = RegExp(r'^[ \-]+$');
  static const _maxJoinedRuns = 6;
  static const _scannedLength = 12;
  static final _scannedDigits = RegExp('^[0-9]{$_scannedLength}\$');
  static final _shortGap = RegExp(r'^[ \-]{1,2}$');
  static final _keyword = RegExp(
    r'TRACKING|TRACK\s*(?:NO|NUMBER|ID)|WAYBILL|AWB|PARCEL\s*(?:NO|ID)',
  );
  static const _maxScannedRuns = 4;
  static const _minScannedRun = 3;
  static const _minScannedLength = 10;
  static const _minScannedDigits = 6;

  PdfBillParseResult parse(
    PdfDocumentText document, {
    Set<int> scannedPages = const {},
  }) {
    final emptyPages = <int>[];
    final failedPages = <int>[];
    final lines = <PdfTextLine>[];
    for (final page in document.pages) {
      if (page.failed) {
        failedPages.add(page.number);
        continue;
      }
      final pageLines = lineBuilder.build(page);
      if (pageLines.isEmpty) {
        emptyPages.add(page.number);
      }
      lines.addAll(pageLines);
    }

    final blocks = <_Block>[];
    for (final line in lines) {
      if (_recordStart.hasMatch(line.text)) {
        blocks.add(_Block(record: true)..lines.add(line));
      } else if (blocks.isNotEmpty && blocks.last.record) {
        blocks.last.lines.add(line);
      } else {
        blocks.add(_Block(record: false)..lines.add(line));
      }
    }

    _assignRecipients(blocks);
    final scan = _ScanContext.of(lines, scannedPages);

    final parcels = <ParsedParcel>[];
    var skippedRows = 0;
    for (final block in blocks) {
      final found = _parseBlock(block, scan);
      if (found.isNotEmpty) {
        parcels.addAll(found);
      } else if (block.record) {
        final fallback = _labelledRecord(block);
        if (fallback != null) {
          parcels.add(fallback);
        } else {
          skippedRows++;
        }
      }
    }

    return PdfBillParseResult(
      parcels: parcels,
      skippedRows: skippedRows,
      pageCount: document.pageCount,
      emptyPages: emptyPages,
      failedPages: failedPages,
    );
  }

  void _assignRecipients(List<_Block> blocks) {
    int? firstRecord;
    int? firstRecipient;
    var position = 0;
    for (final block in blocks) {
      for (var index = 0; index < block.lines.length; index++) {
        if (block.record && index == 0) {
          firstRecord ??= position;
        }
        if (firstRecipient == null &&
            recipientOnLine(block.lines[index].text) != null) {
          firstRecipient = position;
        }
        position++;
      }
    }
    if (firstRecord == null || firstRecipient == null) {
      return;
    }
    final before = firstRecipient < firstRecord;
    String? pending;
    _Block? current;
    for (final block in blocks) {
      for (var index = 0; index < block.lines.length; index++) {
        final starts = block.record && index == 0;
        if (starts) {
          current = block;
          if (before) {
            block.recipient = pending;
            pending = null;
          }
        }
        final name = recipientOnLine(block.lines[index].text);
        if (name == null) {
          continue;
        }
        if (starts) {
          block.recipient = name;
        } else if (before) {
          pending = name;
        } else if (current != null && current.recipient == null) {
          current.recipient = name;
        }
      }
    }
  }

  List<ParsedParcel> _parseBlock(_Block block, _ScanContext scan) {
    final blockLabels = <CarrierLabelMatch>[
      for (final line in block.lines) ...findCarrierLabels(line.text),
    ];
    final fallbackLabel =
        block.record
            ? (blockLabels.isNotEmpty ? blockLabels.first : null)
            : _soleCarrier(blockLabels);
    final seen = <String>{};
    final parcels = <ParsedParcel>[];
    void add(
      TrackingToken token,
      List<CarrierLabelMatch> lineLabels,
      int page,
    ) {
      if (!seen.add(token.number)) {
        return;
      }
      parcels.add(
        _resolve(
          token.number,
          token.text,
          _nearest(token, lineLabels) ?? (block.record ? fallbackLabel : null),
          page,
          block.record ? block.recipient : null,
        ),
      );
    }

    for (var index = 0; index < block.lines.length; index++) {
      final line = block.lines[index];
      final lineLabels = findCarrierLabels(line.text);
      for (final token in findTrackingTokens(line.text)) {
        add(token, lineLabels, line.page);
      }
      if (!scan.pages.contains(line.page)) {
        continue;
      }
      final contextFrom = lineLabels.isNotEmpty ? 0 : scan.contextFrom[line];
      for (final token in findScannedTokens(
        line.text,
        contextFrom: contextFrom,
      )) {
        if (!seen.add(token.number)) {
          continue;
        }
        parcels.add(
          _resolve(
            token.number,
            token.text,
            _nearest(token, lineLabels) ??
                fallbackLabel ??
                scan.pageCarriers[line.page],
            line.page,
            block.record ? block.recipient : null,
          ),
        );
      }
    }
    return parcels;
  }

  static CarrierLabelMatch? _soleCarrier(List<CarrierLabelMatch> labels) {
    final carriers = {
      for (final label in labels)
        if (label.carrier != Carrier.other) label.carrier,
    };
    if (carriers.length != 1) {
      return null;
    }
    return labels.firstWhere((label) => label.carrier == carriers.first);
  }

  ParsedParcel? _labelledRecord(_Block block) {
    final labels = [
      for (final line in block.lines) ...findCarrierLabels(line.text),
    ];
    if (labels.isEmpty) {
      return null;
    }
    final first = block.lines.first;
    final body = first.text.replaceFirst(RegExp(r'^\d{1,4}\s*[.)]\s*'), '');
    for (final match in _run.allMatches(_fold(body))) {
      final code = match.group(0)!;
      if (isLabelledCandidate(code)) {
        return _resolve(code, code, labels.first, first.page, block.recipient);
      }
    }
    return null;
  }

  CarrierLabelMatch? _nearest(
    TrackingToken token,
    List<CarrierLabelMatch> labels,
  ) {
    CarrierLabelMatch? best;
    var bestDistance = 1 << 30;
    for (final label in labels) {
      final distance =
          label.start >= token.end
              ? label.start - token.end
              : token.start - (label.start + label.text.length);
      if (distance.abs() < bestDistance) {
        bestDistance = distance.abs();
        best = label;
      }
    }
    return best;
  }

  ParsedParcel _resolve(
    String number,
    String original,
    CarrierLabelMatch? label,
    int page,
    String? recipient,
  ) {
    final inferred = inferCarrier(number);
    if (label == null) {
      return ParsedParcel(
        trackingNumber: number,
        originalText: original,
        carrier: inferred ?? Carrier.other,
        page: page,
        recipient: recipient,
      );
    }
    final mismatch =
        label.carrier != Carrier.other &&
        inferred != null &&
        inferred != label.carrier;
    return ParsedParcel(
      trackingNumber: number,
      originalText: original,
      carrier: label.carrier,
      carrierLabel: label.text,
      page: page,
      flags: mismatch ? const {EntryFlag.labelMismatch} : const {},
      recipient: recipient,
    );
  }

  static String _fold(String text) {
    final buffer = StringBuffer();
    for (var code in text.runes) {
      if (code >= 0xFF01 && code <= 0xFF5E) {
        code -= 0xFEE0;
      }
      buffer.writeCharCode(code);
    }
    final folded = buffer.toString();
    final upper = folded.toUpperCase();
    return upper.length == folded.length ? upper : folded;
  }

  static List<TrackingToken> findTrackingTokens(String text) {
    final folded = _fold(text);
    final runs = _run.allMatches(folded).toList();
    final tokens = <TrackingToken>[];
    var index = 0;
    while (index < runs.length) {
      final single = runs[index].group(0)!;
      if (isTrackingCandidate(single)) {
        tokens.add(
          TrackingToken(
            number: single,
            text: single,
            start: runs[index].start,
            end: runs[index].end,
          ),
        );
        index++;
        continue;
      }
      var joined = single;
      var matchedEnd = -1;
      for (
        var next = index + 1;
        next < runs.length && next - index < _maxJoinedRuns;
        next++
      ) {
        final gap = folded.substring(runs[next - 1].end, runs[next].start);
        if (!_joinable.hasMatch(gap)) {
          break;
        }
        joined += runs[next].group(0)!;
        if (joined.length > 20) {
          break;
        }
        if (isTrackingCandidate(joined)) {
          matchedEnd = next;
          break;
        }
      }
      if (matchedEnd < 0) {
        index++;
        continue;
      }
      tokens.add(
        TrackingToken(
          number: joined,
          text: text.substring(runs[index].start, runs[matchedEnd].end),
          start: runs[index].start,
          end: runs[matchedEnd].end,
        ),
      );
      index = matchedEnd + 1;
    }
    return tokens;
  }

  static bool isScannedNumber(String number, {bool context = false}) {
    if (isTrackingCandidate(number)) {
      return false;
    }
    if (_scannedDigits.hasMatch(number)) {
      return true;
    }
    return context &&
        number.length >= _minScannedLength &&
        digitCount(number) >= _minScannedDigits &&
        isLabelledCandidate(number);
  }

  static bool _isDigitGroup(String part) =>
      part.length >= _minScannedRun && digitCount(part) == part.length;

  static bool _continuesNumber(
    String folded,
    List<RegExpMatch> runs,
    int left,
    int right,
  ) {
    if (left < 0 || right >= runs.length) {
      return false;
    }
    bool digitsOnly(RegExpMatch run) =>
        digitCount(run.group(0)!) == run.group(0)!.length;
    return _shortGap.hasMatch(
          folded.substring(runs[left].end, runs[right].start),
        ) &&
        digitsOnly(runs[left]) &&
        digitsOnly(runs[right]);
  }

  static List<TrackingToken> findScannedTokens(
    String text, {
    int? contextFrom,
  }) {
    final folded = _fold(text);
    final runs = _run.allMatches(folded).toList();
    final tokens = <TrackingToken>[];
    var index = 0;
    while (index < runs.length) {
      var joined = runs[index].group(0)!;
      final context = contextFrom != null && runs[index].start >= contextFrom;
      var end = isScannedNumber(joined, context: context) ? index : -1;
      if (end < 0 && _isDigitGroup(joined)) {
        for (
          var next = index + 1;
          next < runs.length && next - index < _maxScannedRuns;
          next++
        ) {
          final gap = folded.substring(runs[next - 1].end, runs[next].start);
          final part = runs[next].group(0)!;
          if (!_shortGap.hasMatch(gap) || !_isDigitGroup(part)) {
            break;
          }
          joined += part;
          if (_scannedDigits.hasMatch(joined)) {
            end = next;
            break;
          }
          if (joined.length > _scannedLength) {
            break;
          }
        }
      }
      if (end > index &&
          (_continuesNumber(folded, runs, index - 1, index) ||
              _continuesNumber(folded, runs, end, end + 1))) {
        end = -1;
      }
      if (end < 0) {
        index++;
        continue;
      }
      tokens.add(
        TrackingToken(
          number: joined,
          text: text.substring(runs[index].start, runs[end].end),
          start: runs[index].start,
          end: runs[end].end,
        ),
      );
      index = end + 1;
    }
    return tokens;
  }
}

class TrackingToken {
  const TrackingToken({
    required this.number,
    required this.text,
    required this.start,
    required this.end,
  });

  final String number;
  final String text;
  final int start;
  final int end;
}

class _ScanContext {
  _ScanContext(this.pages, this.contextFrom, this.pageCarriers);

  factory _ScanContext.of(List<PdfTextLine> lines, Set<int> pages) {
    final contextFrom = Map<PdfTextLine, int>.identity();
    final labels = <int, List<CarrierLabelMatch>>{};
    PdfTextLine? previous;
    var previousKeyword = false;
    for (final line in lines) {
      if (!pages.contains(line.page)) {
        previous = null;
        previousKeyword = false;
        continue;
      }
      final keyword = BillPdfParser._keyword.firstMatch(
        BillPdfParser._fold(line.text),
      );
      if (previousKeyword && previous?.page == line.page) {
        contextFrom[line] = 0;
      } else if (keyword != null) {
        contextFrom[line] = keyword.end;
      }
      labels
          .putIfAbsent(line.page, () => [])
          .addAll(findCarrierLabels(line.text));
      previous = line;
      previousKeyword = keyword != null;
    }
    return _ScanContext(pages, contextFrom, {
      for (final MapEntry(:key, :value) in labels.entries)
        if (BillPdfParser._soleCarrier(value) case final label?) key: label,
    });
  }

  final Set<int> pages;
  final Map<PdfTextLine, int> contextFrom;
  final Map<int, CarrierLabelMatch> pageCarriers;
}

class _Block {
  _Block({required this.record});

  final bool record;
  final List<PdfTextLine> lines = [];
  String? recipient;
}
