import 'dart:typed_data';

import 'package:trackbatch/core/browser/picked_file.dart';
import 'package:trackbatch/core/xlsx/xlsx_models.dart';
import 'package:trackbatch/core/xlsx/xlsx_reader.dart';
import 'package:trackbatch/features/bill_import/data/excel/excel_column_guesser.dart';
import 'package:trackbatch/features/bill_import/data/ocr/ocr_engine.dart';
import 'package:trackbatch/features/bill_import/data/ocr/ocr_page.dart';
import 'package:trackbatch/features/bill_import/data/ocr/ocr_reading.dart';
import 'package:trackbatch/features/bill_import/data/pdf/bill_pdf_parser.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_document_text.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_text_extractor.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/domain/import_notice.dart';
import 'package:trackbatch/features/bill_import/domain/page_image.dart';

sealed class BillReadResult {
  const BillReadResult();
}

class PdfBillRead extends BillReadResult {
  const PdfBillRead({
    required this.result,
    required this.notices,
    this.kind = SourceKind.pdf,
    this.pageImages = const {},
  });

  final PdfBillParseResult result;
  final List<ImportNotice> notices;
  final SourceKind kind;
  final Map<int, PageImage> pageImages;
}

class ExcelBillRead extends BillReadResult {
  const ExcelBillRead({required this.workbook, required this.mapping});

  final XlsxWorkbook workbook;
  final ExcelMapping mapping;
}

class BillReadFailed extends BillReadResult {
  const BillReadFailed(this.notices);

  final List<ImportNotice> notices;
}

class BillFileReader {
  const BillFileReader({
    required this.pdfExtractor,
    this.ocrEngine,
    this.pdfParser = const BillPdfParser(),
    this.xlsxReader = const XlsxReader(),
    this.columnGuesser = const ExcelColumnGuesser(),
  });

  static const imageTypes = [
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    'image/jpeg',
    'image/png',
    'image/webp',
  ];

  static const acceptedTypes = [
    '.pdf',
    '.xlsx',
    'application/pdf',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    ...imageTypes,
  ];

  static const maxOcrPages = 20;

  static const _imageExtensions = ['.jpg', '.jpeg', '.png', '.webp'];

  final PdfTextExtractor pdfExtractor;
  final OcrEngine? ocrEngine;
  final BillPdfParser pdfParser;
  final XlsxReader xlsxReader;
  final ExcelColumnGuesser columnGuesser;

