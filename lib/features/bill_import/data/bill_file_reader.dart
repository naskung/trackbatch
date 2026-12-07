import 'package:trackbatch/core/browser/picked_file.dart';
import 'package:trackbatch/core/xlsx/xlsx_models.dart';
import 'package:trackbatch/core/xlsx/xlsx_reader.dart';
import 'package:trackbatch/features/bill_import/data/excel/excel_column_guesser.dart';
import 'package:trackbatch/features/bill_import/data/pdf/bill_pdf_parser.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_document_text.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_text_extractor.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/domain/import_notice.dart';

sealed class BillReadResult {
  const BillReadResult();
}

class PdfBillRead extends BillReadResult {
  const PdfBillRead({required this.result, required this.notices});

  final PdfBillParseResult result;
  final List<ImportNotice> notices;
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
    this.pdfParser = const BillPdfParser(),
    this.xlsxReader = const XlsxReader(),
    this.columnGuesser = const ExcelColumnGuesser(),
  });

  static const acceptedTypes = [
    '.pdf',
    '.xlsx',
    'application/pdf',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  ];

  final PdfTextExtractor pdfExtractor;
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
    final PdfDocumentText document;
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
    final result = pdfParser.parse(document);
    final pageNotices = [
      for (final page in result.emptyPages)
        notice(ImportNoticeKind.pdfPageNoText, page: page),
      for (final page in result.failedPages)
        notice(ImportNoticeKind.pdfPageUnreadable, page: page),
    ];
    if (!result.hasText) {
      return BillReadFailed([
        notice(ImportNoticeKind.pdfNoText),
        if (result.pageCount > 1) ...pageNotices,
      ]);
    }
    if (result.parcels.isEmpty) {
      return BillReadFailed([
        notice(ImportNoticeKind.pdfNoTrackingNumbers),
        ...pageNotices,
      ]);
    }
    return PdfBillRead(result: result, notices: pageNotices);
  }
}
