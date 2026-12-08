import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:trackbatch/core/browser/browser_services.dart';
import 'package:trackbatch/core/browser/picked_file.dart';
import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/features/bill_import/data/ocr/ocr_engine.dart';
import 'package:trackbatch/features/bill_import/data/ocr/ocr_page.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_document_text.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_text_extractor.dart';
import 'package:trackbatch/features/tracking/data/tracking_repository.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/features/tracking/domain/shipment_status.dart';
import 'package:trackbatch/features/tracking/domain/tracking_result.dart';

import 'fixtures.dart';

class FixturePdfExtractor implements PdfTextExtractor {
  FixturePdfExtractor({this.failures = const {}});

  final Map<String, PdfFailure> failures;
  final List<int> sizes = [];
  final List<int> rendered = [];

  static const _fixtures = [
    'synthetic_bill.pdf',
    'scanned_bill.pdf',
    'mixed_bill.pdf',
  ];

  @override
  Future<PdfDocumentText> extract(Uint8List bytes) async {
    sizes.add(bytes.length);
    final marker = utf8.decode(bytes, allowMalformed: true);
    for (final entry in failures.entries) {
      if (marker.contains(entry.key)) {
        throw PdfExtractException(entry.value);
      }
    }
    for (final name in _fixtures) {
      if (bytes.length == fixtureBytes(name).length) {
        return pdfFixtureText(name);
      }
    }
    throw const PdfExtractException(PdfFailure.invalid);
  }

  @override
  Future<Uint8List> renderPage(Uint8List bytes, int page) async {
    rendered.add(page);
    for (final name in _fixtures) {
      if (bytes.length == fixtureBytes(name).length) {
        return Uint8List.fromList(utf8.encode('$renderMarker$name:$page'));
      }
    }
    return Uint8List.fromList(utf8.encode('${renderMarker}unknown:$page'));
  }
}

const renderMarker = 'render:';

class FixtureOcrEngine implements OcrEngine {
  FixtureOcrEngine({this.failure, this.pages = const {}, this.always});

  final OcrFailure? failure;
  final Map<String, OcrPage> pages;
  final OcrPage? always;
  final List<String> calls = [];

  @override
  Future<OcrPage> recognize(Uint8List bytes) async {
    final marker = utf8.decode(bytes, allowMalformed: true);
    final failure = this.failure;
    if (failure != null) {
      calls.add('failure');
      throw OcrException(failure);
    }
    final always = this.always;
    if (always != null) {
      calls.add('always');
      return always;
    }
    if (marker.startsWith(renderMarker)) {
      final [name, page] = marker.substring(renderMarker.length).split(':');
      calls.add('$name#$page');
      final prepared = pages['$name#$page'];
      if (prepared != null) {
        return prepared;
      }
      return ocrFixturePage(
        name,
        page: int.parse(page),
        image: Uint8List.fromList([1, 2, 3]),
      );
    }
    for (final entry in pages.entries) {
      if (bytes.length == fixtureBytes(entry.key).length) {
        calls.add(entry.key);
        return entry.value;
      }
    }
    for (final name in ['photo_bill.jpg']) {
      if (bytes.length == fixtureBytes(name).length) {
        calls.add(name);
        return ocrFixturePage(name);
      }
    }
    calls.add('unreadable');
    throw const OcrException(OcrFailure.unreadable);
  }
}

TrackingResult deliveredResult(TrackingKey key) => TrackingResult(
  carrier: key.carrier,
  trackingNumber: key.trackingNumber,
  ok: true,
  status: ShipmentStatus.delivered,
  statusText: 'Delivered',
  events: [
    TrackingEvent(
      time: DateTime.utc(2026, 1, 2, 3, 4),
      status: ShipmentStatus.delivered,
      description: 'ผู้รับได้รับพัสดุแล้ว',
      location: 'ตราด',
    ),
    TrackingEvent(
      time: DateTime.utc(2026, 1, 1, 8),
      status: ShipmentStatus.inTransit,
      description: 'พัสดุออกจากศูนย์คัดแยก',
    ),
  ],
  checkedAt: DateTime.utc(2026, 1, 2, 5),
);

