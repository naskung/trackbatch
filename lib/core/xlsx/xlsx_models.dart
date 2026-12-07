import 'dart:math' as math;

enum XlsxCellType { text, number, boolean, date, error }

class XlsxCell {
  const XlsxCell({
    required this.type,
    required this.text,
    this.raw,
    this.paddedByFormat = false,
    this.precisionLost = false,
  });

  const XlsxCell.text(this.text)
    : type = XlsxCellType.text,
      raw = null,
      paddedByFormat = false,
      precisionLost = false;

  final XlsxCellType type;
  final String text;
  final String? raw;
  final bool paddedByFormat;
  final bool precisionLost;

  bool get isNumber => type == XlsxCellType.number;
}

class XlsxSheet {
  const XlsxSheet({
    required this.name,
    required this.rows,
    this.truncated = false,
  });

  final String name;
  final List<List<XlsxCell?>> rows;
  final bool truncated;

  int get columnCount =>
      rows.fold(0, (widest, row) => math.max(widest, row.length));

  bool get isEmpty =>
      rows.every((row) => row.every((cell) => (cell?.text ?? '').isEmpty));

  XlsxCell? cell(int row, int column) {
    if (row < 0 || row >= rows.length) {
      return null;
    }
    final cells = rows[row];
    if (column < 0 || column >= cells.length) {
      return null;
    }
    return cells[column];
  }

  String textAt(int row, int column) => cell(row, column)?.text ?? '';
}

class XlsxWorkbook {
  const XlsxWorkbook(this.sheets);

  final List<XlsxSheet> sheets;
}

class XlsxFormatException implements Exception {
  const XlsxFormatException(this.message);

  final String message;

  @override
  String toString() => 'XlsxFormatException: $message';
}

String xlsxColumnName(int index) {
  var value = index + 1;
  final letters = StringBuffer();
  final chars = <String>[];
  while (value > 0) {
    final remainder = (value - 1) % 26;
    chars.insert(0, String.fromCharCode(65 + remainder));
    value = (value - 1) ~/ 26;
  }
  letters.writeAll(chars);
  return letters.toString();
}

int? xlsxColumnIndex(String reference) {
  var index = 0;
  var seen = false;
  for (final code in reference.toUpperCase().codeUnits) {
    if (code < 65 || code > 90) {
      break;
    }
    index = index * 26 + (code - 64);
    seen = true;
  }
  return seen ? index - 1 : null;
}

int? xlsxRowIndex(String reference) {
  final digits = RegExp(r'[0-9]+$').firstMatch(reference);
  if (digits == null) {
    return null;
  }
  return int.parse(digits.group(0)!) - 1;
}
