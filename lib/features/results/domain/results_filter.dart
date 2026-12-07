import 'package:equatable/equatable.dart';

import '../../../core/carriers/carrier.dart';
import '../../../core/carriers/tracking_number.dart';
import 'result_row.dart';

enum ResultsView { bySource, combined }

enum CarrierFilter { all, flash, thailandPost, other }

class ResultsFilter extends Equatable {
  const ResultsFilter({
    this.query = '',
    this.sourceId,
    this.carrier = CarrierFilter.all,
    this.group,
    this.view = ResultsView.bySource,
  });

  final String query;
  final String? sourceId;
  final CarrierFilter carrier;
  final StatusGroup? group;
  final ResultsView view;

  bool get isActive =>
      query.trim().isNotEmpty ||
      sourceId != null ||
      carrier != CarrierFilter.all ||
      group != null;

  bool matches(ResultRow row) {
    if (sourceId != null && row.source.id != sourceId) {
      return false;
    }
    final rowCarrier = row.entry.carrier;
    final carrierMatches = switch (carrier) {
      CarrierFilter.all => true,
      CarrierFilter.flash => rowCarrier == Carrier.flash,
      CarrierFilter.thailandPost => rowCarrier == Carrier.thailandPost,
      CarrierFilter.other => rowCarrier == null,
    };
    if (!carrierMatches) {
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
    CarrierFilter? carrier,
    StatusGroup? Function()? group,
    ResultsView? view,
  }) => ResultsFilter(
    query: query ?? this.query,
    sourceId: sourceId == null ? this.sourceId : sourceId(),
    carrier: carrier ?? this.carrier,
    group: group == null ? this.group : group(),
    view: view ?? this.view,
  );

  @override
  List<Object?> get props => [query, sourceId, carrier, group, view];
}
