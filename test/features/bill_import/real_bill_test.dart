import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/features/bill_import/data/pdf/bill_pdf_parser.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_document_text.dart';

void main() {
  final path = Platform.environment['TRACKBATCH_REAL_BILL_JSON'];

  test(
    'real bill text extracted by pdf_bridge.js yields 26 Flash, 1 Thailand Post and 2 skipped rows',
    () {
      final json = jsonDecode(File(path!).readAsStringSync());
      final result = const BillPdfParser().parse(
        PdfDocumentText.fromJson(json as Map<String, Object?>),
      );
      final flash = result.parcels.where((p) => p.carrier == Carrier.flash);
      final post = result.parcels.where(
        (p) => p.carrier == Carrier.thailandPost,
      );
      expect(result.parcels, hasLength(27));
      expect(flash, hasLength(26));
      expect(post, hasLength(1));
      expect(result.skippedRows, 2);
      expect(result.parcels.every((p) => p.flags.isEmpty), isTrue);
      expect(
        result.parcels.map((p) => p.trackingNumber).toSet(),
        hasLength(27),
      );
    },
    skip: path == null ? 'set TRACKBATCH_REAL_BILL_JSON to run' : false,
  );

  test(
    'real bill gives every parcel a recipient name',
    () {
      final json = jsonDecode(File(path!).readAsStringSync());
      final result = const BillPdfParser().parse(
        PdfDocumentText.fromJson(json as Map<String, Object?>),
      );
      final named = result.parcels.where((p) => (p.recipient ?? '').isNotEmpty);
      expect(named.length, result.parcels.length);
    },
    skip: path == null ? 'set TRACKBATCH_REAL_BILL_JSON to run' : false,
  );
}
