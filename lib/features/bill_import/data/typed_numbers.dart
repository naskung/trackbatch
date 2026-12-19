import 'package:equatable/equatable.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/carrier_catalog.dart';
import 'package:trackbatch/core/carriers/tracking_number.dart';

class TypedNumbers extends Equatable {
  const TypedNumbers({this.numbers = const [], this.invalid = const []});

  final List<String> numbers;
  final List<String> invalid;

  bool get isEmpty => numbers.isEmpty && invalid.isEmpty;

  @override
  List<Object?> get props => [numbers, invalid];
}

final _separators = RegExp(r'[,;\n\r，、；]+');
final _spaces = RegExp(r'\s+');

Carrier carrierOfTyped(String number) => inferCarrier(number) ?? Carrier.other;

bool acceptsTypedNumber(String number, {Carrier? carrier}) =>
    CarrierCatalog.of(carrier ?? carrierOfTyped(number)).accepts(number);

TypedNumbers parseTypedNumbers(String text, {Carrier? carrier}) {
  final numbers = <String>[];
  final invalid = <String>[];
  bool accepts(String number) => acceptsTypedNumber(number, carrier: carrier);
  void add(String number) {
    if (!accepts(number)) {
      invalid.add(number);
    } else if (!numbers.contains(number)) {
      numbers.add(number);
    }
  }

  for (final part in text.split(_separators)) {
    final piece = part.trim();
    if (piece.isEmpty) {
      continue;
    }
    final whole = normalizeTrackingNumber(piece);
    if (whole.isEmpty) {
      invalid.add(piece);
      continue;
    }
    final words = [
      for (final word in piece.split(_spaces))
        if (normalizeTrackingNumber(word) case final number
            when number.isNotEmpty)
          number,
    ];
    if (words.length > 1 &&
        !isTrackingCandidate(whole) &&
        words.every(accepts)) {
      words.forEach(add);
    } else {
      add(whole);
    }
  }
  return TypedNumbers(numbers: numbers, invalid: invalid);
}
