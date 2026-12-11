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

  PdfBillParseResult parse(PdfDocumentText document) {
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

    final parcels = <ParsedParcel>[];
    var skippedRows = 0;
    for (final block in blocks) {
      final found = _parseBlock(block);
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

  List<ParsedParcel> _parseBlock(_Block block) {
    final blockLabels = <CarrierLabelMatch>[
      for (final line in block.lines) ...findCarrierLabels(line.text),
    ];
    final seen = <String>{};
    final parcels = <ParsedParcel>[];
    for (final line in block.lines) {
      final tokens = findTrackingTokens(line.text);
      if (tokens.isEmpty) {
        continue;
      }
      final lineLabels = findCarrierLabels(line.text);
      for (final token in tokens) {
        if (!seen.add(token.number)) {
          continue;
        }
        final label =
            _nearest(token, lineLabels) ??
            (block.record && blockLabels.isNotEmpty ? blockLabels.first : null);
        parcels.add(
          _resolve(
            token.number,
            token.text,
            label,
            line.page,
            block.record ? block.recipient : null,
          ),
        );
      }
    }
    return parcels;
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

class _Block {
  _Block({required this.record});

  final bool record;
  final List<PdfTextLine> lines = [];
  String? recipient;
}
