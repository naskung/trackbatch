import 'carrier.dart';

final _flashCandidate = RegExp(r'^TH[0-9A-Z]{10,14}$');
final _s10 = RegExp(r'^[A-Z]{2}[0-9]{9}[A-Z]{2}$');
final _digit = RegExp(r'[0-9]');

String normalizeTrackingNumber(String raw) {
  final buffer = StringBuffer();
  for (var code in raw.runes) {
    if (code >= 0xFF01 && code <= 0xFF5E) {
      code -= 0xFEE0;
    }
    if (code >= 0x61 && code <= 0x7A) {
      code -= 0x20;
    }
    final isDigit = code >= 0x30 && code <= 0x39;
    final isLetter = code >= 0x41 && code <= 0x5A;
    if (isDigit || isLetter) {
      buffer.writeCharCode(code);
    }
  }
  return buffer.toString();
}

int digitCount(String value) => _digit.allMatches(value).length;

bool looksLikeFlashNumber(String number) =>
    _flashCandidate.hasMatch(number) && digitCount(number.substring(2)) >= 4;

bool looksLikeS10Number(String number) => _s10.hasMatch(number);

bool isTrackingCandidate(String number) =>
    looksLikeS10Number(number) || looksLikeFlashNumber(number);

Carrier? inferCarrier(String number) {
  if (looksLikeS10Number(number)) {
    return number.endsWith('TH') ? Carrier.thailandPost : null;
  }
  if (looksLikeFlashNumber(number)) {
    return Carrier.flash;
  }
  return null;
}
