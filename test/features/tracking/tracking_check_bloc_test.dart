import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/features/tracking/bloc/tracking_check_bloc.dart';
import 'package:trackbatch/features/tracking/data/tracking_repository.dart';
import 'package:trackbatch/features/tracking/domain/shipment_status.dart';

import '../../helpers/fakes.dart';

List<TrackingKey> flashKeys(int count) => [
  for (var index = 0; index < count; index++)
    TrackingKey(
      Carrier.flash,
      'TH1000${index.toString().padLeft(2, '0')}SYN000$index',
    ),
];

void main() {
  late FakeTrackingRepository repository;
  late List<Duration> pauses;

  setUp(() {
    repository = FakeTrackingRepository();
    pauses = [];
  });

  blocTest<TrackingCheckBloc, TrackingCheckState>(
    'checks unique keys in batches and reports real progress',
    build: () => TrackingCheckBloc(repository: repository),
    act: (bloc) {
      final keys = flashKeys(23);
      bloc.add(
        TrackingCheckRequested(keys: [...keys, keys.first], batchSize: 50),
      );
    },
    verify: (bloc) {
      expect(repository.requests.map((r) => r.length), [10, 10, 3]);
      final state = bloc.state;
      expect(
        state.progress,
        const CheckProgress(total: 23, done: 23, running: false),
      );
      expect(
        state.records.values.every((r) => r.phase == TrackingPhase.done),
        isTrue,
      );
      expect(state.blocking, isNull);
      expect(state.quota!.clientUsedToday, 3);
    },
    expect:
        () => [
          isA<TrackingCheckState>()
              .having((s) => s.progress!.done, 'done', 0)
              .having(
                (s) => s.records.values.every(
                  (r) => r.phase == TrackingPhase.checking,
                ),
                'checking',
                isTrue,
              ),
          isA<TrackingCheckState>().having((s) => s.quota, 'quota', isNotNull),
          isA<TrackingCheckState>().having((s) => s.progress!.done, 'done', 10),
          isA<TrackingCheckState>(),
          isA<TrackingCheckState>().having((s) => s.progress!.done, 'done', 20),
          isA<TrackingCheckState>(),
          isA<TrackingCheckState>().having((s) => s.progress!.done, 'done', 23),
          isA<TrackingCheckState>().having(
            (s) => s.progress!.running,
            'running',
            isFalse,
          ),
        ],
  );

  blocTest<TrackingCheckBloc, TrackingCheckState>(
    'keeps successful items when other items fail',
    build: () {
      repository.respond =
          (key) =>
              key.trackingNumber.endsWith('1')
                  ? failedResult(key, TrackingErrorCode.providerPending)
                  : deliveredResult(key);
      return TrackingCheckBloc(repository: repository);
    },
    act:
        (bloc) =>
            bloc.add(TrackingCheckRequested(keys: flashKeys(3), batchSize: 10)),
    verify: (bloc) {
      final keys = flashKeys(3);
      expect(bloc.state.records[keys[0]]!.phase, TrackingPhase.done);
      expect(
        bloc.state.records[keys[0]]!.result!.status,
        ShipmentStatus.delivered,
      );
      expect(bloc.state.records[keys[1]]!.phase, TrackingPhase.failed);
      expect(
        bloc.state.records[keys[1]]!.errorCode,
        TrackingErrorCode.providerPending,
      );
      expect(bloc.state.blocking, isNull);
    },
  );

  blocTest<TrackingCheckBloc, TrackingCheckState>(
    'stops sending batches once the quota is exceeded',
    build: () {
      repository.respond =
          (key) => failedResult(key, TrackingErrorCode.quotaExceeded);
      return TrackingCheckBloc(repository: repository);
    },
    act:
        (bloc) => bloc.add(
          TrackingCheckRequested(keys: flashKeys(25), batchSize: 10),
        ),
    verify: (bloc) {
      expect(repository.requests, hasLength(1));
      expect(bloc.state.blocking, BlockingIssue.quotaExceeded);
      expect(
        bloc.state.records.values.every(
          (r) =>
              r.phase == TrackingPhase.failed &&
              r.errorCode == TrackingErrorCode.quotaExceeded,
        ),
        isTrue,
      );
      expect(bloc.state.progress!.done, 25);
    },
  );

  blocTest<TrackingCheckBloc, TrackingCheckState>(
    'running out of credits says so instead of the daily quota',
    build: () {
      repository.respond =
          (key) =>
              key == flashKeys(25)[3]
                  ? failedResult(key, TrackingErrorCode.quotaExceeded)
                  : failedResult(key, TrackingErrorCode.creditsRequired);
      return TrackingCheckBloc(repository: repository);
    },
    act:
        (bloc) => bloc.add(
          TrackingCheckRequested(keys: flashKeys(25), batchSize: 10),
        ),
    verify: (bloc) {
      expect(repository.requests, hasLength(1));
      expect(bloc.state.blocking, BlockingIssue.creditsRequired);
      expect(
        bloc.state.records[flashKeys(25)[20]]!.errorCode,
        TrackingErrorCode.creditsRequired,
      );
    },
  );

  blocTest<TrackingCheckBloc, TrackingCheckState>(
    'keeps sending past refused numbers when re-checks may be free',
    build: () {
      repository.respond =
          (key) =>
              key == flashKeys(25)[0]
                  ? failedResult(key, TrackingErrorCode.creditsRequired)
                  : deliveredResult(key);
      return TrackingCheckBloc(repository: repository);
    },
    act:
        (bloc) => bloc.add(
          TrackingCheckRequested(
            keys: flashKeys(25),
            batchSize: 10,
            stopOnQuota: false,
          ),
        ),
    verify: (bloc) {
      expect(repository.requests, hasLength(3));
      expect(bloc.state.blocking, BlockingIssue.creditsRequired);
      expect(
        bloc.state.records.values.where((r) => r.phase == TrackingPhase.done),
        hasLength(24),
      );
    },
  );

  blocTest<TrackingCheckBloc, TrackingCheckState>(
    'network and rate-limit errors become blocking issues and failed items',
    build: () {
      repository.failNextWith = const TrackingApiException(
        TrackingApiFailure.rateLimited,
      );
      return TrackingCheckBloc(repository: repository);
    },
    act:
        (bloc) => bloc.add(
          TrackingCheckRequested(keys: flashKeys(12), batchSize: 10),
        ),
    verify: (bloc) {
      expect(repository.requests, hasLength(1));
      expect(bloc.state.blocking, BlockingIssue.rateLimited);
      expect(bloc.state.records.values.map((r) => r.errorCode).toSet(), {
        TrackingErrorCode.rateLimited,
      });
    },
  );

  blocTest<TrackingCheckBloc, TrackingCheckState>(
    'waits for Retry-After and resends the same batch when rate limited',
    build: () {
      repository.failNextWith = const TrackingApiException(
        TrackingApiFailure.rateLimited,
        retryAfter: Duration(seconds: 2),
      );
      return TrackingCheckBloc(
        repository: repository,
        pause: (duration) async => pauses.add(duration),
      );
    },
    act:
        (bloc) => bloc.add(
          TrackingCheckRequested(keys: flashKeys(12), batchSize: 10),
        ),
    verify: (bloc) {
      expect(pauses, [const Duration(seconds: 2)]);
      expect(repository.requests.map((r) => r.length), [10, 10, 2]);
      expect(repository.requests[0], repository.requests[1]);
      expect(bloc.state.blocking, isNull);
      expect(
        bloc.state.records.values.every((r) => r.phase == TrackingPhase.done),
        isTrue,
      );
    },
  );

  blocTest<TrackingCheckBloc, TrackingCheckState>(
    'does not wait when the server asks for a long pause',
    build: () {
      repository.failNextWith = const TrackingApiException(
        TrackingApiFailure.rateLimited,
        retryAfter: Duration(minutes: 5),
      );
      return TrackingCheckBloc(
        repository: repository,
        pause: (duration) async => pauses.add(duration),
      );
    },
    act:
        (bloc) =>
            bloc.add(TrackingCheckRequested(keys: flashKeys(3), batchSize: 10)),
    verify: (bloc) {
      expect(pauses, isEmpty);
      expect(repository.requests, hasLength(1));
      expect(bloc.state.blocking, BlockingIssue.rateLimited);
    },
  );

  blocTest<TrackingCheckBloc, TrackingCheckState>(
    'retrying failed items keeps earlier results and clears the banner',
    build: () => TrackingCheckBloc(repository: repository),
    act: (bloc) async {
      final keys = flashKeys(2);
      repository.failNextWith = const TrackingApiException(
        TrackingApiFailure.network,
      );
      bloc.add(TrackingCheckRequested(keys: keys, batchSize: 10));
      await bloc.stream.firstWhere((s) => s.progress?.running == false);
      expect(bloc.state.blocking, BlockingIssue.network);
      bloc.add(TrackingCheckRequested(keys: [keys.last], batchSize: 10));
    },
    wait: const Duration(milliseconds: 50),
    verify: (bloc) {
      final keys = flashKeys(2);
      expect(bloc.state.blocking, isNull);
      expect(bloc.state.records[keys.first]!.phase, TrackingPhase.failed);
      expect(bloc.state.records[keys.last]!.phase, TrackingPhase.done);
    },
  );

  blocTest<TrackingCheckBloc, TrackingCheckState>(
    'clearing results ignores answers that arrive later',
    build: () => TrackingCheckBloc(repository: repository),
    act: (bloc) async {
      repository.gate = Completer();
      bloc.add(TrackingCheckRequested(keys: flashKeys(2), batchSize: 10));
      await Future<void>.delayed(Duration.zero);
      bloc.add(const TrackingResultsCleared());
      await Future<void>.delayed(Duration.zero);
      repository.gate!.complete();
    },
    wait: const Duration(milliseconds: 50),
    verify: (bloc) => expect(bloc.state.records, isEmpty),
  );
}
