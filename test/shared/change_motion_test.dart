import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/shared/widgets/atoms/change_motion.dart';
import 'package:trackbatch/shared/widgets/atoms/reveal.dart';
import 'package:trackbatch/shared/widgets/atoms/smooth_size.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child, {bool still = false}) =>
      tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: still),
            child: Scaffold(
              body: Align(alignment: Alignment.topLeft, child: child),
            ),
          ),
        ),
      );

  Widget status(String text, {Duration delay = Duration.zero}) => ChangeMotion(
    value: text,
    effect: ChangeEffect.pop,
    delay: delay,
    child: Text(text),
  );

  double opacity(WidgetTester tester) =>
      tester
          .widget<Opacity>(
            find.descendant(
              of: find.byType(ChangeMotion),
              matching: find.byType(Opacity),
            ),
          )
          .opacity;

  testWidgets(
    'a new status waits its turn, then pops in place of the old one',
    (tester) async {
      const delay = Duration(milliseconds: 200);
      await pump(tester, status('checking'));
      expect(opacity(tester), 1);

      await pump(tester, status('delivered', delay: delay));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('checking'), findsOneWidget);
      expect(find.text('delivered'), findsNothing);

      await tester.pump(const Duration(milliseconds: 130));
      expect(find.text('checking'), findsNothing);
      expect(find.text('delivered'), findsOneWidget);
      expect(opacity(tester), lessThan(1));

      await tester.pumpAndSettle();
      expect(opacity(tester), 1);
    },
  );

  testWidgets('two quick changes end on the last one', (tester) async {
    const delay = Duration(milliseconds: 200);
    await pump(tester, status('waiting', delay: delay));
    await pump(tester, status('checking', delay: delay));
    await tester.pump(const Duration(milliseconds: 50));
    await pump(tester, status('delivered', delay: delay));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('waiting'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('delivered'), findsOneWidget);
    expect(find.text('waiting'), findsNothing);
  });

  testWidgets('reduced motion changes everything at once', (tester) async {
    Widget box(String text, double height) => SmoothSize(
      child: Reveal(
        delay: const Duration(seconds: 1),
        child: SizedBox(
          height: height,
          child: status(text, delay: const Duration(seconds: 1)),
        ),
      ),
    );
    await pump(tester, box('checking', 50), still: true);
    await tester.pump();
    final fade = tester.widget<FadeTransition>(
      find.descendant(
        of: find.byType(Reveal),
        matching: find.byType(FadeTransition),
      ),
    );
    expect(fade.opacity.value, 1);

    await pump(tester, box('delivered', 90), still: true);
    await tester.pump();
    expect(find.text('delivered'), findsOneWidget);
    expect(opacity(tester), 1);
    expect(tester.getSize(find.byType(SmoothSize)).height, 90);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
