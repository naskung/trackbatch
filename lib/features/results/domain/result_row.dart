import 'package:equatable/equatable.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/domain/parcel_entry.dart';
import 'package:trackbatch/features/tracking/bloc/tracking_check_state.dart';
import 'package:trackbatch/features/tracking/domain/shipment_status.dart';
import 'package:trackbatch/features/tracking/domain/tracking_result.dart';

enum StatusGroup { delivered, inTransit, needsReview, notChecked }

enum RowPhase { needsReview, notChecked, checking, waiting, failed, tracked }

class ResultRow extends Equatable {
  ResultRow({
    required this.entry,
    required this.source,
    required this.record,
    required this.duplicateCount,
  }) : issues = entry.issues,
       key = entry.trackingKey;

  final ParcelEntry entry;
  final BillSource source;
  final TrackingRecord? record;
  final int duplicateCount;
  final List<EntryIssue> issues;
  final TrackingKey? key;

  bool get checkable => key != null;

  Carrier get carrier {
    final detected = result?.detectedCarrier;
    return entry.carrier == Carrier.other && detected != null
        ? detected
        : entry.carrier;
  }

  TrackingResult? get result => record?.result;

  TrackingEvent? get latestEvent => result?.latestEvent;

  RowPhase get phase {
    if (!checkable) {
      return RowPhase.needsReview;
    }
    return switch (record?.phase) {
      null => RowPhase.notChecked,
      TrackingPhase.checking => RowPhase.checking,
      TrackingPhase.waiting => RowPhase.waiting,
      TrackingPhase.failed => RowPhase.failed,
      TrackingPhase.done => RowPhase.tracked,
    };
  }

  bool get pending => phase == RowPhase.notChecked || phase == RowPhase.failed;

  bool get noDataYet =>
      phase == RowPhase.failed &&
      record?.errorCode == TrackingErrorCode.providerPending;

  bool get carrierNotFound =>
      phase == RowPhase.tracked && result?.status == ShipmentStatus.notFound;

  bool get needsCarrierChoice {
    if (!checkable) {
      return false;
    }
    if (carrier == Carrier.other || carrierNotFound || noDataYet) {
      return true;
    }
    return phase == RowPhase.failed &&
        record?.errorCode == TrackingErrorCode.unsupportedCarrier;
  }

  ShipmentStatus? get status =>
      phase == RowPhase.tracked ? result?.status : null;

  StatusGroup get group {
    switch (phase) {
      case RowPhase.needsReview:
      case RowPhase.failed:
        return StatusGroup.needsReview;
      case RowPhase.notChecked:
      case RowPhase.checking:
      case RowPhase.waiting:
        return StatusGroup.notChecked;
      case RowPhase.tracked:
        final status = this.status ?? ShipmentStatus.unknown;
        if (status == ShipmentStatus.delivered) {
          return StatusGroup.delivered;
        }
        return status.isMoving
            ? StatusGroup.inTransit
            : StatusGroup.needsReview;
    }
  }

  @override
  List<Object?> get props => [entry, source, record, duplicateCount];
}

class StatusSummary extends Equatable {
  const StatusSummary({
    this.total = 0,
    this.delivered = 0,
    this.inTransit = 0,
    this.needsReview = 0,
    this.notChecked = 0,
  });

  factory StatusSummary.of(Iterable<ResultRow> rows) {
    var total = 0;
    final counts = {for (final group in StatusGroup.values) group: 0};
    for (final row in rows) {
      total++;
      counts[row.group] = counts[row.group]! + 1;
    }
    return StatusSummary(
      total: total,
      delivered: counts[StatusGroup.delivered]!,
      inTransit: counts[StatusGroup.inTransit]!,
      needsReview: counts[StatusGroup.needsReview]!,
      notChecked: counts[StatusGroup.notChecked]!,
    );
  }

  final int total;
  final int delivered;
  final int inTransit;
  final int needsReview;
  final int notChecked;

  int countOf(StatusGroup group) => switch (group) {
    StatusGroup.delivered => delivered,
    StatusGroup.inTransit => inTransit,
    StatusGroup.needsReview => needsReview,
    StatusGroup.notChecked => notChecked,
  };

  @override
  List<Object?> get props => [
    total,
    delivered,
    inTransit,
    needsReview,
    notChecked,
  ];
}
