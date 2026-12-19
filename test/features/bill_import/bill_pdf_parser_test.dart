import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/features/bill_import/data/pdf/bill_pdf_parser.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_document_text.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_line_builder.dart';
import 'package:trackbatch/features/bill_import/domain/parsed_parcel.dart';

import '../../helpers/fixtures.dart';

PdfTextItem item(String text, double x, double y, {double width = 0}) =>
    PdfTextItem(text: text, x: x, y: y, width: width, height: 10);

PdfDocumentText document(List<List<PdfTextItem>> pages) => PdfDocumentText(
  pageCount: pages.length,
  pages: [
    for (var index = 0; index < pages.length; index++)
      PdfPageText(number: index + 1, items: pages[index]),
  ],
);

void main() {
  const parser = BillPdfParser();

  test('synthetic bill pairs numbers with labels and skips box rows', () {
    final result = parser.parse(pdfFixtureText('synthetic_bill.pdf'));
    final byNumber = {for (final p in result.parcels) p.trackingNumber: p};
    expect(result.parcels, hasLength(6));
    expect(result.skippedRows, 2);
    expect(byNumber['TH10001SYN0001']!.carrier, Carrier.flash);
    expect(byNumber['TH10001SYN0001']!.carrierLabel, 'FLASH');
    expect(byNumber['TH10001SYN0001']!.page, 1);
    expect(byNumber['EF000000001TH']!.carrier, Carrier.thailandPost);
    expect(byNumber['TH10004SYN0004']!.page, 2);
    expect(byNumber['EF000000002TH']!.carrier, Carrier.thailandPost);
    expect(byNumber['EF000000002TH']!.originalText, 'EF 000000002 TH');
    final kerry = byNumber['KEXSYN000000001']!;
    expect(kerry.carrier, Carrier.kex);
    expect(kerry.carrierLabel, 'KERRY');
    expect(result.emptyPages, isEmpty);
  });

  test('each record takes the recipient line printed above it', () {
    final result = parser.parse(pdfFixtureText('synthetic_bill.pdf'));
    expect(
      {for (final p in result.parcels) p.trackingNumber: p.recipient},
      {
        'TH10001SYN0001': 'ลูกค้าทดสอบ 1',
        'TH10002SYN0002': 'ลูกค้าทดสอบ 2',
        'EF000000001TH': 'ลูกค้าทดสอบ 3',
        'KEXSYN000000001': 'ลูกค้าทดสอบ 4',
        'TH10004SYN0004': 'ลูกค้าทดสอบ 6',
        'EF000000002TH': 'ลูกค้าทดสอบ 7',
      },
    );
  });

  test('recipients printed below the number belong to that record', () {
    final result = parser.parse(
      document([
        [
          item('1. TH10001SYN0001 FLASH', 10, 700),
          item('Recipient: Test Customer A, Tel 0812345678', 10, 688),
          item('2. EF000000001TH', 10, 670),
          item('3. TH10002SYN0002 FLASH', 10, 650),
          item('Recipient: Test Customer C', 10, 638),
        ],
      ]),
    );
    expect(
      [for (final p in result.parcels) p.recipient],
      ['Test Customer A', null, 'Test Customer C'],
    );
  });

  test('bills without recipient lines leave names empty', () {
    final result = parser.parse(
      document([
        [item('1. TH10001SYN0001 FLASH', 10, 700)],
      ]),
    );
    expect(result.parcels.single.recipient, isNull);
  });

  test('image-only PDF reports no text', () {
    final result = parser.parse(pdfFixtureText('scanned_bill.pdf'));
    expect(result.parcels, isEmpty);
    expect(result.hasText, isFalse);
    expect(result.emptyPages, [1]);
  });

  test('mixed PDF keeps good pages and reports the empty page', () {
    final result = parser.parse(pdfFixtureText('mixed_bill.pdf'));
    expect(result.parcels.single.trackingNumber, 'TH10005SYN0005');
    expect(result.emptyPages, [2]);
    expect(result.hasText, isTrue);
  });

  test('line builder groups items by baseline and orders them by x', () {
    final lines = const PdfLineBuilder().build(
      PdfPageText(
        number: 1,
        items: [
          item('FLASH', 100, 500.4),
          item('1. TH10001SYN0001', 10, 500, width: 60),
          item('น้ำหนัก:', 10, 488, width: 20),
          item('1.00 Kg', 100, 488, width: 20),
        ],
      ),
    );
    expect(lines.map((l) => l.text), [
      '1. TH10001SYN0001 FLASH',
      'น้ำหนัก: 1.00 Kg',
    ]);
  });

  test('tolerates uneven spacing inside numbers and between columns', () {
    final tokens = BillPdfParser.findTrackingTokens(
      '3.   TH10001 SYN0001      FLASH   EF 0000 00001 TH',
    );
    expect(tokens.map((t) => t.number), ['TH10001SYN0001', 'EF000000001TH']);
  });

  test('does not glue a trailing quantity onto a complete number', () {
    final tokens = BillPdfParser.findTrackingTokens('TH10001SYN0001 2 ชิ้น');
    expect(tokens.single.number, 'TH10001SYN0001');
  });

  test('label that disagrees with the number format is flagged', () {
    final result = parser.parse(
      document([
        [item('1. EF000000001TH', 10, 500, width: 60), item('FLASH', 100, 500)],
      ]),
    );
    final parcel = result.parcels.single;
    expect(parcel.carrier, Carrier.flash);
    expect(parcel.flags, contains(EntryFlag.labelMismatch));
  });

  test('unlabelled TH numbers are left for the tracking service to detect', () {
    final result = parser.parse(
      document([
        [item('1. TH10001SYN0001', 10, 500, width: 60)],
      ]),
    );
    expect(result.parcels.single.carrier, Carrier.other);
    expect(result.parcels.single.carrierLabel, isNull);
  });

  test('labelled records of other carriers skip phone numbers', () {
    final result = parser.parse(
      document([
        [
          item('1. ลูกค้าทดสอบ 0812345678', 10, 500, width: 80),
          item('800000000001', 120, 500, width: 40),
          item('J&T Express', 200, 500),
        ],
        [item('2. SYN00000009', 10, 500, width: 60), item('DHL', 100, 500)],
      ]),
    );
    expect(result.parcels.map((p) => p.trackingNumber), [
      '800000000001',
      'SYN00000009',
    ]);
    expect(result.parcels.map((p) => p.carrier), [Carrier.jt, Carrier.other]);
    expect(result.parcels.last.carrierLabel, 'DHL');
  });

  test('numbers outside numbered records are read line by line', () {
    final result = parser.parse(
      document([
        [
          item('Tracking list', 10, 600, width: 40),
          item('TH10001SYN0001', 10, 580, width: 60),
          item('Flash', 100, 580),
          item('EF000000001TH', 10, 560, width: 60),
        ],
      ]),
    );
    expect(result.parcels.map((p) => p.carrier), [
      Carrier.flash,
      Carrier.thailandPost,
    ]);
    expect(result.skippedRows, 0);
  });

  test('photo pages take 12-digit numbers but not phones, dates or IDs', () {
    final pages = [
      [
        item('J&T Express', 10, 700),
        item('Waybill No.', 10, 680),
        item('800000000017', 10, 660),
        item('8000 0000 0024', 10, 640),
        item('Tel 0812345678', 10, 620),
        item('Date 2026-12-18 10:30', 10, 600),
        item('Ref 1234 5678 9012 3456', 10, 580),
        item('Card 12 3456 7890 1234', 10, 560),
        item('COD 1,250.00', 10, 540),
        item('Order 7100000000999', 10, 520),
      ],
    ];
    final scanned = parser.parse(document(pages), scannedPages: {1});
    expect(scanned.parcels.map((p) => p.trackingNumber), [
      '800000000017',
      '800000000024',
    ]);
    expect(scanned.parcels.map((p) => p.carrier), [Carrier.jt, Carrier.jt]);
    expect(scanned.parcels.map((p) => p.carrierLabel), [
      'J&T Express',
      'J&T Express',
    ]);
    expect(scanned.parcels.last.originalText, '8000 0000 0024');
    expect(parser.parse(document(pages)).parcels, isEmpty);
  });

  test('photo pages take other codes only after a tracking word or label', () {
    final scanned = parser.parse(
      document([
        [
          item('Order ID SYN0000000123 Tracking No. SYN0000000456', 10, 700),
          item('Tracking number', 10, 680),
          item('SYNA00000789', 10, 660),
          item('DHL SYN0000000999', 10, 640),
          item('Invoice SYN0000000555', 10, 620),
        ],
      ]),
      scannedPages: {1},
    );
    expect(scanned.parcels.map((p) => p.trackingNumber), [
      'SYN0000000456',
      'SYNA00000789',
      'SYN0000000999',
    ]);
    expect(scanned.parcels.map((p) => p.carrier).toSet(), {Carrier.other});
    expect(scanned.parcels.last.carrierLabel, 'DHL');
  });

  test('a page with two carriers leaves unlabelled photo numbers open', () {
    final scanned = parser.parse(
      document([
        [
          item('J&T Express', 10, 700),
          item('Flash Express', 10, 680),
          item('800000000017', 10, 660),
        ],
      ]),
      scannedPages: {1},
    );
    expect(scanned.parcels.single.carrier, Carrier.other);
    expect(scanned.parcels.single.carrierLabel, isNull);
  });

  test('scanned tokens join short digit groups into 12 digits only', () {
    List<String> numbers(String text, {int? contextFrom}) => [
      for (final token in BillPdfParser.findScannedTokens(
        text,
        contextFrom: contextFrom,
      ))
        token.number,
    ];
    expect(numbers('800-000-000-017'), ['800000000017']);
    expect(numbers('80 0000000017'), isEmpty);
    expect(numbers('+66 812 345 678'), isEmpty);
    expect(numbers('8000000000171'), isEmpty);
    expect(numbers('SYN0000000456'), isEmpty);
    expect(numbers('SYN0000000456', contextFrom: 0), ['SYN0000000456']);
    expect(numbers('0812345678', contextFrom: 0), isEmpty);
    expect(numbers('EF000000014TH 800000000017'), ['800000000017']);
  });

  test('guide sample bill reads every carrier and skips the box row', () {
    final result = parser.parse(pdfFixtureText('guide_sample_bill.pdf'));
    final carriers = {
      for (final p in result.parcels) p.trackingNumber: p.carrier,
    };
    expect(carriers, {
      'TH01234ABCDE5F': Carrier.flash,
      'EF123456789TH': Carrier.thailandPost,
      '5000000000123': Carrier.kex,
      '800000000456': Carrier.jt,
      'TH0000000789A': Carrier.spx,
      '7100000000654': Carrier.lex,
      '7200000000321': Carrier.ninjaVan,
      '7300000000987': Carrier.best,
      '7400000000111': Carrier.nim,
      '5200000000222': Carrier.other,
    });
    expect(result.skippedRows, 1);
    expect(result.parcels.every((p) => p.flags.isEmpty), isTrue);
  });
}
