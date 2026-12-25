import 'package:equatable/equatable.dart';
import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/features/tracking/domain/tracking_result.dart';

enum TrackingPhase { checking, waiting, done, failed }

enum BlockingIssue {
  quotaExceeded,
  creditsRequired,
  rateLimited,
  serviceUnavailable,
  network,
}

class TrackingRecord extends Equatable {
  const TrackingRecord({required this.phase, this.result, this.errorCode});

  final TrackingPhase phase;
  final TrackingResult? result;
  final String? errorCode;

  @override
  List<Object?> get props => [phase, result, errorCode];
}

class CheckProgress extends Equatable {
  const CheckProgress({
    required this.total,
    required this.done,
    required this.running,
  });

  final int total;
  final int done;
  final bool running;

  double get fraction => total == 0 ? 0 : done / total;

  @override
  List<Object?> get props => [total, done, running];
}

class TrackingCheckState extends Equatable {
  const TrackingCheckState({
    this.records = const {},
    this.progress,
    this.blocking,
    this.quota,
  });

  final Map<TrackingKey, TrackingRecord> records;
  final CheckProgress? progress;
  final BlockingIssue? blocking;
  final QuotaInfo? quota;

  bool get isRunning => progress?.running ?? false;

  List<TrackingKey> get waitingKeys => [
    for (final MapEntry(:key, :value) in records.entries)
      if (value.phase == TrackingPhase.waiting) key,
  ];

  TrackingRecord? recordOf(TrackingKey? key) =>
      key == null ? null : records[key];

  TrackingCheckState copyWith({
    Map<TrackingKey, TrackingRecord>? records,
    CheckProgress? progress,
    BlockingIssue? Function()? blocking,
    QuotaInfo? quota,
  }) => TrackingCheckState(
    records: records ?? this.records,
    progress: progress ?? this.progress,
    blocking: blocking == null ? this.blocking : blocking(),
    quota: quota ?? this.quota,
  );

  @override
  List<Object?> get props => [records, progress, blocking, quota];
}
