import 'package:equatable/equatable.dart';
import 'package:trackbatch/core/carriers/carrier.dart';

enum EntryFlag {
  labelMismatch,
  precisionLost,
  leadingZerosRestored,
  leadingZerosMaybeLost,
  photoUncertain,
}

class TextRegion extends Equatable {
  const TextRegion({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => bottom - top;

  @override
  List<Object?> get props => [left, top, right, bottom];
}

class ParsedParcel extends Equatable {
  const ParsedParcel({
    required this.trackingNumber,
    required this.originalText,
    this.carrier = Carrier.other,
    this.carrierLabel,
    this.page,
    this.row,
    this.flags = const {},
    this.region,
    this.recipient,
  });

  final String trackingNumber;
  final String originalText;
  final Carrier carrier;
  final String? carrierLabel;
  final int? page;
  final int? row;
  final Set<EntryFlag> flags;
  final TextRegion? region;
  final String? recipient;

  ParsedParcel withReading({TextRegion? region, bool uncertain = false}) =>
      ParsedParcel(
        trackingNumber: trackingNumber,
        originalText: originalText,
        carrier: carrier,
        carrierLabel: carrierLabel,
        page: page,
        row: row,
        flags: uncertain ? {...flags, EntryFlag.photoUncertain} : flags,
        region: region ?? this.region,
        recipient: recipient,
      );

  @override
  List<Object?> get props => [
    trackingNumber,
    originalText,
    carrier,
    carrierLabel,
    page,
    row,
    flags,
    region,
    recipient,
  ];
}
