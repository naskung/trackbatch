import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/features/tracking/data/http_tracking_repository.dart';
import 'package:trackbatch/features/tracking/data/tracking_repository.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/features/tracking/domain/shipment_status.dart';

void main() {
  final base = Uri.parse('https://example.test/track/');

  test(
    'sends only carrier and tracking number and parses partial results',
    () async {
      late Map<String, Object?> sent;
      final client = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://example.test/api/tracking/check',
        );
        expect(request.headers['content-type'], startsWith('application/json'));
        sent = jsonDecode(request.body) as Map<String, Object?>;
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'results': [
                {
                  'carrier': 'flash',
                  'trackingNumber': 'TH10001SYN0001',
                  'ok': true,
                  'status': 'delivered',
                  'statusText': 'Delivered',
                  'events': [
                    {
                      'time': '2026-01-02T10:15:00+07:00',
                      'status': 'delivered',
                      'description': 'นำจ่ายสำเร็จ',
                      'location': 'ตราด',
                    },
                  ],
                  'checkedAt': '2026-01-02T11:00:00Z',
                  'cached': true,
                },
                {
                  'carrier': 'thailandpost',
                  'trackingNumber': 'EF000000001TH',
                  'ok': false,
                  'errorCode': 'provider_unavailable',
                  'cached': false,
                },
                {
                  'carrier': 'other',
                  'trackingNumber': 'SYN00000009',
                  'ok': true,
                  'status': 'in_transit',
                  'detectedCarrier': 'jt',
                },
              ],
              'quota': {
                'dailyLimit': 10,
                'usedToday': 2,
                'clientLimit': 5,
                'clientUsedToday': 1,
              },
            }),
          ),
          200,
        );
      });
      final repository = HttpTrackingRepository(client: client, baseUri: base);
      final response = await repository.check(const [
        TrackingKey(Carrier.flash, 'TH10001SYN0001'),
        TrackingKey(Carrier.thailandPost, 'EF000000001TH'),
        TrackingKey(Carrier.other, 'SYN00000009'),
      ]);
      expect(sent, {
        'items': [
          {'carrier': 'flash', 'trackingNumber': 'TH10001SYN0001'},
          {'carrier': 'thailandpost', 'trackingNumber': 'EF000000001TH'},
          {'carrier': 'other', 'trackingNumber': 'SYN00000009'},
        ],
      });
      final delivered = response.results.first;
      expect(delivered.status, ShipmentStatus.delivered);
      expect(delivered.cached, isTrue);
      expect(delivered.latestEvent!.description, 'นำจ่ายสำเร็จ');
      expect(
        delivered.latestEvent!.time!.toUtc(),
        DateTime.utc(2026, 1, 2, 3, 15),
      );
      expect(delivered.detectedCarrier, isNull);
      expect(response.results[1].ok, isFalse);
      expect(
        response.results[1].errorCode,
        TrackingErrorCode.providerUnavailable,
      );
      expect(response.results.last.carrier, Carrier.other);
      expect(response.results.last.detectedCarrier, Carrier.jt);
      expect(response.quota!.clientLimit, 5);
    },
  );

  test('maps HTTP failures to API errors', () async {
    Future<TrackingApiFailure> failureFor(http.Client client) async {
      try {
        await HttpTrackingRepository(
          client: client,
          baseUri: base,
        ).check(const [TrackingKey(Carrier.flash, 'TH10001SYN0001')]);
      } on TrackingApiException catch (error) {
        return error.failure;
      }
      fail('expected an error');
    }

    expect(
      await failureFor(
        MockClient(
          (_) async => http.Response('', 429, headers: {'retry-after': '3'}),
        ),
      ),
      TrackingApiFailure.rateLimited,
    );
    expect(
      await failureFor(MockClient((_) async => http.Response('', 503))),
      TrackingApiFailure.server,
    );
    expect(
      await failureFor(MockClient((_) async => http.Response('{}', 400))),
      TrackingApiFailure.badRequest,
    );
    expect(
      await failureFor(
        MockClient((_) async => throw http.ClientException('offline')),
      ),
      TrackingApiFailure.network,
    );
  });

  test('reads service info from /api/meta', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/meta');
      return http.Response(
        jsonEncode({
          'trackingConfigured': true,
          'maxItemsPerRequest': 20,
          'carriers': [
            {'code': 'flash', 'trackingAvailable': true},
            {'code': 'thailandpost', 'trackingAvailable': false},
          ],
          'quota': {
            'dailyLimit': 1,
            'usedToday': 0,
            'clientLimit': 1,
            'clientUsedToday': 0,
          },
        }),
        200,
      );
    });
    final info =
        await HttpTrackingRepository(
          client: client,
          baseUri: base,
        ).fetchServiceInfo();
    expect(info.maxItemsPerRequest, 20);
    expect(info.canTrack(Carrier.flash), isTrue);
    expect(info.canTrack(Carrier.thailandPost), isFalse);
  });

  test('reads metered carriers and their quota from /api/meta', () async {
    final client = MockClient(
      (request) async => http.Response(
        jsonEncode({
          'trackingConfigured': true,
          'maxItemsPerRequest': 50,
          'carriers': [
            {'code': 'thailandpost', 'trackingAvailable': true},
            {'code': 'flash', 'trackingAvailable': true, 'metered': true},
            {'code': 'kex', 'trackingAvailable': false, 'metered': true},
          ],
          'quota': {
            'dailyLimit': 1000,
            'usedToday': 4,
            'clientLimit': 300,
            'clientUsedToday': 4,
            'metered': {
              'monthlyLimit': 200,
              'usedThisMonth': 30,
              'todayLimit': 8,
              'usedToday': 3,
              'clientLimit': 20,
              'clientUsedToday': 3,
              'available': 5,
            },
          },
        }),
        200,
      ),
    );
    final info =
        await HttpTrackingRepository(
          client: client,
          baseUri: base,
        ).fetchServiceInfo();
    expect(info.meteredCarriers, {Carrier.flash});
    expect(info.canCheckFree(Carrier.thailandPost), isTrue);
    expect(info.canCheckFree(Carrier.flash), isFalse);
    expect(info.canCheckMetered(Carrier.flash), isTrue);
    expect(info.canCheckMetered(Carrier.kex), isFalse);
    expect(
      info.quota!.metered,
      const MeteredQuota(
        monthlyLimit: 200,
        usedThisMonth: 30,
        todayLimit: 8,
        usedToday: 3,
        clientLimit: 20,
        clientUsedToday: 3,
        available: 5,
      ),
    );
    expect(info.quota!.meteredAvailable, 5);

    final available = info.quota!.meteredAvailable;
    CheckOption option(Carrier carrier, [int? left]) =>
        info.optionFor(carrier, meteredAvailable: left ?? available);
    expect(option(Carrier.thailandPost), CheckOption.checkAll);
    expect(option(Carrier.flash), CheckOption.inSite);
    expect(option(Carrier.flash, 0), CheckOption.inSiteUsedUp);
    expect(option(Carrier.kex), CheckOption.carrierSiteOnly);
  });

  test('quota without a metered block means nothing is metered', () {
    final quota = QuotaInfo.fromJson(const {
      'dailyLimit': 10,
      'usedToday': 1,
      'clientLimit': 5,
      'clientUsedToday': 1,
    });
    expect(quota.metered, isNull);
    expect(quota.meteredAvailable, 0);
  });
}
