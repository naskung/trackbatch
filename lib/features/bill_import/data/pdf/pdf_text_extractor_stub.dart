import 'dart:typed_data';

import 'pdf_document_text.dart';
import 'pdf_text_extractor.dart';

PdfTextExtractor createPdfTextExtractor() => _UnavailablePdfTextExtractor();

class _UnavailablePdfTextExtractor implements PdfTextExtractor {
  @override
  Future<PdfDocumentText> extract(Uint8List bytes) async =>
      throw const PdfExtractException(PdfFailure.unavailable);
}
