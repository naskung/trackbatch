import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/results/widgets/result_texts.dart';
import 'package:trackbatch/shared/widgets/atoms/status_badge.dart';

class SummaryStrip extends StatelessWidget {
  const SummaryStrip({super.key, required this.summary});

  final StatusSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final counts = {
      StatusGroup.delivered: summary.delivered,
      StatusGroup.inTransit: summary.inTransit,
      StatusGroup.needsReview: summary.needsReview,
      StatusGroup.notChecked: summary.notChecked,
    };
    final items = [
      (
        l10n.summaryTotal,
        summary.total,
        null,
        (AppColors.neutralSoft, AppColors.ink),
      ),
      for (final MapEntry(key: group, value: count) in counts.entries)
        (
          l10n.groupLabel(group),
          count,
          StatusBadge.iconFor(l10n.groupTone(group)),
          StatusBadge.colorsFor(l10n.groupTone(group)),
        ),
    ];
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final (label, count, icon, (background, color)) in items)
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
                    if (icon != null) ...[
                      Icon(icon, size: 18, color: color),
                      const SizedBox(width: AppSpacing.xs + 2),
                    ],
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
