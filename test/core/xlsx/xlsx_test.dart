import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/xlsx/xlsx_models.dart';
import 'package:trackbatch/core/xlsx/xlsx_reader.dart';
import 'package:trackbatch/core/xlsx/xlsx_writer.dart';

import '../../helpers/fixtures.dart';

void main() {
  const reader = XlsxReader();

  test(
    'reads sheets, shared strings and numbers from an openpyxl workbook',
    () {
      final book = reader.read(fixtureBytes('orders_with_carrier.xlsx'));
      expect(book.sheets.map((s) => s.name), ['Orders', 'Summary']);
      final orders = book.sheets.first;
      expect(orders.textAt(0, 0), 'รายการส่งของตัวอย่าง');
      expect(orders.textAt(1, 2), 'เลขพัสดุ');
      expect(orders.textAt(2, 2), 'TH10002SYN0002');
      expect(orders.cell(3, 4)!.type, XlsxCellType.number);
      expect(orders.textAt(3, 4), '250.5');
      expect(orders.textAt(2, 0), '1');
      expect(orders.textAt(6, 2), '');
    },
  );

  test(
    'restores leading zeros from the number format and flags lost precision',
    () {
      final sheet =
          reader.read(fixtureBytes('numeric_numbers.xlsx')).sheets.single;
      final padded = sheet.cell(1, 0)!;
      expect(padded.text, '012345678901');
      expect(padded.paddedByFormat, isTrue);
      final big = sheet.cell(2, 0)!;
      expect(big.precisionLost, isTrue);
      expect(sheet.cell(3, 0)!.type, XlsxCellType.text);
      expect(sheet.textAt(3, 0), '012345678902');
      expect(sheet.cell(4, 0)!.paddedByFormat, isFalse);
      expect(sheet.textAt(4, 0), '12345678903');
    },
  );

  test('rejects files that are not workbooks', () {
    expect(
      () => reader.read(fixtureBytes('corrupted.xlsx')),
      throwsA(isA<XlsxFormatException>()),
    );
  });

  test('column helpers convert between letters and indexes', () {
    expect(xlsxColumnName(0), 'A');
    expect(xlsxColumnName(25), 'Z');
    expect(xlsxColumnName(26), 'AA');
    expect(xlsxColumnIndex('AB12'), 27);
    expect(xlsxRowIndex('AB12'), 11);
  });

  test('writer output can be read back with text kept as text', () {
    final bytes = const XlsxWriter().encode([
      const XlsxOutSheet(
        name: 'บิล: [ทดสอบ]/1',
        rows: [
          [
            XlsxOutCell.text('เลขพัสดุ', style: XlsxOutStyle.header),
            XlsxOutCell.text('ยอด'),
          ],
          [XlsxOutCell.text('000123'), XlsxOutCell.number(12.5)],
          [null, XlsxOutCell.text('<&"> ok')],
        ],
        frozenRows: 1,
        columnWidths: [20, 10],
      ),
      const XlsxOutSheet(name: 'บิล: [ทดสอบ]/1', rows: []),
    ]);
    final book = reader.read(bytes);
    expect(book.sheets, hasLength(2));
    expect(book.sheets[0].name, 'บิล   ทดสอบ  1');
    expect(book.sheets[1].name, 'บิล   ทดสอบ  1 (2)');
    final sheet = book.sheets.first;
    expect(sheet.textAt(1, 0), '000123');
    expect(sheet.cell(1, 0)!.type, XlsxCellType.text);
    expect(sheet.cell(1, 1)!.type, XlsxCellType.number);
    expect(sheet.textAt(2, 1), '<&"> ok');
  });

  test('sheet names are trimmed to 31 characters and made unique', () {
    final names = XlsxWriter.uniqueSheetNames([
      'a' * 40,
      'a' * 40,
      'History',
      '',
    ]);
    expect(names[0].length, 31);
    expect(names[1].length, lessThanOrEqualTo(31));
    expect(names[1], endsWith('(2)'));
    expect(names[3], 'Sheet');
  });
}
