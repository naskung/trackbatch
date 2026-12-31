import 'dart:typed_data';

String fingerprintOf(Uint8List bytes) {
  var first = 17;
  var second = 29;
  for (final byte in bytes) {
    first = (first * 31 + byte) & 0xFFFFFFFF;
    second = (second * 131 + byte) & 0xFFFFFFFF;
  }
  return '${bytes.length}-$first-$second';
}
