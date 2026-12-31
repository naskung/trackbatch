import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/browser/picked_file.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/features/bill_import/bloc/bill_import_bloc.dart';
import 'package:trackbatch/features/bill_import/data/bill_file_reader.dart';
import 'package:trackbatch/features/bill_import/data/ocr/ocr_page.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_document_text.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_text_extractor.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/domain/import_notice.dart';
import 'package:trackbatch/features/bill_import/domain/parsed_parcel.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';

class BlankPagesExtractor implements PdfTextExtractor {
  BlankPagesExtractor(this.pages);

  final int pages;
  final List<int> rendered = [];

  @override
  Future<PdfDocumentText> extract(Uint8List bytes) async => PdfDocumentText(
    pageCount: pages,
    pages: [
      for (var number = 1; number <= pages; number++)
        PdfPageText(number: number, items: const []),
    ],
  );

  @override
  Future<Uint8List> renderPage(Uint8List bytes, int page) async {
    rendered.add(page);
    return Uint8List.fromList('blank'.codeUnits);
  }
}

PickedFile namedBytes(String name, List<int> bytes) => PickedFile(
  name: name,
  size: bytes.length,
  bytes: Uint8List.fromList(bytes),
);

Future<BillReadResult> readWith(
  PickedFile file, {
  FixtureOcrEngine? ocr,
  PdfTextExtractor? pdf,
  bool noOcr = false,
}) => BillFileReader(
  pdfExtractor: pdf ?? FixturePdfExtractor(),
  ocrEngine: noOcr ? null : (ocr ?? FixtureOcrEngine()),
).read(file);

List<ImportNoticeKind> kindsOf(BillReadResult result) => switch (result) {
  BillReadFailed(:final notices) => [for (final n in notices) n.kind],
  PdfBillRead(:final notices) => [for (final n in notices) n.kind],
  ExcelBillRead() => const [],
};

