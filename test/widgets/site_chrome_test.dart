import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trackbatch/core/app_version.dart';
import 'package:trackbatch/core/browser/browser_services.dart';
import 'package:trackbatch/core/l10n/app_language.dart';
import 'package:trackbatch/features/bill_import/widgets/typed_number_bar.dart';
import 'package:trackbatch/features/presence/data/presence_reporter.dart';
import 'package:trackbatch/features/site/domain/chat_message.dart';
import 'package:trackbatch/features/site/domain/site_info.dart';
import 'package:trackbatch/features/site/widgets/ad_zone_box.dart';
import 'package:trackbatch/features/site/widgets/chat_dock.dart';
import 'package:trackbatch/features/site/widgets/consent_bar.dart';
import 'package:trackbatch/features/site/widgets/site_footer.dart';
import 'package:trackbatch/features/site/widgets/site_header.dart';
import 'package:trackbatch/features/site/widgets/site_layout.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/l10n/generated/app_localizations.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';

const wideSize = Size(1600, 900);

final support = SupportInfo(
  phone: '02-000-0000',
  tel: Uri.parse('tel:020000000'),
  hours: '09:00-18:00',
  days: SupportDays.monSat,
);

final adSponsor = SponsorInfo(
  title: 'Synthetic sponsor',
  link: Uri.parse('https://sponsor.example.test/offer'),
  image: '/media/sponsor/ad-1.png',
);

final rightZone = ZoneInfo(close: 'sponsor', items: [adSponsor]);

SponsorInfo banner(String title) =>
    SponsorInfo(title: title, image: '/media/sponsor/$title');

Finder zoneBox(AdZone zone) => find.byKey(ValueKey(zone));

FakeTrackingRepository repositoryWith(SiteInfo site) => FakeTrackingRepository(
  info: ServiceInfo(
    trackingConfigured: false,
    maxItemsPerRequest: 50,
    availableCarriers: const {},
    site: site,
  ),
);

Finder within(Type parent, Finder finder) =>
    find.descendant(of: find.byType(parent), matching: finder);

