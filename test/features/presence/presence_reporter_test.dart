import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trackbatch/features/presence/data/presence_reporter.dart';

void main() {
  final base = Uri.parse('https://example.test/track/');

  MockClient recording(List<http.Request> requests) =>
      MockClient((request) async {
        requests.add(request);
        return http.Response('{"online":1,"visitors":1}', 200);
      });

  testWidgets(
    'sends an empty heartbeat on start and once a minute until stopped',
    (tester) async {
      final requests = <http.Request>[];
      final reporter = PresenceReporter(
        client: recording(requests),
        baseUri: base,
        isVisible: () => true,
      );

      reporter.start();
      reporter.start();
      await tester.pump();
      expect(requests, hasLength(1));
      await tester.pump(const Duration(minutes: 1));
      expect(requests, hasLength(2));
      await tester.pump(const Duration(minutes: 2));
      expect(requests, hasLength(4));
      reporter.stop();
      expect(reporter.isRunning, isFalse);
      await tester.pump(const Duration(minutes: 5));
      expect(requests, hasLength(4));

      for (final request in requests) {
        expect(request.method, 'POST');
        expect(request.url, Uri.parse('https://example.test/api/presence'));
        expect(request.url.query, isEmpty);
        expect(request.body, isEmpty);
      }
    },
  );

  testWidgets('skips heartbeats while the page is hidden', (tester) async {
    final requests = <http.Request>[];
    final reporter = PresenceReporter(
      client: recording(requests),
      baseUri: base,
    );
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    reporter.start();
    await tester.pump(const Duration(minutes: 2));
    expect(requests, isEmpty);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(minutes: 1));
    expect(requests, hasLength(1));
    reporter.stop();
  });

  test('keeps the last visitor counts the server sent', () async {
    final bodies = ['{"online":3,"visitors":120}', 'oops', '{"online":"x"}'];
    final reporter = PresenceReporter(
      client: MockClient((_) async => http.Response(bodies.removeAt(0), 200)),
      baseUri: base,
      isVisible: () => true,
    );
    expect(reporter.stats.value, isNull);
    await reporter.ping();
    expect(reporter.stats.value, const PresenceStats(online: 3, visitors: 120));
    await reporter.ping();
    await reporter.ping();
    expect(reporter.stats.value?.visitors, 120);
  });

  test('ignores network failures', () async {
    final reporter = PresenceReporter(
      client: MockClient((_) async => throw http.ClientException('offline')),
      baseUri: base,
      isVisible: () => true,
    );
    await expectLater(reporter.ping(), completes);
  });
}
