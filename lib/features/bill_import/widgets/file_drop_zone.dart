import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/shared/widgets/atoms/app_button.dart';
import 'package:trackbatch/shared/widgets/atoms/loading_indicator.dart';

class FileDropZone extends StatelessWidget {
  const FileDropZone({
    super.key,
    required this.hovering,
    required this.onPick,
    this.onTakePhoto,
    required this.compact,
    required this.readingCount,
  });

  final Stream<bool> hovering;
  final VoidCallback onPick;
  final VoidCallback? onTakePhoto;
  final bool compact;
  final int readingCount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return StreamBuilder<bool>(
      stream: hovering,
      initialData: false,
      builder: (context, snapshot) {
        final active = snapshot.data ?? false;
        final icon = Icon(
          active ? Icons.file_download_outlined : Icons.upload_file_outlined,
          size: compact ? 28 : 40,
          color: AppColors.brand,
        );
        final texts = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment:
              compact ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            Text(
              active ? l10n.dropZoneActive : l10n.dropZoneTitle,
              style: compact ? textTheme.titleSmall : textTheme.titleMedium,
              textAlign: compact ? TextAlign.start : TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.dropZoneSubtitle,
              style: textTheme.bodySmall,
              textAlign: compact ? TextAlign.start : TextAlign.center,
            ),
          ],
        );
        final onTakePhoto = this.onTakePhoto;
        final button = Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.center,
          children: [
            AppButton(
              label: compact ? l10n.addMoreFilesButton : l10n.pickFilesButton,
              icon: Icons.add,
              onPressed: onPick,
            ),
            if (onTakePhoto != null)
              AppButton(
                label: l10n.takePhotoButton,
                icon: Icons.photo_camera_outlined,
                variant: AppButtonVariant.secondary,
                onPressed: onTakePhoto,
              ),
          ],
        );
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: active ? AppColors.brandSoft : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.medium),
            border: Border.all(
              color: active ? AppColors.brand : AppColors.border,
              width: active ? 2 : 1,
            ),
          ),
          padding: EdgeInsets.all(compact ? AppSpacing.lg : AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (compact)
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.lg,
                  runSpacing: AppSpacing.md,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        icon,
                        const SizedBox(width: AppSpacing.md),
                        Flexible(child: texts),
                      ],
                    ),
                    button,
                  ],
                )
              else ...[
                icon,
                const SizedBox(height: AppSpacing.md),
                texts,
                const SizedBox(height: AppSpacing.lg),
                Center(child: button),
              ],
              if (readingCount > 0) ...[
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: LoadingIndicator(
                    label: l10n.readingFiles(readingCount),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment:
                    compact
                        ? MainAxisAlignment.start
                        : MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.lock_outline,
                    size: 14,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(l10n.privacyNote, style: textTheme.bodySmall),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
