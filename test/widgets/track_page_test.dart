import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/core/l10n/app_language.dart';
import 'package:trackbatch/features/bill_import/data/bill_file_reader.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/l10n/generated/app_localizations.dart';
import 'package:trackbatch/shared/widgets/composites/photo_snippet.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';

const notConfigured = ServiceInfo(
  trackingConfigured: false,
  maxItemsPerRequest: 50,
  availableCarriers: {},
);

final configured = ServiceInfo(
  trackingConfigured: true,
  maxItemsPerRequest: 50,
  availableCarriers: Carrier.values.toSet(),
);

final meteredExceptPost = ServiceInfo(
  trackingConfigured: true,
  maxItemsPerRequest: 50,
  availableCarriers: Carrier.values.toSet(),
  meteredCarriers: {
    for (final carrier in Carrier.values)
      if (carrier != Carrier.thailandPost) carrier,
  },
  quota: const QuotaInfo(
    dailyLimit: 1000,
    usedToday: 0,
    clientLimit: 300,
    clientUsedToday: 0,
    metered: MeteredQuota(
      monthlyLimit: 200,
      usedThisMonth: 0,
      todayLimit: 10,
      usedToday: 0,
      clientLimit: 20,
      clientUsedToday: 0,
      available: 3,
    ),
  ),
);

const flashAndPostOnly = ServiceInfo(
  trackingConfigured: true,
  maxItemsPerRequest: 50,
  availableCarriers: {Carrier.flash, Carrier.thailandPost},
);

Future<void> importFiles(
  WidgetTester tester,
  FakeBrowser browser,
  List<String> names,
  String pickLabel,
) async {
  browser.picker.next = [for (final name in names) fixtureFile(name)];
  await tapVisible(tester, find.text(pickLabel));
}

