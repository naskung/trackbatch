import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:trackbatch/core/theme/app_motion.dart';

enum ListMoveKind { enter, swap, shift }

class ListMoveValue {
  const ListMoveValue({this.opacity = 1, this.rise = 0, this.rows = 0});

  static const rest = ListMoveValue();

  final double opacity;
  final double rise;
  final double rows;
}

class _Wave {
  Duration? start;
}

class _Move {
  const _Move({
    required this.kind,
    required this.wave,
    required this.rank,
    this.rows = 0,
  });

  final ListMoveKind kind;
  final _Wave wave;
  final int rank;
  final double rows;

  Duration get delay => switch (kind) {
    ListMoveKind.enter => AppMotion.stepOf(rank, ListMotion.enterStep),
    ListMoveKind.swap => AppMotion.stepOf(rank, ListMotion.swapStep),
    ListMoveKind.shift => Duration.zero,
  };

  Duration get time => switch (kind) {
    ListMoveKind.enter => AppMotion.rise,
    ListMoveKind.swap => AppMotion.quick,
    ListMoveKind.shift => ListMotion.shiftTime,
  };

  double partAt(Duration now) {
    final start = wave.start;
    if (start == null) {
      return 0;
    }
    final passed = now - start - delay;
    return (passed.inMicroseconds / time.inMicroseconds).clamp(0.0, 1.0);
  }

  ListMoveValue at(Duration now) {
    final left = 1 - AppMotion.settle.transform(partAt(now));
    return switch (kind) {
      ListMoveKind.enter => ListMoveValue(opacity: 1 - left, rise: 16 * left),
      ListMoveKind.swap => ListMoveValue(opacity: 1 - left, rise: 6 * left),
      ListMoveKind.shift => ListMoveValue(rows: rows * left),
    };
  }
}

class ListMotion extends ChangeNotifier {
  ListMotion({required TickerProvider vsync}) {
    _ticker = vsync.createTicker(_tick);
  }

  static const enterStep = Duration(milliseconds: 45);
  static const swapStep = Duration(milliseconds: 14);
  static const shiftTime = Duration(milliseconds: 300);
  static const furthestShift = 3.0;

  late final Ticker _ticker;
  final _moves = <String, _Move>{};
  final _seen = <_Wave, Duration>{};
  var _groups = const <String, List<String>>{};
  var _known = const <String>{};
  var _base = Duration.zero;
  var _now = Duration.zero;

  bool get isMoving => _ticker.isActive;

  bool isEntering(Iterable<String> ids) =>
      ids.any((id) => _moves[id]?.kind == ListMoveKind.enter);

  ListMoveValue valueOf(String id) =>
      _moves[id]?.at(_now) ?? ListMoveValue.rest;

  void show(
    Map<String, List<String>> groups, {
    required Set<String> known,
    required bool still,
  }) {
    final before = _groups;
    final knownBefore = _known;
    _groups = groups;
    _known = known;
    if (still) {
      _moves.clear();
      _seen.clear();
      return;
    }
    final shown = <String>{};
    for (final MapEntry(key: group, value: ids) in groups.entries) {
      shown.addAll(ids);
      final earlier = before[group] ?? const <String>[];
      if (listEquals(earlier, ids)) {
        continue;
      }
      final places = {for (final (index, id) in earlier.indexed) id: index};
      final wave = _Wave();
      final glide = _Wave()..start = _now;
      var rank = 0;
      for (final (index, id) in ids.indexed) {
        final place = places[id];
        if (place == null) {
          _moves[id] = _Move(
            kind:
                knownBefore.contains(id)
                    ? ListMoveKind.swap
                    : ListMoveKind.enter,
            wave: wave,
            rank: rank++,
          );
          continue;
        }
        final running = _moves[id];
        if (place == index ||
            (running != null && running.kind != ListMoveKind.shift)) {
          continue;
        }
        final rows = (place - index + valueOf(id).rows).clamp(
          -furthestShift,
          furthestShift,
        );
        _moves[id] = _Move(
          kind: ListMoveKind.shift,
          wave: glide,
          rank: 0,
          rows: rows.toDouble(),
        );
        _start();
      }
    }
    _moves.removeWhere((id, _) => !shown.contains(id));
  }

  void seen(String id) {
    final move = _moves[id];
    if (move == null || move.wave.start != null) {
      return;
    }
    _seen.putIfAbsent(move.wave, () => move.delay);
    _start();
  }

  void _start() {
    if (!_ticker.isActive) {
      _base = _now;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    _now = _base + elapsed;
    for (final MapEntry(key: wave, value: delay) in _seen.entries) {
      wave.start ??= _now - delay;
    }
    _seen.clear();
    _moves.removeWhere((_, move) => move.partAt(_now) >= 1);
    if (!_moves.values.any((move) => move.wave.start != null)) {
      _ticker.stop();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}
