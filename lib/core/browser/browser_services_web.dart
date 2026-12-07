import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'browser_services.dart';
import 'picked_file.dart';

const _languageStorageKey = 'trackbatch.lang';
const _languageCookie = 'tb_lang';

BrowserServices createBrowserServices({required int maxFileBytes}) =>
    BrowserServices(
      filePicker: _WebFilePicker(maxFileBytes),
      dropTarget: _WebFileDropTarget(maxFileBytes),
      fileSaver: _WebFileSaver(),
      linkOpener: _WebLinkOpener(),
      languagePreference: _WebLanguagePreference(),
    );

Future<List<PickedFile>> _readFiles(web.FileList files, int maxBytes) async {
  final result = <PickedFile>[];
  for (var index = 0; index < files.length; index++) {
    final file = files.item(index);
    if (file == null) {
      continue;
    }
    if (file.size > maxBytes) {
      result.add(PickedFile(name: file.name, size: file.size));
      continue;
    }
    final buffer = await file.arrayBuffer().toDart;
    result.add(
      PickedFile(
        name: file.name,
        size: file.size,
        bytes: buffer.toDart.asUint8List(),
      ),
    );
  }
  return result;
}

class _WebFilePicker implements FilePicker {
  _WebFilePicker(this._maxBytes);

  final int _maxBytes;

  @override
  Future<List<PickedFile>> pickFiles({required List<String> accept}) {
    final completer = Completer<List<PickedFile>>();
    final input =
        web.HTMLInputElement()
          ..type = 'file'
          ..multiple = true
          ..accept = accept.join(',');
    input.style.display = 'none';
    web.document.body?.append(input);

    void finish(List<PickedFile> files) {
      input.remove();
      if (!completer.isCompleted) {
        completer.complete(files);
      }
    }

    input.addEventListener(
      'change',
      ((web.Event _) {
        final files = input.files;
        if (files == null || files.length == 0) {
          finish(const []);
          return;
        }
        _readFiles(files, _maxBytes).then(
          finish,
          onError: (Object error, StackTrace stackTrace) {
            input.remove();
            if (!completer.isCompleted) {
              completer.completeError(error, stackTrace);
            }
          },
        );
      }).toJS,
    );
    input.addEventListener('cancel', ((web.Event _) => finish(const [])).toJS);
    input.click();
    return completer.future;
  }
}

class _WebFileDropTarget implements FileDropTarget {
  _WebFileDropTarget(this._maxBytes) {
    _onDragOver = _handleDragOver.toJS;
    _onDrop = _handleDrop.toJS;
    web.window.addEventListener('dragover', _onDragOver);
    web.window.addEventListener('drop', _onDrop);
  }

  final int _maxBytes;
  final _hovering = StreamController<bool>.broadcast();
  final _drops = StreamController<List<PickedFile>>.broadcast();
  late final JSFunction _onDragOver;
  late final JSFunction _onDrop;
  Timer? _hoverTimer;
  bool _isHovering = false;

  @override
  Stream<bool> get hovering => _hovering.stream;

  @override
  Stream<List<PickedFile>> get drops => _drops.stream;

  bool _carriesFiles(web.DragEvent event) {
    final transfer = event.dataTransfer;
    if (transfer == null) {
      return false;
    }
    return transfer.types.toDart.any((type) => type.toDart == 'Files');
  }

  void _setHovering(bool value) {
    if (_isHovering != value) {
      _isHovering = value;
      _hovering.add(value);
    }
  }

  void _handleDragOver(web.Event event) {
    final drag = event as web.DragEvent;
    if (!_carriesFiles(drag)) {
      return;
    }
    drag.preventDefault();
    drag.dataTransfer?.dropEffect = 'copy';
    _setHovering(true);
    _hoverTimer?.cancel();
    _hoverTimer = Timer(
      const Duration(milliseconds: 250),
      () => _setHovering(false),
    );
  }

  void _handleDrop(web.Event event) {
    final drag = event as web.DragEvent;
    if (!_carriesFiles(drag)) {
      return;
    }
    drag.preventDefault();
    _hoverTimer?.cancel();
    _setHovering(false);
    final files = drag.dataTransfer?.files;
    if (files == null || files.length == 0) {
      return;
    }
    _readFiles(files, _maxBytes).then(_drops.add, onError: _drops.addError);
  }

  @override
  void dispose() {
    _hoverTimer?.cancel();
    web.window.removeEventListener('dragover', _onDragOver);
    web.window.removeEventListener('drop', _onDrop);
    _hovering.close();
    _drops.close();
  }
}

class _WebFileSaver implements FileSaver {
  @override
  Future<void> save({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final blob = web.Blob(
      <web.BlobPart>[bytes.toJS].toJS,
      web.BlobPropertyBag(type: mimeType),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor =
        web.HTMLAnchorElement()
          ..href = url
          ..download = fileName
          ..rel = 'noopener';
    anchor.style.display = 'none';
    web.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    Timer(const Duration(seconds: 30), () => web.URL.revokeObjectURL(url));
  }
}

class _WebLinkOpener implements LinkOpener {
  @override
  void openInNewTab(Uri url) {
    web.window.open(url.toString(), '_blank', 'noopener,noreferrer');
  }
}

class _WebLanguagePreference implements LanguagePreference {
  @override
  String? read() {
    final match = RegExp(
      '(?:^|;\\s*)$_languageCookie=([^;]+)',
    ).firstMatch(web.document.cookie);
    if (match != null) {
      return Uri.decodeComponent(match.group(1)!);
    }
    try {
      return web.window.localStorage.getItem(_languageStorageKey);
    } on Object {
      return null;
    }
  }

  @override
  void save(String code) {
    try {
      web.window.localStorage.setItem(_languageStorageKey, code);
    } on Object {
      return;
    } finally {
      web.document.cookie =
          '$_languageCookie=${Uri.encodeComponent(code)}; path=/; max-age=31536000; SameSite=Lax';
      web.document.documentElement?.setAttribute('lang', code);
    }
  }
}
