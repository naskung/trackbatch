import 'dart:typed_data';

import 'pdf_document_text.dart';

export 'pdf_text_extractor_stub.dart'
    if (dart.library.js_interop) 'pdf_text_extractor_web.dart';

abstract interface class PdfTextExtractor {
  Future<PdfDocumentText> extract(Uint8List bytes);
}
