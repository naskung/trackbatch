import 'package:flutter/material.dart';
import 'package:trackbatch/core/theme/app_theme.dart';

enum AppButtonVariant { primary, secondary, text, danger }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.busy = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool busy;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final action = busy ? null : onPressed;
    final foreground = switch (variant) {
      AppButtonVariant.primary => Colors.white,
      AppButtonVariant.danger => AppColors.danger,
      _ => AppColors.brand,
    };
    final Widget? leading =
        busy
            ? SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color:
                    variant == AppButtonVariant.primary
                        ? Colors.white
                        : foreground,
              ),
            )
            : (icon == null ? null : Icon(icon, size: 18));
    final text = Text(label, overflow: TextOverflow.ellipsis);
    final Widget button = switch (variant) {
      AppButtonVariant.primary =>
        leading == null
            ? FilledButton(onPressed: action, child: text)
            : FilledButton.icon(onPressed: action, icon: leading, label: text),
      AppButtonVariant.secondary =>
        leading == null
            ? OutlinedButton(onPressed: action, child: text)
            : OutlinedButton.icon(
              onPressed: action,
              icon: leading,
              label: text,
            ),
      AppButtonVariant.text || AppButtonVariant.danger =>
        leading == null
            ? TextButton(
              onPressed: action,
              style: TextButton.styleFrom(foregroundColor: foreground),
              child: text,
            )
            : TextButton.icon(
              onPressed: action,
              style: TextButton.styleFrom(foregroundColor: foreground),
              icon: leading,
              label: text,
            ),
    };
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
