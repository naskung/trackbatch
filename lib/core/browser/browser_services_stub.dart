import 'dart:async';
import 'dart:typed_data';

import 'package:trackbatch/core/browser/browser_services.dart';
import 'package:trackbatch/core/browser/picked_file.dart';

BrowserServices createBrowserServices({required int maxFileBytes}) =>
    BrowserServices(
      filePicker: _NoFilePicker(),
      dropTarget: _NoDropTarget(),
      fileSaver: _NoFileSaver(),
      linkOpener: _NoLinkOpener(),
      languagePreference: _MemoryLanguagePreference(),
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
}

class _MemoryLanguagePreference implements LanguagePreference {
  String? _code;

  @override
  String? read() => _code;

  @override
  void save(String code) => _code = code;
}
