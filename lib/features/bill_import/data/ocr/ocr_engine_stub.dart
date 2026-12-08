import 'dart:typed_data';

import 'package:trackbatch/features/bill_import/data/ocr/ocr_engine.dart';
import 'package:trackbatch/features/bill_import/data/ocr/ocr_page.dart';

OcrEngine createOcrEngine() => _UnavailableOcrEngine();

class _UnavailableOcrEngine implements OcrEngine {
  @override
  Future<OcrPage> recognize(Uint8List bytes) async =>
      throw const OcrException(OcrFailure.unavailable);
}
