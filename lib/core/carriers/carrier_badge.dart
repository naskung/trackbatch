import 'dart:ui' show Color;

import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/carrier_catalog.dart';

class CarrierBadgeStyle {
  const CarrierBadgeStyle({
    required this.mark,
    required this.background,
    required this.foreground,
  });

  final String mark;
  final Color background;
  final Color foreground;
}

const _white = Color(0xFFFFFFFF);

abstract final class CarrierBadges {
  static const order = [
    Carrier.thailandPost,
    Carrier.flash,
    Carrier.jt,
    Carrier.kex,
    Carrier.spx,
    Carrier.lex,
    Carrier.ninjaVan,
    Carrier.best,
    Carrier.nim,
  ];

  static const Map<Carrier, CarrierBadgeStyle> styles = {
    Carrier.thailandPost: CarrierBadgeStyle(
      mark: 'POST',
      background: Color(0xFFD7141A),
      foreground: _white,
    ),
    Carrier.flash: CarrierBadgeStyle(
      mark: 'FLASH',
      background: Color(0xFFFFD200),
      foreground: Color(0xFF1A1A1A),
    ),
    Carrier.jt: CarrierBadgeStyle(
      mark: 'J&T',
      background: Color(0xFFE50012),
      foreground: _white,
    ),
    Carrier.kex: CarrierBadgeStyle(
      mark: 'KEX',
      background: Color(0xFFF26F21),
      foreground: _white,
    ),
    Carrier.spx: CarrierBadgeStyle(
      mark: 'SPX',
      background: Color(0xFFEE4D2D),
      foreground: _white,
    ),
    Carrier.lex: CarrierBadgeStyle(
      mark: 'LEX',
      background: Color(0xFF101B7A),
      foreground: _white,
    ),
    Carrier.ninjaVan: CarrierBadgeStyle(
      mark: 'NINJA',
      background: Color(0xFFC8102E),
      foreground: _white,
    ),
    Carrier.best: CarrierBadgeStyle(
      mark: 'BEST',
      background: Color(0xFF26262B),
      foreground: _white,
    ),
    Carrier.nim: CarrierBadgeStyle(
      mark: 'NIM',
      background: Color(0xFF0E8A73),
      foreground: _white,
    ),
    Carrier.other: CarrierBadgeStyle(
      mark: '?',
      background: Color(0xFFE2E8F0),
      foreground: Color(0xFF5B6478),
    ),
  };

  static CarrierBadgeStyle of(Carrier carrier) => styles[carrier]!;

  static String? logoAsset(Carrier carrier) =>
      carrier == Carrier.other ? null : 'assets/carriers/${carrier.code}.png';

  static List<Carrier> acceptingNumber(String number) => [
    for (final carrier in order)
      if (CarrierCatalog.of(carrier).accepts(number)) carrier,
  ];
}
