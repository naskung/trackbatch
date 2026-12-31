import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/l10n/app_language.dart';
import 'package:trackbatch/features/site/domain/site_info.dart';
import 'package:trackbatch/features/site/widgets/account_menu.dart';
import 'package:trackbatch/features/site/widgets/site_header.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/l10n/generated/app_localizations.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';
import '../helpers/fixtures.dart';

FakeTrackingRepository memberRepository(MemberSummary member) =>
    FakeTrackingRepository(
      info: ServiceInfo(
        trackingConfigured: false,
        maxItemsPerRequest: 50,
        availableCarriers: const {},
        site: SiteInfo(membersEnabled: true, signedIn: true, member: member),
      ),
    );

Finder inHeader(Finder finder) =>
    find.descendant(of: find.byType(SiteHeader), matching: finder);

void main() {
  final l10n = lookupAppLocalizations(AppLanguage.th.locale);

  for (final language in AppLanguage.values) {
    final text = lookupAppLocalizations(language.locale);
    for (final width in [320.0, 390.0, 720.0, 1280.0]) {
      testWidgets('the account menu button fits the header at '
          '${width.toInt()} px in ${language.code}', (tester) async {
        final browser = FakeBrowser()..language.code = language.code;
        await pumpTrackApp(
          tester,
          browser: browser,
          repository: memberRepository(const MemberSummary(credits: 1250)),
          size: Size(width, 800),
        );
        expect(tester.takeException(), isNull);
        final button = tester.getRect(inHeader(find.byType(AccountMenu)));
        final brand = tester.getRect(inHeader(find.text(text.appTitle)));
        expect(inHeader(find.text(text.navAccount)), findsOneWidget);
        expect(inHeader(find.text('1,250')), findsOneWidget);
        expect(button.right, lessThanOrEqualTo(width - 20));
        expect(button.left, greaterThan(brand.right));
        if (width <= 720) {
          expect(button.center.dy, closeTo(brand.center.dy, 2));
        }
      });
    }
  }

  testWidgets('the menu shows the balance, a low-credit warning, waiting '
      'transfers and the shortcuts', (tester) async {
    final browser = FakeBrowser();
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: memberRepository(
        const MemberSummary(
          credits: 12,
          pendingTransfers: 2,
          transferOpen: true,
        ),
      ),
      size: mobileSize,
    );
    expect(find.byKey(const Key('account-warn-dot')), findsOneWidget);
    await tester.tap(inHeader(find.byType(AccountMenu)));
    await tester.pumpAndSettle();
    for (final shown in [
      l10n.accountMenuBalance,
      l10n.accountMenuCredits('12'),
      l10n.accountMenuCheckable('12'),
      l10n.accountWarnLow('12'),
      l10n.accountMenuPending('2'),
      l10n.accountMenuTopUp,
      l10n.accountMenuTransfer,
      l10n.accountMenuSignOut,
    ]) {
      expect(find.text(shown), findsOneWidget, reason: shown);
    }
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text(l10n.accountMenuTransfer));
    await tester.pumpAndSettle();
    expect(browser.links.navigated, [Uri.base.resolve('/account#transfer')]);

    await tester.tap(inHeader(find.byType(AccountMenu)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.accountMenuTopUp));
    await tester.pumpAndSettle();
    expect(browser.links.navigated.last, Uri.base.resolve('/account#topup'));

    await tester.tap(inHeader(find.byType(AccountMenu)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.accountMenuSignOut));
    await tester.pumpAndSettle();
    expect(browser.links.posted, [Uri.base.resolve('/account/logout')]);
  });

  testWidgets('the button and the menu show the Google name, and the picture '
      'comes from our own site', (tester) async {
    await pumpTrackApp(
      tester,
      browser: FakeBrowser(),
      repository: memberRepository(
        const MemberSummary(
          credits: 50,
          name: 'Somchai Tester',
          picture: '/account/picture?v=abc',
        ),
      ),
      size: desktopSize,
    );
    expect(tester.takeException(), isNull);
    final name = inHeader(find.text('Somchai Tester'));
    expect(name, findsOneWidget);
    expect(inHeader(find.text(l10n.navAccount)), findsNothing);
    expect(
      tester.widget<Text>(name).semanticsLabel,
      '${l10n.navAccount}: Somchai Tester',
    );
    final picture =
        tester.widget<Image>(inHeader(find.byType(Image))).image
            as NetworkImage;
    expect(picture.url, Uri.base.resolve('/account/picture?v=abc').toString());
    await tester.tap(inHeader(find.byType(AccountMenu)));
    await tester.pumpAndSettle();
    expect(find.text('Somchai Tester'), findsNWidgets(2));
    expect(find.text(l10n.navAccount), findsOneWidget);
  });

  testWidgets('a phone shows the first name only and keeps the full name in '
      'the menu', (tester) async {
    await pumpTrackApp(
      tester,
      browser: FakeBrowser(),
      repository: memberRepository(
        const MemberSummary(credits: 50, name: 'Somchai Tester'),
      ),
      size: mobileSize,
    );
    expect(inHeader(find.text('Somchai')), findsOneWidget);
    expect(inHeader(find.byType(Image)), findsNothing);
    expect(find.text('Somchai Tester'), findsNothing);
    await tester.tap(inHeader(find.byType(AccountMenu)));
    await tester.pumpAndSettle();
    expect(find.text('Somchai Tester'), findsOneWidget);
  });

  testWidgets('an empty account warns and offers no transfer report when the '
      'shop takes no transfers', (tester) async {
    await pumpTrackApp(
      tester,
      browser: FakeBrowser(),
      repository: memberRepository(const MemberSummary(credits: 0)),
      size: desktopSize,
    );
    await tester.tap(inHeader(find.byType(AccountMenu)));
    await tester.pumpAndSettle();
    expect(find.text(l10n.accountWarnEmpty), findsOneWidget);
    expect(find.text(l10n.accountWarnEmptyCredits), findsNothing);
    expect(find.text(l10n.accountMenuCheckable('0')), findsNothing);
    expect(find.text(l10n.accountMenuTransfer), findsNothing);
    expect(find.text(l10n.accountMenuPending('0')), findsNothing);
  });

  testWidgets('an empty account never mentions a free quota the site does '
      'not give', (tester) async {
    await pumpTrackApp(
      tester,
      browser: FakeBrowser(),
      repository: memberRepository(
        const MemberSummary(credits: 0, creditsOnly: true),
      ),
      size: desktopSize,
    );
    await tester.tap(inHeader(find.byType(AccountMenu)));
    await tester.pumpAndSettle();
    expect(find.text(l10n.accountWarnEmptyCredits), findsOneWidget);
    expect(find.text(l10n.accountWarnEmpty), findsNothing);
  });

  testWidgets('when every carrier costs credits the menu speaks of every '
      'number', (tester) async {
    await pumpTrackApp(
      tester,
      browser: FakeBrowser(),
      repository: memberRepository(
        const MemberSummary(credits: 12, creditsOnly: true, paidOnly: true),
      ),
      size: desktopSize,
    );
    await tester.tap(inHeader(find.byType(AccountMenu)));
    await tester.pumpAndSettle();
    expect(find.text(l10n.accountMenuCheckablePaid('12')), findsOneWidget);
    expect(find.text(l10n.accountMenuCheckable('12')), findsNothing);
    expect(
      const MemberSummary(credits: 12, paidOnly: true).withCredits(0).warnings,
      [CreditWarning.empty],
    );
  });

  testWidgets('an empty account in paid-only mode never promises free checks', (
    tester,
  ) async {
    await pumpTrackApp(
      tester,
      browser: FakeBrowser(),
      repository: memberRepository(
        const MemberSummary(credits: 0, creditsOnly: true, paidOnly: true),
      ),
      size: desktopSize,
    );
    await tester.tap(inHeader(find.byType(AccountMenu)));
    await tester.pumpAndSettle();
    expect(find.text(l10n.accountWarnEmptyPaid), findsOneWidget);
    expect(find.text(l10n.accountWarnEmptyCredits), findsNothing);
  });

  testWidgets('credits about to expire are named with their date', (
    tester,
  ) async {
    await pumpTrackApp(
      tester,
      browser: FakeBrowser(),
      repository: memberRepository(
        MemberSummary(
          credits: 300,
          expiringCredits: 40,
          expiresOn: DateTime(2027, 1, 2),
          expiringSoon: true,
        ),
      ),
      size: desktopSize,
    );
    await tester.tap(inHeader(find.byType(AccountMenu)));
    await tester.pumpAndSettle();
    expect(
      find.text(l10n.accountWarnExpiring('40', '2 ม.ค. 2570')),
      findsOneWidget,
    );
  });

  testWidgets('signing out with a list asks first, like leaving the page', (
    tester,
  ) async {
    final browser = FakeBrowser();
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: memberRepository(const MemberSummary(credits: 50)),
      size: desktopSize,
    );
    expect(find.byKey(const Key('account-warn-dot')), findsNothing);
    browser.picker.next = [fixtureFile('synthetic_bill.pdf')];
    await tapVisible(tester, find.text(l10n.pickFilesButton));
    await tester.tap(inHeader(find.byType(AccountMenu)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.accountMenuSignOut));
    await tester.pumpAndSettle();
    expect(find.text(l10n.leavePageConfirmTitle), findsOneWidget);
    await tester.tap(find.text(l10n.cancelButton).last);
    await tester.pumpAndSettle();
    expect(browser.links.posted, isEmpty);
    await tester.tap(inHeader(find.byType(AccountMenu)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.accountMenuSignOut));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.leavePageButton));
    await tester.pumpAndSettle();
    expect(browser.links.posted, [Uri.base.resolve('/account/logout')]);
  });

  test('the member block reads the Google name and takes a picture only from '
      'our own address', () {
    final member =
        MemberSummary.fromJson({
          'credits': 15,
          'name': ' Somchai Tester ',
          'picture': '/account/picture?v=abc',
        })!;
    expect(member.name, 'Somchai Tester');
    expect(member.firstName, 'Somchai');
    expect(member.picture, '/account/picture?v=abc');
    expect(member.withCredits(3).name, 'Somchai Tester');
    expect(member.withCredits(3).picture, '/account/picture?v=abc');
    for (final foreign in [
      'https://lh3.googleusercontent.com/a/photo',
      '//example.test/account/picture?v=abc',
      '/media/sponsor/1',
      7,
      null,
    ]) {
      expect(
        MemberSummary.fromJson({'credits': 1, 'picture': foreign})!.picture,
        isNull,
        reason: '$foreign',
      );
    }
    final unnamed = MemberSummary.fromJson({'credits': 1})!;
    expect(unnamed.name, isEmpty);
    expect(unnamed.firstName, isEmpty);
  });

  test('the member block keeps live credits and orders warnings', () {
    final member =
        MemberSummary.fromJson({
          'credits': 15,
          'lowCredits': 20,
          'expiringCredits': 15,
          'expiresOn': '2027-01-02',
          'expiringSoon': true,
          'pendingTransfers': 1,
          'transferOpen': true,
          'creditsOnly': true,
        })!;
    expect(member.expiresOn, DateTime(2027, 1, 2));
    expect(member.creditsOnly, isTrue);
    expect(member.withCredits(0).creditsOnly, isTrue);
    expect(MemberSummary.fromJson({'credits': 1})!.creditsOnly, isFalse);
    expect(member.paidOnly, isFalse);
    expect(
      MemberSummary.fromJson({
        'credits': 1,
      }, paidOnly: true)!.withCredits(3).paidOnly,
      isTrue,
    );
    expect(member.warnings, [CreditWarning.low, CreditWarning.expiring]);
    expect(member.withCredits(0).warnings, [
      CreditWarning.empty,
      CreditWarning.expiring,
    ]);
    expect(member.withCredits(500).warnings, [CreditWarning.expiring]);
    expect(member.withCredits(null), same(member));
    expect(MemberSummary.fromJson('nope'), isNull);
    expect(
      SiteInfo.fromJson({
        'signedIn': false,
        'member': {'credits': 5},
      }).member,
      isNull,
    );
  });
}
