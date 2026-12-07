import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:trackbatch/core/xlsx/xlsx_models.dart';
import 'package:xml/xml.dart';

class XlsxReader {
  const XlsxReader({this.maxRows = 50000, this.maxColumns = 256});

  final int maxRows;
  final int maxColumns;

  static const _builtInDateFormats = {
    14,
    15,
    16,
    17,
    18,
    19,
    20,
    21,
    22,
    27,
    28,
    29,
    30,
    31,
    32,
    33,
    34,
    35,
    36,
    45,
    46,
    47,
    50,
    51,
    52,
    53,
    54,
    55,
    56,
    57,
    58,
  };

  static const _builtInFormats = {
    0: 'General',
    1: '0',
    2: '0.00',
    3: '#,##0',
    4: '#,##0.00',
    9: '0%',
    10: '0.00%',
    11: '0.00E+00',
    12: '# ?/?',
    13: '# ??/??',
    37: '#,##0 ;(#,##0)',
    38: '#,##0 ;[Red](#,##0)',
    39: '#,##0.00;(#,##0.00)',
    40: '#,##0.00;[Red](#,##0.00)',
    48: '##0.0E+0',
    49: '@',
  };

  XlsxWorkbook read(Uint8List bytes) {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } on Object {
      throw const XlsxFormatException('not a zip archive');
    }
    final workbook = _xml(archive, 'xl/workbook.xml');
    if (workbook == null) {
      throw const XlsxFormatException('missing xl/workbook.xml');
    }
    final relationships = _relationships(archive);
    final sharedStrings = _sharedStrings(archive);
    final styles = _styles(archive);
    final date1904 = workbook
        .findAllElements('workbookPr', namespace: '*')
        .any((e) => const {'1', 'true'}.contains(e.getAttribute('date1904')));

