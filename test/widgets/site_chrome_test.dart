import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trackbatch/core/browser/browser_services.dart';
import 'package:trackbatch/core/l10n/app_language.dart';
import 'package:trackbatch/features/presence/data/presence_reporter.dart';
import 'package:trackbatch/features/site/domain/chat_message.dart';
import 'package:trackbatch/features/site/domain/site_info.dart';
import 'package:trackbatch/features/site/widgets/chat_dock.dart';
import 'package:trackbatch/features/site/widgets/consent_bar.dart';
import 'package:trackbatch/features/site/widgets/google_ad_box.dart';
import 'package:trackbatch/features/site/widgets/site_footer.dart';
import 'package:trackbatch/features/site/widgets/site_header.dart';
import 'package:trackbatch/features/site/widgets/site_layout.dart';
import 'package:trackbatch/features/site/widgets/sponsor_box.dart';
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

const googleAd = GoogleAdInfo(
  frame: GoogleAdInfo.framePath,
  desktop: AdBoxSize(300, 250),
  mobile: AdBoxSize(320, 50),
);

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
        l10n.navGuide,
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

  for (final width in [721.0, 859.0]) {
    testWidgets('a ${width.toInt()} px screen keeps the account button on '
        'the header row', (tester) async {
      await pumpTrackApp(
        tester,
        browser: FakeBrowser(),
        repository: repositoryWith(
          const SiteInfo(membersEnabled: true, signedIn: true),
        ),
        size: Size(width, 800),
      );
      expect(tester.takeException(), isNull);
      final button = tester.getRect(
        within(SiteHeader, find.bySubtype<OutlinedButton>()),
      );
      final menu = tester.getRect(
        within(SiteHeader, find.byTooltip(l10n.languageLabel)),
      );
      expect(button.center.dy, closeTo(menu.center.dy, 2));
      expect(button.left, greaterThan(menu.right));
      expect(button.right, lessThanOrEqualTo(width - 20));
      expect(within(SiteHeader, find.text(l10n.navStart)), findsNothing);
    });
  }

  for (final (width, start) in [(859.0, false), (860.0, true)]) {
    testWidgets('the start button ${start ? 'shows' : 'hides'} at '
        '${width.toInt()} px like the site pages', (tester) async {
      await pumpTrackApp(
        tester,
        browser: FakeBrowser(),
        repository: repositoryWith(const SiteInfo()),
        size: Size(width, 800),
      );
      expect(tester.takeException(), isNull);
      expect(
        within(SiteHeader, find.text(l10n.navStart)),
        start ? findsOneWidget : findsNothing,
      );
    });
  }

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

    await tapVisible(tester, within(SiteFooter, find.text(l10n.navStart)));
    expect(browser.links.navigated, hasLength(1));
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
        SiteInfo(chatEnabled: true, sponsor: adSponsor),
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
    expect(browser.site.sponsorClosed, 1);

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
          sponsor: const SponsorInfo(),
        ),
      ),
      chatRepository: FakeChatRepository(),
    );

    await reveal(tester, find.text(l10n.sponsorEmptyTitle));
    expect(within(SponsorBox, find.text(l10n.adLabel.toUpperCase())), findsOne);
    await tapVisible(
      tester,
      within(SponsorBox, find.text(l10n.sponsorCall('02-000-0000'))),
    );
    expect(browser.links.opened, [Uri.parse('tel:020000000')]);

    await tapVisible(tester, within(SponsorBox, find.text(l10n.chatOpen)));
    expect(within(ChatDock, find.text(l10n.chatTitle)), findsOneWidget);
    await tester.tap(within(ChatDock, find.byTooltip(l10n.chatClose)));
    await tester.pumpAndSettle();

    await tapVisible(tester, within(SponsorBox, find.byTooltip(l10n.adClose)));
    expect(browser.site.sponsorClosed, 1);
    expect(find.byType(SponsorBox), findsNothing);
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
        repository: repositoryWith(SiteInfo(sponsor: adSponsor)),
        size: size,
      );

      if (!rail) {
        await reveal(tester, find.byType(SponsorBox));
      }
      expect(find.byType(SponsorBox), findsOneWidget);
      expect(
        within(CustomScrollView, find.byType(SponsorBox)),
        rail ? findsNothing : findsOneWidget,
      );
      if (rail) {
        final box = tester.getRect(find.byType(SponsorBox));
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

  for (final (label, size, frameSize) in [
    ('mobile', mobileSize, '320x50'),
    ('desktop', desktopSize, '300x250'),
  ]) {
    testWidgets(
      'the Google ad waits for consent and sits above the chat on $label',
      (tester) async {
        final browser = FakeBrowser();
        browser.site.choice = null;
        await pumpTrackApp(
          tester,
          browser: browser,
          repository: repositoryWith(
            const SiteInfo(
              adsEnabled: true,
              chatEnabled: true,
              googleAd: googleAd,
            ),
          ),
          chatRepository: FakeChatRepository(),
          size: size,
        );
        expect(find.byType(GoogleAdBox), findsNothing);
        expect(browser.ads.loaded, isEmpty);

        await tester.tap(within(ConsentBar, find.text(l10n.consentAccept)));
        await tester.pumpAndSettle();

        expect(find.byType(GoogleAdBox), findsOneWidget);
        expect(browser.ads.loaded.toSet(), {
          Uri.parse('/ads/frame?size=$frameSize'),
        });
        expect(within(GoogleAdBox, find.text(l10n.adLabel)), findsOneWidget);
        final frame = tester.getSize(
          find.byKey(ValueKey('ad-frame:/ads/frame?size=$frameSize')),
        );
        expect('${frame.width.toInt()}x${frame.height.toInt()}', frameSize);

        final launcher =
            size == mobileSize
                ? find.byTooltip(l10n.chatOpen)
                : within(ChatDock, find.text(l10n.chatOpen));
        final box = tester.getRect(find.byType(GoogleAdBox));
        final button = tester.getRect(
          size == mobileSize
              ? launcher
              : find
                  .ancestor(of: launcher, matching: find.byType(Semantics))
                  .first,
        );
        expect(box.bottom, lessThanOrEqualTo(button.top));
        expect(size.width - box.right, lessThanOrEqualTo(16));
        expect(size.width - button.right, lessThanOrEqualTo(16));

        await tester.tap(launcher);
        await tester.pumpAndSettle();
        expect(within(ChatDock, find.text(l10n.chatTitle)), findsOneWidget);
        expect(find.byType(GoogleAdBox), findsNothing);
        await tester.tap(find.byTooltip(l10n.chatClose));
        await tester.pumpAndSettle();
        expect(find.byType(GoogleAdBox), findsOneWidget);

        await tester.tap(within(GoogleAdBox, find.byType(SiteCloseButton)));
        await tester.pumpAndSettle();
        expect(browser.site.googleAdClosed, 1);
        expect(find.byType(GoogleAdBox), findsNothing);
        expect(browser.site.sponsorClosed, 0);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('a declined visitor never loads the Google ad frame', (
    tester,
  ) async {
    final browser = FakeBrowser();
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repositoryWith(
        const SiteInfo(adsEnabled: true, googleAd: googleAd),
      ),
    );
    expect(browser.site.choice, ConsentChoice.declined);
    expect(find.byType(GoogleAdBox), findsNothing);
    expect(browser.ads.loaded, isEmpty);
  });

  testWidgets('an unfilled Google ad hides itself, even without chat', (
    tester,
  ) async {
    final browser = FakeBrowser();
    browser.site.choice = ConsentChoice.accepted;
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repositoryWith(
        const SiteInfo(adsEnabled: true, googleAd: googleAd),
      ),
    );
    expect(find.byType(GoogleAdBox), findsOneWidget);

    browser.ads.report(AdFrameState.filled);
    await tester.pumpAndSettle();
    expect(find.byType(GoogleAdBox), findsOneWidget);

    browser.ads.report(AdFrameState.empty);
    await tester.pumpAndSettle();
    expect(find.byType(GoogleAdBox), findsNothing);
    expect(browser.site.googleAdClosed, 0);
  });

  testWidgets('screen readers can close the Google ad', (tester) async {
    final semantics = tester.ensureSemantics();
    final browser = FakeBrowser();
    browser.site.choice = ConsentChoice.accepted;
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repositoryWith(
        const SiteInfo(adsEnabled: true, googleAd: googleAd),
      ),
      size: mobileSize,
    );

    expect(
      find.semantics.byLabel(l10n.adClose).evaluate().single.label,
      l10n.adClose,
    );
    expect(
      find.semantics.byLabel(l10n.adLabel).evaluate().map((node) => node.label),
      everyElement(l10n.adLabel),
    );
    tester.semantics.tap(find.semantics.byLabel(l10n.adClose));
    await tester.pumpAndSettle();
    expect(browser.site.googleAdClosed, 1);
    expect(find.byType(GoogleAdBox), findsNothing);
    semantics.dispose();
  });

  testWidgets('a screen too narrow for the ad box shows no ad', (tester) async {
    final browser = FakeBrowser();
    browser.site.choice = ConsentChoice.accepted;
    await pumpTrackApp(
      tester,
      browser: browser,
      repository: repositoryWith(
        const SiteInfo(adsEnabled: true, googleAd: googleAd),
      ),
      size: const Size(340, 700),
    );
    expect(find.byType(GoogleAdBox), findsOneWidget);
    expect(within(GoogleAdBox, find.text(l10n.adLabel)), findsNothing);
    expect(
      find.byKey(const ValueKey('ad-frame:/ads/frame?size=320x50')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
