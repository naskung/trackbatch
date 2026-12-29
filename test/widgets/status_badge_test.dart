import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/shared/widgets/atoms/status_badge.dart';

void main() {
  Future<void> pumpBadge(
    WidgetTester tester,
    BadgeTone tone, {
    String label = 'สถานะ',
    double? width,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: StatusBadge(label: label, tone: tone),
            ),
          ),
        ),
      ),
    );
  }

  test('every tone has its own icon', () {
    final icons = BadgeTone.values.map(StatusBadge.iconFor).toSet();
    expect(icons, hasLength(BadgeTone.values.length));
  });

  testWidgets('a settled status shows the icon of its tone', (tester) async {
    for (final tone in BadgeTone.values) {
      if (tone == BadgeTone.progress) {
        continue;
      }
      await pumpBadge(tester, tone);
      final icon = tester.widget<Icon>(find.byType(Icon));
      expect(icon.icon, StatusBadge.iconFor(tone), reason: tone.name);
      expect(icon.color, StatusBadge.colorsFor(tone).$2, reason: tone.name);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    }
  });

  testWidgets('a running check spins instead of showing an icon', (
    tester,
  ) async {
    await pumpBadge(tester, BadgeTone.progress);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('a long status is cut instead of overflowing', (tester) async {
    await pumpBadge(
      tester,
      BadgeTone.warning,
      label: 'สถานะที่ยาวมากกว่าช่องของตาราง',
      width: 90,
    );
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel(RegExp('^สถานะที่ยาว')), findsOneWidget);
  });
}
