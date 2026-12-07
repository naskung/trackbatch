import 'package:equatable/equatable.dart';
import 'package:trackbatch/core/carriers/carrier.dart';

enum EntryFlag {
  labelMismatch,
  precisionLost,
  leadingZerosRestored,
  leadingZerosMaybeLost,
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
  });

  final String trackingNumber;
  final String originalText;
  final Carrier carrier;
  final String? carrierLabel;
  final int? page;
  final int? row;
  final Set<EntryFlag> flags;

  @override
  List<Object?> get props => [
    trackingNumber,
    originalText,
    carrier,
    carrierLabel,
    page,
    row,
    flags,
  ];
}
