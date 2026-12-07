import 'package:equatable/equatable.dart';

import '../../../core/carriers/carrier.dart';
import '../../../core/carriers/carrier_catalog.dart';
import '../../../core/carriers/tracking_key.dart';
import 'parsed_parcel.dart';

enum EntryIssue {
  unknownCarrier,
  unsupportedCarrier,
  invalidNumber,
  precisionLost,
  carrierMismatch,
  leadingZerosMaybeLost,
}

const blockingIssues = {
  EntryIssue.unknownCarrier,
  EntryIssue.unsupportedCarrier,
  EntryIssue.invalidNumber,
  EntryIssue.precisionLost,
};

class ParcelEntry extends Equatable {
  const ParcelEntry({
    required this.id,
    required this.sourceId,
    required this.trackingNumber,
    required this.originalText,
    this.carrier,
    this.carrierLabel,
    this.page,
    this.row,
    this.flags = const {},
    this.edited = false,
  });

  factory ParcelEntry.fromParsed(
    ParsedParcel parcel, {
    required String id,
    required String sourceId,
  }) => ParcelEntry(
    id: id,
    sourceId: sourceId,
    trackingNumber: parcel.trackingNumber,
    originalText: parcel.originalText,
    carrier: parcel.carrier,
    carrierLabel: parcel.carrierLabel,
    page: parcel.page,
    row: parcel.row,
    flags: parcel.flags,
  );

  final String id;
  final String sourceId;
  final String trackingNumber;
  final String originalText;
  final Carrier? carrier;
  final String? carrierLabel;
  final int? page;
  final int? row;
  final Set<EntryFlag> flags;
  final bool edited;

  List<EntryIssue> get issues {
    final carrier = this.carrier;
    return [
      if (carrier == null && carrierLabel == null) EntryIssue.unknownCarrier,
      if (carrier == null && carrierLabel != null)
        EntryIssue.unsupportedCarrier,
      if (carrier != null &&
          !CarrierCatalog.of(carrier).accepts(trackingNumber))
        EntryIssue.invalidNumber,
      if (flags.contains(EntryFlag.precisionLost)) EntryIssue.precisionLost,
      if (flags.contains(EntryFlag.labelMismatch)) EntryIssue.carrierMismatch,
      if (flags.contains(EntryFlag.leadingZerosMaybeLost))
        EntryIssue.leadingZerosMaybeLost,
    ];
  }

  bool get isCheckable => !issues.any(blockingIssues.contains);

  TrackingKey? get trackingKey {
    final carrier = this.carrier;
    if (carrier == null || !isCheckable) {
      return null;
    }
    return TrackingKey(carrier, trackingNumber);
  }

  ParcelEntry corrected({
    required String trackingNumber,
    required Carrier? carrier,
  }) => ParcelEntry(
    id: id,
    sourceId: sourceId,
    trackingNumber: trackingNumber,
    originalText: originalText,
    carrier: carrier,
    carrierLabel: carrierLabel,
    page: page,
    row: row,
    flags: const {},
    edited: true,
  );

  @override
  List<Object?> get props => [
    id,
    sourceId,
    trackingNumber,
    originalText,
    carrier,
    carrierLabel,
    page,
    row,
    flags,
    edited,
  ];
}