Future<void> openSitePage(
  WidgetTester tester,
  AppLocalizations l10n,
  String label, {
  required bool desktop,
}) async {
  if (!desktop) {
    await tester.tap(find.byTooltip(l10n.menuTooltip));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  for (final language in AppLanguage.values) {
    for (final (label, size) in [
      ('mobile', mobileSize),
      ('desktop', desktopSize),
    ]) {
      testWidgets(
        '${language.code} on $label imports files and exports without a tracking service',
        (tester) async {
          final browser = FakeBrowser()..language.code = language.code;
          await pumpTrackApp(
            tester,
            browser: browser,
            repository: FakeTrackingRepository(info: notConfigured),
            size: size,
          );
          final l10n = lookupAppLocalizations(language.locale);
          expect(find.text(l10n.trackingNotConfiguredBanner), findsOneWidget);
          expect(find.text(l10n.dropZoneTitle), findsOneWidget);

          await importFiles(tester, browser, [
            'synthetic_bill.pdf',
            'orders_with_carrier.xlsx',
          ], l10n.pickFilesButton);
          expect(find.text(l10n.sectionBills), findsOneWidget);
          expect(find.text('synthetic_bill.pdf'), findsWidgets);
          expect(find.textContaining(l10n.skippedRows(2)), findsOneWidget);

          final checkLabel = find.text(l10n.checkAllButton(10));
          await reveal(tester, checkLabel);
          final check = find.ancestor(
            of: checkLabel,
            matching: find.byWidgetPredicate(
              (widget) => widget is ButtonStyleButton,
            ),
          );
          expect(
            tester.widget<ButtonStyleButton>(check.first).onPressed,
            isNull,
          );
          await tapVisible(tester, find.text(l10n.downloadExcelButton));
          expect(browser.saver.saved, hasLength(1));
          expect(
            find.text(l10n.exportReady(browser.saver.saved.single.fileName)),
            findsOneWidget,
          );
          await reveal(tester, find.text('TH10001SYN0001'));
          await reveal(tester, find.text('EF000000004TH'));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('checks all items once and opens details with carrier links', (
    tester,
  ) async {
    final browser = FakeBrowser();
    final repository = FakeTrackingRepository(info: configured);
    await pumpTrackApp(tester, browser: browser, repository: repository);
    final l10n = lookupAppLocalizations(AppLanguage.th.locale);
    expect(find.text(l10n.takePhotoButton), findsNothing);
    await importFiles(tester, browser, [
      'synthetic_bill.pdf',
      'orders_with_carrier.xlsx',
    ], l10n.pickFilesButton);

    await tapVisible(tester, find.text(l10n.checkAllButton(10)));
    expect(repository.requests.expand((r) => r).length, 10);
    expect(find.text(l10n.checkFinished(10, 10)), findsOneWidget);

    await tapVisible(tester, find.text('TH10001SYN0001'));
    expect(find.text(l10n.detailTimeline), findsOneWidget);
    expect(find.text('ผู้รับได้รับพัสดุแล้ว'), findsOneWidget);
    expect(find.text('พัสดุออกจากศูนย์คัดแยก'), findsOneWidget);
    await tester.tap(find.text(l10n.openCarrierWebsite).last);
    expect(
      browser.links.opened.single.toString(),
      'https://www.flashexpress.co.th/fle/tracking?se=TH10001SYN0001',
    );
    await tester.tap(find.byTooltip(l10n.closeButton).last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a carrier without a tracking service can be edited to one', (
    tester,
  ) async {
    final browser = FakeBrowser();
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: FakeTrackingRepository(info: flashAndPostOnly),
    );
    final l10n = lookupAppLocalizations(AppLanguage.en.locale);
    final thai = lookupAppLocalizations(AppLanguage.th.locale);
    await tester.tap(find.byTooltip(thai.languageLabel));
    await tester.pumpAndSettle();
    await tester.tap(
      find.ancestor(
        of: find.text(AppLanguage.en.nativeName),
        matching: find.byWidgetPredicate((widget) => widget is PopupMenuItem),
      ),
    );
    await tester.pumpAndSettle();
    expect(browser.language.code, 'en');

    await importFiles(tester, browser, [
      'synthetic_bill.pdf',
    ], l10n.pickFilesButton);
    expect(
      find.text(l10n.trackingPartiallyConfigured(l10n.carrierKex)),
      findsOneWidget,
    );
    await reveal(tester, find.text(l10n.checkAllButton(5)));
    await tapVisible(tester, find.text('KEXSYN000000001'));
    expect(find.text(l10n.carrierKex), findsWidgets);
    expect(find.text(l10n.detailNotCheckedLinkOnly), findsOneWidget);
    expect(find.text(l10n.noDirectLinkHint), findsNothing);
    await tester.tap(find.text(l10n.openCarrierWebsite));
    expect(
      browser.links.opened.single.toString(),
      'https://th.kex-express.com/th/track/?track=KEXSYN000000001',
    );
    await tester.tap(find.text(l10n.editButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'th10009syn0009');
    await tester.tap(find.byType(DropdownButtonFormField<Carrier>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.carrierFlash).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.saveButton));
    await tester.pumpAndSettle();
    expect(find.text('TH10009SYN0009'), findsWidgets);
    await tester.tap(find.byTooltip(l10n.closeButton).last);
    await tester.pumpAndSettle();
    await reveal(tester, find.text(l10n.checkAllButton(6)));
    expect(
      find.text(l10n.trackingPartiallyConfigured(l10n.carrierKex)),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  for (final (label, size) in [
    ('mobile', mobileSize),
    ('desktop', desktopSize),
  ]) {
    testWidgets(
      'private carriers are checked here only when asked, within quota, on $label',
      (tester) async {
        final browser = FakeBrowser();
        final repository = FakeTrackingRepository(
          info: meteredExceptPost,
          meteredAvailable: 3,
        );
        await pumpTrackApp(
          tester,
          browser: browser,
          repository: repository,
          size: size,
        );
        final l10n = lookupAppLocalizations(AppLanguage.th.locale);
        await importFiles(tester, browser, [
          'synthetic_bill.pdf',
        ], l10n.pickFilesButton);

        expect(find.text(l10n.meteredSectionTitle(4)), findsOneWidget);
        expect(find.text(l10n.meteredAvailableToday(3)), findsOneWidget);
        await tapVisible(tester, find.text(l10n.checkAllButton(2)));
        expect(repository.requests.single, const [
          TrackingKey(Carrier.thailandPost, 'EF000000001TH'),
          TrackingKey(Carrier.thailandPost, 'EF000000002TH'),
        ]);

        await reveal(tester, find.text('KEXSYN000000001'));
        expect(
          find.byTooltip(l10n.checkInSiteButton),
          size == desktopSize ? findsWidgets : findsNothing,
        );
        await tapVisible(tester, find.text('KEXSYN000000001'));
        expect(find.text(l10n.detailNotCheckedMetered), findsOneWidget);
        expect(find.text(l10n.checkInSiteHint(3)), findsOneWidget);
        await tester.tap(find.text(l10n.checkInSiteButton));
        await tester.pumpAndSettle();
        expect(repository.requests.last, const [
          TrackingKey(Carrier.kex, 'KEXSYN000000001'),
        ]);
        expect(find.text(l10n.detailTimeline), findsOneWidget);
        expect(find.text(l10n.checkInSiteButton), findsNothing);
        await tester.tap(find.byTooltip(l10n.closeButton).last);
        await tester.pumpAndSettle();

        await reveal(tester, find.text(l10n.meteredSectionTitle(3)));
        expect(find.text(l10n.meteredAvailableToday(2)), findsOneWidget);
        await tapVisible(tester, find.text(l10n.checkMeteredButton(2)));
        final bulk = repository.requests.last;
        expect(bulk, hasLength(2));
        expect(bulk.every((key) => key.carrier == Carrier.flash), isTrue);

        expect(find.text(l10n.meteredSectionTitle(1)), findsOneWidget);
        expect(find.text(l10n.meteredUsedUp), findsOneWidget);
        final left = [
          'TH10001SYN0001',
          'TH10002SYN0002',
          'TH10004SYN0004',
        ].singleWhere(
          (number) => !bulk.contains(TrackingKey(Carrier.flash, number)),
        );
        await reveal(tester, find.text(left));
        expect(find.byTooltip(l10n.checkInSiteButton), findsNothing);
        await tapVisible(tester, find.text(left));
        expect(find.text(l10n.meteredUsedUp), findsWidgets);
        expect(find.text(l10n.checkInSiteButton), findsNothing);
        await tester.tap(find.text(l10n.openCarrierWebsite).last);
        expect(
          browser.links.opened.single.toString(),
          'https://www.flashexpress.co.th/fle/tracking?se=$left',
        );
        expect(repository.requests, hasLength(3));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('dropped files are imported and filters narrow the list', (
    tester,
  ) async {
    final browser = FakeBrowser();
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: FakeTrackingRepository(info: configured),
    );
    final l10n = lookupAppLocalizations(AppLanguage.th.locale);
    browser.drop.hoverController.add(true);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text(l10n.dropZoneActive), findsOneWidget);
    browser.drop.hoverController.add(false);
    browser.drop.dropController.add([fixtureFile('orders_with_carrier.xlsx')]);
    await tester.pumpAndSettle();
    await reveal(tester, find.text('EF000000003TH'));
    expect(find.text('TH10002SYN0002'), findsOneWidget);

    final search = find.widgetWithText(TextField, l10n.searchHint);
    await reveal(tester, search);
    await tester.enterText(search, '0003');
    await tester.pumpAndSettle();
    expect(find.text('TH10002SYN0002'), findsNothing);
    expect(find.text('EF000000003TH'), findsOneWidget);

    await tester.enterText(search, 'nothing-here');
    await tester.pumpAndSettle();
    expect(find.text(l10n.noResultsForFilter), findsOneWidget);
    await tapVisible(tester, find.text(l10n.clearFilters));
    await reveal(tester, find.text('TH10002SYN0002'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a bill photo is read on the device and shown in the details', (
    tester,
  ) async {
    final browser = FakeBrowser();
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: FakeTrackingRepository(info: notConfigured),
      size: mobileSize,
      ocrEngine: FixtureOcrEngine(),
    );
    final l10n = lookupAppLocalizations(AppLanguage.th.locale);
    browser.picker.next = [fixtureFile('photo_bill.jpg')];
    await tapVisible(tester, find.text(l10n.takePhotoButton));
    expect(browser.picker.lastCamera, isTrue);
    expect(browser.picker.lastAccept, BillFileReader.imageTypes);

    await reveal(tester, find.text('EF000000014TH'));
    expect(find.textContaining(l10n.sourceImageLabel), findsWidgets);
    expect(find.text(l10n.issuePhotoUncertain), findsNWidgets(2));

    final uncertain = find.textContaining('TH10011SYN');
    await tapVisible(tester, uncertain);
    expect(find.byType(PhotoSnippet), findsOneWidget);
    expect(find.text(l10n.photoSnippetLabel), findsOneWidget);
    expect(find.text(l10n.photoSnippetHint), findsOneWidget);
    expect(find.text(l10n.issuePhotoUncertain), findsWidgets);

    await tester.ensureVisible(find.text(l10n.editButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.editButton));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoSnippet), findsNWidgets(2));
    await tester.enterText(find.byType(TextField).last, 'TH10011SYN0011');
    await tester.tap(find.text(l10n.saveButton));
    await tester.pumpAndSettle();
    expect(find.text(l10n.photoSnippetHint), findsNothing);
    expect(find.byType(PhotoSnippet), findsOneWidget);
    await tester.tap(find.byTooltip(l10n.closeButton).last);
    await tester.pumpAndSettle();
    expect(find.text(l10n.issuePhotoUncertain), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('import problems are listed with file and page', (tester) async {
    final browser = FakeBrowser();
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: FakeTrackingRepository(info: configured),
      size: mobileSize,
    );
    final l10n = lookupAppLocalizations(AppLanguage.th.locale);
    await importFiles(tester, browser, [
      'scanned_bill.pdf',
      'mixed_bill.pdf',
      'corrupted.xlsx',
    ], l10n.pickFilesButton);
    await reveal(tester, find.text(l10n.pdfNoText('scanned_bill.pdf')));
    expect(find.text(l10n.xlsxUnreadable('corrupted.xlsx')), findsOneWidget);
    await reveal(tester, find.text(l10n.pdfPageNoText('mixed_bill.pdf', 2)));
    await reveal(tester, find.text('TH10005SYN0005'));
    expect(tester.takeException(), isNull);
  });

  for (final (label, size) in [
    ('mobile', mobileSize),
    ('desktop', desktopSize),
  ]) {
    testWidgets(
      'site pages open in the same tab and ask before leaving loaded bills on $label',
      (tester) async {
        final desktop = size == desktopSize;
        final browser = FakeBrowser();
        await pumpTrackApp(
          tester,
          browser: browser,
          repository: FakeTrackingRepository(info: notConfigured),
          size: size,
        );
        final l10n = lookupAppLocalizations(AppLanguage.th.locale);

        await openSitePage(tester, l10n, l10n.navGuide, desktop: desktop);
        expect(find.text(l10n.leavePageConfirmTitle), findsNothing);
        expect(browser.links.navigated, [Uri.base.resolve('/guide')]);

        await importFiles(tester, browser, [
          'synthetic_bill.pdf',
        ], l10n.pickFilesButton);
        await openSitePage(tester, l10n, l10n.navHome, desktop: desktop);
        expect(find.text(l10n.leavePageConfirmTitle), findsOneWidget);
        await tester.tap(find.text(l10n.cancelButton).last);
        await tester.pumpAndSettle();
        expect(browser.links.navigated, hasLength(1));
        expect(find.text(l10n.sectionBills), findsOneWidget);

        await openSitePage(tester, l10n, l10n.navPrivacy, desktop: desktop);
        await tester.tap(find.text(l10n.leavePageButton));
        await tester.pumpAndSettle();
        expect(browser.links.navigated.last, Uri.base.resolve('/privacy'));
        expect(browser.links.opened, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('server errors on load show a retry banner', (tester) async {
    final browser = FakeBrowser();
    final repository = FakeTrackingRepository(info: configured)
      ..metaError = Exception('down');
    await pumpTrackApp(tester, browser: browser, repository: repository);
    final l10n = lookupAppLocalizations(AppLanguage.th.locale);
    expect(find.text(l10n.serviceInfoFailed), findsOneWidget);
    repository.metaError = null;
    await tester.tap(find.text(l10n.retryButton));
    await tester.pumpAndSettle();
    expect(find.text(l10n.serviceInfoFailed), findsNothing);
  });
}
