import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:trackbatch/core/browser/browser_services.dart';
import 'package:trackbatch/core/browser/picked_file.dart';

BrowserServices createBrowserServices({required int maxFileBytes}) =>
    BrowserServices(
      filePicker: _NoFilePicker(),
      dropTarget: _NoDropTarget(),
      fileSaver: _NoFileSaver(),
      linkOpener: _NoLinkOpener(),
      languagePreference: _MemoryLanguagePreference(),
      sitePreferences: _MemorySitePreferences(),
      adFrames: _NoAdFrames(),
    );

class _NoFilePicker implements FilePicker {
  @override
  Future<List<PickedFile>> pickFiles({
    required List<String> accept,
    bool camera = false,
  }) async => const [];
}

class _NoDropTarget implements FileDropTarget {
  @override
  Stream<bool> get hovering => const Stream.empty();

  @override
  Stream<List<PickedFile>> get drops => const Stream.empty();

  @override
  void dispose() {}
}

class _NoFileSaver implements FileSaver {
  @override
  Future<void> save({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {}
}

class _NoLinkOpener implements LinkOpener {
  @override
  void openInNewTab(Uri url) {}

  @override
  void navigate(Uri url) {}

  @override
  void post(Uri url) {}
}

class _MemoryLanguagePreference implements LanguagePreference {
  String? _code;

  @override
  String? read() => _code;

  @override
  void save(String code) => _code = code;
}

class _MemorySitePreferences implements SitePreferences {
  ConsentChoice? _consent;

  @override
  ConsentChoice? consent() => _consent;

  @override
  void saveConsent(ConsentChoice choice) => _consent = choice;

  @override
  void closeSponsor() {}

  @override
  void closeGoogleAd() {}
}

class _NoAdFrames implements AdFrames {
  @override
  Stream<AdFrameState> get states => const Stream.empty();

  @override
  Widget frame({
    required Uri source,
    required int width,
    required int height,
    required String title,
  }) => SizedBox(width: width.toDouble(), height: height.toDouble());
}
