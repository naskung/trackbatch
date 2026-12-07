class PdfTextItem {
  const PdfTextItem({
    required this.text,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final String text;
  final double x;
  final double y;
  final double width;
  final double height;
}

class PdfPageText {
  const PdfPageText({
    required this.number,
    required this.items,
    this.failed = false,
  });

  final int number;
  final List<PdfTextItem> items;
  final bool failed;
}

class PdfDocumentText {
  const PdfDocumentText({required this.pageCount, required this.pages});

  factory PdfDocumentText.fromJson(Map<String, Object?> json) {
    final error = json['error'];
    if (error is String) {
      throw PdfExtractException(
        error == 'password' ? PdfFailure.password : PdfFailure.invalid,
      );
    }
    final pages = <PdfPageText>[];
    for (final page in (json['pages'] as List<Object?>? ?? const [])) {
      final map = page as Map<String, Object?>;
      final items = <PdfTextItem>[];
      for (final item in (map['items'] as List<Object?>? ?? const [])) {
        final values = item as List<Object?>;
        items.add(
          PdfTextItem(
            text: values[0] as String,
            x: (values[1] as num).toDouble(),
            y: (values[2] as num).toDouble(),
            width: (values[3] as num).toDouble(),
            height: (values[4] as num).toDouble(),
          ),
        );
      }
      pages.add(
        PdfPageText(
          number: (map['number'] as num).toInt(),
          items: items,
          failed: map['failed'] == true,
        ),
      );
    }
    return PdfDocumentText(
      pageCount: (json['pageCount'] as num?)?.toInt() ?? pages.length,
      pages: pages,
    );
  }

  final int pageCount;
  final List<PdfPageText> pages;
}

enum PdfFailure { password, invalid, unavailable }

class PdfExtractException implements Exception {
  const PdfExtractException(this.failure);

  final PdfFailure failure;

  @override
  String toString() => 'PdfExtractException: ${failure.name}';
}
