import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:trackbatch/core/theme/app_theme.dart';

class BackToTopButton extends StatelessWidget {
  const BackToTopButton({
    super.key,
    required this.visible,
    required this.label,
    required this.onPressed,
    this.compact = false,
  });

  final ValueListenable<bool> visible;
  final String label;
  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return ValueListenableBuilder<bool>(
      valueListenable: visible,
      builder:
          (context, shown, child) => AnimatedSwitcher(
            duration: still ? Duration.zero : const Duration(milliseconds: 160),
            child: shown ? child : const SizedBox.shrink(),
          ),
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Semantics(
          container: true,
          button: true,
          label: label,
          onTap: onPressed,
          excludeSemantics: true,
          child: Material(
            color: AppColors.surface,
            shape: const StadiumBorder(
              side: BorderSide(color: AppColors.border),
            ),
            elevation: 4,
            shadowColor: const Color(0x590F172A),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: onPressed,
              child: SizedBox(
                height: compact ? 52 : 48,
                width: compact ? 52 : null,
                child:
                    compact
                        ? const Icon(Icons.arrow_upward, color: AppColors.brand)
                        : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.arrow_upward,
                                size: 20,
                                color: AppColors.brand,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                label,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
