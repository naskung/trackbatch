import 'dart:typed_data';

import 'package:trackbatch/features/bill_import/data/pdf/pdf_document_text.dart';

export 'package:trackbatch/features/bill_import/data/pdf/pdf_text_extractor_stub.dart'
    if (dart.library.js_interop) 'package:trackbatch/features/bill_import/data/pdf/pdf_text_extractor_web.dart';

abstract interface class PdfTextExtractor {
  Future<PdfDocumentText> extract(Uint8List bytes);

  Future<Uint8List> renderPage(Uint8List bytes, int page);
}
