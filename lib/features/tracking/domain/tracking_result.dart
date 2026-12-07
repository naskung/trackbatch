import 'package:equatable/equatable.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/features/tracking/domain/shipment_status.dart';

class TrackingEvent extends Equatable {
  const TrackingEvent({
    required this.description,
    this.time,
    this.status,
    this.location = '',
  });

  factory TrackingEvent.fromJson(Map<String, Object?> json) => TrackingEvent(
    time: _parseTime(json['time']),
    status:
        json['status'] is String
            ? ShipmentStatus.fromCode(json['status'] as String)
            : null,
    description: json['description'] as String? ?? '',
    location: json['location'] as String? ?? '',
  );

  final DateTime? time;
  final ShipmentStatus? status;
  final String description;
  final String location;

  @override
  List<Object?> get props => [time, status, description, location];
}

DateTime? _parseTime(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

class TrackingResult extends Equatable {
  const TrackingResult({
    required this.carrier,
    required this.trackingNumber,
    required this.ok,
    this.errorCode,
    this.status,
    this.statusText = '',
    this.events = const [],
    this.checkedAt,
    this.cached = false,
    this.detectedCarrier,
  });

  static TrackingResult? fromJson(Map<String, Object?> json) {
    final carrier = Carrier.fromCode(json['carrier'] as String?);
    final number = json['trackingNumber'];
    if (carrier == null || number is! String) {
      return null;
    }
    final ok = json['ok'] == true;
    return TrackingResult(
      carrier: carrier,
      trackingNumber: number,
      ok: ok,
      errorCode: json['errorCode'] as String?,
      status: ok ? ShipmentStatus.fromCode(json['status'] as String?) : null,
      statusText: json['statusText'] as String? ?? '',
      events: [
        for (final event in (json['events'] as List<Object?>? ?? const []))
          if (event is Map<String, Object?>) TrackingEvent.fromJson(event),
      ],
      checkedAt: _parseTime(json['checkedAt']),
      cached: json['cached'] == true,
      detectedCarrier: Carrier.fromCode(json['detectedCarrier'] as String?),
    );
  }

  final Carrier carrier;
  final String trackingNumber;
  final bool ok;
  final String? errorCode;
  final ShipmentStatus? status;
  final String statusText;
  final List<TrackingEvent> events;
  final DateTime? checkedAt;
  final bool cached;
  final Carrier? detectedCarrier;

  TrackingEvent? get latestEvent => events.isEmpty ? null : events.first;

  @override
  List<Object?> get props => [
    carrier,
    trackingNumber,
    ok,
    errorCode,
    status,
    statusText,
    events,
    checkedAt,
    cached,
    detectedCarrier,
  ];
}
