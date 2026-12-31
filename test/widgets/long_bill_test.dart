import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/l10n/app_language.dart';
import 'package:trackbatch/core/xlsx/xlsx_reader.dart';
import 'package:trackbatch/features/results/widgets/result_row_views.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/l10n/generated/app_localizations.dart';
import 'package:trackbatch/shared/widgets/composites/back_to_top_button.dart';
import 'package:trackbatch/shared/widgets/composites/page_bar.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';

final configured = ServiceInfo(
  trackingConfigured: true,
  maxItemsPerRequest: 50,
  availableCarriers: Carrier.values.toSet(),
);

void main() {
  final l10n = lookupAppLocalizations(AppLanguage.th.locale);
  final rows = find.byWidgetPredicate(
    (widget) => widget is ResultListTile || widget is ResultTableRow,
  );
  final toTop = find.descendant(
    of: find.byType(BackToTopButton),
    matching: find.byIcon(Icons.arrow_upward),
  );

  double offset(WidgetTester tester) =>
      tester.state<ScrollableState>(pageScrollable).position.pixels;

  Future<FakeBrowser> openBill(
    WidgetTester tester,
    String name,
    Size size, {
    FakeTrackingRepository? repository,
  }) async {
    final browser = FakeBrowser();
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repository ?? FakeTrackingRepository(info: configured),
      size: size,
    );
    browser.picker.next = [fixtureFile(name)];
    await tapVisible(tester, find.text(l10n.pickFilesButton));
    return browser;
  }

  Finder pageButton(Finder bar, String label) => find.descendant(
    of: bar,
    matching: find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    ),
  );

  for (final (label, size) in [
    ('mobile', mobileSize),
    ('desktop', desktopSize),
  ]) {
    testWidgets('a bill with 100 numbers shows 25 at a time on $label', (
      tester,
    ) async {
      await openBill(tester, 'long_bill.pdf', size);
      final bars = find.byType(PageBar);
      final range = find.text(l10n.pageRange('1', '25', '100'));
      await reveal(tester, range);
      await reveal(tester, find.text('TH20001SYN0001'));
      await reveal(tester, find.text('TH20025SYN0025'));
      await tester.drag(pageScrollable, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.text('EF200000260TH'), findsNothing);
      expect(find.text('TH20025SYN0025'), findsOneWidget);
      expect(bars, findsWidgets);

      final before = offset(tester);
      await tapVisible(tester, pageButton(bars.last, l10n.pageNext));
      expect(offset(tester), lessThan(before));
      final second = find.text(l10n.pageRange('26', '50', '100'));
      expect(second, findsWidgets);
      expect(
        tester.getTopLeft(second.first).dy,
        inInclusiveRange(0, size.height / 2),
      );
      await reveal(tester, find.text('EF200000260TH'));
      expect(find.text('TH20001SYN0001'), findsNothing);
      expect(
        find.text(size == mobileSize ? '26.' : '26'),
        findsAtLeastNWidgets(1),
      );

      if (size == mobileSize) {
        await reveal(tester, find.text('EF200000500TH'));
      } else {
        await reveal(tester, second);
      }
      await tapVisible(tester, pageButton(bars, l10n.pageNumber(4)));
      expect(find.text(l10n.pageRange('76', '100', '100')), findsWidgets);
      await reveal(tester, find.text('TH20100SYN0100'));

      await reveal(tester, find.widgetWithText(TextField, l10n.searchHint));
      await tester.enterText(
        find.widgetWithText(TextField, l10n.searchHint),
        'TH20001SYN0001',
      );
      await tester.pumpAndSettle();
      await reveal(tester, rows);
      expect(rows, findsOneWidget);
      expect(find.byType(PageBar), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('checking and the Excel file cover every page on $label', (
      tester,
    ) async {
      final repository = FakeTrackingRepository(info: configured);
      final browser = await openBill(
        tester,
        'long_bill.pdf',
        size,
        repository: repository,
      );
      await tapVisible(tester, find.text(l10n.checkAllButton(100)));
      expect({
        for (final request in repository.requests)
          for (final key in request) key.trackingNumber,
      }, hasLength(100));
      await tapVisible(tester, find.text(l10n.downloadExcelButton));
      final sheet =
          const XlsxReader()
              .read(browser.saver.saved.single.bytes)
              .sheets
              .single;
      expect(sheet.rows, hasLength(101));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a short bill has no page buttons on $label', (tester) async {
      await openBill(tester, 'synthetic_bill.pdf', size);
      await reveal(tester, find.text('TH10001SYN0001'));
      expect(find.byType(PageBar), findsNothing);
    });

    testWidgets('a button to the top shows after scrolling down on $label', (
      tester,
    ) async {
      await openBill(tester, 'long_bill.pdf', size);
      tester.state<ScrollableState>(pageScrollable).position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(toTop, findsNothing);
      await reveal(tester, find.text('TH20025SYN0025'));
      expect(toTop, findsOneWidget);
      await tester.tap(toTop);
      await tester.pumpAndSettle();
      expect(offset(tester), 0);
      expect(toTop, findsNothing);
    });

    testWidgets('new typed numbers open the page they are on, on $label', (
      tester,
    ) async {
      await pumpTrackApp(
        tester,
        browser: FakeBrowser(),
        repository: FakeTrackingRepository(info: configured),
        size: size,
      );
      final field = find.widgetWithText(TextField, l10n.typedNumberHint);
      Future<void> type(int from, int to) async {
        await reveal(tester, field);
        await tester.enterText(
          field,
          [
            for (var i = from; i <= to; i++) 'EF3000${'$i'.padLeft(5, '0')}TH',
          ].join(', '),
        );
        await tapVisible(tester, find.text(l10n.typedNumberButton));
      }

      await type(1, 24);
      expect(find.byType(PageBar), findsNothing);
      await type(25, 27);
      await reveal(tester, find.text(l10n.pageRange('26', '27', '27')));
      await reveal(tester, find.text('EF300000027TH'));
      expect(find.text('EF300000001TH'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
