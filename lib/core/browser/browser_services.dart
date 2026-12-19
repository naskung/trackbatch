import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:trackbatch/core/browser/picked_file.dart';

abstract interface class FilePicker {
  Future<List<PickedFile>> pickFiles({
    required List<String> accept,
    bool camera = false,
  });
}

abstract interface class FileDropTarget {
  Stream<bool> get hovering;
  Stream<List<PickedFile>> get drops;
  void dispose();
}

abstract interface class FileSaver {
  Future<void> save({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  });
}

abstract interface class LinkOpener {
  void openInNewTab(Uri url);
  void navigate(Uri url);
  void post(Uri url);
}

abstract interface class LanguagePreference {
  String? read();
  void save(String code);
}

enum ConsentChoice { accepted, declined }

abstract interface class SitePreferences {
  ConsentChoice? consent();
  void saveConsent(ConsentChoice choice);
  void closeSponsor();
  void closeGoogleAd();
}

enum AdFrameState { filled, empty }

abstract interface class AdFrames {
  Stream<AdFrameState> get states;
  Widget frame({
    required Uri source,
    required int width,
    required int height,
    required String title,
  });
}

class BrowserServices {
  const BrowserServices({
    required this.filePicker,
    required this.dropTarget,
    required this.fileSaver,
    required this.linkOpener,
    required this.languagePreference,
    required this.sitePreferences,
    required this.adFrames,
  });

  final FilePicker filePicker;
  final FileDropTarget dropTarget;
  final FileSaver fileSaver;
  final LinkOpener linkOpener;
  final LanguagePreference languagePreference;
  final SitePreferences sitePreferences;
  final AdFrames adFrames;
}
