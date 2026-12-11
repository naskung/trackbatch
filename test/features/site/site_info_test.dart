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
        'sponsor': {
          'title': 'Synthetic sponsor',
          'link': 'https://sponsor.example.test/offer',
          'imageUrl': '/media/sponsor/ad-1.png',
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
        sponsor: SponsorInfo(
          title: 'Synthetic sponsor',
          link: Uri.parse('https://sponsor.example.test/offer'),
          image: '/media/sponsor/ad-1.png',
        ),
      ),
    );
    expect(info.site.sponsor!.hasAd, isTrue);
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

  test('reads the Google ad frame and picks its size by screen width', () {
    final info = SiteInfo.fromJson({
      'googleAd': {
        'frame': '/ads/frame',
        'desktop': '300x250',
        'mobile': '320x50',
      },
    });
    final ad = info.googleAd!;
    expect(ad.desktop, const AdBoxSize(300, 250));
    expect(ad.mobile, const AdBoxSize(320, 50));
    expect(ad.sizeFor(1280), ad.desktop);
    expect(ad.sizeFor(768), ad.desktop);
    expect(ad.sizeFor(767), ad.mobile);
    expect(ad.source(ad.mobile).toString(), '/ads/frame?size=320x50');
  });

  test('ignores a Google ad block that points anywhere else', () {
    for (final block in <Object?>[
      {
        'frame': 'https://ads.example.test/frame',
        'desktop': '300x250',
        'mobile': '320x50',
      },
      {'frame': '/ads/frame?x=1', 'desktop': '300x250', 'mobile': '320x50'},
      {'frame': '/ads/frame', 'desktop': '300 x 250', 'mobile': '320x50'},
      {'frame': '/ads/frame', 'desktop': '0x250', 'mobile': '320x50'},
      {'frame': '/ads/frame', 'desktop': '300x250'},
      'not a map',
      null,
    ]) {
      expect(
        SiteInfo.fromJson({'googleAd': block}).googleAd,
        isNull,
        reason: '$block',
      );
    }
  });
}
