import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:trackbatch/features/site/domain/chat_message.dart';

abstract interface class ChatRepository {
  Future<ChatPage> messages({required int after});
  Future<ChatMessage> send(String body);
}

class HttpChatRepository implements ChatRepository {
  HttpChatRepository({
    required http.Client client,
    required Uri baseUri,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client,
       _messages = baseUri.resolve('/chat/messages');

  final http.Client _client;
  final Uri _messages;
  final Duration timeout;

  @override
  Future<ChatPage> messages({required int after}) async {
    final response = await _client
        .get(_messages.replace(queryParameters: {'after': '$after'}))
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw http.ClientException('chat ${response.statusCode}', _messages);
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (body is! Map<String, Object?>) {
      throw http.ClientException('chat body', _messages);
    }
    final items = body['messages'];
    return ChatPage(
      active: body['active'] == true,
      messages: [
        if (items is List<Object?>)
          for (final item in items)
            if (ChatMessage.fromJson(item) case final message?) message,
      ],
    );
  }

  @override
  Future<ChatMessage> send(String body) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            _messages,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'body': body}),
          )
          .timeout(timeout);
    } on Object {
      throw const ChatSendException(ChatSendError.failed);
    }
    Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      decoded = null;
    }
    final data = decoded is Map<String, Object?> ? decoded : const {};
    if (response.statusCode == 200 || response.statusCode == 201) {
      final message = ChatMessage.fromJson(data['message']);
      if (message != null) {
        return message;
      }
    }
    throw ChatSendException(switch (data['error']) {
      'rate_limited' => ChatSendError.tooFast,
      'too_long' => ChatSendError.tooLong,
      'closed' => ChatSendError.closed,
      _ => ChatSendError.failed,
    });
  }
}
