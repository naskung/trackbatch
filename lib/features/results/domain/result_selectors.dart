import '../../../core/carriers/carrier.dart';
import '../../../core/carriers/tracking_key.dart';
import '../../bill_import/bloc/bill_import_state.dart';
import '../../tracking/bloc/tracking_check_state.dart';
import 'result_row.dart';
import 'results_filter.dart';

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

List<TrackingKey> uniqueKeys(
  Iterable<ResultRow> rows, {
  required bool Function(Carrier carrier) trackable,
  bool onlyFailed = false,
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
    keys.add(key);
  }
  return keys.toList();
}
