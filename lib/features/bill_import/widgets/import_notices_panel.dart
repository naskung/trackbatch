import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/bill_import/domain/import_notice.dart';
import 'package:trackbatch/features/bill_import/widgets/notice_texts.dart';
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
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final messages = [
      for (final notice in notices)
        l10n.importNotice(notice, maxFileMb: maxFileMb),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: ErrorBox(
        tone: ErrorBoxTone.warning,
        message: messages.first,
        details: messages.skip(1).toList(),
        onDismiss: onDismiss,
        dismissTooltip: l10n.closeButton,
      ),
    );
  }
}
