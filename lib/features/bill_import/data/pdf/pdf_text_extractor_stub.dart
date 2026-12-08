import 'dart:typed_data';

import 'package:trackbatch/features/bill_import/data/pdf/pdf_document_text.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_text_extractor.dart';

PdfTextExtractor createPdfTextExtractor() => _UnavailablePdfTextExtractor();

class _UnavailablePdfTextExtractor implements PdfTextExtractor {
  @override
  Future<PdfDocumentText> extract(Uint8List bytes) async =>
      throw const PdfExtractException(PdfFailure.unavailable);

  @override
  Future<Uint8List> renderPage(Uint8List bytes, int page) async =>
      throw const PdfExtractException(PdfFailure.unavailable);
}
