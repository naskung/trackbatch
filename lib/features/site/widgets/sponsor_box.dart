import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/site/domain/site_info.dart';
import 'package:trackbatch/features/site/widgets/site_layout.dart';

class SponsorBox extends StatelessWidget {
  const SponsorBox({
    super.key,
    required this.sponsor,
    required this.onOpen,
    required this.onClose,
    this.support,
    this.onChat,
    this.tall = false,
  });

  final SponsorInfo sponsor;
  final ValueChanged<Uri> onOpen;
  final VoidCallback onClose;
  final SupportInfo? support;
  final VoidCallback? onChat;
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final image = sponsor.image;
    final link = sponsor.link;
    final tel = support?.tel;
    final phone = support?.phone ?? '';
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(AppRadius.medium),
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
                SiteCloseButton(tooltip: l10n.adClose, onPressed: onClose),
              ],
            ),
            const SizedBox(height: 8),
            if (image != null)
              Semantics(
                link: link != null,
                label: sponsor.title,
                onTap: link == null ? null : () => onOpen(link),
                excludeSemantics: true,
                child: InkWell(
                  onTap: link == null ? null : () => onOpen(link),
                  borderRadius: BorderRadius.circular(AppRadius.small),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.small),
                    child: Image.network(
                      Uri.base.resolve(image).toString(),
                      fit: BoxFit.contain,
                      semanticLabel: sponsor.title,
                      errorBuilder:
                          (context, error, stack) => Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Text(
                              sponsor.title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.brand),
                            ),
                          ),
                    ),
                  ),
                ),
              )
            else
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
