import 'dart:typed_data';

class OcrBox {
  const OcrBox(this.left, this.top, this.right, this.bottom);

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get height => bottom - top;

  OcrBox union(OcrBox other) => OcrBox(
    left < other.left ? left : other.left,
    top < other.top ? top : other.top,
    right > other.right ? right : other.right,
    bottom > other.bottom ? bottom : other.bottom,
  );
}

class OcrWord {
  const OcrWord({required this.text, required this.box, this.confidence = 100});

  final String text;
  final OcrBox box;
  final int confidence;
}

class OcrLine {
  const OcrLine({
    required this.text,
    required this.box,
    this.confidence = 100,
    this.words = const [],
  });

  final String text;
  final OcrBox box;
  final int confidence;
  final List<OcrWord> words;
}

class OcrPage {
  const OcrPage({
    required this.width,
    required this.height,
    required this.lines,
    required this.image,
  });

  factory OcrPage.fromJson(Map<String, Object?> json, Uint8List image) {
    final error = json['error'];
    if (error is String) {
      throw OcrException(
        error == 'unavailable' ? OcrFailure.unavailable : OcrFailure.unreadable,
      );
    }
    final lines = <OcrLine>[];
    for (final raw in (json['lines'] as List<Object?>? ?? const [])) {
      final values = raw as List<Object?>;
      lines.add(
        OcrLine(
          text: values[0] as String,
          box: _box(values, 1),
          confidence: (values[5] as num).toInt(),
          words: [
            for (final word in (values[6] as List<Object?>? ?? const []))
              _word(word as List<Object?>),
          ],
        ),
      );
    }
    return OcrPage(
      width: (json['width'] as num).toInt(),
      height: (json['height'] as num).toInt(),
      lines: lines,
      image: image,
    );
  }

  final int width;
  final int height;
  final List<OcrLine> lines;
  final Uint8List image;

  static OcrBox _box(List<Object?> values, int start) => OcrBox(
    (values[start] as num).toDouble(),
    (values[start + 1] as num).toDouble(),
    (values[start + 2] as num).toDouble(),
    (values[start + 3] as num).toDouble(),
  );

  static OcrWord _word(List<Object?> values) => OcrWord(
    text: values[0] as String,
    box: _box(values, 1),
    confidence: (values[5] as num).toInt(),
  );
}

enum OcrFailure { unavailable, unreadable }

class OcrException implements Exception {
  const OcrException(this.failure);

  final OcrFailure failure;

  @override
  String toString() => 'OcrException: ${failure.name}';
}
