import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:trackbatch/core/browser/picked_file.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_document_text.dart';

Uint8List fixtureBytes(String name) =>
    File('test/fixtures/$name').readAsBytesSync();

PickedFile fixtureFile(String name, {String? as}) {
  final bytes = fixtureBytes(name);
  return PickedFile(name: as ?? name, size: bytes.length, bytes: bytes);
}

PdfDocumentText pdfFixtureText(String pdfName) {
  final json = jsonDecode(
    File('test/fixtures/$pdfName.json').readAsStringSync(),
  );
  return PdfDocumentText.fromJson(json as Map<String, Object?>);
}
