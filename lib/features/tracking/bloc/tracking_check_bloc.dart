import 'dart:async';
import 'dart:math' as math;

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/features/tracking/bloc/tracking_check_event.dart';
import 'package:trackbatch/features/tracking/bloc/tracking_check_state.dart';
import 'package:trackbatch/features/tracking/data/tracking_repository.dart';
import 'package:trackbatch/features/tracking/domain/shipment_status.dart';
import 'package:trackbatch/features/tracking/domain/tracking_result.dart';

export 'package:trackbatch/features/tracking/bloc/tracking_check_event.dart';
export 'package:trackbatch/features/tracking/bloc/tracking_check_state.dart';

class TrackingCheckBloc extends Bloc<TrackingCheckEvent, TrackingCheckState> {
  TrackingCheckBloc({
    required TrackingRepository repository,
    Future<void> Function(Duration)? pause,
    this.waitInterval = const Duration(seconds: 30),
    this.waitRounds = 20,
  }) : _repository = repository,
       _pause = pause ?? Future<void>.delayed,
       super(const TrackingCheckState()) {
    on<TrackingCheckRequested>(_onCheck, transformer: droppable());
    on<TrackingWaitingPolled>(_onWaitingPolled, transformer: droppable());
    on<TrackingKeysKept>(_onKeysKept);
    on<TrackingResultsCleared>(_onCleared);
    on<TrackingQuotaRefreshed>(
      (event, emit) => emit(state.copyWith(quota: event.quota)),
    );
  }

  static const maxBatchSize = 10;
  static const maxRateLimitWait = Duration(seconds: 60);
  static const maxRateLimitRetries = 3;

  final TrackingRepository _repository;
  final Future<void> Function(Duration) _pause;
  final Duration waitInterval;
  final int waitRounds;
  final _rounds = <TrackingKey, int>{};
  Set<TrackingKey>? _kept;
  Timer? _waitTimer;
  var _waitBatchSize = maxBatchSize;
  var _generation = 0;

  @override
  Future<void> close() {
    _waitTimer?.cancel();
    return super.close();
  }

  Future<void> _onCheck(
    TrackingCheckRequested event,
    Emitter<TrackingCheckState> emit,
  ) async {
    final keys = event.keys.toSet().toList();
    if (keys.isEmpty) {
      return;
    }
    final generation = _generation;
    final batchSize = math.max(1, math.min(event.batchSize, maxBatchSize));
    _waitBatchSize = batchSize;
    final checking = {...state.records};
    for (final key in keys) {
      _rounds[key] = 0;
      checking[key] = TrackingRecord(
        phase: TrackingPhase.checking,
        result: checking[key]?.result,
      );
    }
    emit(
      state.copyWith(
        records: checking,
        progress: CheckProgress(total: keys.length, done: 0, running: true),
        blocking: () => null,
      ),
    );

    var done = 0;
    BlockingIssue? blocking;
    BlockingIssue? ranOut;
    for (var start = 0; start < keys.length; start += batchSize) {
      final batch = keys.sublist(
        start,
        math.min(start + batchSize, keys.length),
      );
      var records = {...state.records};
      if (blocking != null) {
        _markFailed(records, batch, _codeFor(blocking));
      } else {
        try {
          final response = await _send(batch, generation);
          if (generation != _generation) {
            return;
          }
          records = {...state.records};
          final byKey = _byKey(response);
          for (final key in batch) {
            records[key] = _recordFor(key, byKey[key], records[key]?.result);
          }
          final refused = _refusalOf(response.results);
          if (refused != null) {
            ranOut = refused;
            if (event.stopOnQuota) {
              blocking = refused;
            }
          }
          if (response.quota != null) {
            emit(state.copyWith(quota: response.quota));
          }
        } on TrackingApiException catch (error) {
          if (generation != _generation) {
            return;
          }
          blocking = _issueOf(error);
          records = {...state.records};
          _markFailed(records, batch, _codeFor(blocking));
        }
      }
      done += batch.length;
      emit(
        state.copyWith(
          records: records,
          progress: CheckProgress(
            total: keys.length,
            done: done,
            running: true,
          ),
        ),
      );
    }
    emit(
      state.copyWith(
        progress: CheckProgress(total: keys.length, done: done, running: false),
        blocking: () => blocking ?? ranOut,
      ),
    );
    _planNextRound();
  }

  void _planNextRound() {
    if (isClosed || _waitTimer != null || state.waitingKeys.isEmpty) {
      return;
    }
    _waitTimer = Timer(waitInterval, () {
      _waitTimer = null;
      add(const TrackingWaitingPolled());
    });
  }

  Future<void> _onWaitingPolled(
    TrackingWaitingPolled event,
    Emitter<TrackingCheckState> emit,
  ) async {
    if (!state.isRunning) {
      await _askAgain(emit);
    }
    _planNextRound();
  }

