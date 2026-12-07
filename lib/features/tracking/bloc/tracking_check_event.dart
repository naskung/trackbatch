import 'package:equatable/equatable.dart';
import 'package:trackbatch/core/carriers/tracking_key.dart';

sealed class TrackingCheckEvent extends Equatable {
  const TrackingCheckEvent();

  @override
  List<Object?> get props => [];
}

class TrackingCheckRequested extends TrackingCheckEvent {
  const TrackingCheckRequested({required this.keys, required this.batchSize});

  final List<TrackingKey> keys;
  final int batchSize;

  @override
  List<Object?> get props => [keys, batchSize];
}

class TrackingResultsCleared extends TrackingCheckEvent {
  const TrackingResultsCleared();
}
