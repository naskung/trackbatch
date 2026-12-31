import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/widgets/source_badge.dart';
import 'package:trackbatch/shared/widgets/atoms/file_type_card.dart';
import 'package:trackbatch/shared/widgets/composites/file_type_stack.dart';

double contrast(Color a, Color b) {
  final lights = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (lights[1] + 0.05) / (lights[0] + 0.05);
}

void main() {
  Future<void> pump(WidgetTester tester, Widget child, {bool still = false}) =>
      tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: still),
            child: Scaffold(body: Center(child: child)),
          ),
        ),
      );

  test('every file kind has its own readable colours', () {
    final backgrounds = <Color>{};
    for (final kind in FileCardKind.values) {
      final (background, foreground) = FileTypeCard.colorsFor(kind);
      backgrounds.add(background);
      expect(
        contrast(background, foreground),
        greaterThanOrEqualTo(4.5),
        reason: kind.name,
      );
    }
    expect(backgrounds, hasLength(FileCardKind.values.length));
  });

  testWidgets('a bill shows the card of its file, photos by their real type', (
    tester,
  ) async {
    for (final (name, kind, label) in [
      ('bill.pdf', SourceKind.pdf, 'PDF'),
      ('orders.xlsx', SourceKind.excel, 'XLSX'),
      ('photo.jpg', SourceKind.image, 'JPG'),
      ('photo.JPEG', SourceKind.image, 'JPG'),
      ('photo.PNG', SourceKind.image, 'PNG'),
      ('photo.webp', SourceKind.image, 'WEBP'),
      ('', SourceKind.manual, '123'),
    ]) {
      await pump(
        tester,
        SourceBadge(source: BillSource(id: '1', fileName: name, kind: kind)),
      );
      expect(find.text(label), findsOneWidget, reason: name);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('the three cards open up while files hover', (tester) async {
    double gap() =>
        tester.getCenter(find.text('JPG')).dx -
        tester.getCenter(find.text('PDF')).dx;

    await pump(tester, const FileTypeStack());
    final closed = gap();
    expect(find.text('XLSX'), findsOneWidget);
    await pump(tester, const FileTypeStack(spread: true));
    expect(gap(), closed);
    await tester.pumpAndSettle();
    expect(gap(), greaterThan(closed));
  });

  testWidgets('reduced motion opens the cards at once', (tester) async {
    await pump(tester, const FileTypeStack(), still: true);
    await pump(tester, const FileTypeStack(spread: true), still: true);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
