import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:trackbatch/core/browser/browser_services.dart';
import 'package:trackbatch/core/browser/picked_file.dart';
import 'package:web/web.dart' as web;

const _languageStorageKey = 'trackbatch.lang';
const _languageCookie = 'tb_lang';
const _consentCookie = 'tb_consent';
const _consentAccepted = 'accepted';
const _consentDeclined = 'declined';
const _consentMaxAge = 180 * 24 * 3600;
const _closedAdsCookie = 'tb_ads_closed';
const _closedSponsor = 'sponsor';
const _closedGoogleAd = 'ad';
const _adMessageSource = 'trackbatch-ad';

BrowserServices createBrowserServices({required int maxFileBytes}) =>
    BrowserServices(
      filePicker: _WebFilePicker(maxFileBytes),
      dropTarget: _WebFileDropTarget(maxFileBytes),
      fileSaver: _WebFileSaver(),
      linkOpener: _WebLinkOpener(),
      languagePreference: _WebLanguagePreference(),
      sitePreferences: _WebSitePreferences(),
      adFrames: _WebAdFrames(),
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
  Future<List<PickedFile>> pickFiles({
    required List<String> accept,
    bool camera = false,
  }) {
    final completer = Completer<List<PickedFile>>();
    final input =
        web.HTMLInputElement()
          ..type = 'file'
          ..multiple = !camera
          ..accept = accept.join(',');
    if (camera) {
      input.setAttribute('capture', 'environment');
    }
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

  @override
  void navigate(Uri url) {
    web.window.location.assign(url.toString());
  }

  @override
  void post(Uri url) {
    final form =
        web.document.createElement('form') as web.HTMLFormElement
          ..method = 'post'
          ..action = url.toString();
    form.style.display = 'none';
    web.document.body?.append(form);
    form.submit();
  }
}

String? _readCookie(String name) {
  final match = RegExp(
    '(?:^|;\\s*)$name=([^;]+)',
  ).firstMatch(web.document.cookie);
  return match == null ? null : Uri.decodeComponent(match.group(1)!);
}

class _WebSitePreferences implements SitePreferences {
  @override
  ConsentChoice? consent() => switch (_readCookie(_consentCookie)) {
    _consentAccepted => ConsentChoice.accepted,
    _consentDeclined => ConsentChoice.declined,
    _ => null,
  };

  @override
  void saveConsent(ConsentChoice choice) {
    final value = switch (choice) {
      ConsentChoice.accepted => _consentAccepted,
      ConsentChoice.declined => _consentDeclined,
    };
    web.document.cookie =
        '$_consentCookie=$value; path=/; max-age=$_consentMaxAge; SameSite=Lax';
  }

  @override
  void closeSponsor() => _close(_closedSponsor);

  @override
  void closeGoogleAd() => _close(_closedGoogleAd);

  void _close(String kind) {
    final closed = [
      for (final part in (_readCookie(_closedAdsCookie) ?? '').split('.'))
        if (part.isNotEmpty && part != kind) part,
      kind,
    ];
    web.document.cookie =
        '$_closedAdsCookie=${closed.join('.')}; path=/; SameSite=Lax';
  }
}

class _WebAdFrames implements AdFrames {
  final _states = StreamController<AdFrameState>.broadcast();
  bool _listening = false;

  @override
  Stream<AdFrameState> get states {
    if (!_listening) {
      _listening = true;
      web.window.addEventListener('message', _onMessage.toJS);
    }
    return _states.stream;
  }

  void _onMessage(web.MessageEvent event) {
    if (event.origin != web.window.location.origin) {
      return;
    }
    final data = event.data.dartify();
    if (data is! Map || data['source'] != _adMessageSource) {
      return;
    }
    final state = switch (data['state']) {
      'filled' => AdFrameState.filled,
      'empty' => AdFrameState.empty,
      _ => null,
    };
    if (state != null) {
      _states.add(state);
    }
  }

  @override
  Widget frame({
    required Uri source,
    required int width,
    required int height,
    required String title,
  }) => HtmlElementView.fromTagName(
    key: ValueKey(source),
    tagName: 'iframe',
    onElementCreated: (element) {
      final iframe = element as web.HTMLIFrameElement;
      iframe
        ..src = source.toString()
        ..title = title
        ..width = '$width'
        ..height = '$height'
        ..setAttribute('scrolling', 'no');
      iframe.style
        ..border = '0'
        ..display = 'block'
        ..width = '100%'
        ..height = '100%';
    },
  );
}

class _WebLanguagePreference implements LanguagePreference {
  bool get _accepted => _readCookie(_consentCookie) == _consentAccepted;

  void _storeLocally(String code) {
    try {
      web.window.localStorage.setItem(_languageStorageKey, code);
    } on Object {
      return;
    }
  }

  void _forgetStored() {
    try {
      web.window.localStorage.removeItem(_languageStorageKey);
    } on Object {
      return;
    }
  }

  @override
  String? read() {
    final accepted = _accepted;
    if (!accepted) {
      _forgetStored();
    }
    final saved = _readCookie(_languageCookie);
    if (saved != null || !accepted) {
      return saved;
    }
    try {
      return web.window.localStorage.getItem(_languageStorageKey);
    } on Object {
      return null;
    }
  }

  @override
  void save(String code) {
    final cookie =
        '$_languageCookie=${Uri.encodeComponent(code)}; path=/; SameSite=Lax';
    if (_accepted) {
      _storeLocally(code);
      web.document.cookie = '$cookie; max-age=31536000';
    } else {
      _forgetStored();
      web.document.cookie = cookie;
    }
    web.document.documentElement?.setAttribute('lang', code);
  }
}
