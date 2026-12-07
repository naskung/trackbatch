import 'package:flutter/material.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/shared/widgets/atoms/app_button.dart';

enum ErrorBoxTone { error, warning, info }

class ErrorBox extends StatelessWidget {
  const ErrorBox({
    super.key,
    required this.message,
    this.details = const [],
    this.tone = ErrorBoxTone.error,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
    this.dismissTooltip,
  });

  final String message;
  final List<String> details;
  final ErrorBoxTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;
  final String? dismissTooltip;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, icon) = switch (tone) {
      ErrorBoxTone.error => (
        AppColors.dangerSoft,
        AppColors.danger,
        Icons.error_outline,
      ),
      ErrorBoxTone.warning => (
        AppColors.attentionSoft,
        AppColors.attention,
        Icons.warning_amber_rounded,
      ),
      ErrorBoxTone.info => (
        AppColors.brandSoft,
        AppColors.brandDark,
        Icons.info_outline,
      ),
    };
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.small),
          border: Border.all(color: foreground.withValues(alpha: 0.25)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: foreground, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    for (final detail in details)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: Text(detail, style: textTheme.bodySmall),
                      ),
                    if (actionLabel != null && onAction != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: AppButton(
                          label: actionLabel!,
                          variant: AppButtonVariant.secondary,
                          onPressed: onAction,
                        ),
                      ),
                  ],
                ),
              ),
              if (onDismiss != null)
                IconButton(
                  tooltip: dismissTooltip,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: onDismiss,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
