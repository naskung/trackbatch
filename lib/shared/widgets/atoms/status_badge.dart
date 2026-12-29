import 'package:flutter/material.dart';
import 'package:trackbatch/core/theme/app_theme.dart';

enum BadgeTone { success, info, warning, danger, neutral, progress }

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, required this.tone});

  final String label;
  final BadgeTone tone;

  static (Color, Color) colorsFor(BadgeTone tone) => switch (tone) {
    BadgeTone.success => (AppColors.deliveredSoft, AppColors.delivered),
    BadgeTone.info => (AppColors.transitSoft, AppColors.transit),
    BadgeTone.warning => (AppColors.attentionSoft, AppColors.attention),
    BadgeTone.danger => (AppColors.dangerSoft, AppColors.danger),
    BadgeTone.neutral => (AppColors.neutralSoft, AppColors.muted),
    BadgeTone.progress => (AppColors.brandSoft, AppColors.brandDark),
  };

  static IconData iconFor(BadgeTone tone) => switch (tone) {
    BadgeTone.success => Icons.check_circle_rounded,
    BadgeTone.info => Icons.local_shipping_outlined,
    BadgeTone.warning => Icons.error_outline_rounded,
    BadgeTone.danger => Icons.cancel_outlined,
    BadgeTone.neutral => Icons.schedule_rounded,
    BadgeTone.progress => Icons.sync_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = colorsFor(tone);
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 2,
            vertical: 3,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (tone == BadgeTone.progress)
                SizedBox.square(
                  dimension: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.6,
                    color: foreground,
                  ),
                )
              else
                Icon(iconFor(tone), size: 16, color: foreground),
              const SizedBox(width: AppSpacing.xs + 2),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
