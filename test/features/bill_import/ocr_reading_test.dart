import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/features/bill_import/data/ocr/ocr_page.dart';
import 'package:trackbatch/features/bill_import/data/ocr/ocr_reading.dart';
import 'package:trackbatch/features/bill_import/data/pdf/bill_pdf_parser.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_document_text.dart';
import 'package:trackbatch/features/bill_import/domain/parsed_parcel.dart';

import '../../helpers/fixtures.dart';

OcrPage page(List<(String, List<String>)> rows) {
  final lines = <OcrLine>[];
  for (var row = 0; row < rows.length; row++) {
    final (_, words) = rows[row];
    final top = 100.0 + row * 50;
    final placed = <OcrWord>[];
    var left = 50.0;
    for (final word in words) {
      placed.add(
        OcrWord(
          text: word,
          box: OcrBox(left, top, left + word.length * 20, top + 30),
          confidence: 95,
        ),
      );
      left += word.length * 20 + 40;
    }
    lines.add(
      OcrLine(
        text: rows[row].$1,
        box: OcrBox(50, top, left, top + 30),
        confidence: 95,
        words: placed,
      ),
    );
  }
  return OcrPage(width: 1000, height: 1000, lines: lines, image: Uint8List(0));
}

void main() {
  test('S10 check digits follow the UPU weights', () {
    expect(OcrReading.s10CheckDigit('12345678'), 5);
    expect(OcrReading.s10CheckDigit('00000001'), 4);
    expect(OcrReading.s10CheckDigit('00000000'), 5);
    expect(OcrReading.hasValidS10Check('EF123456785TH'), isTrue);
    expect(OcrReading.hasValidS10Check('EF123456789TH'), isFalse);
  });

  test('look-alike characters are reshaped into S10 numbers only', () {
    expect(OcrReading.coerceS10('EF12345678STH'), 'EF123456785TH');
    expect(OcrReading.coerceS10('EFO00000014TH'), 'EF000000014TH');
    expect(
      OcrReading.coerceS10('ef I2345678S th'.replaceAll(' ', '')),
      'EF123456785TH',
    );
    expect(OcrReading.coerceS10('EFO00000009TH'), 'EF000000009TH');
    expect(OcrReading.coerceS10('5000000000123'), isNull);
    expect(OcrReading.coerceS10('8500000000128'), isNull);
    expect(OcrReading.coerceS10('EFOOOO00014TH'), isNull);
    expect(OcrReading.coerceS10('TH01234ABCDE5'), isNull);
  });

  test('fixLine rewrites S10 runs and leaves other text alone', () {
    expect(
      OcrReading.fixLine('2. EFO00000014TH          EMS'),
      '2. EF000000014TH          EMS',
    );
    expect(
      OcrReading.fixLine('2. EF 12345678S TH  EMS'),
      '2. EF123456785TH  EMS',
    );
    expect(
      OcrReading.fixLine('1. THO1234ABCDESF   FLASH'),
      '1. THO1234ABCDESF   FLASH',
    );
    expect(
      OcrReading.fixLine('3. 5000000000123  KERRY'),
      '3. 5000000000123  KERRY',
    );
  });

  test('fixLine turns look-alike letters in 12-digit runs into digits', () {
    expect(OcrReading.fixLine('J&T 8000O0000017'), 'J&T 800000000017');
    expect(OcrReading.fixLine('B00000000017 x'), '800000000017 x');
    expect(OcrReading.fixLine('8OOOO0000017'), '8OOOO0000017');
    expect(OcrReading.fixLine('TH0000000789'), 'TH0000000789');
    expect(OcrReading.fixLine('ORDERNO12345'), 'ORDERNO12345');
    expect(OcrReading.fixLine('800000000017'), '800000000017');
  });

  test('photo numbers rebuilt from look-alike letters need a check', () {
    final ocr = page([
      ('J&T 8000O0000017', ['J&T', '8000O0000017']),
      ('Waybill 800000000024', ['Waybill', '800000000024']),
    ]);
    final result = const BillPdfParser().parse(
      PdfDocumentText(pageCount: 1, pages: [OcrReading.pageText(ocr, 1)]),
      scannedPages: {1},
    );
    final parcels = OcrReading.annotate(result.parcels, {1: ocr});
    expect(parcels.map((p) => p.trackingNumber), [
      '800000000017',
      '800000000024',
    ]);
    expect(parcels.map((p) => p.carrier), [Carrier.jt, Carrier.jt]);
    expect(parcels.first.flags, {EntryFlag.photoUncertain});
    expect(parcels.last.flags, isEmpty);
    expect(parcels.last.region, isNotNull);
  });

  test('the recorded J&T receipt yields both 12-digit numbers', () {
    final ocr = ocrFixturePage('jt_receipt.jpg');
    final text = PdfDocumentText(
      pageCount: 1,
      pages: [OcrReading.pageText(ocr, 1)],
    );
    expect(const BillPdfParser().parse(text).parcels, isEmpty);
    final result = const BillPdfParser().parse(text, scannedPages: {1});
    final parcels = OcrReading.annotate(result.parcels, {1: ocr});
    expect(parcels.map((p) => p.trackingNumber), [
      '800000000017',
      '800000000024',
    ]);
    expect(parcels.map((p) => p.carrier), [Carrier.jt, Carrier.jt]);
    expect(parcels.every((p) => p.region != null), isTrue);
    expect(parcels.every((p) => p.flags.isEmpty), isTrue);
  });

  test('readings are uncertain when look-alike letters or checks fail', () {
    expect(OcrReading.isUncertain('THO1234ABCDESF'), isTrue);
    expect(OcrReading.confusablePositions('THO1234ABCDESF'), [2, 8, 10, 12]);
    expect(OcrReading.isUncertain('TH0000000789A'), isFalse);
    expect(OcrReading.isUncertain('TH0000000789A', confidence: 40), isTrue);
    expect(OcrReading.isUncertain('EF000000014TH', confidence: 40), isFalse);
    expect(OcrReading.isUncertain('EF000000009TH'), isTrue);
  });

  test('parcels get the region of their words and an uncertain flag', () {
    final ocr = page([
      ('1. THO1234ABCDESF   FLASH', ['1.', 'THO1234ABCDESF', 'FLASH']),
      ('2. EF 00000001 4TH   EMS', ['2.', 'EF', '00000001', '4TH', 'EMS']),
    ]);
    final document = PdfDocumentText(
      pageCount: 1,
      pages: [OcrReading.pageText(ocr, 1)],
    );
    final result = const BillPdfParser().parse(document);
    final parcels = OcrReading.annotate(result.parcels, {1: ocr});
    expect(parcels.map((p) => p.trackingNumber), [
      'THO1234ABCDESF',
      'EF000000014TH',
    ]);
    expect(parcels.map((p) => p.carrier), [
      Carrier.flash,
      Carrier.thailandPost,
    ]);
    expect(parcels.first.flags, {EntryFlag.photoUncertain});
    expect(parcels.last.flags, isEmpty);
    expect(
      parcels.first.region,
      const TextRegion(left: 0.13, top: 0.1, right: 0.41, bottom: 0.13),
    );
    final ems = parcels.last.region!;
    expect(ems.left, closeTo(0.13, 1e-9));
    expect(ems.right, closeTo(0.17 + 0.04 + 0.16 + 0.04 + 0.06, 1e-9));
  });

  test('the recorded photo fixture yields three parcels with regions', () {
    final ocr = ocrFixturePage('photo_bill.jpg');
    final result = const BillPdfParser().parse(
      PdfDocumentText(pageCount: 1, pages: [OcrReading.pageText(ocr, 1)]),
    );
    final parcels = OcrReading.annotate(result.parcels, {1: ocr});
    expect(parcels.map((p) => p.carrier), [
      Carrier.flash,
      Carrier.thailandPost,
      Carrier.flash,
    ]);
    expect(parcels[1].trackingNumber, 'EF000000014TH');
    expect(parcels[1].flags, isEmpty);
    expect(parcels.first.trackingNumber, startsWith('TH10011SYN'));
    expect(parcels.first.flags, contains(EntryFlag.photoUncertain));
    expect(result.skippedRows, 1);
    for (final parcel in parcels) {
      final region = parcel.region!;
      expect(region.left, inInclusiveRange(0, 1));
      expect(region.right, greaterThan(region.left));
      expect(region.bottom, greaterThan(region.top));
    }
  });
}