  static SourceKind? kindOf(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) {
      return SourceKind.pdf;
    }
    if (lower.endsWith('.xlsx')) {
      return SourceKind.excel;
    }
    if (_imageExtensions.any(lower.endsWith)) {
      return SourceKind.image;
    }
    return null;
  }

  Future<BillReadResult> read(PickedFile file) async {
    final kind = kindOf(file.name);
    ImportNotice notice(ImportNoticeKind kind, {int? page}) =>
        ImportNotice(kind: kind, fileName: file.name, page: page);
    if (kind == null) {
      return BillReadFailed([notice(ImportNoticeKind.unsupportedType)]);
    }
    final bytes = file.bytes;
    if (bytes == null) {
      return BillReadFailed([notice(ImportNoticeKind.tooLarge)]);
    }
    switch (kind) {
      case SourceKind.pdf:
        return _readPdf(file, notice);
      case SourceKind.image:
        return _readImage(bytes, notice);
      case SourceKind.manual:
        return BillReadFailed([notice(ImportNoticeKind.unsupportedType)]);
      case SourceKind.excel:
        try {
          final workbook = xlsxReader.read(bytes);
          if (workbook.sheets.every((sheet) => sheet.isEmpty)) {
            return BillReadFailed([notice(ImportNoticeKind.xlsxNoSheets)]);
          }
          final sheetIndex = columnGuesser.preferredSheet(workbook);
          return ExcelBillRead(
            workbook: workbook,
            mapping: columnGuesser.guess(
              workbook.sheets[sheetIndex],
              sheetIndex,
            ),
          );
        } on XlsxFormatException {
          return BillReadFailed([notice(ImportNoticeKind.xlsxUnreadable)]);
        } on Object {
          return BillReadFailed([notice(ImportNoticeKind.xlsxUnreadable)]);
        }
    }
  }

  Future<BillReadResult> _readPdf(
    PickedFile file,
    ImportNotice Function(ImportNoticeKind kind, {int? page}) notice,
  ) async {
    PdfDocumentText document;
    try {
      document = await pdfExtractor.extract(file.bytes!);
    } on PdfExtractException catch (error) {
      return BillReadFailed([
        notice(switch (error.failure) {
          PdfFailure.password => ImportNoticeKind.pdfPassword,
          PdfFailure.invalid => ImportNoticeKind.pdfUnreadable,
          PdfFailure.unavailable => ImportNoticeKind.readFailed,
        }),
      ]);
    } on Object {
      return BillReadFailed([notice(ImportNoticeKind.readFailed)]);
    }
    final scanned = await _readScannedPages(file.bytes!, document);
    document = scanned.document;
    final result = pdfParser.parse(
      document,
      scannedPages: scanned.pages.keys.toSet(),
    );
    final ocrNotices = [
      for (final kind in scanned.notices)
        notice(
          kind,
          page: kind == ImportNoticeKind.ocrPageLimit ? maxOcrPages : null,
        ),
    ];
    final pageNotices = [
      for (final page in result.emptyPages)
        notice(ImportNoticeKind.pdfPageNoText, page: page),
      for (final page in result.failedPages)
        notice(ImportNoticeKind.pdfPageUnreadable, page: page),
    ];
    if (!result.hasText) {
      return BillReadFailed([
        notice(ImportNoticeKind.pdfNoText),
        ...ocrNotices,
        if (result.pageCount > 1) ...pageNotices,
      ]);
    }
    if (result.parcels.isEmpty) {
      return BillReadFailed([
        notice(ImportNoticeKind.pdfNoTrackingNumbers),
        ...ocrNotices,
        ...pageNotices,
      ]);
    }
    return PdfBillRead(
      result: result.withParcels(
        OcrReading.annotate(result.parcels, scanned.pages),
      ),
      notices: [...ocrNotices, ...pageNotices],
      pageImages: _imagesOf(scanned.pages),
    );
  }

  Future<_ScannedPages> _readScannedPages(
    Uint8List bytes,
    PdfDocumentText document,
  ) async {
    final engine = ocrEngine;
    final blank = [
      for (final page in document.pages)
        if (!page.failed &&
            page.items.every((item) => item.text.trim().isEmpty))
          page.number,
    ];
    if (engine == null || blank.isEmpty) {
      return _ScannedPages(document, const {}, const []);
    }
    final pages = <int, OcrPage>{};
    final notices = <ImportNoticeKind>[];
    for (var index = 0; index < blank.length; index++) {
      if (index >= maxOcrPages) {
        notices.add(ImportNoticeKind.ocrPageLimit);
        break;
      }
      final number = blank[index];
      try {
        final image = await pdfExtractor.renderPage(bytes, number);
        pages[number] = await engine.recognize(image);
      } on OcrException catch (error) {
        if (error.failure == OcrFailure.unavailable) {
          notices.add(ImportNoticeKind.ocrUnavailable);
          break;
        }
      } on Object {
        continue;
      }
    }
    if (pages.isEmpty) {
      return _ScannedPages(document, const {}, notices);
    }
    return _ScannedPages(
      PdfDocumentText(
        pageCount: document.pageCount,
        pages: [
          for (final page in document.pages)
            switch (pages[page.number]) {
              final ocr? => OcrReading.pageText(ocr, page.number),
              null => page,
            },
        ],
      ),
      pages,
      notices,
    );
  }

  Future<BillReadResult> _readImage(
    Uint8List bytes,
    ImportNotice Function(ImportNoticeKind kind, {int? page}) notice,
  ) async {
    final engine = ocrEngine;
    if (engine == null) {
      return BillReadFailed([notice(ImportNoticeKind.ocrUnavailable)]);
    }
    final OcrPage page;
    try {
      page = await engine.recognize(bytes);
    } on OcrException catch (error) {
      return BillReadFailed([
        notice(
          error.failure == OcrFailure.unavailable
              ? ImportNoticeKind.ocrUnavailable
              : ImportNoticeKind.imageUnreadable,
        ),
      ]);
    } on Object {
      return BillReadFailed([notice(ImportNoticeKind.imageUnreadable)]);
    }
    if (page.lines.isEmpty) {
      return BillReadFailed([notice(ImportNoticeKind.imageNoText)]);
    }
    final pages = {1: page};
    final result = pdfParser.parse(
      PdfDocumentText(pageCount: 1, pages: [OcrReading.pageText(page, 1)]),
      scannedPages: pages.keys.toSet(),
    );
    if (result.parcels.isEmpty) {
      return BillReadFailed([notice(ImportNoticeKind.imageNoTrackingNumbers)]);
    }
    return PdfBillRead(
      kind: SourceKind.image,
      result: result.withParcels(OcrReading.annotate(result.parcels, pages)),
      notices: const [],
      pageImages: _imagesOf(pages),
    );
  }

  static Map<int, PageImage> _imagesOf(Map<int, OcrPage> pages) => {
    for (final MapEntry(:key, :value) in pages.entries)
      if (value.image.isNotEmpty)
        key: PageImage(
          bytes: value.image,
          width: value.width,
          height: value.height,
        ),
  };
}

class _ScannedPages {
  const _ScannedPages(this.document, this.pages, this.notices);

  final PdfDocumentText document;
  final Map<int, OcrPage> pages;
  final List<ImportNoticeKind> notices;
}
