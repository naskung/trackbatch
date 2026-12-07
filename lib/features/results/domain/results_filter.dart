import 'package:equatable/equatable.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/tracking_number.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';

enum ResultsView { bySource, combined }

class ResultsFilter extends Equatable {
  const ResultsFilter({
    this.query = '',
    this.sourceId,
    this.carrier,
    this.group,
    this.view = ResultsView.bySource,
  });

  final String query;
  final String? sourceId;
  final Carrier? carrier;
  final StatusGroup? group;
  final ResultsView view;

  bool get isActive =>
      query.trim().isNotEmpty ||
      sourceId != null ||
      carrier != null ||
      group != null;

  bool matches(ResultRow row) {
    if (sourceId != null && row.source.id != sourceId) {
      return false;
    }
    if (carrier != null && row.carrier != carrier) {
      return false;
    }
    if (group != null && row.group != group) {
      return false;
    }
    final needle = normalizeTrackingNumber(query);
    if (needle.isNotEmpty && !row.entry.trackingNumber.contains(needle)) {
      return false;
    }
    return true;
  }

  ResultsFilter copyWith({
    String? query,
    String? Function()? sourceId,
    Carrier? Function()? carrier,
    StatusGroup? Function()? group,
    ResultsView? view,
  }) => ResultsFilter(
    query: query ?? this.query,
    sourceId: sourceId == null ? this.sourceId : sourceId(),
    carrier: carrier == null ? this.carrier : carrier(),
    group: group == null ? this.group : group(),
    view: view ?? this.view,
  );

  @override
  List<Object?> get props => [query, sourceId, carrier, group, view];
}
