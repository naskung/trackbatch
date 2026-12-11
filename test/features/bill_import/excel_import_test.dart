import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/xlsx/xlsx_reader.dart';
import 'package:trackbatch/features/bill_import/data/excel/excel_column_guesser.dart';
import 'package:trackbatch/features/bill_import/data/excel/excel_entry_builder.dart';
import 'package:trackbatch/features/bill_import/domain/parsed_parcel.dart';

import '../../helpers/fixtures.dart';

void main() {
  const reader = XlsxReader();
  const guesser = ExcelColumnGuesser();
  const builder = ExcelEntryBuilder();

  test('guesses header row, tracking and carrier columns from headers', () {
    final book = reader.read(fixtureBytes('orders_with_carrier.xlsx'));
    expect(guesser.preferredSheet(book), 0);
    final mapping = guesser.guess(book.sheets.first, 0);
    expect(mapping.headerRow, 1);
    expect(mapping.trackingColumn, 2);
    expect(mapping.carrierColumn, 3);
    expect(mapping.nameColumn, 1);
  });

  test('name headers pick the recipient over other name columns', () {
    expect(ExcelColumnGuesser.nameHeaderRank('ชื่อผู้รับ'), 0);
    expect(ExcelColumnGuesser.nameHeaderRank('Recipient Name'), 0);
    expect(ExcelColumnGuesser.nameHeaderRank('收件人'), 0);
    expect(ExcelColumnGuesser.nameHeaderRank('ชื่อลูกค้า'), 1);
    expect(ExcelColumnGuesser.nameHeaderRank('Customer'), 1);
    expect(ExcelColumnGuesser.nameHeaderRank('ชื่อผู้ส่ง'), isNull);
    expect(ExcelColumnGuesser.nameHeaderRank('เบอร์ผู้รับ'), isNull);
    expect(ExcelColumnGuesser.nameHeaderRank('ที่อยู่ผู้รับ'), isNull);
    expect(ExcelColumnGuesser.nameHeaderRank('ชื่อสินค้า'), isNull);
    expect(ExcelColumnGuesser.nameHeaderRank('File name'), isNull);
    expect(ExcelColumnGuesser.nameHeaderRank('Recipient ID'), isNull);
  });

  test('builds entries keeping row links and carrier text', () {
    final sheet =
        reader.read(fixtureBytes('orders_with_carrier.xlsx')).sheets.first;
    final result = builder.build(sheet, guesser.guess(sheet, 0));
    final rows = {for (final p in result.parcels) p.row: p};
    expect(result.parcels, hasLength(5));
    expect(result.skippedRows, 1);
    expect(rows[2]!.trackingNumber, 'TH10002SYN0002');
    expect(rows[2]!.carrier, Carrier.flash);
    expect(rows[2]!.recipient, 'ลูกค้าทดสอบ A');
    expect(rows[7]!.recipient, 'ลูกค้าทดสอบ E');
    expect(rows[3]!.carrier, Carrier.thailandPost);
    expect(rows[4]!.trackingNumber, 'TH10007SYN0007');
    expect(rows[4]!.originalText, 'th10007syn0007');
    expect(rows[5]!.carrier, Carrier.kex);
    expect(rows[5]!.carrierLabel, 'Kerry Express');
    expect(rows[7]!.carrier, Carrier.thailandPost);
    expect(rows[7]!.carrierLabel, isNull);
  });

  test(
    'without a carrier column the file uses the chosen carrier or the number format',
    () {
      final sheet =
          reader.read(fixtureBytes('orders_no_carrier.xlsx')).sheets.single;
      final mapping = guesser.guess(sheet, 0);
      expect(mapping.headerRow, 0);
      expect(mapping.trackingColumn, 1);
      expect(mapping.carrierColumn, isNull);
      final inferred = builder.build(sheet, mapping).parcels;
      expect(inferred.map((p) => p.carrier), [
        Carrier.other,
        Carrier.other,
        Carrier.thailandPost,
      ]);
      final forced = builder.build(
        sheet,
        mapping.copyWith(defaultCarrier: () => Carrier.flash),
      );
      expect(forced.parcels.every((p) => p.carrier == Carrier.flash), isTrue);
    },
  );

  test('flags numbers Excel changed', () {
    final sheet =
        reader.read(fixtureBytes('numeric_numbers.xlsx')).sheets.single;
    final mapping = guesser.guess(sheet, 0);
    expect(mapping.trackingColumn, 0);
    expect(mapping.carrierColumn, 1);
    final parcels = builder.build(sheet, mapping).parcels;
    expect(parcels[0].trackingNumber, '012345678901');
    expect(parcels[0].flags, {EntryFlag.leadingZerosRestored});
    expect(parcels[1].flags, contains(EntryFlag.precisionLost));
    expect(parcels[2].trackingNumber, '012345678902');
    expect(parcels[2].flags, isEmpty);
    expect(parcels[3].flags, {EntryFlag.leadingZerosMaybeLost});
    expect(
      parcels.every(
        (p) => p.carrier == Carrier.jt && p.carrierLabel == 'J&T Express',
      ),
      isTrue,
    );
  });

  test('headers that only mention shipping fees are not carrier columns', () {
    expect(ExcelColumnGuesser.isCarrierHeader('ค่าขนส่ง'), isFalse);
    expect(ExcelColumnGuesser.isCarrierHeader('บริษัทขนส่ง'), isTrue);
    expect(ExcelColumnGuesser.isTrackingHeader('Tracking No.'), isTrue);
    expect(ExcelColumnGuesser.isTrackingHeader('快递单号'), isTrue);
  });

  test('guide sample workbook reads every carrier', () {
    final sheet =
        reader.read(fixtureBytes('guide_sample_orders.xlsx')).sheets.single;
    final mapping = guesser.guess(sheet, 0);
    expect(mapping.trackingColumn, 3);
    expect(mapping.carrierColumn, 4);
    final parcels = builder.build(sheet, mapping).parcels;
    expect(parcels.map((p) => p.carrier), [
      Carrier.flash,
      Carrier.thailandPost,
      Carrier.kex,
      Carrier.jt,
      Carrier.spx,
      Carrier.lex,
      Carrier.ninjaVan,
      Carrier.best,
      Carrier.nim,
      Carrier.other,
      Carrier.other,
    ]);
    expect(parcels[9].carrierLabel, 'SCG Express');
    expect(parcels[10].carrierLabel, isNull);
    expect(parcels.every((p) => p.flags.isEmpty), isTrue);
  });
}
