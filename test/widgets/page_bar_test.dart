import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/shared/widgets/composites/back_to_top_button.dart';
import 'package:trackbatch/shared/widgets/composites/page_bar.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child, {double width = 800}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 600);
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(home: Scaffold(body: Center(child: child))),
    );
  }

  PageBar bar(
    int index,
    int count,
    ValueChanged<int> onPage, [
    PageBarLayout layout = PageBarLayout.spread,
  ]) => PageBar(
    index: index,
    count: count,
    rangeLabel: 'range',
    previousLabel: 'previous',
    nextLabel: 'next',
    pageLabel: (number) => 'page $number',
    layout: layout,
    onPage: onPage,
  );

  test('page numbers never take more places than allowed', () {
    expect(PageBar.slotsFor(0, 4, max: 5), [0, 1, 2, 3]);
    expect(PageBar.slotsFor(0, 9, max: 5), [0, 1, 2, null, 8]);
    expect(PageBar.slotsFor(4, 9, max: 5), [0, null, 4, null, 8]);
    expect(PageBar.slotsFor(8, 9, max: 5), [0, null, 6, 7, 8]);
    expect(PageBar.slotsFor(5, 12, max: 7), [0, null, 4, 5, 6, null, 11]);
    for (final max in [5, 7]) {
      for (var count = 1; count <= 40; count++) {
        for (var index = 0; index < count; index++) {
          final slots = PageBar.slotsFor(index, count, max: max);
          final pages = slots.nonNulls.toList();
          expect(slots.length, lessThanOrEqualTo(max));
          expect(pages, containsAll({0, index, count - 1}));
          expect(pages, pages.toSet().toList()..sort());
        }
      }
    }
  });

  testWidgets('buttons go to a page, one back and one forward', (tester) async {
    final semantics = tester.ensureSemantics();
    final opened = <int>[];
    await pump(tester, bar(1, 4, opened.add));
    await tester.tap(find.bySemanticsLabel('previous'));
    await tester.tap(find.bySemanticsLabel('page 4'));
    await tester.tap(find.bySemanticsLabel('next'));
    expect(opened, [0, 3, 2]);
    expect(
      tester.getSemantics(find.bySemanticsLabel('page 2')),
      matchesSemantics(
        label: 'page 2',
        isButton: true,
        isEnabled: true,
        hasEnabledState: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );

    opened.clear();
    await pump(tester, bar(0, 4, opened.add));
    await tester.tap(find.bySemanticsLabel('previous'));
    await pump(tester, bar(3, 4, opened.add));
    await tester.tap(find.bySemanticsLabel('next'));
    expect(opened, isEmpty);
    semantics.dispose();
  });

  testWidgets('a long bill fits a 320 px phone', (tester) async {
    for (final layout in [PageBarLayout.centered, PageBarLayout.stepper]) {
      await pump(
        tester,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: bar(50, 100, (_) {}, layout),
        ),
        width: 320,
      );
      expect(tester.takeException(), isNull);
    }
    expect(find.text('51 / 100'), findsOneWidget);
  });

  testWidgets('the button to the top shows only when asked', (tester) async {
    final visible = ValueNotifier(false);
    addTearDown(visible.dispose);
    var pressed = 0;
    for (final compact in [false, true]) {
      visible.value = false;
      await pump(
        tester,
        BackToTopButton(
          visible: visible,
          label: 'top',
          compact: compact,
          onPressed: () => pressed++,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_upward), findsNothing);
      visible.value = true;
      await tester.pumpAndSettle();
      expect(find.text('top'), compact ? findsNothing : findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_upward));
      visible.value = false;
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_upward), findsNothing);
    }
    expect(pressed, 2);
  });
}
