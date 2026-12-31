import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_motion.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/shared/widgets/atoms/app_button.dart';
import 'package:trackbatch/shared/widgets/atoms/change_motion.dart';
import 'package:trackbatch/shared/widgets/atoms/loading_indicator.dart';
import 'package:trackbatch/shared/widgets/atoms/reveal.dart';
import 'package:trackbatch/shared/widgets/atoms/smooth_size.dart';
import 'package:trackbatch/shared/widgets/composites/file_type_stack.dart';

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
        final files = FileTypeStack(
          cardWidth: compact ? 26 : 54,
          spread: active,
          scanning: readingCount > 0,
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
          duration:
              AppMotion.still(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: active ? AppColors.brandSoft : AppColors.surface,
            gradient:
                compact || active
                    ? null
                    : const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.dropZoneTop, AppColors.dropZoneBottom],
                    ),
            borderRadius: BorderRadius.circular(AppRadius.medium),
            border: Border.all(
              color: active ? AppColors.brand : AppColors.border,
              width: active ? 2 : 1,
            ),
          ),
          padding: EdgeInsets.all(compact ? AppSpacing.lg : AppSpacing.xl),
          child: SmoothSize(
            child: ChangeMotion(
              value: compact,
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
                            files,
                            const SizedBox(width: AppSpacing.sm),
                            Flexible(child: texts),
                          ],
                        ),
                        button,
                      ],
                    )
                  else ...[
                    Center(child: files),
                    const SizedBox(height: AppSpacing.sm),
                    texts,
                    const SizedBox(height: AppSpacing.lg),
                    Center(child: button),
                  ],
                  if (readingCount > 0) ...[
                    const SizedBox(height: AppSpacing.md),
                    Reveal(
                      child: Center(
                        child: LoadingIndicator(
                          label: l10n.readingFiles(readingCount),
                        ),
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
                        child: Text(
                          l10n.privacyNote,
                          style: textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