void main() {
  final l10n = lookupAppLocalizations(AppLanguage.th.locale);

  for (final (label, size) in [
    ('mobile', mobileSize),
    ('desktop', desktopSize),
  ]) {
    testWidgets('the header has the site links on $label', (tester) async {
      final browser = FakeBrowser();
      await pumpTrackApp(
        tester,
        browser: browser,
        repository: repositoryWith(const SiteInfo(membersEnabled: true)),
        size: size,
      );

      for (final text in [
        l10n.navHome,
        l10n.navNearby,
        l10n.navGuide,
        l10n.navArticles,
        l10n.navPrivacy,
        l10n.navSignIn,
      ]) {
        expect(within(SiteHeader, find.text(text)), findsOneWidget);
      }
      expect(within(SiteHeader, find.text(l10n.navAccount)), findsNothing);
      expect(
        within(SiteHeader, find.text(l10n.navStart)),
        size == desktopSize ? findsOneWidget : findsNothing,
      );

      final account = find.ancestor(
        of: within(SiteHeader, find.text(l10n.navSignIn)),
        matching: find.bySubtype<OutlinedButton>(),
      );
      expect(account, findsOneWidget);
      expect(
        find.descendant(of: account, matching: find.byIcon(Icons.person)),
        findsOneWidget,
      );
      await tester.tap(account);
      await tester.pumpAndSettle();
      expect(browser.links.navigated, [Uri.base.resolve('/account')]);
      expect(tester.takeException(), isNull);
    });
  }

  for (final language in AppLanguage.values) {
    final text = lookupAppLocalizations(language.locale);
    for (final signedIn in [false, true]) {
      final label = signedIn ? text.navAccount : text.navSignIn;
      for (final width in [320.0, 360.0, 390.0, 640.0, 700.0, 720.0]) {
        testWidgets(
          'the account button sits on the top row beside the brand at '
          '${width.toInt()} px in ${language.code}, signed in: $signedIn',
          (tester) async {
            final browser = FakeBrowser()..language.code = language.code;
            await pumpTrackApp(
              tester,
              browser: browser,
              repository: repositoryWith(
                SiteInfo(membersEnabled: true, signedIn: signedIn),
              ),
              size: Size(width, 800),
            );
            expect(tester.takeException(), isNull);
            final button = tester.getRect(
              find.ancestor(
                of: within(SiteHeader, find.text(label)),
                matching: find.bySubtype<OutlinedButton>(),
              ),
            );
            final brand = tester.getRect(
              within(SiteHeader, find.text(text.appTitle)),
            );
            final menu = tester.getRect(
              within(SiteHeader, find.byTooltip(text.languageLabel)),
            );
            final home = tester.getRect(
              within(SiteHeader, find.text(text.navHome)),
            );
            expect(button.right, lessThanOrEqualTo(width - 20));
            expect(button.left, greaterThan(brand.right));
            expect(button.center.dy, closeTo(brand.center.dy, 2));
            expect(menu.top, greaterThan(button.bottom));
            expect(menu.right, lessThanOrEqualTo(width - 20));
            expect(home.center.dy, closeTo(menu.center.dy, 2));
            expect(within(SiteHeader, find.text(text.navStart)), findsNothing);
          },
        );
      }
    }
  }

  testWidgets('the couriers near me link leaves for the site page', (
    tester,
  ) async {
    final browser = FakeBrowser();
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repositoryWith(const SiteInfo()),
    );
    await tapVisible(tester, within(SiteHeader, find.text(l10n.navNearby)));
    expect(browser.links.navigated, [Uri.base.resolve('/nearby')]);
    await tapVisible(tester, within(SiteFooter, find.text(l10n.navNearby)));
    expect(browser.links.navigated, hasLength(2));
    expect(browser.links.opened, isEmpty);
  });

  testWidgets('the articles link leaves for the site page', (tester) async {
    final browser = FakeBrowser();
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repositoryWith(const SiteInfo()),
    );
    await tapVisible(tester, within(SiteHeader, find.text(l10n.navArticles)));
    await tapVisible(tester, within(SiteFooter, find.text(l10n.navArticles)));
    expect(browser.links.navigated, [
      Uri.base.resolve('/articles'),
      Uri.base.resolve('/articles'),
    ]);
    expect(browser.links.opened, isEmpty);
  });

  testWidgets('a signed-in member sees the account link', (tester) async {
    await pumpTrackApp(
      tester,
      browser: FakeBrowser(),
      repository: repositoryWith(
        const SiteInfo(membersEnabled: true, signedIn: true),
      ),
    );
    expect(within(SiteHeader, find.text(l10n.navAccount)), findsOneWidget);
    expect(within(SiteHeader, find.text(l10n.navSignIn)), findsNothing);
  });

  testWidgets('without members the header has no account link', (tester) async {
    await pumpTrackApp(
      tester,
      browser: FakeBrowser(),
      repository: repositoryWith(const SiteInfo()),
    );
    expect(within(SiteHeader, find.text(l10n.navSignIn)), findsNothing);
    expect(within(SiteHeader, find.text(l10n.navAccount)), findsNothing);
    expect(within(SiteHeader, find.bySubtype<OutlinedButton>()), findsNothing);
  });

  testWidgets('the header language menu switches the page', (tester) async {
    final browser = FakeBrowser();
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repositoryWith(const SiteInfo()),
    );
    await tester.tap(within(SiteHeader, find.byTooltip(l10n.languageLabel)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppLanguage.en.nativeName).last);
    await tester.pumpAndSettle();

    final en = lookupAppLocalizations(AppLanguage.en.locale);
    expect(within(SiteHeader, find.text(en.navHome)), findsOneWidget);
    expect(within(SiteFooter, find.text(en.footerCookies)), findsOneWidget);
    expect(browser.language.code, 'en');
  });

  testWidgets('the footer shows support, visitor counts and site links', (
    tester,
  ) async {
    final browser = FakeBrowser();
    final presence = PresenceReporter(
      client: MockClient(
        (_) async => http.Response('{"online":3,"visitors":120}', 200),
      ),
      baseUri: Uri.parse('https://example.test/track/'),
      isVisible: () => true,
    );
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repositoryWith(SiteInfo(support: support)),
      presence: presence,
    );
    await tester.runAsync(presence.ping);
    await tester.pumpAndSettle();

    await reveal(tester, find.text(l10n.footerOnline(3)));
    expect(find.text(l10n.footerVisitors(120)), findsOneWidget);
    final version = tester.widget<Text>(
      within(SiteFooter, find.text(l10n.footerVersion(appVersion))),
    );
    expect(version.style?.fontSize, 12);
    expect(
      find.text(
        ' · ${l10n.footerSupportHours('09:00-18:00', l10n.supportDaysMonSat)}',
      ),
      findsOneWidget,
    );

    await tapVisible(tester, within(SiteFooter, find.text('02-000-0000')));
    expect(browser.links.opened, [Uri.parse('tel:020000000')]);

    await tapVisible(tester, within(SiteFooter, find.text(l10n.footerCookies)));
    expect(browser.links.navigated, [Uri.base.resolve('/privacy#cookies')]);

    await tapVisible(tester, within(SiteFooter, find.text(l10n.navTerms)));
    expect(browser.links.navigated.last, Uri.base.resolve('/terms'));

    await tapVisible(tester, within(SiteFooter, find.text(l10n.navStart)));
    expect(browser.links.navigated, hasLength(2));
    expect(tester.takeException(), isNull);
  });

  for (final (label, size) in [
    ('mobile', mobileSize),
    ('desktop', desktopSize),
  ]) {
    for (final choice in ConsentChoice.values) {
      testWidgets('the cookie bar stays until it is ${choice.name} on $label', (
        tester,
      ) async {
        final browser = FakeBrowser();
        browser.site.choice = null;
        await pumpTrackApp(
          tester,
          browser: browser,
          repository: repositoryWith(const SiteInfo(adsEnabled: true)),
          size: size,
        );

        expect(find.byType(ConsentBar), findsOneWidget);
        expect(
          find.textContaining(l10n.consentBodyAds, findRichText: true),
          findsOneWidget,
        );
        browser.language.code = null;

        await tester.tap(
          within(
            ConsentBar,
            find.text(
              choice == ConsentChoice.accepted
                  ? l10n.consentAccept
                  : l10n.consentDecline,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(browser.site.choice, choice);
        expect(browser.language.code, 'th');
        expect(find.byType(ConsentBar), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('choosing on the cookie bar sends a heartbeat right away', (
    tester,
  ) async {
    final browser = FakeBrowser();
    browser.site.choice = null;
    final choices = <ConsentChoice?>[];
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repositoryWith(const SiteInfo()),
      presence: PresenceReporter(
        client: MockClient((request) async {
          expect(request.body, isEmpty);
          choices.add(browser.site.choice);
          return http.Response('{"online":1,"visitors":1}', 200);
        }),
        baseUri: Uri.parse('https://example.test/track/'),
        isVisible: () => true,
      ),
    );
    expect(choices, isEmpty);

    await tester.tap(within(ConsentBar, find.text(l10n.consentAccept)));
    await tester.pumpAndSettle();
    expect(choices, [ConsentChoice.accepted]);
  });

  testWidgets('the cookie bar links to the cookie section', (tester) async {
    final browser = FakeBrowser();
    browser.site.choice = null;
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repositoryWith(const SiteInfo()),
    );
    expect(
      find.textContaining(l10n.consentBody, findRichText: true),
      findsOneWidget,
    );
    await tester.tapOnText(find.textRange.ofSubstring(l10n.consentMore));
    await tester.pumpAndSettle();
    expect(browser.links.navigated, [Uri.base.resolve('/privacy#cookies')]);
    expect(browser.site.choice, isNull);
  });

  testWidgets('a visitor who already chose sees no cookie bar', (tester) async {
    await pumpTrackApp(
      tester,
      browser: FakeBrowser(),
      repository: repositoryWith(const SiteInfo(adsEnabled: true)),
    );
    expect(find.byType(ConsentBar), findsNothing);
  });

  for (final (label, size) in [
    ('mobile', mobileSize),
    ('desktop', desktopSize),
  ]) {
    testWidgets('chat sends only the typed text and shows replies on $label', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final chat = FakeChatRepository();
      await pumpTrackApp(
        tester,
        browser: FakeBrowser(),
        repository: repositoryWith(
          SiteInfo(support: support, chatEnabled: true),
        ),
        chatRepository: chat,
        size: size,
      );
      expect(chat.reads, isEmpty);

      final launcher =
          size == mobileSize
              ? find.byTooltip(l10n.chatOpen)
              : within(ChatDock, find.text(l10n.chatOpen));
      await tester.tap(launcher);
      await tester.pumpAndSettle();
      expect(within(ChatDock, find.text(l10n.chatTitle)), findsOneWidget);
      expect(find.textContaining(l10n.chatNote), findsOneWidget);

      await tester.enterText(
        within(ChatDock, find.byType(TextField)),
        'สอบถามหน่อยครับ',
      );
      await tester.tap(within(ChatDock, find.text(l10n.chatSend)));
      await tester.pumpAndSettle();
      expect(chat.sent, ['สอบถามหน่อยครับ']);
      expect(within(ChatDock, find.text('สอบถามหน่อยครับ')), findsOneWidget);

      chat.reply('ได้เลยครับ');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(within(ChatDock, find.text('ได้เลยครับ')), findsOneWidget);
      expect(find.semantics.byLabel(RegExp('สอบถามหน่อยครับ')), findsOne);
      expect(find.semantics.byLabel(RegExp('ได้เลยครับ')), findsOne);

      expect(
        find.semantics.byLabel(l10n.chatClose).evaluate().single.label,
        l10n.chatClose,
      );
      await tester.tap(within(ChatDock, find.byTooltip(l10n.chatClose)));
      await tester.pumpAndSettle();
      expect(within(ChatDock, find.text(l10n.chatTitle)), findsNothing);

      chat.reply('ยังอยู่ไหมครับ');
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('${l10n.chatOpen}, ${l10n.chatUnread}'),
        findsOneWidget,
      );
      semantics.dispose();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a refused chat message says why', (tester) async {
    final chat = FakeChatRepository()..failNext = ChatSendError.tooFast;
    await pumpTrackApp(
      tester,
      browser: FakeBrowser(),
      repository: repositoryWith(const SiteInfo(chatEnabled: true)),
      chatRepository: chat,
    );
    await tester.tap(within(ChatDock, find.text(l10n.chatOpen)));
    await tester.pumpAndSettle();
    await tester.enterText(within(ChatDock, find.byType(TextField)), 'hi');
    await tester.tap(within(ChatDock, find.text(l10n.chatSend)));
    await tester.pumpAndSettle();
    expect(find.text(l10n.chatErrorLimit), findsOneWidget);
    expect(chat.sent, isEmpty);
  });

  testWidgets('without chat the page has no chat button', (tester) async {
    final chat = FakeChatRepository();
    await pumpTrackApp(
      tester,
      browser: FakeBrowser(),
      repository: repositoryWith(const SiteInfo()),
      chatRepository: chat,
    );
    expect(find.text(l10n.chatOpen), findsNothing);
    expect(chat.reads, isEmpty);
  });

  testWidgets('screen readers can use the brand, chat, close and ad buttons', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final browser = FakeBrowser();
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repositoryWith(
        SiteInfo(chatEnabled: true, zones: {AdZone.right: rightZone}),
      ),
      chatRepository: FakeChatRepository(),
      size: wideSize,
    );

    for (final label in [l10n.chatOpen, l10n.adClose, adSponsor.title]) {
      expect(find.semantics.byLabel(label).evaluate().single.label, label);
    }

    tester.semantics.tap(find.semantics.byLabel(adSponsor.title));
    expect(browser.links.opened, [adSponsor.link]);

    tester.semantics.tap(find.semantics.byLabel(l10n.chatOpen));
    await tester.pumpAndSettle();
    expect(within(ChatDock, find.text(l10n.chatTitle)), findsOneWidget);
    final field = within(ChatDock, find.byType(TextField));
    expect(tester.getSemantics(field).label, contains(l10n.chatInputLabel));
    await tester.showKeyboard(field);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(field).label, contains(l10n.chatInputLabel));

    tester.semantics.tap(find.semantics.byLabel(l10n.adClose));
    await tester.pumpAndSettle();
    expect(browser.site.closedAds, ['sponsor']);

    tester.semantics.tap(find.semantics.byLabel(l10n.appTitle).first);
    await tester.pumpAndSettle();
    expect(browser.links.navigated, [Uri.base.resolve('/')]);
    semantics.dispose();
  });

  testWidgets('an empty sponsor slot offers a call and the chat', (
    tester,
  ) async {
    final browser = FakeBrowser();
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repositoryWith(
        SiteInfo(
          support: support,
          chatEnabled: true,
          zones: const {AdZone.right: ZoneInfo(close: 'sponsor')},
        ),
      ),
      chatRepository: FakeChatRepository(),
    );

    await reveal(tester, find.text(l10n.sponsorEmptyTitle));
    expect(within(AdZoneBox, find.text(l10n.adLabel.toUpperCase())), findsOne);
    await tapVisible(
      tester,
      within(AdZoneBox, find.text(l10n.sponsorCall('02-000-0000'))),
    );
    expect(browser.links.opened, [Uri.parse('tel:020000000')]);

    await tapVisible(tester, within(AdZoneBox, find.text(l10n.chatOpen)));
    expect(within(ChatDock, find.text(l10n.chatTitle)), findsOneWidget);
    await tester.tap(within(ChatDock, find.byTooltip(l10n.chatClose)));
    await tester.pumpAndSettle();

    await tapVisible(tester, within(AdZoneBox, find.byTooltip(l10n.adClose)));
    expect(browser.site.closedAds, ['sponsor']);
    expect(find.byType(AdZoneBox), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final (label, size, rail) in [
    ('mobile', mobileSize, false),
    ('desktop', desktopSize, false),
    ('a wide screen', wideSize, true),
  ]) {
    testWidgets('a sponsor ad opens in a new tab on $label', (tester) async {
      final browser = FakeBrowser();
      await pumpTrackApp(
        tester,
        browser: browser,
        repository: repositoryWith(SiteInfo(zones: {AdZone.right: rightZone})),
        size: size,
      );

      if (!rail) {
        await reveal(tester, find.byType(AdZoneBox));
      }
      expect(find.byType(AdZoneBox), findsOneWidget);
      expect(
        within(CustomScrollView, find.byType(AdZoneBox)),
        rail ? findsNothing : findsOneWidget,
      );
      if (rail) {
        final box = tester.getRect(find.byType(AdZoneBox));
        expect(box.left, greaterThanOrEqualTo(wideSize.width - 24 - 180));
        final content = tester.getRect(find.text(l10n.dropZoneTitle).first);
        expect(content.right, lessThan(box.left));
      }

      final image = find.ancestor(
        of: find.byType(Image),
        matching: find.byType(InkWell),
      );
      tester.widget<InkWell>(image.first).onTap!();
      expect(browser.links.opened, [
        Uri.parse('https://sponsor.example.test/offer'),
      ]);
      expect(browser.links.navigated, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  final everyZone = {
    for (final zone in AdZone.values)
      zone: ZoneInfo(
        close: zone == AdZone.corner ? 'ad' : zone.name,
        items: [banner('zone-${zone.name}')],
      ),
  };

  for (final (label, size) in [
    ('mobile', mobileSize),
    ('desktop', desktopSize),
    ('a wide screen', wideSize),
  ]) {
    testWidgets('every ad zone has its own place on $label', (tester) async {
      final browser = FakeBrowser();
      await pumpTrackApp(
        tester,
        browser: browser,
        repository: repositoryWith(
          SiteInfo(chatEnabled: true, zones: everyZone),
        ),
        chatRepository: FakeChatRepository(),
        size: size,
      );
      final rails = size == wideSize;
      final drop = tester.getRect(find.text(l10n.dropZoneTitle).first);
      final top = tester.getRect(zoneBox(AdZone.top));
      expect(top.bottom, lessThan(drop.top));
      expect(within(CustomScrollView, zoneBox(AdZone.top)), findsOneWidget);

      await reveal(tester, zoneBox(AdZone.middle));
      final typed = tester.getRect(
        find.byType(TypedNumberBar, skipOffstage: false),
      );
      expect(
        tester.getRect(zoneBox(AdZone.middle)).top,
        greaterThan(typed.bottom),
      );

      for (final zone in [AdZone.left, AdZone.right]) {
        expect(
          within(CustomScrollView, zoneBox(zone)),
          rails ? findsNothing : findsOneWidget,
        );
      }
      if (rails) {
        expect(tester.getRect(zoneBox(AdZone.left)).left, 24);
        expect(tester.getRect(zoneBox(AdZone.right)).right, size.width - 24);
      }
      await reveal(tester, zoneBox(AdZone.bottom));
      final footer = tester.getRect(find.byType(SiteFooter));
      expect(
        tester.getRect(zoneBox(AdZone.bottom)).bottom,
        lessThan(footer.top),
      );
      if (!rails) {
        expect(
          tester.getRect(zoneBox(AdZone.right)).bottom,
          lessThan(tester.getRect(zoneBox(AdZone.bottom)).top),
        );
      }

      final corner = zoneBox(AdZone.corner);
      expect(
        find.descendant(of: find.byType(ChatDock), matching: corner),
        findsOne,
      );
      final launcher =
          size == mobileSize
              ? find.byTooltip(l10n.chatOpen)
              : within(ChatDock, find.text(l10n.chatOpen));
      final box = tester.getRect(corner);
      expect(box.bottom, lessThanOrEqualTo(tester.getRect(launcher).top));
      if (rails) {
        expect(tester.getRect(zoneBox(AdZone.right)).bottom, lessThan(box.top));
      }
      expect(size.width - box.right, lessThanOrEqualTo(16));
      if (size == mobileSize) {
        expect(box.width, size.width - 24);
      } else {
        expect(box.width, SiteLayout.cornerAdWidth);
      }

      await tester.tap(launcher);
      await tester.pumpAndSettle();
      expect(within(ChatDock, find.text(l10n.chatTitle)), findsOneWidget);
      expect(corner, findsNothing);
      await tester.tap(find.byTooltip(l10n.chatClose));
      await tester.pumpAndSettle();
      expect(corner, findsOneWidget);

      await tester.tap(
        find.descendant(of: corner, matching: find.byType(SiteCloseButton)),
      );
      await tester.pumpAndSettle();
      expect(browser.site.closedAds, ['ad']);
      expect(corner, findsNothing);
      expect(zoneBox(AdZone.bottom), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a zone with several banners turns every 7 seconds', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final browser = FakeBrowser();
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repositoryWith(
        SiteInfo(
          zones: {
            AdZone.top: ZoneInfo(
              close: 'top',
              items: [banner('one'), banner('two'), banner('three')],
            ),
          },
        ),
      ),
    );
    int shown() =>
        tester
            .widget<IndexedStack>(
              find.descendant(
                of: zoneBox(AdZone.top),
                matching: find.byType(IndexedStack),
              ),
            )
            .index!;

    expect(shown(), 0);
    expect(find.semantics.byLabel('one'), findsOne);
    expect(find.semantics.byLabel('two'), findsNothing);
    await tester.pump(AdZoneBox.rotateEvery);
    expect(shown(), 1);
    expect(find.semantics.byLabel('two'), findsOne);

    await tester.tap(find.byTooltip(l10n.adShowSlide(3)));
    await tester.pump();
    expect(shown(), 2);
    await tester.pump(AdZoneBox.rotateEvery - const Duration(seconds: 1));
    expect(shown(), 2);
    await tester.pump(const Duration(seconds: 1));
    expect(shown(), 0);

    tester.semantics.tap(find.semantics.byLabel(l10n.adShowSlide(2)));
    await tester.pump();
    expect(shown(), 1);

    await tester.tap(
      find.descendant(
        of: zoneBox(AdZone.top),
        matching: find.byType(SiteCloseButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(browser.site.closedAds, ['top']);
    expect(zoneBox(AdZone.top), findsNothing);
    semantics.dispose();
  });

  testWidgets('banners stay put when the visitor asks for less motion', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpTrackApp(
      tester,
      browser: FakeBrowser(),
      repository: repositoryWith(
        SiteInfo(
          zones: {
            AdZone.top: ZoneInfo(
              close: 'top',
              items: [banner('one'), banner('two')],
            ),
          },
        ),
      ),
    );
    final stack = find.descendant(
      of: zoneBox(AdZone.top),
      matching: find.byType(IndexedStack),
    );
    await tester.pump(AdZoneBox.rotateEvery * 3);
    expect(tester.widget<IndexedStack>(stack).index, 0);
    await tester.tap(find.byTooltip(l10n.adShowSlide(2)));
    await tester.pump();
    expect(tester.widget<IndexedStack>(stack).index, 1);
  });

  testWidgets('a short wide window moves the right rail below the content', (
    tester,
  ) async {
    await pumpTrackApp(
      tester,
      browser: FakeBrowser(),
      repository: repositoryWith(SiteInfo(zones: everyZone)),
      size: const Size(1600, 760),
    );
    expect(within(CustomScrollView, zoneBox(AdZone.left)), findsNothing);
    await reveal(tester, zoneBox(AdZone.right));
    expect(within(CustomScrollView, zoneBox(AdZone.right)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('closing one side rail leaves the other', (tester) async {
    final browser = FakeBrowser();
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repositoryWith(SiteInfo(zones: everyZone)),
      size: wideSize,
    );
    await tester.tap(
      find.descendant(
        of: zoneBox(AdZone.left),
        matching: find.byType(SiteCloseButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(zoneBox(AdZone.left), findsNothing);
    expect(zoneBox(AdZone.right), findsOneWidget);
    expect(browser.site.closedAds, ['left']);
  });
}
