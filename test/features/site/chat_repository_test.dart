import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trackbatch/features/site/data/chat_repository.dart';
import 'package:trackbatch/features/site/domain/chat_message.dart';

void main() {
  final base = Uri.parse('https://example.test/track/');

  HttpChatRepository repository(
    Future<http.Response> Function(http.Request request) handler,
  ) => HttpChatRepository(client: MockClient(handler), baseUri: base);

  http.Response json(Object body, int status) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );

  test('reads new messages after the last one it has', () async {
    final requests = <http.Request>[];
    final chat = repository((request) async {
      requests.add(request);
      return json({
        'active': true,
        'messages': [
          {
            'id': 4,
            'from': 'visitor',
            'body': 'สวัสดีครับ',
            'at': '2026-12-09T03:00:00Z',
          },
          {
            'id': 5,
            'from': 'staff',
            'body': 'ยินดีช่วยครับ',
            'at': '2026-12-09T03:01:00Z',
          },
          {'id': 'bad'},
        ],
      }, 200);
    });

    final page = await chat.messages(after: 3);

    expect(requests.single.method, 'GET');
    expect(
      requests.single.url,
      Uri.parse('https://example.test/chat/messages?after=3'),
    );
    expect(page.active, isTrue);
    expect([for (final m in page.messages) m.id], [4, 5]);
    expect(page.messages.first.fromTeam, isFalse);
    expect(page.messages.last.fromTeam, isTrue);
    expect(page.messages.last.body, 'ยินดีช่วยครับ');
  });

  test('a failed read throws so the cubit keeps what it has', () async {
    final chat = repository((_) async => http.Response('', 503));
    await expectLater(chat.messages(after: 0), throwsA(isA<Exception>()));
  });

  test('sends only the typed text as JSON', () async {
    final requests = <http.Request>[];
    final chat = repository((request) async {
      requests.add(request);
      return json({
        'message': {
          'id': 9,
          'from': 'visitor',
          'body': 'hello',
          'at': '2026-12-09T03:00:00Z',
        },
      }, 200);
    });

    final message = await chat.send('hello');

    expect(message.id, 9);
    expect(requests.single.method, 'POST');
    expect(
      requests.single.url,
      Uri.parse('https://example.test/chat/messages'),
    );
    expect(requests.single.url.query, isEmpty);
    expect(jsonDecode(requests.single.body), {'body': 'hello'});
  });

  for (final (code, status, error) in [
    ('rate_limited', 429, ChatSendError.tooFast),
    ('too_long', 400, ChatSendError.tooLong),
    ('closed', 403, ChatSendError.closed),
    ('unavailable', 503, ChatSendError.failed),
  ]) {
    test('maps "$code" to $error', () async {
      final chat = repository((_) async => json({'error': code}, status));
      await expectLater(
        chat.send('hi'),
        throwsA(
          isA<ChatSendException>().having((e) => e.error, 'error', error),
        ),
      );
    });
  }

  test('a network failure or a broken body is a plain failure', () async {
    final offline = repository(
      (_) async => throw http.ClientException('offline'),
    );
    final broken = repository((_) async => http.Response('<html>', 502));
    for (final chat in [offline, broken]) {
      await expectLater(
        chat.send('hi'),
        throwsA(
          isA<ChatSendException>().having(
            (e) => e.error,
            'error',
            ChatSendError.failed,
          ),
        ),
      );
    }
  });
}
