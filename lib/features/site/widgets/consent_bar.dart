import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/site/widgets/site_layout.dart';

class ConsentBar extends StatefulWidget {
  const ConsentBar({
    super.key,
    required this.adsEnabled,
    required this.onAccept,
    required this.onDecline,
    required this.onMore,
  });

  final bool adsEnabled;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onMore;

  @override
  State<ConsentBar> createState() => _ConsentBarState();
}

class _ConsentBarState extends State<ConsentBar> {
  late final TapGestureRecognizer _more =
      TapGestureRecognizer()..onTap = () => widget.onMore();

  @override
  void dispose() {
    _more.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;
    final compact = width <= SiteLayout.compactWidth;
    final text = Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text:
                '${widget.adsEnabled ? l10n.consentBodyAds : l10n.consentBody} ',
          ),
          TextSpan(
            text: l10n.consentMore,
            recognizer: _more,
            mouseCursor: SystemMouseCursors.click,
            style: const TextStyle(
              color: AppColors.brand,
              decoration: TextDecoration.underline,
              decorationColor: AppColors.brand,
            ),
          ),
        ],
      ),
      style: const TextStyle(
        fontSize: 15.2,
        height: 1.65,
        color: Color(0xFF334155),
      ),
    );
    Widget button(String label, VoidCallback onPressed) => FilledButton(
      style: SiteLayout.pillButton(minWidth: compact ? 0 : 120),
      onPressed: onPressed,
      child: Text(label),
    );
    final decline = button(l10n.consentDecline, widget.onDecline);
    final accept = button(l10n.consentAccept, widget.onAccept);
    return Semantics(
      container: true,
      label: l10n.consentLabel,
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
          boxShadow: [
            BoxShadow(
              color: Color(0x140F172A),
              blurRadius: 24,
              offset: Offset(0, -8),
            ),
          ],
        ),
        padding: EdgeInsets.symmetric(
          horizontal: SiteLayout.sideOf(width),
          vertical: 14,
        ),
        child: SafeArea(
          top: false,
          child:
              compact
                  ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      text,
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: decline),
                          const SizedBox(width: 10),
                          Expanded(child: accept),
                        ],
                      ),
                    ],
                  )
                  : Row(
                    children: [
                      Expanded(child: text),
                      const SizedBox(width: 24),
                      decline,
                      const SizedBox(width: 10),
                      accept,
                    ],
                  ),
        ),
      ),
    );
  }
}
