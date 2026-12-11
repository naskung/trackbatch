import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/site/domain/site_info.dart';
import 'package:trackbatch/features/site/widgets/site_layout.dart';

class GoogleAdBox extends StatelessWidget {
  const GoogleAdBox({
    super.key,
    required this.size,
    required this.frame,
    required this.onClose,
  });

  static const padding = 8.0;

  final AdBoxSize size;
  final Widget frame;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final width = size.width + padding * 2 + 2;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < width) {
          return const SizedBox.shrink();
        }
        return Semantics(
          container: true,
          explicitChildNodes: true,
          child: Container(
            width: width,
            padding: const EdgeInsets.all(padding),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(AppRadius.small),
              boxShadow: SiteLayout.shadow,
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
                const SizedBox(height: 6),
                Center(
                  child: SizedBox(
                    width: size.width.toDouble(),
                    height: size.height.toDouble(),
                    child: frame,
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
