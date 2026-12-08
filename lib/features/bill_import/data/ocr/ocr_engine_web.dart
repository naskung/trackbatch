import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:trackbatch/features/bill_import/data/ocr/ocr_engine.dart';
import 'package:trackbatch/features/bill_import/data/ocr/ocr_page.dart';
import 'package:web/web.dart' as web;

OcrEngine createOcrEngine() => _WebOcrEngine();

extension type _OcrBridge._(JSObject _) implements JSObject {
  external JSPromise<_OcrOutput> recognize(JSUint8Array data);
}

extension type _OcrOutput._(JSObject _) implements JSObject {
  external JSString get result;
  external JSUint8Array get image;
}

class _WebOcrEngine implements OcrEngine {
  Future<_OcrBridge>? _bridge;

  Future<_OcrBridge> _load() {
    return _bridge ??= () async {
      final url =
          Uri.parse(web.document.baseURI).resolve('ocr_bridge.js').toString();
      final module = await importModule(url.toJS).toDart;
      return module as _OcrBridge;
    }();
  }

  @override
  Future<OcrPage> recognize(Uint8List bytes) async {
    final _OcrBridge bridge;
    try {
      bridge = await _load();
    } on Object {
      _bridge = null;
      throw const OcrException(OcrFailure.unavailable);
    }
    final _OcrOutput output;
    try {
      output = await bridge.recognize(bytes.toJS).toDart;
    } on Object {
      throw const OcrException(OcrFailure.unreadable);
    }
    final json = jsonDecode(output.result.toDart);
    if (json is! Map<String, Object?>) {
      throw const OcrException(OcrFailure.unreadable);
    }
    return OcrPage.fromJson(json, output.image.toDart);
  }
}
