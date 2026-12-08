import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

class PresenceReporter {
  PresenceReporter({
    required http.Client client,
    required Uri baseUri,
    this.interval = const Duration(minutes: 1),
    this.timeout = const Duration(seconds: 10),
    bool Function()? isVisible,
  }) : _client = client,
       _uri = baseUri.resolve('/api/presence'),
       _isVisible = isVisible ?? _pageIsVisible;

  final http.Client _client;
  final Uri _uri;
  final Duration interval;
  final Duration timeout;
  final bool Function() _isVisible;
  Timer? _timer;

  bool get isRunning => _timer != null;

  void start() {
    if (_timer != null) return;
    _timer = Timer.periodic(interval, (_) => unawaited(ping()));
    unawaited(ping());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> ping() async {
    if (!_isVisible()) return;
    try {
      await _client.post(_uri).timeout(timeout);
    } on Exception {
      return;
    }
  }

  static bool _pageIsVisible() {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null ||
        state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive;
  }
}