TrackingResult failedResult(TrackingKey key, String code) => TrackingResult(
  carrier: key.carrier,
  trackingNumber: key.trackingNumber,
  ok: false,
  errorCode: code,
);

class FakeTrackingRepository implements TrackingRepository {
  FakeTrackingRepository({
    this.info = const ServiceInfo(
      trackingConfigured: true,
      maxItemsPerRequest: 50,
      availableCarriers: {},
    ),
    this.respond,
    this.meteredAvailable,
  });

  ServiceInfo info;
  TrackingResult Function(TrackingKey key)? respond;
  int? meteredAvailable;
  Object? failNextWith;
  Object? metaError;
  final List<List<TrackingKey>> requests = [];
  Completer<void>? gate;

  @override
  Future<ServiceInfo> fetchServiceInfo() async {
    final error = metaError;
    if (error != null) {
      throw error;
    }
    return info;
  }

  @override
  Future<TrackingBatchResponse> check(List<TrackingKey> keys) async {
    requests.add(keys);
    final pending = gate;
    if (pending != null) {
      await pending.future;
    }
    final error = failNextWith;
    if (error != null) {
      failNextWith = null;
      throw error;
    }
    final answer = respond ?? deliveredResult;
    var available = meteredAvailable;
    final results = <TrackingResult>[];
    for (final key in keys) {
      if (available != null && info.isMetered(key.carrier)) {
        if (available == 0) {
          results.add(failedResult(key, TrackingErrorCode.quotaExceeded));
          continue;
        }
        available--;
      }
      results.add(answer(key));
    }
    meteredAvailable = available;
    return TrackingBatchResponse(
      results: results,
      quota: QuotaInfo(
        dailyLimit: 1000,
        usedToday: requests.length,
        clientLimit: 300,
        clientUsedToday: requests.length,
        metered:
            available == null
                ? null
                : MeteredQuota(
                  monthlyLimit: 200,
                  usedThisMonth: 0,
                  todayLimit: 10,
                  usedToday: 0,
                  clientLimit: 20,
                  clientUsedToday: 0,
                  available: available,
                ),
      ),
    );
  }
}

class FakeFilePicker implements FilePicker {
  List<PickedFile> next = const [];
  List<String>? lastAccept;
  bool? lastCamera;

  @override
  Future<List<PickedFile>> pickFiles({
    required List<String> accept,
    bool camera = false,
  }) async {
    lastAccept = accept;
    lastCamera = camera;
    return next;
  }
}

class FakeDropTarget implements FileDropTarget {
  final hoverController = StreamController<bool>.broadcast();
  final dropController = StreamController<List<PickedFile>>.broadcast();

  @override
  Stream<bool> get hovering => hoverController.stream;

  @override
  Stream<List<PickedFile>> get drops => dropController.stream;

  @override
  void dispose() {
    hoverController.close();
    dropController.close();
  }
}

class SavedFile {
  const SavedFile(this.fileName, this.bytes, this.mimeType);

  final String fileName;
  final Uint8List bytes;
  final String mimeType;
}

class FakeFileSaver implements FileSaver {
  final List<SavedFile> saved = [];

  @override
  Future<void> save({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    saved.add(SavedFile(fileName, bytes, mimeType));
  }
}

class FakeLinkOpener implements LinkOpener {
  final List<Uri> opened = [];
  final List<Uri> navigated = [];

  @override
  void openInNewTab(Uri url) => opened.add(url);

  @override
  void navigate(Uri url) => navigated.add(url);
}

class MemoryLanguagePreference implements LanguagePreference {
  MemoryLanguagePreference([this.code]);

  String? code;

  @override
  String? read() => code;

  @override
  void save(String code) => this.code = code;
}

class FakeBrowser {
  final picker = FakeFilePicker();
  final drop = FakeDropTarget();
  final saver = FakeFileSaver();
  final links = FakeLinkOpener();
  final language = MemoryLanguagePreference();

  BrowserServices get services => BrowserServices(
    filePicker: picker,
    dropTarget: drop,
    fileSaver: saver,
    linkOpener: links,
    languagePreference: language,
  );
}
