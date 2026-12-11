import 'package:trackbatch/core/l10n/app_formats.dart';
import 'package:trackbatch/core/l10n/carrier_names.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/features/bill_import/domain/parcel_entry.dart';
import 'package:trackbatch/features/export/data/export_labels.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/results/widgets/result_texts.dart';

ExportLabels exportLabelsFor(AppLocalizations l10n) => ExportLabels(
  number: l10n.exportColumnNo,
  bill: l10n.exportColumnBill,
  page: l10n.exportColumnPage,
  trackingNumber: l10n.columnTrackingNumber,
  recipient: l10n.columnRecipient,
  carrier: l10n.columnCarrier,
  billLabel: l10n.exportColumnBillLabel,
  status: l10n.exportColumnStatus,
  detail: l10n.exportColumnDetail,
  eventTime: l10n.exportColumnEventTime,
  checkedAt: l10n.exportColumnCheckedAt,
  note: l10n.exportColumnNote,
  removedRow: l10n.exportRemovedRow,
  manualSource: l10n.sourceManualTitle,
  carrierName: l10n.carrierDisplay,
  statusOf: (row) => l10n.rowStatus(row).$1,
  detailOf: l10n.rowDetail,
  noteOf: (row) => _note(l10n, row),
  formatTime: AppFormats.sortable,
);

String _note(AppLocalizations l10n, ResultRow row) {
  final parts = <String>[
    if (row.entry.edited) l10n.exportEditedNumber(row.entry.trackingNumber),
    if (row.duplicateCount > 1) l10n.issueDuplicate(row.duplicateCount),
    for (final issue in row.issues)
      if (!blockingIssues.contains(issue) || row.phase != RowPhase.needsReview)
        l10n.entryIssue(issue, row.entry),
  ];
  return parts.join(' · ');
}
