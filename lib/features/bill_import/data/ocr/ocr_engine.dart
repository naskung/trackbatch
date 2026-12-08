import 'dart:typed_data';

import 'package:trackbatch/features/bill_import/data/ocr/ocr_page.dart';

export 'package:trackbatch/features/bill_import/data/ocr/ocr_engine_stub.dart'
    if (dart.library.js_interop) 'package:trackbatch/features/bill_import/data/ocr/ocr_engine_web.dart';

abstract interface class OcrEngine {
  Future<OcrPage> recognize(Uint8List bytes);
}
