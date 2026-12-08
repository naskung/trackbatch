import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:trackbatch/features/bill_import/data/pdf/pdf_document_text.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_text_extractor.dart';
import 'package:web/web.dart' as web;

PdfTextExtractor createPdfTextExtractor() => _WebPdfTextExtractor();

extension type _PdfBridge._(JSObject _) implements JSObject {
  external JSPromise<JSString> extractText(JSUint8Array data);
  external JSPromise<JSUint8Array> renderPage(JSUint8Array data, JSNumber page);
}

class _WebPdfTextExtractor implements PdfTextExtractor {
  Future<_PdfBridge>? _bridge;

  Future<_PdfBridge> _load() {
    return _bridge ??= () async {
      final url =
          Uri.parse(web.document.baseURI).resolve('pdf_bridge.js').toString();
      final module = await importModule(url.toJS).toDart;
      return module as _PdfBridge;
    }();
  }

  @override
  Future<PdfDocumentText> extract(Uint8List bytes) async {
    final _PdfBridge bridge;
    try {
      bridge = await _load();
    } on Object {
      _bridge = null;
      throw const PdfExtractException(PdfFailure.unavailable);
    }
    final JSString result;
    try {
      result = await bridge.extractText(bytes.toJS).toDart;
    } on Object {
      throw const PdfExtractException(PdfFailure.invalid);
    }
    final json = jsonDecode(result.toDart);
    if (json is! Map<String, Object?>) {
      throw const PdfExtractException(PdfFailure.invalid);
    }
    return PdfDocumentText.fromJson(json);
  }

  @override
  Future<Uint8List> renderPage(Uint8List bytes, int page) async {
    final _PdfBridge bridge;
    try {
      bridge = await _load();
    } on Object {
      _bridge = null;
      throw const PdfExtractException(PdfFailure.unavailable);
    }
    final Uint8List image;
    try {
      image = (await bridge.renderPage(bytes.toJS, page.toJS).toDart).toDart;
    } on Object {
      throw const PdfExtractException(PdfFailure.invalid);
    }
    if (image.isEmpty) {
      throw const PdfExtractException(PdfFailure.invalid);
    }
    return image;
  }
}
