import 'package:equatable/equatable.dart';
import 'package:trackbatch/core/carriers/carrier.dart';

class TrackingKey extends Equatable {
  const TrackingKey(this.carrier, this.trackingNumber);

  final Carrier carrier;
  final String trackingNumber;

  @override
  List<Object?> get props => [carrier, trackingNumber];
}
