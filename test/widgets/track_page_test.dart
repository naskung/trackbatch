import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/core/l10n/app_language.dart';
import 'package:trackbatch/features/bill_import/data/bill_file_reader.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/widgets/source_badge.dart';
import 'package:trackbatch/features/results/widgets/result_row_views.dart';
import 'package:trackbatch/features/site/domain/site_info.dart';
import 'package:trackbatch/features/site/widgets/site_header.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/features/tracking/domain/shipment_status.dart';
import 'package:trackbatch/features/tracking/domain/tracking_result.dart';
import 'package:trackbatch/l10n/generated/app_localizations.dart';
import 'package:trackbatch/shared/widgets/atoms/app_button.dart';
import 'package:trackbatch/shared/widgets/composites/carrier_dropdown.dart';
import 'package:trackbatch/shared/widgets/composites/carrier_picker.dart';
import 'package:trackbatch/shared/widgets/composites/file_type_stack.dart';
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

Future<void> openSitePage(WidgetTester tester, String label) async {
  final link = find.descendant(
    of: find.byType(SiteHeader),
    matching: find.text(label),
  );
  await tester.ensureVisible(link);
  await tester.pumpAndSettle();
  await tester.tap(link);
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
    await reveal(
      tester,
      find.text(l10n.trackingPartiallyConfigured(l10n.carrierKex)),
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
      find.text(
        l10n.trackingPartiallyConfigured(l10n.carrierKex),
        skipOffstage: false,
      ),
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

        await reveal(tester, find.text(l10n.meteredSectionTitle(4)));
        expect(find.text(l10n.meteredSectionTitle(4)), findsOneWidget);
        expect(find.text(l10n.meteredAvailableToday(3)), findsOneWidget);
        expect(find.text(l10n.meteredSectionBody), findsOneWidget);
        expect(find.text(l10n.meteredSectionBodyCredits), findsNothing);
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

  ServiceInfo memberInfo({
    required bool signedIn,
    required int credits,
    required int available,
    int monthlyLimit = 200,
    bool usingCredits = false,
    int freeRechecks = 0,
  }) => ServiceInfo(
    trackingConfigured: true,
    maxItemsPerRequest: 50,
    availableCarriers: meteredExceptPost.availableCarriers,
    meteredCarriers: meteredExceptPost.meteredCarriers,
    quota: QuotaInfo(
      dailyLimit: 1000,
      usedToday: 0,
      clientLimit: 300,
      clientUsedToday: 0,
      metered: MeteredQuota(
        monthlyLimit: monthlyLimit,
        usedThisMonth: 0,
        todayLimit: 10,
        usedToday: 0,
        clientLimit: 20,
        clientUsedToday: 0,
        available: available,
        source: usingCredits ? MeteredSource.credits : MeteredSource.free,
      ),
      account: AccountInfo(
        signedIn: signedIn,
        credits: credits,
        freeRechecks: freeRechecks,
      ),
    ),
  );

  Future<void> resumeTab(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  for (final (label, size) in [
    ('mobile', mobileSize),
    ('desktop', desktopSize),
  ]) {
    testWidgets('members spend credits and top up in a new tab on $label', (
      tester,
    ) async {
      final browser = FakeBrowser();
      final repository = FakeTrackingRepository(
        info: memberInfo(
          signedIn: true,
          credits: 5,
          available: 5,
          usingCredits: true,
        ),
        meteredAvailable: 5,
        spendCredits: true,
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

      await reveal(tester, find.text(l10n.meteredCreditsLeft(5)));
      expect(find.text(l10n.meteredAvailableToday(5)), findsNothing);
      expect(find.text(l10n.meteredAccountNewTab), findsOneWidget);
      await tapVisible(tester, find.text(l10n.meteredTopUpButton));
      final opened = browser.links.opened.single;
      expect(opened.path, '/account');
      expect(opened.fragment, 'topup');

      await tapVisible(tester, find.text('KEXSYN000000001'));
      expect(find.text(l10n.checkInSiteCreditHint(5)), findsOneWidget);
      expect(find.text(l10n.checkInSiteButton), findsNothing);
      await tester.tap(find.text(l10n.checkInSiteCreditButton));
      await tester.pumpAndSettle();
      expect(repository.requests.last, const [
        TrackingKey(Carrier.kex, 'KEXSYN000000001'),
      ]);
      await tester.tap(find.byTooltip(l10n.closeButton).last);
      await tester.pumpAndSettle();
      await reveal(tester, find.text(l10n.meteredCreditsLeft(4)));

      repository.info = memberInfo(
        signedIn: true,
        credits: 104,
        available: 104,
        usingCredits: true,
      );
      await resumeTab(tester);
      await reveal(tester, find.text(l10n.meteredCreditsLeft(104)));
      expect(find.text(l10n.checkMeteredCreditsButton(3, 3)), findsOneWidget);
      expect(find.text(l10n.checkMeteredButton(3)), findsNothing);
      final checkButton = tester.widget<AppButton>(
        find.ancestor(
          of: find.text(l10n.checkMeteredCreditsButton(3, 3)),
          matching: find.byType(AppButton),
        ),
      );
      expect(checkButton.variant, AppButtonVariant.primary);
    });
  }

  testWidgets(
    'without free in-site checks, visitors are asked to sign in for credits',
    (tester) async {
      final browser = FakeBrowser();
      final repository = FakeTrackingRepository(
        info: memberInfo(
          signedIn: false,
          credits: 0,
          available: 0,
          monthlyLimit: 0,
        ),
        meteredAvailable: 0,
      );
      await pumpTrackApp(
        tester,
        browser: browser,
        repository: repository,
        size: mobileSize,
      );
      final l10n = lookupAppLocalizations(AppLanguage.th.locale);
      await importFiles(tester, browser, [
        'synthetic_bill.pdf',
      ], l10n.pickFilesButton);

      await reveal(tester, find.text(l10n.meteredCreditsOnly));
      expect(find.text(l10n.meteredSectionBodyCredits), findsOneWidget);
      expect(find.text(l10n.meteredSectionBody), findsNothing);
      expect(find.text(l10n.meteredUsedUp), findsNothing);
      expect(find.text(l10n.checkMeteredButton(4)), findsNothing);
      await tapVisible(tester, find.text(l10n.meteredSignInButton));
      final opened = browser.links.opened.single;
      expect(opened.path, '/account');
      expect(opened.fragment, isEmpty);

      await tapVisible(tester, find.text('KEXSYN000000001'));
      expect(find.text(l10n.meteredCreditsOnly), findsWidgets);
      expect(find.text(l10n.checkInSiteButton), findsNothing);
    },
  );

  testWidgets('when every carrier costs credits, Thailand Post waits for '
      '"check here" too', (tester) async {
    final browser = FakeBrowser();
    final paid = memberInfo(
      signedIn: false,
      credits: 0,
      available: 0,
      monthlyLimit: 0,
    );
    final repository = FakeTrackingRepository(
      info: ServiceInfo(
        trackingConfigured: true,
        maxItemsPerRequest: 50,
        availableCarriers: Carrier.values.toSet(),
        meteredCarriers: Carrier.values.toSet(),
        quota: paid.quota,
        site: const SiteInfo(
          membersEnabled: true,
          paidOnly: true,
          freeRecheckDays: 30,
        ),
      ),
      meteredAvailable: 0,
    );
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repository,
      size: mobileSize,
    );
    final l10n = lookupAppLocalizations(AppLanguage.th.locale);
    await importFiles(tester, browser, [
      'synthetic_bill.pdf',
    ], l10n.pickFilesButton);

    await reveal(tester, find.text(l10n.meteredCreditsOnlyPaid));
    expect(find.text(l10n.meteredSectionBodyPaid(30)), findsOneWidget);
    expect(find.text(l10n.meteredSectionBodyCredits), findsNothing);
    expect(find.text(l10n.meteredRecheckOnly(30)), findsNothing);
    expect(
      find.textContaining(l10n.meteredSectionTitle(1).split(' ').first),
      findsNothing,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.data != null &&
            List.generate(
              20,
              (i) => l10n.meteredSectionTitlePaid(i + 1),
            ).contains(widget.data),
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(l10n.checkAllButton(1).split(' (').first),
      findsNothing,
    );
    expect(find.text(l10n.quotaInfo(0, 300)), findsNothing);
    expect(repository.requests, isEmpty);
    await reveal(tester, find.text(l10n.footerFreePaid));
    expect(find.text(l10n.footerFree), findsNothing);

    await tapVisible(tester, find.text('EF000000001TH'));
    expect(find.text(l10n.meteredCreditsOnlyPaid), findsWidgets);
    expect(find.text(l10n.detailNotCheckedYet), findsNothing);
  });

  testWidgets('a member with no credits who never checked a number is '
      'offered a top-up, not a free check', (tester) async {
    final browser = FakeBrowser();
    final member = memberInfo(
      signedIn: true,
      credits: 0,
      available: 0,
      monthlyLimit: 0,
    );
    final repository = FakeTrackingRepository(
      info: ServiceInfo(
        trackingConfigured: true,
        maxItemsPerRequest: 50,
        availableCarriers: Carrier.values.toSet(),
        meteredCarriers: Carrier.values.toSet(),
        quota: member.quota,
        site: const SiteInfo(
          membersEnabled: true,
          paidOnly: true,
          freeRecheckDays: 30,
          signedIn: true,
        ),
      ),
      meteredAvailable: 0,
    );
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repository,
      size: mobileSize,
    );
    final l10n = lookupAppLocalizations(AppLanguage.th.locale);
    await importFiles(tester, browser, [
      'synthetic_bill.pdf',
    ], l10n.pickFilesButton);

    await reveal(tester, find.text(l10n.meteredCreditsOnlyPaid));
    expect(find.text(l10n.checkMeteredFreeButton), findsNothing);
    expect(find.text(l10n.meteredRecheckOnly(30)), findsNothing);
    expect(find.text(l10n.meteredTopUpButton), findsOneWidget);
    expect(repository.requests, isEmpty);

    await tapVisible(tester, find.text('EF000000001TH'));
    expect(find.text(l10n.checkInSiteButton), findsNothing);
    expect(find.text(l10n.checkInSiteRecheckHint(0, 30)), findsNothing);
  });

  testWidgets('a member with no credits left can still re-check numbers '
      'already paid for', (tester) async {
    final browser = FakeBrowser();
    final member = memberInfo(
      signedIn: true,
      credits: 0,
      available: 0,
      monthlyLimit: 0,
      freeRechecks: 3,
    );
    final repository = FakeTrackingRepository(
      info: ServiceInfo(
        trackingConfigured: true,
        maxItemsPerRequest: 2,
        availableCarriers: Carrier.values.toSet(),
        meteredCarriers: Carrier.values.toSet(),
        quota: member.quota,
        site: const SiteInfo(
          membersEnabled: true,
          paidOnly: true,
          freeRecheckDays: 30,
          signedIn: true,
        ),
      ),
      respond:
          (key) =>
              key.trackingNumber == 'EF000000001TH'
                  ? failedResult(key, TrackingErrorCode.creditsRequired)
                  : deliveredResult(key),
    );
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repository,
      size: mobileSize,
    );
    final l10n = lookupAppLocalizations(AppLanguage.th.locale);
    await importFiles(tester, browser, [
      'synthetic_bill.pdf',
    ], l10n.pickFilesButton);

    await reveal(tester, find.text(l10n.meteredRecheckOnly(30)));
    expect(find.text(l10n.meteredCreditsOnlyPaid), findsNothing);
    final title = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data)
        .firstWhere(
          (data) =>
              data != null &&
              List.generate(
                20,
                (i) => l10n.meteredSectionTitlePaid(i + 1),
              ).contains(data),
        );
    final count = List.generate(
      20,
      (i) => i + 1,
    ).firstWhere((i) => l10n.meteredSectionTitlePaid(i) == title);
    expect(count, greaterThan(2));

    expect(find.text(l10n.checkMeteredButton(count)), findsNothing);
    await tapVisible(tester, find.text(l10n.checkMeteredFreeButton));
    expect(
      repository.requests.expand((batch) => batch).length,
      count,
      reason: 'every number goes to the server, which charges only new ones',
    );
    expect(repository.requests.length, greaterThan(1));
    await reveal(tester, find.text(l10n.blockingCreditsRequired));
    expect(find.text(l10n.blockingQuotaExceeded), findsNothing);

    await tapVisible(tester, find.text('EF000000001TH'));
    expect(find.text(l10n.errorCreditsRequired), findsWidgets);
    expect(find.text(l10n.errorQuotaExceeded), findsNothing);
    expect(find.text(l10n.checkInSiteRecheckHint(0, 30)), findsOneWidget);
  });

  for (final size in [mobileSize, desktopSize]) {
    testWidgets('numbers without data keep loading, update by themselves and '
        'give up after ten minutes on ${size.width.toInt()} px', (
      tester,
    ) async {
      final browser = FakeBrowser();
      final slow = {'TH10001SYN0001', 'TH10002SYN0002'};
      final repository = FakeTrackingRepository(
        info: configured,
        respond:
            (key) =>
                slow.contains(key.trackingNumber)
                    ? failedResult(key, TrackingErrorCode.providerPending)
                    : deliveredResult(key),
      );
      await pumpTrackApp(
        tester,
        browser: browser,
        repository: repository,
        size: size,
      );
      final l10n = lookupAppLocalizations(AppLanguage.th.locale);
      Future<void> show(Finder finder) async {
        if (finder.evaluate().isEmpty) {
          for (final step in [200.0, -200.0]) {
            for (var i = 0; i < 30 && finder.evaluate().isEmpty; i++) {
              await tester.drag(pageScrollable, Offset(0, -step));
              await tester.pump(const Duration(milliseconds: 400));
            }
          }
        }
        await tester.ensureVisible(finder.first);
        await tester.pump(const Duration(milliseconds: 400));
      }

      await importFiles(tester, browser, [
        'synthetic_bill.pdf',
      ], l10n.pickFilesButton);
      final check = find.textContaining('เช็กสถานะทั้งหมด (');
      await show(check);
      await tester.tap(check.first);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      await show(find.text(l10n.waitingNotice(2)));
      expect(find.text(l10n.nothingToCheck), findsNothing);
      await show(find.text('TH10001SYN0001'));
      expect(find.text(l10n.statusWaiting), findsWidgets);
      expect(find.text(l10n.waitingDetail), findsWidgets);
      expect(find.text(l10n.statusCheckFailed), findsNothing);
      final first = repository.requests.length;

      slow.remove('TH10001SYN0001');
      await tester.pump(const Duration(seconds: 31));
      await tester.pump(const Duration(milliseconds: 400));
      expect(repository.requests, hasLength(first + 1));
      expect(repository.requests.last.map((key) => key.trackingNumber), {
        'TH10001SYN0001',
        'TH10002SYN0002',
      });
      await show(find.text(l10n.waitingNotice(1)));

      var waited = const Duration(seconds: 30);
      while (find.text(l10n.waitingNotice(1)).evaluate().isNotEmpty &&
          waited < const Duration(minutes: 15)) {
        await tester.pump(const Duration(seconds: 5));
        waited += const Duration(seconds: 5);
      }
      expect(waited.inMinutes, inInclusiveRange(9, 10));
      await tester.pumpAndSettle();
      expect(find.text(l10n.waitingNotice(1)), findsNothing);
      expect(repository.requests, hasLength(first + 20));
      await tester.pump(const Duration(minutes: 5));
      expect(repository.requests, hasLength(first + 20));

      await reveal(tester, find.text('TH10002SYN0002'));
      expect(find.text(l10n.statusNoDataYet), findsOneWidget);
      expect(find.text(l10n.errorProviderPending), findsOneWidget);
      await tapVisible(tester, find.text('TH10002SYN0002'));
      expect(
        find.text(l10n.carrierChoiceNoData(l10n.carrierFlash)),
        findsOneWidget,
      );
    });
  }

  testWidgets('a removed number is no longer asked for while it waits', (
    tester,
  ) async {
    final browser = FakeBrowser();
    final repository = FakeTrackingRepository(
      info: configured,
      respond: (key) => failedResult(key, TrackingErrorCode.providerPending),
    );
    await pumpTrackApp(tester, browser: browser, repository: repository);
    final l10n = lookupAppLocalizations(AppLanguage.th.locale);
    await tester.enterText(find.byType(TextField).first, 'TH10001SYN0001');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(repository.requests, hasLength(1));
    expect(find.text(l10n.waitingDetailLong), findsOneWidget);
    await tester.ensureVisible(find.text(l10n.removeButton));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(l10n.removeButton));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text(l10n.removeButton).last);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pumpAndSettle();
    await tester.pump(const Duration(minutes: 2));
    expect(repository.requests, hasLength(1));
  });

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
    FileTypeStack files() =>
        tester.widget(find.byType(FileTypeStack, skipOffstage: false));
    expect(files().spread, isFalse);
    expect(files().cardWidth, 54);
    browser.drop.hoverController.add(true);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text(l10n.dropZoneActive), findsOneWidget);
    expect(files().spread, isTrue);
    browser.drop.hoverController.add(false);
    browser.drop.dropController.add([fixtureFile('orders_with_carrier.xlsx')]);
    await tester.pumpAndSettle();
    expect(files().cardWidth, lessThan(54));
    expect(
      tester.widget<SourceBadge>(find.byType(SourceBadge).first).source.kind,
      SourceKind.excel,
    );
    await reveal(tester, find.text('EF000000003TH'));
    expect(find.text('TH10002SYN0002'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SourceGroupHeader),
        matching: find.text('XLSX'),
      ),
      findsOneWidget,
    );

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

    await reveal(tester, find.textContaining(l10n.sourceImageLabel));
    expect(find.textContaining(l10n.sourceImageLabel), findsWidgets);
    await reveal(tester, find.text('EF000000014TH'));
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
        final browser = FakeBrowser();
        await pumpTrackApp(
          tester,
          browser: browser,
          repository: FakeTrackingRepository(info: notConfigured),
          size: size,
        );
        final l10n = lookupAppLocalizations(AppLanguage.th.locale);

        await openSitePage(tester, l10n.navGuide);
        expect(find.text(l10n.leavePageConfirmTitle), findsNothing);
        expect(browser.links.navigated, [Uri.base.resolve('/guide')]);

        await importFiles(tester, browser, [
          'synthetic_bill.pdf',
        ], l10n.pickFilesButton);
        await openSitePage(tester, l10n.navHome);
        expect(find.text(l10n.leavePageConfirmTitle), findsOneWidget);
        await tester.tap(find.text(l10n.cancelButton).last);
        await tester.pumpAndSettle();
        expect(browser.links.navigated, hasLength(1));
        expect(find.text(l10n.sectionBills), findsOneWidget);

        await openSitePage(tester, l10n.navPrivacy);
        await tester.tap(find.text(l10n.leavePageButton));
        await tester.pumpAndSettle();
        expect(browser.links.navigated.last, Uri.base.resolve('/privacy'));
        expect(browser.links.opened, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final (label, size) in [
    ('mobile', mobileSize),
    ('desktop', desktopSize),
  ]) {
    testWidgets(
      'rows show their order and recipient, and search finds names on $label',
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
        await importFiles(tester, browser, [
          'synthetic_bill.pdf',
        ], l10n.pickFilesButton);

        await reveal(tester, find.text('ลูกค้าทดสอบ 1'));
        if (desktop) {
          expect(find.text(l10n.columnNo), findsOneWidget);
          expect(find.text(l10n.columnRecipient), findsOneWidget);
        } else {
          expect(find.text('1.'), findsOneWidget);
        }

        final search = find.widgetWithText(TextField, l10n.searchHint);
        await reveal(tester, search);
        await tester.enterText(search, 'ลูกค้า ทดสอบ 2');
        await tester.pumpAndSettle();
        await reveal(tester, find.text('TH10002SYN0002'));
        expect(find.text('TH10001SYN0001'), findsNothing);
        expect(find.text('ลูกค้าทดสอบ 1'), findsNothing);
        if (!desktop) {
          expect(find.text('2.'), findsOneWidget);
        }

        await tapVisible(tester, find.text('TH10002SYN0002'));
        expect(
          find.text(l10n.detailRecipient('ลูกค้าทดสอบ 2')),
          findsOneWidget,
        );
        await tester.tap(find.byTooltip(l10n.closeButton).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'a typed number is looked up without a bill or a carrier on $label',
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
        final field = find.widgetWithText(TextField, l10n.typedNumberHint);
        final lookUp = find.text(l10n.typedNumberButton);

        await reveal(tester, field);
        await tester.enterText(field, 'abc');
        await tapVisible(tester, lookUp);
        expect(find.text(l10n.typedNumberInvalid('ABC')), findsOneWidget);
        expect(repository.requests, isEmpty);

        await tester.enterText(field, ' ef000000009th ');
        await tapVisible(tester, lookUp);
        expect(repository.requests.single, const [
          TrackingKey(Carrier.thailandPost, 'EF000000009TH'),
        ]);
        expect(find.text('EF000000009TH'), findsWidgets);
        expect(find.text(l10n.detailTimeline), findsOneWidget);
        expect(find.textContaining(l10n.sourceManualTitle), findsWidgets);
        await tester.tap(find.byTooltip(l10n.closeButton).last);
        await tester.pumpAndSettle();

        await reveal(tester, field);
        await tester.enterText(field, 'KEXSYN000000009');
        await tapVisible(tester, lookUp);
        expect(repository.requests, hasLength(1));
        expect(find.text(l10n.detailNotCheckedMetered), findsOneWidget);
        await tester.tap(find.text(l10n.checkInSiteButton));
        await tester.pumpAndSettle();
        expect(repository.requests.last, const [
          TrackingKey(Carrier.other, 'KEXSYN000000009'),
        ]);
        await tester.tap(find.byTooltip(l10n.closeButton).last);
        await tester.pumpAndSettle();

        await reveal(tester, field);
        await tester.enterText(field, 'EF000000009TH, KEXSYN000000009');
        await tapVisible(tester, lookUp);
        expect(find.text(l10n.typedNumbersAdded(0)), findsOneWidget);
        expect(repository.requests, hasLength(2));
        await reveal(tester, find.text(l10n.sourceManualTitle));
        expect(find.text(l10n.sourceManualTitle), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'an unknown or not-found carrier can be chosen from the detail, the list and the typed box on $label',
      (tester) async {
        final browser = FakeBrowser();
        TrackingResult notFound(TrackingKey key) => TrackingResult(
          carrier: key.carrier,
          trackingNumber: key.trackingNumber,
          ok: true,
          status: ShipmentStatus.notFound,
        );
        final repository = FakeTrackingRepository(
          info: configured,
          respond: notFound,
        );
        await pumpTrackApp(
          tester,
          browser: browser,
          repository: repository,
          size: size,
        );
        final l10n = lookupAppLocalizations(AppLanguage.th.locale);
        final field = find.widgetWithText(TextField, l10n.typedNumberHint);
        final lookUp = find.text(l10n.typedNumberButton);
        Finder option(String name) => find.descendant(
          of: find.byType(CarrierPicker),
          matching: find.text(name),
        );

        await reveal(tester, field);
        await tester.enterText(field, '800000000017');
        await tapVisible(tester, lookUp);
        expect(repository.requests.last, const [
          TrackingKey(Carrier.other, '800000000017'),
        ]);
        expect(find.text(l10n.carrierChoiceTitle), findsOneWidget);
        expect(find.text(l10n.carrierChoiceUnknown), findsOneWidget);
        expect(option(l10n.carrierThailandPost), findsNothing);
        expect(option(l10n.carrierFlash), findsNothing);

        await tapVisible(tester, option(l10n.carrierJt));
        expect(repository.requests.last, const [
          TrackingKey(Carrier.jt, '800000000017'),
        ]);
        expect(
          find.text(l10n.carrierChoiceNotFound(l10n.carrierJt)),
          findsOneWidget,
        );
        await tapVisible(tester, find.byTooltip(l10n.closeButton).last);
        expect(find.text(l10n.carrierChoiceTitle), findsNothing);

        repository.respond = deliveredResult;
        await tapVisible(tester, find.text(l10n.chooseCarrierButton));
        expect(find.byType(AlertDialog), findsOneWidget);
        await tapVisible(tester, option(l10n.carrierKex));
        expect(repository.requests.last, const [
          TrackingKey(Carrier.kex, '800000000017'),
        ]);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text(l10n.chooseCarrierButton), findsNothing);

        await reveal(tester, find.byType(CarrierDropdown));
        await tester.tap(find.byType(CarrierDropdown));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.carrierThailandPost).last);
        await tester.pumpAndSettle();
        await tester.enterText(field, '800000000024');
        await tapVisible(tester, lookUp);
        expect(
          find.text(
            l10n.typedNumberInvalidForCarrier(
              '800000000024',
              l10n.carrierThailandPost,
            ),
          ),
          findsOneWidget,
        );
        expect(repository.requests, hasLength(3));

        await tester.tap(find.byType(CarrierDropdown));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.carrierJt).last);
        await tester.pumpAndSettle();
        await tester.enterText(field, '800000000024');
        await tapVisible(tester, lookUp);
        expect(repository.requests.last, const [
          TrackingKey(Carrier.jt, '800000000024'),
        ]);
        expect(find.text(l10n.carrierChoiceTitle), findsNothing);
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
