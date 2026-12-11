import 'package:equatable/equatable.dart';

class ChatMessage extends Equatable {
  const ChatMessage({
    required this.id,
    required this.fromTeam,
    required this.body,
    required this.at,
  });

  static ChatMessage? fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      return null;
    }
    final id = json['id'];
    final body = json['body'];
    final at = DateTime.tryParse(_text(json['at']));
    if (id is! num || body is! String || at == null) {
      return null;
    }
    return ChatMessage(
      id: id.toInt(),
      fromTeam: json['from'] != 'visitor',
      body: body,
      at: at.toLocal(),
    );
  }

  final int id;
  final bool fromTeam;
  final String body;
  final DateTime at;

  @override
  List<Object?> get props => [id, fromTeam, body, at];
}

String _text(Object? value) => value is String ? value : '';

class ChatPage extends Equatable {
  const ChatPage({required this.active, this.messages = const []});

  final bool active;
  final List<ChatMessage> messages;

  @override
  List<Object?> get props => [active, messages];
}

enum ChatSendError { tooFast, tooLong, closed, failed }

class ChatSendException implements Exception {
  const ChatSendException(this.error);

  final ChatSendError error;
}
