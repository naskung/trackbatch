import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trackbatch/core/l10n/app_formats.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/l10n/language_cubit.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/site/bloc/chat_cubit.dart';
import 'package:trackbatch/features/site/domain/chat_message.dart';
import 'package:trackbatch/features/site/domain/site_info.dart';
import 'package:trackbatch/features/site/widgets/site_footer.dart';
import 'package:trackbatch/features/site/widgets/site_layout.dart';

class ChatDock extends StatelessWidget {
  const ChatDock({super.key, this.support, this.ad, this.leading});

  final SupportInfo? support;
  final Widget? ad;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ChatCubit>().state;
    final compact = SiteLayout.isCompact(context);
    if (state.enabled && state.open) {
      return Align(
        alignment: Alignment.bottomRight,
        child: _ChatPanel(state: state, support: support, compact: compact),
      );
    }
    final ad = this.ad;
    final leading = this.leading;
    if (!state.enabled && ad == null && leading == null) {
      return const SizedBox.shrink();
    }
    return Align(
      alignment: Alignment.bottomRight,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (ad != null) ad,
          if (ad != null && state.enabled) const SizedBox(height: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) leading,
              if (state.enabled) ...[
                const SizedBox(width: 10),
                _ChatLauncher(unread: state.unread, compact: compact),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ChatLauncher extends StatelessWidget {
  const _ChatLauncher({required this.unread, required this.compact});

  final bool unread;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label =
        unread ? '${l10n.chatOpen}, ${l10n.chatUnread}' : l10n.chatOpen;
    final Widget launcher = Semantics(
      button: true,
      label: label,
      onTap: context.read<ChatCubit>().openPanel,
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: AppColors.brand,
            shape: const StadiumBorder(),
            elevation: 6,
            shadowColor: const Color(0x8C1D3DB3),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: context.read<ChatCubit>().openPanel,
              child: SizedBox(
                height: compact ? 52 : 48,
                width: compact ? 52 : null,
                child:
                    compact
                        ? const Icon(
                          Icons.chat_bubble_outline,
                          color: Colors.white,
                          size: 20,
                        )
                        : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.chat_bubble_outline,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                l10n.chatOpen,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
              ),
            ),
          ),
          if (unread)
            Positioned(
              top: 6,
              right: 8,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: const Color(0xFFF97316),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
    return compact
        ? Tooltip(
          message: l10n.chatOpen,
          excludeFromSemantics: true,
          child: launcher,
        )
        : launcher;
  }
}

class _ChatPanel extends StatefulWidget {
  const _ChatPanel({
    required this.state,
    required this.support,
    required this.compact,
  });

  final ChatState state;
  final SupportInfo? support;
  final bool compact;

  @override
  State<_ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<_ChatPanel> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  late final _focus = FocusNode(onKeyEvent: _onKey);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focus.requestFocus();
        _toBottom();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _ChatPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.messages.length != oldWidget.state.messages.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _toBottom());
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _toBottom() {
    if (mounted && _scroll.hasClients) {
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.enter &&
        !HardwareKeyboard.instance.isShiftPressed &&
        !_input.value.isComposingRangeValid) {
      _send();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _send() async {
    final sent = await context.read<ChatCubit>().send(_input.text);
    if (sent && mounted) {
      _input.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = widget.state;
    final formats = AppFormats(context.watch<LanguageCubit>().state);
    final support = widget.support;
    final hours =
        support != null && support.hours.isNotEmpty
            ? ' ${l10n.chatHours(l10n.supportDays(support.days), support.hours)}'
            : '';
    final error = switch (state.error) {
      null => null,
      ChatSendError.tooFast => l10n.chatErrorLimit,
      ChatSendError.tooLong => l10n.chatErrorLong,
      ChatSendError.closed => l10n.chatErrorClosed,
      ChatSendError.failed => l10n.chatErrorSend,
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = math.min(
          520.0,
          constraints.maxHeight - (widget.compact ? 12 : 16),
        );
        return Semantics(
          container: true,
          label: l10n.chatTitle,
          child: Container(
            width: widget.compact ? constraints.maxWidth : 360,
            height: math.max(240, height),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(AppRadius.medium),
              boxShadow: SiteLayout.shadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  color: AppColors.brand,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.chatTitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      SiteCloseButton(
                        tooltip: l10n.chatClose,
                        light: true,
                        onPressed: context.read<ChatCubit>().closePanel,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SelectionArea(
                    child: ListView(
                      controller: _scroll,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(
                              AppRadius.small,
                            ),
                          ),
                          child: Text(
                            '${l10n.chatNote}$hours',
                            style: const TextStyle(
                              fontSize: 13.6,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                        for (final message in state.messages)
                          _Bubble(
                            message: message,
                            meta:
                                '${message.fromTeam ? l10n.chatTeam : l10n.chatYou} · ${formats.time(message.at)}',
                          ),
                      ],
                    ),
                  ),
                ),
                if (error != null)
                  Container(
                    color: const Color(0xFFFEF3F2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Text(
                      error,
                      style: const TextStyle(
                        fontSize: 13.6,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                Container(
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Semantics(
                          label: l10n.chatInputLabel,
                          child: TextField(
                            controller: _input,
                            focusNode: _focus,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: 1000,
                            keyboardType: TextInputType.multiline,
                            textInputAction: TextInputAction.newline,
                            decoration: InputDecoration(
                              hintText: l10n.chatPlaceholder,
                              counterText: '',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: SiteLayout.pillButton().copyWith(
                          padding: const WidgetStatePropertyAll(
                            EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          ),
                        ),
                        onPressed: state.sending ? null : _send,
                        child: Text(l10n.chatSend),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.meta});

  final ChatMessage message;
  final String meta;

  @override
  Widget build(BuildContext context) {
    final mine = !message.fromTeam;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: 0.85,
          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
          child: Align(
            alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: mine ? AppColors.brandSoft : AppColors.background,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    meta,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(message.body, style: const TextStyle(fontSize: 15.2)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
