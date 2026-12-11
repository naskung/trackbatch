import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

class PresenceStats extends Equatable {
  const PresenceStats({required this.online, required this.visitors});

  static PresenceStats? fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      return null;
    }
    final online = json['online'];
    final visitors = json['visitors'];
    if (online is! num || visitors is! num) {
      return null;
    }
    return PresenceStats(online: online.toInt(), visitors: visitors.toInt());
  }

  final int online;
  final int visitors;

  @override
  List<Object?> get props => [online, visitors];
}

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
  final ValueNotifier<PresenceStats?> _stats = ValueNotifier(null);
  Timer? _timer;

  bool get isRunning => _timer != null;

  ValueListenable<PresenceStats?> get stats => _stats;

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
      final response = await _client.post(_uri).timeout(timeout);
      if (response.statusCode == 200) {
        _stats.value =
            PresenceStats.fromJson(
              jsonDecode(utf8.decode(response.bodyBytes)),
            ) ??
            _stats.value;
      }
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
