import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/bill_import/domain/import_notice.dart';
import 'package:trackbatch/features/bill_import/widgets/notice_texts.dart';
import 'package:trackbatch/shared/widgets/atoms/reveal.dart';
import 'package:trackbatch/shared/widgets/atoms/smooth_size.dart';
import 'package:trackbatch/shared/widgets/composites/error_box.dart';

class ImportNoticesPanel extends StatelessWidget {
  const ImportNoticesPanel({
    super.key,
    required this.notices,
    required this.maxFileMb,
    required this.onDismiss,
  });

  final List<ImportNotice> notices;
  final int maxFileMb;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    if (notices.isEmpty) {
      return const SmoothSize(child: SizedBox(width: double.infinity));
    }
    final l10n = context.l10n;
    final messages = [
      for (final notice in notices)
        l10n.importNotice(notice, maxFileMb: maxFileMb),
    ];
    return SmoothSize(
      child: Reveal(
        key: ValueKey(Object.hashAll(notices)),
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: ErrorBox(
            tone: ErrorBoxTone.warning,
            message: messages.first,
            details: messages.skip(1).toList(),
            onDismiss: onDismiss,
            dismissTooltip: l10n.closeButton,
          ),
        ),
      ),
    );
  }
}
