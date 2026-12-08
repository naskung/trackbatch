import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/domain/import_notice.dart';
import 'package:trackbatch/features/bill_import/widgets/notice_texts.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';

class SourceCard extends StatelessWidget {
  const SourceCard({
    super.key,
    required this.source,
    required this.summary,
    required this.maxFileMb,
    required this.onRemove,
    this.mappingPanel,
  });

  final BillSource source;
  final StatusSummary summary;
  final int maxFileMb;
  final VoidCallback onRemove;
  final Widget? mappingPanel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final kindLabel = switch (source.kind) {
      SourceKind.pdf => l10n.sourcePdfLabel(source.pageCount),
      SourceKind.excel => l10n.sourceExcelLabel(source.sheetName ?? ''),
      SourceKind.image => l10n.sourceImageLabel,
    };
    final ocrPages =
        source.kind == SourceKind.pdf ? source.pageImages.length : 0;
    final warnings = <ImportNotice>[...source.notices];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(switch (source.kind) {
                  SourceKind.pdf => Icons.picture_as_pdf_outlined,
                  SourceKind.excel => Icons.table_chart_outlined,
                  SourceKind.image => Icons.photo_outlined,
                }, color: AppColors.brand),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        source.fileName,
                        style: textTheme.titleSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          kindLabel,
                          l10n.resultsCount(summary.total),
                          if (ocrPages > 0) l10n.sourceOcrPages(ocrPages),
                          if (source.skippedRows > 0)
                            l10n.skippedRows(source.skippedRows),
                          if (source.duplicatesSkipped > 0)
                            l10n.duplicatesSkipped(source.duplicatesSkipped),
                        ].join(' · '),
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.removeSourceTooltip,
                  icon: const Icon(Icons.close),
                  onPressed: onRemove,
                ),
              ],
            ),
            for (final notice in warnings)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: AppColors.attention,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        l10n.importNotice(notice, maxFileMb: maxFileMb),
                        style: textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            if (mappingPanel != null) ...[
              const SizedBox(height: AppSpacing.lg),
              mappingPanel!,
            ],
          ],
        ),
      ),
    );
  }
}
