import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/features/bill_import/domain/parcel_entry.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/tracking/domain/shipment_status.dart';
import 'package:trackbatch/shared/widgets/atoms/status_badge.dart';

extension ResultTexts on AppLocalizations {
  String shipmentStatus(ShipmentStatus status) => switch (status) {
    ShipmentStatus.infoReceived => statusInfoReceived,
    ShipmentStatus.inTransit => statusInTransit,
    ShipmentStatus.outForDelivery => statusOutForDelivery,
    ShipmentStatus.awaitingPickup => statusAwaitingPickup,
    ShipmentStatus.delivered => statusDelivered,
    ShipmentStatus.deliveryFailed => statusDeliveryFailed,
    ShipmentStatus.returning => statusReturning,
    ShipmentStatus.exception => statusException,
    ShipmentStatus.expired => statusExpired,
    ShipmentStatus.notFound => statusNotFound,
    ShipmentStatus.unknown => statusUnknown,
  };

  String trackingError(String? code) => switch (code) {
    TrackingErrorCode.invalidNumber => errorInvalidNumber,
    TrackingErrorCode.unsupportedCarrier => errorUnsupportedCarrier,
    TrackingErrorCode.carrierNotDetected => errorCarrierNotDetected,
    TrackingErrorCode.notConfigured => errorNotConfigured,
    TrackingErrorCode.quotaExceeded => errorQuotaExceeded,
    TrackingErrorCode.creditsRequired => errorCreditsRequired,
    TrackingErrorCode.providerUnavailable => errorProviderUnavailable,
    TrackingErrorCode.providerRejected => errorProviderRejected,
    TrackingErrorCode.providerRateLimited => errorProviderRateLimited,
    TrackingErrorCode.providerPending => errorProviderPending,
    TrackingErrorCode.timeout => errorTimeout,
    TrackingErrorCode.network => errorNetwork,
    TrackingErrorCode.rateLimited => errorRateLimited,
    _ => errorUnknown,
  };

  String entryIssue(EntryIssue issue, ParcelEntry entry) => switch (issue) {
    EntryIssue.invalidNumber => issueInvalidNumber,
    EntryIssue.precisionLost => issuePrecisionLost,
    EntryIssue.carrierMismatch => issueCarrierMismatch(
      entry.carrierLabel ?? '',
    ),
    EntryIssue.leadingZerosMaybeLost => issueLeadingZerosMaybeLost,
    EntryIssue.photoUncertain => issuePhotoUncertain,
  };

  String groupLabel(StatusGroup group) => switch (group) {
    StatusGroup.delivered => summaryDelivered,
    StatusGroup.inTransit => summaryInTransit,
    StatusGroup.needsReview => summaryNeedsAttention,
    StatusGroup.notChecked => summaryNotChecked,
  };

  BadgeTone groupTone(StatusGroup group) => switch (group) {
    StatusGroup.delivered => BadgeTone.success,
    StatusGroup.inTransit => BadgeTone.info,
    StatusGroup.needsReview => BadgeTone.warning,
    StatusGroup.notChecked => BadgeTone.neutral,
  };

  (String, BadgeTone) rowStatus(ResultRow row) {
    switch (row.phase) {
      case RowPhase.needsReview:
        return (statusNeedsReview, BadgeTone.warning);
      case RowPhase.notChecked:
        return (statusNotChecked, BadgeTone.neutral);
      case RowPhase.checking:
        return (statusChecking, BadgeTone.progress);
      case RowPhase.waiting:
        return (statusWaiting, BadgeTone.progress);
      case RowPhase.failed:
        return row.noDataYet
            ? (statusNoDataYet, BadgeTone.warning)
            : (statusCheckFailed, BadgeTone.danger);
      case RowPhase.tracked:
        final status = row.status ?? ShipmentStatus.unknown;
        final tone = switch (status) {
          ShipmentStatus.delivered => BadgeTone.success,
          ShipmentStatus.deliveryFailed ||
          ShipmentStatus.returning ||
          ShipmentStatus.exception => BadgeTone.danger,
          ShipmentStatus.expired ||
          ShipmentStatus.notFound ||
          ShipmentStatus.unknown => BadgeTone.warning,
          _ => BadgeTone.info,
        };
        return (shipmentStatus(status), tone);
    }
  }

  String rowDetail(ResultRow row) {
    switch (row.phase) {
      case RowPhase.needsReview:
        final blocking = row.issues.where(blockingIssues.contains);
        final issue = blocking.isNotEmpty ? blocking.first : row.issues.first;
        return entryIssue(issue, row.entry);
      case RowPhase.failed:
        return trackingError(row.record?.errorCode);
      case RowPhase.tracked:
        final event = row.latestEvent;
        if (event == null) {
          return row.result?.statusText ?? '';
        }
        return event.location.isEmpty
            ? event.description
            : '${event.description} · ${event.location}';
      case RowPhase.notChecked:
        return row.issues.contains(EntryIssue.photoUncertain)
            ? issuePhotoUncertain
            : '';
      case RowPhase.waiting:
        return waitingDetail;
      case RowPhase.checking:
        return '';
    }
  }

  String rowOrigin(ResultRow row) {
    final page = row.entry.page;
    final excelRow = row.entry.row;
    if (page != null) {
      return originPdfPage(page);
    }
    if (excelRow != null) {
      return originExcelRow(excelRow + 1);
    }
    return '';
  }
}
