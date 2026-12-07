import 'dart:math' as math;

import 'package:trackbatch/features/bill_import/data/pdf/pdf_document_text.dart';

class PdfTextLine {
  const PdfTextLine({required this.page, required this.y, required this.text});

  final int page;
  final double y;
  final String text;
}

class PdfLineBuilder {
  const PdfLineBuilder();

  List<PdfTextLine> build(PdfPageText page) {
    final items = [
      for (final item in page.items)
        if (item.text.trim().isNotEmpty) item,
    ]..sort((a, b) {
      final byY = b.y.compareTo(a.y);
      return byY != 0 ? byY : a.x.compareTo(b.x);
    });

    final groups = <List<PdfTextItem>>[];
    var lineY = 0.0;
    var lineHeight = 0.0;
    for (final item in items) {
      final tolerance = math.max(2.0, math.max(lineHeight, item.height) * 0.45);
      if (groups.isNotEmpty && (lineY - item.y).abs() <= tolerance) {
        groups.last.add(item);
        lineHeight = math.max(lineHeight, item.height);
      } else {
        groups.add([item]);
        lineY = item.y;
        lineHeight = item.height;
      }
    }
    return [
      for (final group in groups)
        PdfTextLine(page: page.number, y: group.first.y, text: _join(group)),
    ];
  }

  String _join(List<PdfTextItem> items) {
    items.sort((a, b) => a.x.compareTo(b.x));
    final buffer = StringBuffer();
    PdfTextItem? previous;
    for (final item in items) {
      if (previous != null) {
        final gap = item.x - (previous.x + previous.width);
        final height = math.max(previous.height, item.height);
        if (gap > math.max(1.0, height * 0.15)) {
          buffer.write(' ');
        }
      }
      buffer.write(item.text);
      previous = item;
    }
    return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
