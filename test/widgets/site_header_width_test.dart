import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/l10n/app_language.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/site/domain/site_info.dart';
import 'package:trackbatch/features/site/widgets/site_header.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/l10n/generated/app_localizations.dart';

import '../helpers/app_harness.dart';
import '../helpers/fakes.dart';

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
  setUpAll(() async {
    final loader = FontLoader(AppTheme.fontFamily);
    for (final weight in ['Regular', 'SemiBold']) {
      loader.addFont(
        rootBundle.load('assets/fonts/IBMPlexSansThai-$weight.ttf'),
      );
    }
    await loader.load();
  });

  for (final language in AppLanguage.values) {
    final text = lookupAppLocalizations(language.locale);
    final long = language == AppLanguage.en;
    for (final (member, twoRows, cta) in [
      (false, 859.0, long ? 1020.0 : 970.0),
      (true, 1019.0, long ? double.infinity : 1110.0),
    ]) {
      for (final width in {
        twoRows,
        twoRows + 1,
        if (cta.isFinite) ...[cta - 1, cta],
        1159.0,
        1160.0,
        1280.0,
      }) {
        testWidgets('every header link shows at ${width.toInt()} px in '
            '${language.code}, member: $member', (tester) async {
          final browser = FakeBrowser()..language.code = language.code;
          await pumpTrackApp(
            tester,
            browser: browser,
            repository: repositoryWith(
              SiteInfo(
                membersEnabled: true,
                signedIn: member,
                member: member ? const MemberSummary(credits: 12345) : null,
              ),
            ),
            size: Size(width, 800),
          );
          expect(tester.takeException(), isNull);
          final account = tester.getRect(
            within(
              SiteHeader,
              find.text(member ? text.navAccount : text.navSignIn),
            ),
          );
          final menu = tester.getRect(
            within(SiteHeader, find.byTooltip(text.languageLabel)),
          );
          for (final label in [
            text.navHome,
            text.navNearby,
            text.navGuide,
            text.navArticles,
            text.navPrivacy,
          ]) {
            final link = tester.getRect(within(SiteHeader, find.text(label)));
            expect(link.right, lessThanOrEqualTo(menu.left));
            expect(link.center.dy, closeTo(menu.center.dy, 2));
          }
          expect(
            account.center.dy,
            width <= twoRows ? lessThan(menu.top) : closeTo(menu.center.dy, 2),
          );
          expect(
            within(SiteHeader, find.text(text.navStart)),
            width >= cta ? findsOneWidget : findsNothing,
          );
        });
      }
    }
  }
}
