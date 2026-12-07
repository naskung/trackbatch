import 'carrier.dart';

class CarrierLabelMatch {
  const CarrierLabelMatch({
    required this.text,
    required this.carrier,
    required this.start,
  });

  final String text;
  final Carrier? carrier;
  final int start;
}

final List<(RegExp, Carrier?)> _rules = [
  (RegExp(r'(?<![A-Z])FLASH(?:\s*EXPRESS)?(?![A-Z])'), Carrier.flash),
  (RegExp(r'แฟลช(?:\s*เอ็กซ์เพรส)?'), Carrier.flash),
  (RegExp(r'(?<![A-Z])EMS(?![A-Z])'), Carrier.thailandPost),
  (RegExp(r'(?<![A-Z])THAI(?:LAND)?\s*POST(?![A-Z])'), Carrier.thailandPost),
  (RegExp(r'(?<!รหัส)ไปรษณีย์(?:ไทย)?'), Carrier.thailandPost),
  (RegExp(r'อีเอ็มเอส|ลงทะเบียน'), Carrier.thailandPost),
  (RegExp(r'(?<![A-Z])REGISTERED(?:\s*MAIL)?(?![A-Z])'), Carrier.thailandPost),
  (RegExp(r'泰国邮政'), Carrier.thailandPost),
  (RegExp(r'(?<![A-Z])(?:KERRY(?:\s*EXPRESS)?|KEX)(?![A-Z])'), null),
  (RegExp(r'(?<![A-Z])J\s*&\s*T(?:\s*EXPRESS)?(?![A-Z])'), null),
  (
    RegExp(
      r'(?<![A-Z])(?:NINJA\s*VAN|BEST\s*EXPRESS|SCG\s*EXPRESS|DHL(?:\s*ECOMMERCE)?|SPX(?:\s*EXPRESS)?|SHOPEE\s*EXPRESS|LAZADA\s*EXPRESS|NIM\s*EXPRESS|INTER\s*EXPRESS|ALPHA\s*FAST|DPEX)(?![A-Z])',
    ),
    null,
  ),
  (
    RegExp(r'เคอรี่|เจแอนด์ที|นิ่มเอ็กซ์เพรส|ดีเอชแอล|ช้อปปี้\s*เอ็กซ์เพรส'),
    null,
  ),
];

List<CarrierLabelMatch> findCarrierLabels(String text) {
  final upper = text.toUpperCase();
  final source = upper.length == text.length ? text : upper;
  final found = <CarrierLabelMatch>[];
  for (final (pattern, carrier) in _rules) {
    for (final match in pattern.allMatches(upper)) {
      final overlaps = found.any(
        (other) =>
            match.start < other.start + other.text.length &&
            other.start < match.end,
      );
      if (!overlaps) {
        found.add(
          CarrierLabelMatch(
            text: source.substring(match.start, match.end).trim(),
            carrier: carrier,
            start: match.start,
          ),
        );
      }
    }
  }
  found.sort((a, b) => a.start.compareTo(b.start));
  return found;
}

CarrierLabelMatch? parseCarrierCell(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  final byCode = Carrier.fromCode(trimmed.toLowerCase());
  if (byCode != null) {
    return CarrierLabelMatch(text: trimmed, carrier: byCode, start: 0);
  }
  final labels = findCarrierLabels(trimmed);
  if (labels.isNotEmpty) {
    return CarrierLabelMatch(
      text: trimmed,
      carrier: labels.first.carrier,
      start: 0,
    );
  }
  return CarrierLabelMatch(text: trimmed, carrier: null, start: 0);
}