    final sheets = <XlsxSheet>[];
    for (final sheet in workbook.findAllElements('sheet', namespace: '*')) {
      final state = sheet.getAttribute('state');
      if (state == 'hidden' || state == 'veryHidden') {
        continue;
      }
      final name = sheet.getAttribute('name') ?? 'Sheet${sheets.length + 1}';
      final relationId = _attributeByLocalName(sheet, 'id');
      final target = relationships[relationId];
      if (target == null) {
        continue;
      }
      final document = _xml(archive, target);
      if (document == null) {
        continue;
      }
      sheets.add(_readSheet(name, document, sharedStrings, styles, date1904));
    }
    if (sheets.isEmpty) {
      throw const XlsxFormatException('no readable sheets');
    }
    return XlsxWorkbook(sheets);
  }

  XmlDocument? _xml(Archive archive, String path) {
    final file = archive.findFile(path);
    if (file == null) {
      return null;
    }
    try {
      return XmlDocument.parse(utf8.decode(file.content, allowMalformed: true));
    } on XmlException {
      throw XlsxFormatException('invalid XML in $path');
    }
  }

  String? _attributeByLocalName(XmlElement element, String localName) {
    for (final attribute in element.attributes) {
      if (attribute.name.local == localName && attribute.name.prefix != null) {
        return attribute.value;
      }
    }
    return null;
  }

  Map<String, String> _relationships(Archive archive) {
    final document = _xml(archive, 'xl/_rels/workbook.xml.rels');
    final result = <String, String>{};
    if (document == null) {
      return result;
    }
    for (final rel in document.findAllElements(
      'Relationship',
      namespace: '*',
    )) {
      final id = rel.getAttribute('Id');
      final target = rel.getAttribute('Target');
      if (id == null || target == null) {
        continue;
      }
      result[id] =
          target.startsWith('/')
              ? target.substring(1)
              : Uri.parse('xl/').resolve(target).path;
    }
    return result;
  }

  List<String> _sharedStrings(Archive archive) {
    final document = _xml(archive, 'xl/sharedStrings.xml');
    if (document == null) {
      return const [];
    }
    return [
      for (final item in document.findAllElements('si', namespace: '*'))
        _richText(item),
    ];
  }

  String _richText(XmlElement element) {
    final buffer = StringBuffer();
    for (final text in element.findAllElements('t', namespace: '*')) {
      final insidePhonetic = text.ancestors.whereType<XmlElement>().any(
        (ancestor) => ancestor.name.local == 'rPh',
      );
      if (!insidePhonetic) {
        buffer.write(text.innerText);
      }
    }
    return buffer.toString();
  }

  List<String> _styles(Archive archive) {
    final document = _xml(archive, 'xl/styles.xml');
    if (document == null) {
      return const [];
    }
    final custom = <int, String>{};
    for (final format in document.findAllElements('numFmt', namespace: '*')) {
      final id = int.tryParse(format.getAttribute('numFmtId') ?? '');
      final code = format.getAttribute('formatCode');
      if (id != null && code != null) {
        custom[id] = code;
      }
    }
    final cellXfs = document.findAllElements('cellXfs', namespace: '*');
    if (cellXfs.isEmpty) {
      return const [];
    }
    return [
      for (final xf in cellXfs.first.findElements('xf', namespace: '*'))
        _formatCode(
          int.tryParse(xf.getAttribute('numFmtId') ?? '') ?? 0,
          custom,
        ),
    ];
  }

  String _formatCode(int id, Map<int, String> custom) {
    final code = custom[id] ?? _builtInFormats[id];
    if (code != null) {
      return code;
    }
    return _builtInDateFormats.contains(id) ? 'yyyy-mm-dd' : 'General';
  }

  XlsxSheet _readSheet(
    String name,
    XmlDocument document,
    List<String> sharedStrings,
    List<String> styles,
    bool date1904,
  ) {
    final rows = <List<XlsxCell?>>[];
    var truncated = false;
    var nextRow = 0;
    for (final row in document.findAllElements('row', namespace: '*')) {
      final rowIndex =
          (int.tryParse(row.getAttribute('r') ?? '') ?? (nextRow + 1)) - 1;
      nextRow = rowIndex + 1;
      if (rowIndex >= maxRows) {
        truncated = true;
        break;
      }
      final cells = <XlsxCell?>[];
      var nextColumn = 0;
      for (final cell in row.findElements('c', namespace: '*')) {
        final reference = cell.getAttribute('r');
        final columnIndex =
            reference == null
                ? nextColumn
                : (xlsxColumnIndex(reference) ?? nextColumn);
        nextColumn = columnIndex + 1;
        if (columnIndex >= maxColumns) {
          truncated = true;
          continue;
        }
        final value = _cellValue(cell, sharedStrings, styles, date1904);
        if (value == null) {
          continue;
        }
        while (cells.length <= columnIndex) {
          cells.add(null);
        }
        cells[columnIndex] = value;
      }
      while (rows.length < rowIndex) {
        rows.add(<XlsxCell?>[]);
      }
      if (rows.length == rowIndex) {
        rows.add(cells);
      } else {
        rows[rowIndex] = cells;
      }
    }
    while (rows.isNotEmpty && rows.last.every((c) => (c?.text ?? '').isEmpty)) {
      rows.removeLast();
    }
    return XlsxSheet(name: name, rows: rows, truncated: truncated);
  }

  XlsxCell? _cellValue(
    XmlElement cell,
    List<String> sharedStrings,
    List<String> styles,
    bool date1904,
  ) {
    final type = cell.getAttribute('t') ?? 'n';
    final valueElement = cell.getElement('v', namespace: '*');
    final raw = valueElement?.innerText;
    switch (type) {
      case 's':
        final index = int.tryParse(raw ?? '');
        if (index == null || index < 0 || index >= sharedStrings.length) {
          return null;
        }
        return XlsxCell.text(sharedStrings[index]);
      case 'inlineStr':
        final inline = cell.getElement('is', namespace: '*');
        return inline == null ? null : XlsxCell.text(_richText(inline));
      case 'str':
        return raw == null ? null : XlsxCell.text(raw);
      case 'b':
        return raw == null
            ? null
            : XlsxCell(
              type: XlsxCellType.boolean,
              text: raw == '1' ? 'TRUE' : 'FALSE',
              raw: raw,
            );
      case 'e':
        return raw == null
            ? null
            : XlsxCell(type: XlsxCellType.error, text: raw, raw: raw);
      default:
        if (raw == null || raw.isEmpty) {
          return null;
        }
        final styleIndex = int.tryParse(cell.getAttribute('s') ?? '') ?? 0;
        final format =
            styleIndex >= 0 && styleIndex < styles.length
                ? styles[styleIndex]
                : 'General';
        return _numberCell(raw, format, date1904);
    }
  }

  XlsxCell _numberCell(String raw, String format, bool date1904) {
    final value = double.tryParse(raw);
    if (value == null) {
      return XlsxCell(type: XlsxCellType.text, text: raw, raw: raw);
    }
    final section = _firstSection(format);
    if (_isDateFormat(section)) {
      return XlsxCell(
        type: XlsxCellType.date,
        text: _dateText(value, date1904),
        raw: raw,
      );
    }
    final precisionLost = _exceedsPrecision(raw);
    final integral = value.isFinite && value == value.truncateToDouble();
    var text = raw;
    if (integral && value.abs() < 1e21) {
      text = BigInt.from(value).toString();
    }
    final padding = RegExp(r'^0+$').hasMatch(section) ? section.length : 0;
    var padded = false;
    if (integral && value >= 0 && padding > text.length) {
      text = text.padLeft(padding, '0');
      padded = true;
    }
    return XlsxCell(
      type: XlsxCellType.number,
      text: text,
      raw: raw,
      paddedByFormat: padded,
      precisionLost: precisionLost,
    );
  }

  static String _firstSection(String format) {
    final cleaned = format
        .replaceAll(RegExp(r'"[^"]*"'), '')
        .replaceAll(RegExp(r'\\.'), '')
        .replaceAll(RegExp(r'\[[^\]]*\]'), '')
        .replaceAll(RegExp(r'[_*].'), '');
    return cleaned.split(';').first.trim();
  }

  static bool _isDateFormat(String section) {
    if (section.isEmpty || section.toLowerCase() == 'general') {
      return false;
    }
    return RegExp(r'[dmyhs]', caseSensitive: false).hasMatch(section) &&
        !RegExp(r'[0#?]').hasMatch(section.replaceAll(RegExp(r'\.0+'), ''));
  }

  static bool _exceedsPrecision(String raw) {
    final match = RegExp(
      r'^-?(\d+)(?:\.(\d+))?(?:[eE]([+-]?\d+))?$',
    ).firstMatch(raw);
    if (match == null) {
      return false;
    }
    final whole = match.group(1)!;
    final fraction = match.group(2) ?? '';
    final exponent = int.parse(match.group(3) ?? '0');
    final digits = (whole + fraction).replaceFirst(RegExp(r'^0+'), '');
    final integerDigits =
        whole.replaceFirst(RegExp(r'^0+'), '').length + exponent;
    return integerDigits > 15 || (exponent > 0 && digits.length > 15);
  }

  static String _dateText(double serial, bool date1904) {
    final epoch =
        date1904 ? DateTime.utc(1904, 1, 1) : DateTime.utc(1899, 12, 30);
    final millis = (serial * Duration.millisecondsPerDay).round();
    final date = epoch.add(Duration(milliseconds: millis));
    String two(int value) => value.toString().padLeft(2, '0');
    final day = '${date.year}-${two(date.month)}-${two(date.day)}';
    if (serial == serial.truncateToDouble()) {
      return day;
    }
    return '$day ${two(date.hour)}:${two(date.minute)}';
  }
}
