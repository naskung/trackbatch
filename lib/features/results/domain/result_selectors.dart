import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/features/bill_import/bloc/bill_import_state.dart';
import 'package:trackbatch/features/results/domain/result_page.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/results/domain/results_filter.dart';
import 'package:trackbatch/features/tracking/bloc/tracking_check_state.dart';

List<ResultRow> buildResultRows(
  BillImportState imports,
  TrackingCheckState tracking,
) {
  final sources = {for (final source in imports.sources) source.id: source};
  final keyCounts = <TrackingKey, int>{};
  for (final entry in imports.entries) {
    final key = entry.trackingKey;
    if (key != null) {
      keyCounts.update(key, (count) => count + 1, ifAbsent: () => 1);
    }
  }
  return [
    for (final entry in imports.entries)
      if (sources[entry.sourceId] case final source?)
        ResultRow(
          entry: entry,
          source: source,
          record: tracking.recordOf(entry.trackingKey),
          duplicateCount: keyCounts[entry.trackingKey] ?? 1,
        ),
  ];
}

List<ResultRow> filterRows(List<ResultRow> rows, ResultsFilter filter) => [
  for (final row in rows)
    if (filter.matches(row)) row,
];

({String group, int page})? pageOfEntry(
  List<ResultRow> rows,
  ResultsFilter filter,
  String entryId,
) {
  final counts = <String, int>{};
  for (final row in filterRows(rows, filter)) {
    final group = filter.groupOf(row);
    final before = counts[group] ?? 0;
    if (row.entry.id == entryId) {
      return (group: group, page: before ~/ ResultPage.defaultSize);
    }
    counts[group] = before + 1;
  }
  return null;
}

List<TrackingKey> uniqueKeys(
  Iterable<ResultRow> rows, {
  required bool Function(Carrier carrier) trackable,
  bool onlyFailed = false,
  bool onlyPending = false,
}) {
  final keys = <TrackingKey>{};
  for (final row in rows) {
    final key = row.key;
    if (key == null || !trackable(key.carrier)) {
      continue;
    }
    if (onlyFailed && row.phase != RowPhase.failed) {
      continue;
    }
    if (onlyPending && !row.pending) {
      continue;
    }
    keys.add(key);
  }
  return keys.toList();
}
