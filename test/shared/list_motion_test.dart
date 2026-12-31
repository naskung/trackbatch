import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/theme/app_motion.dart';
import 'package:trackbatch/shared/motion/list_motion.dart';
import 'package:trackbatch/shared/motion/list_motion_item.dart';

void main() {
  late ListMotion motion;

  void show(List<String> ids, {List<String>? known, bool still = false}) =>
      motion.show({'bill': ids}, known: {...known ?? ids}, still: still);

  Future<void> start(WidgetTester tester) async {
    motion = ListMotion(vsync: tester);
    addTearDown(motion.dispose);
  }

  testWidgets('new rows wait until they are seen, then rise one by one', (
    tester,
  ) async {
    await start(tester);
    show(['a', 'b', 'c']);
    await tester.pump(const Duration(seconds: 5));
    expect(motion.isMoving, isFalse);
    expect(motion.valueOf('a').opacity, 0);

    motion.seen('a');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final a = motion.valueOf('a');
    final b = motion.valueOf('b');
    final c = motion.valueOf('c');
    expect(a.opacity, greaterThan(b.opacity));
    expect(b.opacity, greaterThan(c.opacity));
    expect(a.rise, lessThan(b.rise));
    expect(motion.isEntering(['a', 'x']), isTrue);

    await tester.pumpAndSettle();
    expect(motion.isMoving, isFalse);
    for (final id in ['a', 'b', 'c']) {
      expect(motion.valueOf(id), ListMoveValue.rest);
    }
  });

  testWidgets('a wave seen from its middle starts there without waiting', (
    tester,
  ) async {
    await start(tester);
    show([for (var i = 0; i < 25; i++) '$i']);
    motion.seen('20');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(motion.valueOf('20').opacity, greaterThan(0));
    await tester.pumpAndSettle();
  });

  testWidgets('rows that stay glide to their new place, others fade in place', (
    tester,
  ) async {
    await start(tester);
    show(['a', 'b', 'c', 'd', 'e', 'f']);
    motion.seen('a');
    await tester.pumpAndSettle();

    show(['b', 'f'], known: ['a', 'b', 'c', 'd', 'e', 'f']);
    expect(motion.valueOf('b').rows, 1);
    expect(motion.valueOf('f').rows, ListMotion.furthestShift);
    expect(motion.valueOf('b').opacity, 1);
    await tester.pumpAndSettle();
    expect(motion.valueOf('f').rows, 0);

    show(['a', 'b'], known: ['a', 'b', 'c', 'd', 'e', 'f']);
    expect(motion.isEntering(['a', 'b']), isFalse);
    expect(motion.valueOf('a').opacity, 0);
    expect(motion.valueOf('b').rows, -1);
    motion.seen('a');
    await tester.pumpAndSettle();
    expect(motion.valueOf('a'), ListMoveValue.rest);
  });

  testWidgets('the same list again moves nothing', (tester) async {
    await start(tester);
    show(['a', 'b']);
    motion.seen('a');
    await tester.pumpAndSettle();
    show(['a', 'b']);
    expect(motion.valueOf('a'), ListMoveValue.rest);
    expect(motion.isMoving, isFalse);
  });

  testWidgets('reduced motion shows every row at once', (tester) async {
    await start(tester);
    show(['a', 'b'], still: true);
    expect(motion.valueOf('b'), ListMoveValue.rest);
    show(['b'], still: true);
    expect(motion.valueOf('b'), ListMoveValue.rest);
    expect(motion.isMoving, isFalse);
  });

  testWidgets('rows below the screen start when they are scrolled to', (
    tester,
  ) async {
    await start(tester);
    final ids = [for (var i = 0; i < 10; i++) 'row $i'];
    show(ids);
    await tester.pumpWidget(
      MaterialApp(
        home: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: 700)),
            SliverList.builder(
              itemCount: ids.length,
              itemBuilder:
                  (context, index) => ListMotionItem(
                    motion: motion,
                    id: ids[index],
                    child: SizedBox(height: 50, child: Text(ids[index])),
                  ),
            ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(motion.valueOf('row 0').opacity, 0);
    expect(motion.isMoving, isFalse);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pump();
    expect(motion.isMoving, isTrue);
    await tester.pump(AppMotion.rise);
    await tester.pumpAndSettle();
    expect(motion.valueOf('row 9'), ListMoveValue.rest);
  });
}
