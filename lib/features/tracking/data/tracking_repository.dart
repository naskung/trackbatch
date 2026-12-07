import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/features/tracking/domain/tracking_result.dart';

enum TrackingApiFailure { network, rateLimited, server, badRequest }

class TrackingApiException implements Exception {
  const TrackingApiException(this.failure, {this.retryAfter});

  final TrackingApiFailure failure;
  final Duration? retryAfter;

  @override
  String toString() => 'TrackingApiException: ${failure.name}';
}

class TrackingBatchResponse {
  const TrackingBatchResponse({required this.results, this.quota});

  final List<TrackingResult> results;
  final QuotaInfo? quota;
}

abstract interface class TrackingRepository {
  Future<ServiceInfo> fetchServiceInfo();

  Future<TrackingBatchResponse> check(List<TrackingKey> keys);
}
