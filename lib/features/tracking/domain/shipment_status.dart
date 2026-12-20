enum ShipmentStatus {
  infoReceived('info_received'),
  inTransit('in_transit'),
  outForDelivery('out_for_delivery'),
  awaitingPickup('awaiting_pickup'),
  delivered('delivered'),
  deliveryFailed('delivery_failed'),
  returning('returning'),
  exception('exception'),
  expired('expired'),
  notFound('not_found'),
  unknown('unknown');

  const ShipmentStatus(this.code);

  final String code;

  static ShipmentStatus fromCode(String? code) {
    for (final status in values) {
      if (status.code == code) {
        return status;
      }
    }
    return ShipmentStatus.unknown;
  }

  bool get isMoving => switch (this) {
    infoReceived || inTransit || outForDelivery || awaitingPickup => true,
    _ => false,
  };
}

abstract final class TrackingErrorCode {
  static const invalidNumber = 'invalid_number';
  static const unsupportedCarrier = 'unsupported_carrier';
  static const carrierNotDetected = 'carrier_not_detected';
  static const notConfigured = 'not_configured';
  static const quotaExceeded = 'quota_exceeded';
  static const creditsRequired = 'credits_required';
  static const providerUnavailable = 'provider_unavailable';
  static const providerRejected = 'provider_rejected';
  static const providerRateLimited = 'provider_rate_limited';
  static const providerPending = 'provider_pending';
  static const timeout = 'timeout';
  static const network = 'network';
  static const rateLimited = 'rate_limited';
  static const unknown = 'unknown';
}
