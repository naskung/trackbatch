import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trackbatch/features/site/data/chat_repository.dart';
import 'package:trackbatch/features/site/domain/chat_message.dart';

class ChatState extends Equatable {
  const ChatState({
    this.enabled = false,
    this.open = false,
    this.active = false,
    this.unread = false,
    this.sending = false,
    this.messages = const [],
    this.error,
  });

  final bool enabled;
  final bool open;
  final bool active;
  final bool unread;
  final bool sending;
  final List<ChatMessage> messages;
  final ChatSendError? error;

  int get lastId => messages.isEmpty ? 0 : messages.last.id;

  ChatState copyWith({
    bool? enabled,
    bool? open,
    bool? active,
    bool? unread,
    bool? sending,
    List<ChatMessage>? messages,
    ChatSendError? Function()? error,
  }) => ChatState(
    enabled: enabled ?? this.enabled,
    open: open ?? this.open,
    active: active ?? this.active,
    unread: unread ?? this.unread,
    sending: sending ?? this.sending,
    messages: messages ?? this.messages,
    error: error == null ? this.error : error(),
  );

  @override
  List<Object?> get props => [
    enabled,
    open,
    active,
    unread,
    sending,
    messages,
    error,
  ];
}

class ChatCubit extends Cubit<ChatState> {
  ChatCubit(
    this._repository, {
    this.openInterval = const Duration(seconds: 5),
    this.closedInterval = const Duration(seconds: 30),
    bool Function()? isVisible,
  }) : _isVisible = isVisible ?? _pageIsVisible,
       super(const ChatState());

  final ChatRepository _repository;
  final Duration openInterval;
  final Duration closedInterval;
  final bool Function() _isVisible;
  Timer? _timer;
  bool _polling = false;

  void start({required bool active}) {
    if (state.enabled || isClosed) {
      return;
    }
    emit(state.copyWith(enabled: true, active: active));
    if (active) {
      unawaited(poll(first: true));
    }
    _schedule();
  }

  void openPanel() {
    if (!state.enabled) {
      return;
    }
    emit(state.copyWith(open: true, unread: false));
    unawaited(poll(first: true));
    _schedule();
  }

  void closePanel() {
    emit(state.copyWith(open: false));
    _schedule();
  }

  void resumed() {
    if (state.enabled) {
      unawaited(poll());
    }
  }

  Future<void> poll({bool first = false}) async {
    if (_polling ||
        isClosed ||
        !state.enabled ||
        !_isVisible() ||
        (!state.active && !first)) {
      return;
    }
    _polling = true;
    try {
      final page = await _repository.messages(after: state.lastId);
      if (isClosed) {
        return;
      }
      final fresh = _fresh(page.messages);
      final fromTeam = fresh.any((message) => message.fromTeam);
      emit(
        state.copyWith(
          active: state.active || page.active,
          messages: fresh.isEmpty ? null : [...state.messages, ...fresh],
          unread: state.unread || (fromTeam && !first && !state.open),
        ),
      );
    } on Exception {
      return;
    } finally {
      _polling = false;
    }
  }

  Future<bool> send(String text) async {
    final body = text.trim();
    if (body.isEmpty || state.sending) {
      return false;
    }
    emit(state.copyWith(sending: true, error: () => null));
    try {
      final message = await _repository.send(body);
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          sending: false,
          active: true,
          messages: [
            ...state.messages,
            ..._fresh([message]),
          ],
        ),
      );
      _schedule();
      return true;
    } on ChatSendException catch (error) {
      if (!isClosed) {
        emit(state.copyWith(sending: false, error: () => error.error));
      }
      return false;
    }
  }

  List<ChatMessage> _fresh(List<ChatMessage> messages) {
    var last = state.lastId;
    final fresh = <ChatMessage>[];
    for (final message in messages) {
      if (message.id > last) {
        fresh.add(message);
        last = message.id;
      }
    }
    return fresh;
  }

  void _schedule() {
    _timer?.cancel();
    if (isClosed || !state.enabled) {
      return;
    }
    _timer = Timer.periodic(
      state.open ? openInterval : closedInterval,
      (_) => unawaited(poll()),
    );
  }

  static bool _pageIsVisible() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return lifecycle == null ||
        lifecycle == AppLifecycleState.resumed ||
        lifecycle == AppLifecycleState.inactive;
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
