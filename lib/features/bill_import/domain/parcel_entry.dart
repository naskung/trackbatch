import 'package:equatable/equatable.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/carrier_catalog.dart';
import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/features/bill_import/domain/parsed_parcel.dart';

enum EntryIssue {
  invalidNumber,
  precisionLost,
  carrierMismatch,
  leadingZerosMaybeLost,
  photoUncertain,
}

const blockingIssues = {EntryIssue.invalidNumber, EntryIssue.precisionLost};

class ParcelEntry extends Equatable {
  const ParcelEntry({
    required this.id,
    required this.sourceId,
    required this.trackingNumber,
    required this.originalText,
    this.carrier = Carrier.other,
    this.carrierLabel,
    this.page,
    this.row,
    this.flags = const {},
    this.edited = false,
    this.region,
    this.recipient,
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
    region: parcel.region,
    recipient: parcel.recipient,
  );

  final String id;
  final String sourceId;
  final String trackingNumber;
  final String originalText;
  final Carrier carrier;
  final String? carrierLabel;
  final int? page;
  final int? row;
  final Set<EntryFlag> flags;
  final bool edited;
  final TextRegion? region;
  final String? recipient;

  List<EntryIssue> get issues => [
    if (!CarrierCatalog.of(carrier).accepts(trackingNumber))
      EntryIssue.invalidNumber,
    if (flags.contains(EntryFlag.precisionLost)) EntryIssue.precisionLost,
    if (flags.contains(EntryFlag.labelMismatch)) EntryIssue.carrierMismatch,
    if (flags.contains(EntryFlag.leadingZerosMaybeLost))
      EntryIssue.leadingZerosMaybeLost,
    if (flags.contains(EntryFlag.photoUncertain)) EntryIssue.photoUncertain,
  ];

  bool get isCheckable => !issues.any(blockingIssues.contains);

  TrackingKey? get trackingKey =>
      isCheckable ? TrackingKey(carrier, trackingNumber) : null;

  ParcelEntry withCarrier(Carrier carrier) => ParcelEntry(
    id: id,
    sourceId: sourceId,
    trackingNumber: trackingNumber,
    originalText: originalText,
    carrier: carrier,
    carrierLabel: carrierLabel,
    page: page,
    row: row,
    flags: {
      for (final flag in flags)
        if (flag != EntryFlag.labelMismatch) flag,
    },
    edited: true,
    region: region,
    recipient: recipient,
  );

  ParcelEntry corrected({
    required String trackingNumber,
    required Carrier carrier,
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
    region: region,
    recipient: recipient,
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
    region,
    recipient,
  ];
}
