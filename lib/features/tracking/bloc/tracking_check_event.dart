import 'package:equatable/equatable.dart';
import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';

sealed class TrackingCheckEvent extends Equatable {
  const TrackingCheckEvent();

  @override
  List<Object?> get props => [];
}

class TrackingCheckRequested extends TrackingCheckEvent {
  const TrackingCheckRequested({
    required this.keys,
    required this.batchSize,
    this.stopOnQuota = true,
  });

  final List<TrackingKey> keys;
  final int batchSize;
  final bool stopOnQuota;

  @override
  List<Object?> get props => [keys, batchSize, stopOnQuota];
}

class TrackingWaitingPolled extends TrackingCheckEvent {
  const TrackingWaitingPolled();
}

class TrackingKeysKept extends TrackingCheckEvent {
  const TrackingKeysKept(this.keys);

  final Set<TrackingKey> keys;

  @override
  List<Object?> get props => [keys];
}

class TrackingResultsCleared extends TrackingCheckEvent {
  const TrackingResultsCleared();
}

class TrackingQuotaRefreshed extends TrackingCheckEvent {
  const TrackingQuotaRefreshed(this.quota);

  final QuotaInfo quota;

  @override
  List<Object?> get props => [quota];
}
