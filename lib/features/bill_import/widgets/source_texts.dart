import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';

extension SourceTexts on AppLocalizations {
  String sourceTitle(BillSource source) =>
      source.kind == SourceKind.manual ? sourceManualTitle : source.fileName;

  String sourceName(BillSource source) {
    final sheet = source.sheetName;
    return sheet == null
        ? sourceTitle(source)
        : '${sourceTitle(source)} · $sheet';
  }

  String sourceKindLabel(BillSource source) => switch (source.kind) {
    SourceKind.pdf => sourcePdfLabel(source.pageCount),
    SourceKind.excel => sourceExcelLabel(source.sheetName ?? ''),
    SourceKind.image => sourceImageLabel,
    SourceKind.manual => sourceManualLabel,
  };
}

IconData sourceIcon(SourceKind kind) => switch (kind) {
  SourceKind.pdf => Icons.picture_as_pdf_outlined,
  SourceKind.excel => Icons.table_chart_outlined,
  SourceKind.image => Icons.photo_outlined,
  SourceKind.manual => Icons.keyboard_outlined,
};
