import 'package:trackbatch/core/carriers/tracking_number.dart';
import 'package:trackbatch/features/bill_import/data/ocr/ocr_page.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_document_text.dart';
import 'package:trackbatch/features/bill_import/domain/parsed_parcel.dart';

abstract final class OcrReading {
  static const minConfidence = 75;
  static const confusableLetters = 'OQDILZSGB';

  static const _toDigit = {
    'O': '0',
    'Q': '0',
    'D': '0',
    'I': '1',
    'L': '1',
    'Z': '2',
    'S': '5',
    'G': '6',
    'B': '8',
  };
  static const _toLetter = {
    '0': 'O',
    '1': 'I',
    '2': 'Z',
    '5': 'S',
    '6': 'G',
    '8': 'B',
  };
  static const _s10Weights = [8, 6, 4, 2, 3, 5, 9, 7];
  static const _s10Length = 13;
  static const _minS10Letters = 3;
  static const _maxS10Changes = 3;
  static const _maxJoinedRuns = 3;
  static const _digitsLength = 12;
  static const _maxDigitChanges = 2;
  static final _run = RegExp(r'[A-Za-z0-9]+');
  static final _joinable = RegExp(r'^[ \-]{1,2}$');

  static int s10CheckDigit(String eightDigits) {
    var sum = 0;
    for (var index = 0; index < _s10Weights.length; index++) {
      sum += int.parse(eightDigits[index]) * _s10Weights[index];
    }
    final check = 11 - sum % 11;
    return switch (check) {
      10 => 0,
      11 => 5,
      _ => check,
    };
  }

  static bool _isLetter(String char) {
    final code = char.codeUnitAt(0);
    return code >= 0x41 && code <= 0x5A;
  }

  static bool hasValidS10Check(String number) =>
      looksLikeS10Number(number) &&
      int.parse(number[10]) == s10CheckDigit(number.substring(2, 10));

  static String? coerceS10(String text) {
    final upper = text.toUpperCase();
    if (upper.length != _s10Length) {
      return null;
    }
    final buffer = StringBuffer();
    var letters = 0;
    var changes = 0;
    for (var index = 0; index < upper.length; index++) {
      final char = upper[index];
      final letterSlot = index < 2 || index > 10;
      final replaced =
          letterSlot ? (_toLetter[char] ?? char) : (_toDigit[char] ?? char);
      if (letterSlot && _isLetter(char)) {
        letters++;
      }
      if (replaced != char) {
        changes++;
      }
      buffer.write(replaced);
    }
    if (letters < _minS10Letters || changes > _maxS10Changes) {
      return null;
    }
    final coerced = buffer.toString();
    return looksLikeS10Number(coerced) ? coerced : null;
  }

  static String? coerceDigits(String text) {
    final upper = text.toUpperCase();
    if (upper.length != _digitsLength ||
        (_isLetter(upper[0]) && _isLetter(upper[1]))) {
      return null;
    }
    final buffer = StringBuffer();
    var changes = 0;
    for (var index = 0; index < upper.length; index++) {
      final char = upper[index];
      final replaced = _toDigit[char] ?? char;
      if (replaced != char) {
        changes++;
      }
      buffer.write(replaced);
    }
    final coerced = buffer.toString();
    if (changes == 0 ||
        changes > _maxDigitChanges ||
        digitCount(coerced) != _digitsLength) {
      return null;
    }
    return coerced;
  }

  static String fixLine(String text) {
    final runs = _run.allMatches(text).toList();
    final buffer = StringBuffer();
    var written = 0;
    var index = 0;
    while (index < runs.length) {
      final digits = coerceDigits(runs[index].group(0)!);
      if (digits != null) {
        buffer
          ..write(text.substring(written, runs[index].start))
          ..write(digits);
        written = runs[index].end;
        index++;
        continue;
      }
      var joined = runs[index].group(0)!;
      int? end;
      String? coerced;
      for (var next = index; next < runs.length; next++) {
        if (next > index) {
          final gap = text.substring(runs[next - 1].end, runs[next].start);
          if (!_joinable.hasMatch(gap) || next - index >= _maxJoinedRuns) {
            break;
          }
          joined += runs[next].group(0)!;
        }
        if (joined.length > _s10Length) {
          break;
        }
        if (joined.length == _s10Length) {
          coerced = coerceS10(joined);
          end = next;
          break;
        }
      }
      if (coerced == null || end == null) {
        index++;
        continue;
      }
      buffer
        ..write(text.substring(written, runs[index].start))
        ..write(coerced);
      written = runs[end].end;
      index = end + 1;
    }
    buffer.write(text.substring(written));
    return buffer.toString();
  }

