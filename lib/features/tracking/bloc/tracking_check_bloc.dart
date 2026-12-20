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
  }) : _repository = repository,
       _pause = pause ?? Future<void>.delayed,
       super(const TrackingCheckState()) {
    on<TrackingCheckRequested>(_onCheck, transformer: droppable());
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
  var _generation = 0;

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
    final checking = {...state.records};
    for (final key in keys) {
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
      final records = {...state.records};
      if (blocking != null) {
        _markFailed(records, batch, _codeFor(blocking));
      } else {
        try {
          final response = await _send(batch, generation);
          if (generation != _generation) {
            return;
          }
          final byKey = {
            for (final result in response.results)
              TrackingKey(result.carrier, result.trackingNumber): result,
          };
          for (final key in batch) {
            final result = byKey[key];
            records[key] = _recordFor(result, records[key]?.result);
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
          blocking = switch (error.failure) {
            TrackingApiFailure.rateLimited => BlockingIssue.rateLimited,
            TrackingApiFailure.network => BlockingIssue.network,
            TrackingApiFailure.server ||
            TrackingApiFailure.badRequest => BlockingIssue.serviceUnavailable,
          };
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
  }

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

  TrackingRecord _recordFor(TrackingResult? result, TrackingResult? previous) {
    if (result == null) {
      return TrackingRecord(
        phase: TrackingPhase.failed,
        result: previous,
        errorCode: TrackingErrorCode.providerUnavailable,
      );
    }
    if (result.ok) {
      return TrackingRecord(phase: TrackingPhase.done, result: result);
    }
    return TrackingRecord(
      phase: TrackingPhase.failed,
      result: previous,
      errorCode: result.errorCode ?? TrackingErrorCode.unknown,
    );
  }

  void _markFailed(
    Map<TrackingKey, TrackingRecord> records,
    List<TrackingKey> keys,
    String code,
  ) {
    for (final key in keys) {
      records[key] = TrackingRecord(
        phase: TrackingPhase.failed,
        result: records[key]?.result,
        errorCode: code,
      );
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
    emit(TrackingCheckState(quota: state.quota));
  }
}
