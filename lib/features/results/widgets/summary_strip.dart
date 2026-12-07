import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';

class SummaryStrip extends StatelessWidget {
  const SummaryStrip({super.key, required this.summary});

  final StatusSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = [
      (l10n.summaryTotal, summary.total, AppColors.ink, AppColors.neutralSoft),
      (
        l10n.summaryDelivered,
        summary.delivered,
        AppColors.delivered,
        AppColors.deliveredSoft,
      ),
      (
        l10n.summaryInTransit,
        summary.inTransit,
        AppColors.transit,
        AppColors.transitSoft,
      ),
      (
        l10n.summaryNeedsAttention,
        summary.needsReview,
        AppColors.attention,
        AppColors.attentionSoft,
      ),
      (
        l10n.summaryNotChecked,
        summary.notChecked,
        AppColors.muted,
        AppColors.neutralSoft,
      ),
    ];
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final (label, count, color, background) in items)
          Semantics(
            label: '$label $count',
            excludeSemantics: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(AppRadius.small),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs + 2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$count',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: color,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs + 2),
                    Text(label, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
