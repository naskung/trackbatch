import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/l10n/app_language.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/results/domain/results_filter.dart';
import 'package:trackbatch/features/results/widgets/result_row_views.dart';
import 'package:trackbatch/features/results/widgets/status_tabs.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/l10n/generated/app_localizations.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';

const freePostOnly = ServiceInfo(
  trackingConfigured: true,
  maxItemsPerRequest: 50,
  availableCarriers: {Carrier.thailandPost},
);

void main() {
  final l10n = lookupAppLocalizations(AppLanguage.th.locale);
  final rows = find.byWidgetPredicate(
    (widget) => widget is ResultListTile || widget is ResultTableRow,
  );
  final toggle = find.byType(SegmentedButton<ResultsView>);
  final search = find.widgetWithText(TextField, l10n.searchHint);

  Finder tab(String label, int count) => find.descendant(
    of: find.byType(StatusTabs),
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is Semantics && widget.properties.label == '$label $count',
    ),
  );

  Future<FakeBrowser> openBills(
    WidgetTester tester,
    List<String> names,
    Size size,
  ) async {
    final browser = FakeBrowser();
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: FakeTrackingRepository(info: freePostOnly),
      size: size,
    );
    browser.picker.next = [for (final name in names) fixtureFile(name)];
    await tapVisible(tester, find.text(l10n.pickFilesButton));
    return browser;
  }

  for (final (label, size) in [
    ('mobile', mobileSize),
    ('desktop', desktopSize),
  ]) {
    testWidgets('status counts are filters on $label', (tester) async {
      await openBills(tester, ['synthetic_bill.pdf'], size);
      await tapVisible(tester, find.text(l10n.checkAllButton(2)));
      await reveal(tester, find.byType(StatusTabs));
      expect(tab(l10n.summaryTotal, 6), findsOneWidget);
      expect(tab(l10n.summaryNotChecked, 4), findsOneWidget);

      await tapVisible(tester, tab(l10n.summaryDelivered, 2));
      await reveal(tester, find.text('EF000000002TH'));
      expect(rows, findsNWidgets(2));
      expect(find.text('TH10001SYN0001'), findsNothing);
      await reveal(tester, find.byType(StatusTabs));
      expect(tab(l10n.summaryTotal, 6), findsOneWidget);
      expect(tab(l10n.summaryNotChecked, 4), findsOneWidget);

      await tester.tap(tab(l10n.summaryInTransit, 0));
      await tester.pumpAndSettle();
      expect(
        tester.widget<StatusTabs>(find.byType(StatusTabs)).selected,
        StatusGroup.delivered,
      );
      await tapVisible(tester, tab(l10n.summaryDelivered, 2));
      await reveal(tester, find.text('TH10001SYN0001'));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'choices that change nothing stay hidden with one bill on $label',
      (tester) async {
        await openBills(tester, ['synthetic_bill.pdf'], size);
        await reveal(tester, search);
        expect(find.text(l10n.filterAllCarriers), findsWidgets);
        expect(find.text(l10n.filterAllBills), findsNothing);
        expect(toggle, findsNothing);
        expect(find.byType(StatusCounts), findsNothing);
      },
    );

    testWidgets('two bills can be read apart or as one list on $label', (
      tester,
    ) async {
      await openBills(tester, [
        'synthetic_bill.pdf',
        'orders_with_carrier.xlsx',
      ], size);
      await reveal(tester, toggle);
      expect(find.text(l10n.filterAllBills), findsWidgets);
      expect(find.byType(SourceGroupHeader), findsNothing);
      expect(tester.widget<SegmentedButton<ResultsView>>(toggle).selected, {
        ResultsView.combined,
      });
      await tapVisible(tester, find.byIcon(Icons.view_agenda_outlined));
      await reveal(tester, find.byType(SourceGroupHeader));
      expect(find.byType(SourceGroupHeader), findsWidgets);
      await tapVisible(tester, find.byIcon(Icons.list));
      expect(find.byType(SourceGroupHeader), findsNothing);

      final remove = find.byTooltip(l10n.removeSourceTooltip);
      await reveal(tester, remove);
      await tester.tap(remove.first);
      await tester.pumpAndSettle();
      await reveal(tester, find.byType(SourceGroupHeader));
      expect(toggle, findsNothing);
      expect(find.byType(SourceGroupHeader), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the search box can be cleared on $label', (tester) async {
      await openBills(tester, ['synthetic_bill.pdf'], size);
      await reveal(tester, search);
      expect(find.byTooltip(l10n.searchClear), findsNothing);
      await tester.enterText(search, 'TH10001SYN0001');
      await tester.pumpAndSettle();
      expect(rows, findsOneWidget);
      await tapVisible(tester, find.byTooltip(l10n.searchClear));
      expect(find.byTooltip(l10n.searchClear), findsNothing);
      await reveal(tester, find.text('TH10002SYN0002'));
    });
  }

  testWidgets('status tabs never overflow a phone', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final width in [390.0, 320.0]) {
      tester.view.physicalSize = Size(width, 600);
      for (final language in AppLanguage.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            locale: language.locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: StatusTabs(
                  summary: const StatusSummary(
                    total: 100,
                    delivered: 33,
                    inTransit: 20,
                    needsReview: 7,
                    notChecked: 40,
                  ),
                  selected: null,
                  onSelected: (_) {},
                  stacked: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });
}
