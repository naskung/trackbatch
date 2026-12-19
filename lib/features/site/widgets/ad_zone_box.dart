import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/site/domain/site_info.dart';
import 'package:trackbatch/features/site/widgets/site_layout.dart';

class AdZoneBox extends StatefulWidget {
  const AdZoneBox({
    super.key,
    required this.zone,
    required this.onOpen,
    required this.onClose,
    this.support,
    this.onChat,
    this.tall = false,
    this.raised = false,
    this.maxImageHeight = double.infinity,
  });

  static const rotateEvery = Duration(seconds: 7);

  final ZoneInfo zone;
  final ValueChanged<Uri> onOpen;
  final VoidCallback onClose;
  final SupportInfo? support;
  final VoidCallback? onChat;
  final bool tall;
  final bool raised;
  final double maxImageHeight;

  @override
  State<AdZoneBox> createState() => _AdZoneBoxState();
}

class _AdZoneBoxState extends State<AdZoneBox> {
  Timer? _timer;
  int _index = 0;
  bool _hovering = false;
  bool _focused = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _schedule();
  }

  @override
  void didUpdateWidget(AdZoneBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_index >= widget.zone.items.length) {
      _index = 0;
    }
    if (oldWidget.zone.items.length != widget.zone.items.length) {
      _schedule();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = null;
    if (widget.zone.items.length < 2 ||
        MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    _timer = Timer.periodic(AdZoneBox.rotateEvery, (_) {
      if (mounted && !_hovering && !_focused) {
        setState(() => _index = (_index + 1) % widget.zone.items.length);
      }
    });
  }

  void _show(int index) {
    setState(() => _index = index);
    _schedule();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = widget.zone.items;
    final onOpen = widget.onOpen;
    final tall = widget.tall;
    final onChat = widget.onChat;
    final tel = widget.support?.tel;
    final phone = widget.support?.phone ?? '';
    return MouseRegion(
      onEnter: (_) => _hovering = true,
      onExit: (_) => _hovering = false,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (focused) => _focused = focused,
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          child: Container(
            padding: EdgeInsets.all(widget.raised ? 8 : 10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(
                widget.raised ? AppRadius.small : AppRadius.medium,
              ),
              boxShadow: widget.raised ? SiteLayout.shadow : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      l10n.adLabel.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: AppColors.muted,
                      ),
                    ),
                    const Spacer(),
                    SiteCloseButton(
                      tooltip: l10n.adClose,
                      onPressed: widget.onClose,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (items.isNotEmpty) ...[
                  IndexedStack(
                    index: _index,
                    alignment: Alignment.center,
                    children: [
                      for (final item in items)
                        _Slide(
                          ad: item,
                          maxHeight: widget.maxImageHeight,
                          onOpen: onOpen,
                        ),
                    ],
                  ),
                  if (items.length > 1)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var index = 0; index < items.length; index++)
                          _Dot(
                            label: l10n.adShowSlide(index + 1),
                            current: index == _index,
                            onTap: () => _show(index),
                          ),
                      ],
                    ),
                ] else
                  CustomPaint(
                    painter: const _DashedBorder(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: tall ? 420 : 0),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 18,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.sponsorEmptyTitle,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 16.8,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l10n.sponsorEmptyBody,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 14.7,
                                color: AppColors.muted,
                              ),
                            ),
                            if (phone.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Semantics(
                                link: tel != null,
                                child: InkWell(
                                  onTap: tel == null ? null : () => onOpen(tel),
                                  child: Text(
                                    l10n.sponsorCall(phone),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14.7,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.brand,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            if (onChat case final chat?) ...[
                              const SizedBox(height: 8),
                              OutlinedButton(
                                onPressed: chat,
                                style: OutlinedButton.styleFrom(
                                  shape: SiteLayout.pill,
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                ),
                                child: Text(l10n.chatOpen),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({
    required this.ad,
    required this.maxHeight,
    required this.onOpen,
  });

  final SponsorInfo ad;
  final double maxHeight;
  final ValueChanged<Uri> onOpen;

  @override
  Widget build(BuildContext context) {
    final link = ad.link;
    return Semantics(
      link: link != null,
      label: ad.title,
      onTap: link == null ? null : () => onOpen(link),
      excludeSemantics: true,
      child: InkWell(
        onTap: link == null ? null : () => onOpen(link),
        borderRadius: BorderRadius.circular(AppRadius.small),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.small),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Image.network(
              Uri.base.resolve(ad.image ?? '').toString(),
              fit: BoxFit.contain,
              semanticLabel: ad.title,
              errorBuilder:
                  (context, error, stack) => Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      ad.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.brand),
                    ),
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.label, required this.current, required this.onTap});

  final String label;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: current,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 14,
          child: SizedBox(
            width: 24,
            height: 24,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: current ? 18 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: current ? AppColors.brand : AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder();

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = AppColors.border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2;
    final shape =
        Path()..addRRect(
          RRect.fromRectAndRadius(
            Offset.zero & size,
            const Radius.circular(AppRadius.small),
          ),
        );
    final dashed = Path();
    for (final PathMetric metric in shape.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += 10) {
        dashed.addPath(metric.extractPath(start, start + 6), Offset.zero);
      }
    }
    canvas.drawPath(dashed, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
