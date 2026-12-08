import 'dart:typed_data';

class PageImage {
  const PageImage({
    required this.bytes,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final int width;
  final int height;

  double get aspectRatio => height == 0 ? 1 : width / height;
}