void main() {
  test('photos are accepted by extension and picker types', () {
    for (final name in ['a.jpg', 'B.JPEG', 'c.png', 'd.webp']) {
      expect(BillFileReader.kindOf(name), SourceKind.image, reason: name);
    }
    expect(BillFileReader.kindOf('e.heic'), isNull);
    expect(
      BillFileReader.acceptedTypes,
      containsAll(BillFileReader.imageTypes),
    );
  });

  test(
    'a photo is read in the browser into parcels with page images',
    () async {
      final result = await readWith(
        fixtureFile('photo_bill.jpg', as: 'บิล.jpg'),
      );
      expect(result, isA<PdfBillRead>());
      final read = result as PdfBillRead;
      expect(read.kind, SourceKind.image);
      expect(read.result.pageCount, 1);
      expect(read.result.parcels, hasLength(3));
      expect(read.result.parcels.every((p) => p.page == 1), isTrue);
      expect(read.result.parcels.every((p) => p.region != null), isTrue);
      expect(read.result.parcels[1].trackingNumber, 'EF000000014TH');
      expect(read.pageImages.keys, [1]);
      expect(read.pageImages[1]!.width, 1362);
      expect(read.pageImages[1]!.height, 1665);
    },
  );

  test('a J&T receipt photo yields its unnumbered 12-digit numbers', () async {
    final result = await readWith(fixtureFile('jt_receipt.jpg'));
    expect(result, isA<PdfBillRead>());
    final parcels = (result as PdfBillRead).result.parcels;
    expect(parcels.map((p) => p.trackingNumber), [
      '800000000017',
      '800000000024',
    ]);
    expect(parcels.map((p) => p.carrier).toSet(), {Carrier.jt});
    expect(parcels.every((p) => p.recipient == null), isTrue);
  });

  test('photo problems become notices for that file', () async {
    expect(kindsOf(await readWith(namedBytes('x.png', [1, 2, 3]))), [
      ImportNoticeKind.imageUnreadable,
    ]);
    expect(
      kindsOf(
        await readWith(
          fixtureFile('photo_bill.jpg'),
          ocr: FixtureOcrEngine(failure: OcrFailure.unavailable),
        ),
      ),
      [ImportNoticeKind.ocrUnavailable],
    );
    expect(
      kindsOf(await readWith(fixtureFile('photo_bill.jpg'), noOcr: true)),
      [ImportNoticeKind.ocrUnavailable],
    );
    final empty = OcrPage(
      width: 10,
      height: 10,
      lines: const [],
      image: Uint8List(0),
    );
    expect(
      kindsOf(
        await readWith(
          fixtureFile('photo_bill.jpg'),
          ocr: FixtureOcrEngine(pages: {'photo_bill.jpg': empty}),
        ),
      ),
      [ImportNoticeKind.imageNoText],
    );
    final noNumbers = OcrPage(
      width: 10,
      height: 10,
      lines: const [OcrLine(text: 'Receipt Bill', box: OcrBox(0, 0, 5, 2))],
      image: Uint8List(0),
    );
    expect(
      kindsOf(
        await readWith(
          fixtureFile('photo_bill.jpg'),
          ocr: FixtureOcrEngine(pages: {'photo_bill.jpg': noNumbers}),
        ),
      ),
      [ImportNoticeKind.imageNoTrackingNumbers],
    );
  });

  test('scanned PDF pages are rendered and read like photos', () async {
    final pdf = FixturePdfExtractor();
    final ocr = FixtureOcrEngine();
    final result = await readWith(
      fixtureFile('scanned_bill.pdf'),
      pdf: pdf,
      ocr: ocr,
    );
    expect(pdf.rendered, [1]);
    expect(ocr.calls, ['scanned_bill.pdf#1']);
    final read = result as PdfBillRead;
    expect(read.kind, SourceKind.pdf);
    expect(read.notices, isEmpty);
    expect(read.pageImages.keys, [1]);
    final parcels = read.result.parcels;
    expect(parcels.map((p) => p.carrier), [
      Carrier.flash,
      Carrier.thailandPost,
    ]);
    expect(parcels.last.trackingNumber, 'EF000000009TH');
    expect(
      parcels.every((p) => p.flags.contains(EntryFlag.photoUncertain)),
      isTrue,
    );
  });

  test('only pages without text are read from images', () async {
    final pdf = FixturePdfExtractor();
    final ocr = FixtureOcrEngine();
    final read =
        await readWith(fixtureFile('mixed_bill.pdf'), pdf: pdf, ocr: ocr)
            as PdfBillRead;
    expect(pdf.rendered, [2]);
    expect(read.notices, isEmpty);
    expect(read.pageImages.keys, [2]);
    final parcels = read.result.parcels;
    expect(parcels.map((p) => p.trackingNumber), [
      'TH10005SYN0005',
      'TH10006SYN0006',
    ]);
    expect(parcels.first.region, isNull);
    expect(parcels.first.flags, isEmpty);
    expect(parcels.last.page, 2);
    expect(parcels.last.region, isNotNull);
  });

  test('without the photo reader scanned PDFs keep the old notices', () async {
    final result = await readWith(fixtureFile('scanned_bill.pdf'), noOcr: true);
    expect(kindsOf(result), [ImportNoticeKind.pdfNoText]);
    final unavailable = await readWith(
      fixtureFile('scanned_bill.pdf'),
      ocr: FixtureOcrEngine(failure: OcrFailure.unavailable),
    );
    expect(kindsOf(unavailable), [
      ImportNoticeKind.pdfNoText,
      ImportNoticeKind.ocrUnavailable,
    ]);
  });

  test('image pages per file are capped', () async {
    final pdf = BlankPagesExtractor(BillFileReader.maxOcrPages + 3);
    final ocr = FixtureOcrEngine(
      always: OcrPage(
        width: 1,
        height: 1,
        lines: const [],
        image: Uint8List(0),
      ),
    );
    final result = await readWith(
      namedBytes('big.pdf', 'blank'.codeUnits),
      pdf: pdf,
      ocr: ocr,
    );
    expect(pdf.rendered, hasLength(BillFileReader.maxOcrPages));
    final notices = (result as BillReadFailed).notices;
    expect(notices.first.kind, ImportNoticeKind.pdfNoText);
    final limit = notices.firstWhere(
      (n) => n.kind == ImportNoticeKind.ocrPageLimit,
    );
    expect(limit.page, BillFileReader.maxOcrPages);
  });

  test('numbers already read from an earlier photo are skipped', () async {
    final bloc = BillImportBloc(
      reader: BillFileReader(
        pdfExtractor: FixturePdfExtractor(),
        ocrEngine: FixtureOcrEngine(),
      ),
    );
    bloc.add(
      BillFilesAdded([
        fixtureFile('photo_bill.jpg', as: 'top.jpg'),
        resavedFixture('photo_bill.jpg', as: 'bottom.jpg'),
        fixtureFile('scanned_bill.pdf'),
      ]),
    );
    final state = await bloc.stream.firstWhere(
      (s) => !s.isReading && s.sources.length == 3,
    );
    expect(state.sources.map((s) => s.kind), [
      SourceKind.image,
      SourceKind.image,
      SourceKind.pdf,
    ]);
    expect(state.entriesOf(state.sources[0].id), hasLength(3));
    expect(state.entriesOf(state.sources[1].id), isEmpty);
    expect(state.sources[1].duplicatesSkipped, 3);
    expect(state.entriesOf(state.sources[2].id), hasLength(2));
    expect(state.sources[0].imageOfPage(1), isNotNull);
    final entry = state.entries.first;
    expect(entry.region, isNotNull);
    final edited = entry.corrected(
      trackingNumber: 'TH10011SYN0011',
      carrier: Carrier.flash,
    );
    expect(edited.region, entry.region);
    expect(edited.flags, isEmpty);
    await bloc.close();
  });
}
