import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:trackbatch/core/xlsx/xlsx_models.dart';

enum XlsxOutStyle { normal, header }

class XlsxOutCell {
  const XlsxOutCell.text(String this.text, {this.style = XlsxOutStyle.normal})
    : number = null;

  const XlsxOutCell.number(num this.number, {this.style = XlsxOutStyle.normal})
    : text = null;

  final String? text;
  final num? number;
  final XlsxOutStyle style;
}

class XlsxOutSheet {
  const XlsxOutSheet({
    required this.name,
    required this.rows,
    this.columnWidths = const [],
    this.frozenRows = 0,
  });

  final String name;
  final List<List<XlsxOutCell?>> rows;
  final List<double> columnWidths;
  final int frozenRows;
}

class XlsxWriter {
  const XlsxWriter();

  static const mimeType =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  Uint8List encode(List<XlsxOutSheet> sheets) {
    final names = uniqueSheetNames(sheets.map((s) => s.name).toList());
    final archive = Archive();
    void add(String path, String content) =>
        archive.addFile(ArchiveFile.bytes(path, utf8.encode(content)));

    add('[Content_Types].xml', _contentTypes(sheets.length));
    add('_rels/.rels', _rootRels);
    add('xl/workbook.xml', _workbook(names));
    add('xl/_rels/workbook.xml.rels', _workbookRels(sheets.length));
    add('xl/styles.xml', _styles);
    for (var index = 0; index < sheets.length; index++) {
      add('xl/worksheets/sheet${index + 1}.xml', _sheet(sheets[index]));
    }
    return ZipEncoder().encodeBytes(archive);
  }

  static List<String> uniqueSheetNames(List<String> requested) {
    final used = <String>{};
    final result = <String>[];
    for (final name in requested) {
      var base = name.replaceAll(RegExp(r'[\[\]:*?/\\]'), ' ').trim();
      base = base.replaceAll(RegExp(r"^'+|'+$"), '');
      if (base.isEmpty) {
        base = 'Sheet';
      }
      if (base.length > 31) {
        base = base.substring(0, 31);
      }
      var candidate = base;
      var counter = 2;
      while (used.contains(candidate.toLowerCase())) {
        final suffix = ' ($counter)';
        final room = 31 - suffix.length;
        candidate =
            (base.length > room ? base.substring(0, room) : base) + suffix;
        counter++;
      }
      used.add(candidate.toLowerCase());
      result.add(candidate);
    }
    return result;
  }

  static String _escape(String value) {
    final buffer = StringBuffer();
    for (final rune in value.runes) {
      final allowed =
          rune == 0x9 ||
          rune == 0xA ||
          rune == 0xD ||
          (rune >= 0x20 && rune <= 0xD7FF) ||
          (rune >= 0xE000 && rune <= 0xFFFD) ||
          rune >= 0x10000;
      if (!allowed) {
        continue;
      }
      switch (rune) {
        case 0x26:
          buffer.write('&amp;');
        case 0x3C:
          buffer.write('&lt;');
        case 0x3E:
          buffer.write('&gt;');
        case 0x22:
          buffer.write('&quot;');
        default:
          buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  static String _contentTypes(int sheetCount) {
    final sheets = StringBuffer();
    for (var index = 1; index <= sheetCount; index++) {
      sheets.write(
        '<Override PartName="/xl/worksheets/sheet$index.xml" '
        'ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
      );
    }
    return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
        '$sheets'
        '</Types>';
  }

  static const _rootRels =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
      '</Relationships>';

  static String _workbook(List<String> names) {
    final sheets = StringBuffer();
    for (var index = 0; index < names.length; index++) {
      sheets.write(
        '<sheet name="${_escape(names[index])}" sheetId="${index + 1}" r:id="rId${index + 1}"/>',
      );
    }
    return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        '<sheets>$sheets</sheets>'
        '</workbook>';
  }

  static String _workbookRels(int sheetCount) {
    final rels = StringBuffer();
    for (var index = 1; index <= sheetCount; index++) {
      rels.write(
        '<Relationship Id="rId$index" '
        'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" '
        'Target="worksheets/sheet$index.xml"/>',
      );
    }
    rels.write(
      '<Relationship Id="rId${sheetCount + 1}" '
      'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" '
      'Target="styles.xml"/>',
    );
    return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '$rels'
        '</Relationships>';
  }

  static const _styles =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font>'
      '<font><b/><sz val="11"/><name val="Calibri"/></font></fonts>'
      '<fills count="3"><fill><patternFill patternType="none"/></fill>'
      '<fill><patternFill patternType="gray125"/></fill>'
      '<fill><patternFill patternType="solid"><fgColor rgb="FFEAF0FF"/><bgColor indexed="64"/></patternFill></fill></fills>'
      '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>'
      '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
      '<cellXfs count="3">'
      '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
      '<xf numFmtId="0" fontId="1" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1"/>'
      '<xf numFmtId="49" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
      '</cellXfs>'
      '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
      '</styleSheet>';

  static String _sheet(XlsxOutSheet sheet) {
    final buffer = StringBuffer(
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">',
    );
    if (sheet.frozenRows > 0) {
      final topLeft = 'A${sheet.frozenRows + 1}';
      buffer.write(
        '<sheetViews><sheetView workbookViewId="0">'
        '<pane ySplit="${sheet.frozenRows}" topLeftCell="$topLeft" activePane="bottomLeft" state="frozen"/>'
        '</sheetView></sheetViews>',
      );
    }
    if (sheet.columnWidths.isNotEmpty) {
      buffer.write('<cols>');
      for (var index = 0; index < sheet.columnWidths.length; index++) {
        buffer.write(
          '<col min="${index + 1}" max="${index + 1}" width="${sheet.columnWidths[index]}" customWidth="1"/>',
        );
      }
      buffer.write('</cols>');
    }
    buffer.write('<sheetData>');
    for (var rowIndex = 0; rowIndex < sheet.rows.length; rowIndex++) {
      final row = sheet.rows[rowIndex];
      buffer.write('<row r="${rowIndex + 1}">');
      for (var columnIndex = 0; columnIndex < row.length; columnIndex++) {
        final cell = row[columnIndex];
        if (cell == null) {
          continue;
        }
        final reference = '${xlsxColumnName(columnIndex)}${rowIndex + 1}';
        final number = cell.number;
        if (number != null && number.isFinite) {
          final style = cell.style == XlsxOutStyle.header ? ' s="1"' : '';
          buffer.write('<c r="$reference"$style><v>$number</v></c>');
        } else {
          final style = cell.style == XlsxOutStyle.header ? '1' : '2';
          final text = _escape(cell.text ?? '');
          buffer.write(
            '<c r="$reference" s="$style" t="inlineStr"><is><t xml:space="preserve">$text</t></is></c>',
          );
        }
      }
      buffer.write('</row>');
    }
    buffer.write('</sheetData></worksheet>');
    return buffer.toString();
  }
}
