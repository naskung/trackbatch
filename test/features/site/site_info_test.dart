import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/features/site/domain/site_info.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';

void main() {
  test('reads the site block that /api/meta carries', () {
    final info = ServiceInfo.fromJson({
      'trackingConfigured': false,
      'maxItemsPerRequest': 50,
      'availableCarriers': <Object?>[],
      'site': {
        'adsEnabled': true,
        'membersEnabled': true,
        'signedIn': false,
        'support': {
          'phone': ' 02-000-0000 ',
          'tel': 'tel:020000000',
          'hours': '09:00-18:00',
          'days': 'mon-fri',
        },
        'chat': {'active': true},
        'zones': {
          'top': {
            'close': 'top',
            'items': [
              {
                'title': 'Synthetic sponsor',
                'link': 'https://sponsor.example.test/offer',
                'imageUrl': '/media/sponsor/ad-1.png',
              },
            ],
          },
          'right': {'close': 'sponsor', 'items': <Object?>[]},
        },
      },
    });

    expect(
      info.site,
      SiteInfo(
        adsEnabled: true,
        membersEnabled: true,
        support: SupportInfo(
          phone: '02-000-0000',
          tel: Uri.parse('tel:020000000'),
          hours: '09:00-18:00',
          days: SupportDays.monFri,
        ),
        chatEnabled: true,
        chatActive: true,
        zones: {
          AdZone.top: ZoneInfo(
            close: 'top',
            items: [
              SponsorInfo(
                title: 'Synthetic sponsor',
                link: Uri.parse('https://sponsor.example.test/offer'),
                image: '/media/sponsor/ad-1.png',
              ),
            ],
          ),
          AdZone.right: const ZoneInfo(close: 'sponsor'),
        },
      ),
    );
    expect(info.site.zones[AdZone.top]!.items.single.hasAd, isTrue);
  });

  test('a missing site block means no chat, no sponsor and no support', () {
    final info = ServiceInfo.fromJson({
      'trackingConfigured': false,
      'maxItemsPerRequest': 50,
      'availableCarriers': <Object?>[],
    });
    expect(info.site, const SiteInfo());
    expect(SiteInfo.fromJson('not a map'), const SiteInfo());
  });

  test('paid-only mode reaches guests and the signed-in member', () {
    final guest = SiteInfo.fromJson({'membersEnabled': true, 'paidOnly': true});
    expect(guest.paidOnly, isTrue);
    expect(guest.member, isNull);
    final member = SiteInfo.fromJson({
      'membersEnabled': true,
      'paidOnly': true,
      'signedIn': true,
      'member': {'credits': 3, 'creditsOnly': true},
    });
    expect(member.member!.paidOnly, isTrue);
    expect(SiteInfo.fromJson({'membersEnabled': true}).paidOnly, isFalse);
  });

  test('free re-check days count only in paid-only mode', () {
    expect(
      SiteInfo.fromJson({
        'paidOnly': true,
        'freeRecheckDays': 30,
      }).freeRecheckDays,
      30,
    );
    expect(SiteInfo.fromJson({'freeRecheckDays': 30}).freeRecheckDays, 0);
    expect(
      SiteInfo.fromJson({
        'paidOnly': true,
        'freeRecheckDays': -1,
      }).freeRecheckDays,
      0,
    );
    expect(
      SiteInfo.fromJson({
        'paidOnly': true,
        'freeRecheckDays': '30',
      }).freeRecheckDays,
      0,
    );
  });

  test('an empty chat block enables chat without marking it active', () {
    final site = SiteInfo.fromJson({'chat': <String, Object?>{}});
    expect(site.chatEnabled, isTrue);
    expect(site.chatActive, isFalse);
  });

  test('drops links, phones and images that are not safe to use', () {
    final sponsor = SponsorInfo.fromJson({
      'title': 'x',
      'link': 'javascript:alert(1)',
      'imageUrl': 'https://tracker.example.test/pixel.png',
    });
    expect(sponsor.link, isNull);
    expect(sponsor.image, isNull);
    expect(sponsor.hasAd, isFalse);

    expect(SponsorInfo.fromJson({'link': '/relative'}).link, isNull);
    expect(SponsorInfo.fromJson({'link': 'https:no-host'}).link, isNull);
    expect(SupportInfo.fromJson({'tel': 'https://example.test'}).tel, isNull);
    expect(SupportInfo.fromJson({'days': 'weekends'}).days, isNull);
  });

  test('keeps only known zones with real banners or the right invitation', () {
    final site = SiteInfo.fromJson({
      'zones': {
        'corner': {
          'close': 'ad',
          'items': [
            {'title': 'kept', 'imageUrl': '/media/sponsor/2'},
            {'title': 'dropped', 'imageUrl': 'https://tracker.example.test/x'},
            'not a map',
          ],
        },
        'bottom': {'close': 'bottom', 'items': <Object?>[]},
        'right': {'close': 'sponsor'},
        'popup': {
          'close': 'popup',
          'items': [
            {'title': 'x', 'imageUrl': '/media/sponsor/3'},
          ],
        },
        'left': {
          'close': 'Left.Side',
          'items': [
            {'title': 'x', 'imageUrl': '/media/sponsor/4'},
          ],
        },
        'top': 'not a map',
      },
    });
    expect(site.zones.keys, unorderedEquals([AdZone.corner, AdZone.right]));
    expect(site.zones[AdZone.corner]!.items.map((ad) => ad.title), ['kept']);
    expect(site.zones[AdZone.right]!.isEmpty, isTrue);
    expect(SiteInfo.fromJson({'zones': 'x'}).zones, isEmpty);
  });
}