  static bool isUncertain(String number, {int confidence = 100}) {
    if (looksLikeS10Number(number)) {
      return !hasValidS10Check(number);
    }
    return confidence < minConfidence || confusablePositions(number).isNotEmpty;
  }

  static List<int> confusablePositions(String number) => [
    for (var index = 2; index < number.length; index++)
      if (confusableLetters.contains(number[index])) index,
  ];

  static String _canonical(String text) {
    final normalized = normalizeTrackingNumber(text);
    final buffer = StringBuffer();
    for (var index = 0; index < normalized.length; index++) {
      final char = normalized[index];
      buffer.write(_toDigit[char] ?? char);
    }
    return buffer.toString();
  }

  static PdfPageText pageText(OcrPage page, int number) => PdfPageText(
    number: number,
    items: [
      for (final line in page.lines)
        PdfTextItem(
          text: fixLine(line.text),
          x: line.box.left,
          y: page.height - line.box.bottom,
          width: line.box.right - line.box.left,
          height: line.box.height,
        ),
    ],
  );

  static List<ParsedParcel> annotate(
    List<ParsedParcel> parcels,
    Map<int, OcrPage> pages,
  ) => [
    for (final parcel in parcels)
      switch (pages[parcel.page]) {
        final page? => _annotate(parcel, page),
        null => parcel,
      },
  ];

  static ParsedParcel _annotate(ParsedParcel parcel, OcrPage page) {
    final match = _locate(parcel.trackingNumber, page);
    if (match == null) {
      return parcel.withReading(uncertain: isUncertain(parcel.trackingNumber));
    }
    final (box, confidence, coerced) = match;
    return parcel.withReading(
      region: _region(box, page),
      uncertain:
          isUncertain(parcel.trackingNumber, confidence: confidence) ||
          (coerced && !looksLikeS10Number(parcel.trackingNumber)),
    );
  }

  static (OcrBox, int, bool)? _locate(String number, OcrPage page) {
    final target = _canonical(number);
    if (target.isEmpty) {
      return null;
    }
    for (final line in page.lines) {
      if (!_canonical(line.text).contains(target)) {
        continue;
      }
      final owners = <int>[];
      final joined = StringBuffer();
      final raw = StringBuffer();
      for (var index = 0; index < line.words.length; index++) {
        final text = _canonical(line.words[index].text);
        joined.write(text);
        raw.write(normalizeTrackingNumber(line.words[index].text));
        owners.addAll(List.filled(text.length, index));
      }
      final start = joined.toString().indexOf(target);
      if (start < 0) {
        return (line.box, line.confidence, false);
      }
      final coerced =
          raw.toString().substring(start, start + target.length) !=
          normalizeTrackingNumber(number);
      final first = owners[start];
      final last = owners[start + target.length - 1];
      var box = line.words[first].box;
      var confidence = line.words[first].confidence;
      for (var index = first + 1; index <= last; index++) {
        box = box.union(line.words[index].box);
        if (line.words[index].confidence < confidence) {
          confidence = line.words[index].confidence;
        }
      }
      return (box, confidence, coerced);
    }
    return null;
  }

  static TextRegion? _region(OcrBox box, OcrPage page) {
    if (page.width <= 0 || page.height <= 0) {
      return null;
    }
    double clamp(double value) => value.clamp(0.0, 1.0).toDouble();
    return TextRegion(
      left: clamp(box.left / page.width),
      top: clamp(box.top / page.height),
      right: clamp(box.right / page.width),
      bottom: clamp(box.bottom / page.height),
    );
  }
}
