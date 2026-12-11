import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/features/tracking/data/tracking_repository.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/features/tracking/domain/tracking_result.dart';

class HttpTrackingRepository implements TrackingRepository {
  HttpTrackingRepository({
    required http.Client client,
    required Uri baseUri,
    this.timeout = const Duration(seconds: 90),
  }) : _client = client,
       _metaUri = baseUri.resolve('/api/meta'),
       _checkUri = baseUri.resolve('/api/tracking/check');

  final http.Client _client;
  final Uri _metaUri;
  final Uri _checkUri;
  final Duration timeout;

  @override
  Future<ServiceInfo> fetchServiceInfo() async {
    final response = await _send(() => _client.get(_metaUri));
    return ServiceInfo.fromJson(_decode(response));
  }

  @override
  Future<TrackingBatchResponse> check(List<TrackingKey> keys) async {
    final body = jsonEncode({
      'items': [
        for (final key in keys)
          {'carrier': key.carrier.code, 'trackingNumber': key.trackingNumber},
      ],
    });
    final response = await _send(
      () => _client.post(
        _checkUri,
        headers: const {'Content-Type': 'application/json'},
        body: body,
      ),
    );
    final json = _decode(response);
    final quota = json['quota'];
    return TrackingBatchResponse(
      results:
          [
            for (final item in (json['results'] as List<Object?>? ?? const []))
              if (item is Map<String, Object?>) TrackingResult.fromJson(item),
          ].nonNulls.toList(),
      quota:
          quota is Map<String, Object?>
              ? QuotaInfo.fromJson(quota, account: json['account'])
              : null,
    );
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(timeout);
    } on TimeoutException {
      throw const TrackingApiException(TrackingApiFailure.network);
    } on http.ClientException {
      throw const TrackingApiException(TrackingApiFailure.network);
    }
    final status = response.statusCode;
    if (status == 429) {
      final seconds = int.tryParse(response.headers['retry-after'] ?? '');
      throw TrackingApiException(
        TrackingApiFailure.rateLimited,
        retryAfter: seconds == null ? null : Duration(seconds: seconds),
      );
    }
    if (status >= 500) {
      throw const TrackingApiException(TrackingApiFailure.server);
    }
    if (status != 200) {
      throw const TrackingApiException(TrackingApiFailure.badRequest);
    }
    return response;
  }

  Map<String, Object?> _decode(http.Response response) {
    try {
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      if (json is Map<String, Object?>) {
        return json;
      }
    } on FormatException {
      throw const TrackingApiException(TrackingApiFailure.server);
    }
    throw const TrackingApiException(TrackingApiFailure.server);
  }
}