  Future<void> _askAgain(Emitter<TrackingCheckState> emit) async {
    _dropRemoved(emit);
    final generation = _generation;
    bool waits(TrackingKey key) =>
        state.records[key]?.phase == TrackingPhase.waiting;
    final keys = state.waitingKeys;
    for (final key in keys) {
      _rounds.update(key, (rounds) => rounds + 1, ifAbsent: () => 1);
    }
    for (var start = 0; start < keys.length; start += _waitBatchSize) {
      final batch =
          keys
              .sublist(start, math.min(start + _waitBatchSize, keys.length))
              .where(waits)
              .toList();
      if (batch.isEmpty) {
        continue;
      }
      TrackingBatchResponse? response;
      String? failure;
      try {
        response = await _send(batch, generation);
      } on TrackingApiException catch (error) {
        failure = _codeFor(_issueOf(error));
      }
      if (generation != _generation) {
        return;
      }
      final records = {...state.records};
      final byKey = response == null ? null : _byKey(response);
      for (final key in batch.where(waits)) {
        final record = records[key]!;
        if (byKey != null) {
          records[key] = _recordFor(key, byKey[key], record.result);
        } else if ((_rounds[key] ?? 0) >= waitRounds) {
          records[key] = _failed(key, failure!, record.result);
        }
      }
      final refused = response == null ? null : _refusalOf(response.results);
      emit(
        state.copyWith(
          records: records,
          quota: response?.quota,
          blocking: refused == null ? null : () => refused,
        ),
      );
    }
  }

  void _onKeysKept(TrackingKeysKept event, Emitter<TrackingCheckState> emit) {
    _kept = event.keys;
    _dropRemoved(emit);
  }

  void _dropRemoved(Emitter<TrackingCheckState> emit) {
    final kept = _kept;
    if (kept == null) {
      return;
    }
    final gone = {
      for (final key in state.waitingKeys)
        if (!kept.contains(key)) key,
    };
    if (gone.isEmpty) {
      return;
    }
    gone.forEach(_rounds.remove);
    emit(
      state.copyWith(
        records: {
          for (final MapEntry(:key, :value) in state.records.entries)
            if (!gone.contains(key)) key: value,
        },
      ),
    );
  }

  Map<TrackingKey, TrackingResult> _byKey(TrackingBatchResponse response) => {
    for (final result in response.results)
      TrackingKey(result.carrier, result.trackingNumber): result,
  };

  BlockingIssue _issueOf(TrackingApiException error) => switch (error.failure) {
    TrackingApiFailure.rateLimited => BlockingIssue.rateLimited,
    TrackingApiFailure.network => BlockingIssue.network,
    TrackingApiFailure.server ||
    TrackingApiFailure.badRequest => BlockingIssue.serviceUnavailable,
  };

  Future<TrackingBatchResponse> _send(
    List<TrackingKey> batch,
    int generation,
  ) async {
    for (var attempt = 0; ; attempt++) {
      try {
        return await _repository.check(batch);
      } on TrackingApiException catch (error) {
        final wait = error.retryAfter;
        if (error.failure != TrackingApiFailure.rateLimited ||
            wait == null ||
            wait > maxRateLimitWait ||
            attempt >= maxRateLimitRetries) {
          rethrow;
        }
        await _pause(wait);
        if (generation != _generation) {
          rethrow;
        }
      }
    }
  }

  TrackingRecord _recordFor(
    TrackingKey key,
    TrackingResult? result,
    TrackingResult? previous,
  ) {
    if (result == null) {
      return _failed(key, TrackingErrorCode.providerUnavailable, previous);
    }
    if (result.ok) {
      _rounds.remove(key);
      return TrackingRecord(phase: TrackingPhase.done, result: result);
    }
    if (result.errorCode == TrackingErrorCode.providerPending &&
        (_rounds[key] ?? 0) < waitRounds) {
      return TrackingRecord(phase: TrackingPhase.waiting, result: previous);
    }
    return _failed(
      key,
      result.errorCode ?? TrackingErrorCode.unknown,
      previous,
    );
  }

  TrackingRecord _failed(
    TrackingKey key,
    String code,
    TrackingResult? previous,
  ) {
    _rounds.remove(key);
    return TrackingRecord(
      phase: TrackingPhase.failed,
      result: previous,
      errorCode: code,
    );
  }

  void _markFailed(
    Map<TrackingKey, TrackingRecord> records,
    List<TrackingKey> keys,
    String code,
  ) {
    for (final key in keys) {
      records[key] = _failed(key, code, records[key]?.result);
    }
  }

  BlockingIssue? _refusalOf(List<TrackingResult> results) {
    final codes = {for (final result in results) result.errorCode};
    if (codes.contains(TrackingErrorCode.creditsRequired)) {
      return BlockingIssue.creditsRequired;
    }
    if (codes.contains(TrackingErrorCode.quotaExceeded)) {
      return BlockingIssue.quotaExceeded;
    }
    return null;
  }

  String _codeFor(BlockingIssue issue) => switch (issue) {
    BlockingIssue.quotaExceeded => TrackingErrorCode.quotaExceeded,
    BlockingIssue.creditsRequired => TrackingErrorCode.creditsRequired,
    BlockingIssue.rateLimited => TrackingErrorCode.rateLimited,
    BlockingIssue.serviceUnavailable => TrackingErrorCode.providerUnavailable,
    BlockingIssue.network => TrackingErrorCode.network,
  };

  void _onCleared(
    TrackingResultsCleared event,
    Emitter<TrackingCheckState> emit,
  ) {
    _generation++;
    _waitTimer?.cancel();
    _waitTimer = null;
    _rounds.clear();
    emit(TrackingCheckState(quota: state.quota));
  }
}
