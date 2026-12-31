import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/browser/picked_file.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/l10n/app_language.dart';
import 'package:trackbatch/features/bill_import/widgets/source_card.dart';
import 'package:trackbatch/features/results/widgets/result_row_views.dart';
import 'package:trackbatch/features/results/widgets/results_toolbar.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/l10n/generated/app_localizations.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';

const freePost = ServiceInfo(
  trackingConfigured: true,
  maxItemsPerRequest: 50,
  availableCarriers: {Carrier.thailandPost},
);

void main() {
  final l10n = lookupAppLocalizations(AppLanguage.th.locale);
  final rows = find.byWidgetPredicate(
    (widget) => widget is ResultListTile || widget is ResultTableRow,
  );

  Future<FakeBrowser> open(
    WidgetTester tester, {
    Size size = desktopSize,
    bool reduced = false,
  }) async {
    final browser = FakeBrowser()..motion.reduced = reduced;
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: FakeTrackingRepository(info: freePost),
      size: size,
    );
    return browser;
  }

  Future<void> drop(
    WidgetTester tester,
    FakeBrowser browser,
    List<PickedFile> files,
  ) async {
    browser.drop.dropController.add(files);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    await tester.pump();
  }

  double offsetOf(WidgetTester tester) =>
      tester.state<ScrollableState>(pageScrollable).position.pixels;

  double opacityOf(WidgetTester tester, Finder row) =>
      tester
          .widget<Opacity>(
            find.ancestor(of: row, matching: find.byType(Opacity)).first,
          )
          .opacity;

  for (final (label, size) in [
    ('mobile', mobileSize),
    ('desktop', desktopSize),
  ]) {
    testWidgets('a dropped bill glides into view on $label', (tester) async {
      final browser = await open(tester, size: size);
      expect(offsetOf(tester), 0);
      await drop(tester, browser, [fixtureFile('synthetic_bill.pdf')]);
      await tester.pump(const Duration(milliseconds: 250));
      final half = offsetOf(tester);
      await tester.pumpAndSettle();
      expect(half, greaterThan(0));
      expect(offsetOf(tester), greaterThan(half));
      expect(find.text(l10n.sectionBills), findsOneWidget);
      final top = tester.getTopLeft(pageScrollable).dy;
      final card = tester.getTopLeft(find.byType(SourceCard)).dy;
      expect(card - top, inInclusiveRange(40, 72));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('scrolling stops the glide', (tester) async {
    final browser = await open(tester);
    await drop(tester, browser, [fixtureFile('synthetic_bill.pdf')]);
    await tester.pump(const Duration(milliseconds: 200));
    final pointer = TestPointer(1, PointerDeviceKind.mouse)
      ..hover(tester.getCenter(pageScrollable));
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, -400)));
    await tester.pump();
    final stopped = offsetOf(tester);
    await tester.pumpAndSettle();
    expect(offsetOf(tester), stopped);
  });

  testWidgets('rows arrive one after another and end fully shown', (
    tester,
  ) async {
    final browser = await open(tester);
    await drop(tester, browser, [fixtureFile('synthetic_bill.pdf')]);
    for (var i = 0; i < 20 && rows.evaluate().length < 3; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    final shown = [
      for (var i = 0; i < rows.evaluate().length; i++)
        opacityOf(tester, rows.at(i)),
    ];
    expect(shown, isNotEmpty);
    expect(shown.last, lessThan(1));
    expect(shown.first, greaterThanOrEqualTo(shown.last));
    await tester.pumpAndSettle();
    for (var i = 0; i < rows.evaluate().length; i++) {
      expect(opacityOf(tester, rows.at(i)), 1);
    }
  });

  testWidgets('the system setting for less motion skips every step', (
    tester,
  ) async {
    final browser = await open(tester, reduced: true);
    await drop(tester, browser, [fixtureFile('synthetic_bill.pdf')]);
    await tester.pump();
    expect(offsetOf(tester), greaterThan(0));
    expect(opacityOf(tester, rows.first), 1);
    expect(tester.hasRunningAnimations, isFalse);

    browser.motion.set(reduced: false);
    await tester.pump();
    await tester.pump();
    expect(
      MediaQuery.disableAnimationsOf(
        tester.element(find.byType(ResultsToolbar)),
      ),
      isFalse,
    );
  });

  testWidgets('adding the same bill again explains itself on screen', (
    tester,
  ) async {
    final browser = await open(tester, size: mobileSize);
    await drop(tester, browser, [fixtureFile('synthetic_bill.pdf')]);
    await tester.pumpAndSettle();
    await reveal(tester, rows.last);
    await drop(tester, browser, [
      fixtureFile('synthetic_bill.pdf', as: 'copy.pdf'),
    ]);
    await tester.pumpAndSettle();
    final note = find.text(
      l10n.billSameAsAdded('copy.pdf', 'synthetic_bill.pdf'),
    );
    expect(note, findsOneWidget);
    expect(
      tester.getRect(pageScrollable).contains(tester.getCenter(note)),
      isTrue,
    );
    expect(find.byType(SourceCard, skipOffstage: false), findsOneWidget);
  });
}
