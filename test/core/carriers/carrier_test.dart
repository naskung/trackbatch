import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/carrier_catalog.dart';
import 'package:trackbatch/core/carriers/carrier_label.dart';
import 'package:trackbatch/core/carriers/tracking_number.dart';

void main() {
  group('normalizeTrackingNumber', () {
    test('keeps letters and digits as uppercase text', () {
      expect(normalizeTrackingNumber(' th10001-syn 0001 '), 'TH10001SYN0001');
      expect(normalizeTrackingNumber('ＥＦ０００００００１ＴＨ'), 'EF00000001TH');
      expect(normalizeTrackingNumber('0012'), '0012');
      expect(normalizeTrackingNumber('รวม'), '');
    });
  });

  group('inferCarrier', () {
    test('only Thailand Post numbers are inferred from the format', () {
      expect(inferCarrier('RR000000009TH'), Carrier.thailandPost);
      expect(inferCarrier('TH10009SYN0009'), isNull);
      expect(inferCarrier('EF000000001CN'), isNull);
      expect(inferCarrier('THAILANDPOST'), isNull);
      expect(inferCarrier('1798962225244786690'), isNull);
    });

    test('labelled candidates skip phone numbers and short codes', () {
      expect(isLabelledCandidate('KEXSYN000000001'), isTrue);
      expect(isLabelledCandidate('800000000001'), isTrue);
      expect(isLabelledCandidate('0812345678'), isFalse);
      expect(isLabelledCandidate('021234567'), isFalse);
      expect(isLabelledCandidate('AB12CD'), isFalse);
      expect(isLabelledCandidate('ABCDEFGHIJ'), isFalse);
    });
  });

  group('findCarrierLabels', () {
    test('maps every carrier label with word boundaries', () {
      final labels = findCarrierLabels('1. TH10001SYN0001 FLASH');
      expect(labels.single.carrier, Carrier.flash);
      expect(findCarrierLabels('ITEMS 3').isEmpty, isTrue);
      expect(findCarrierLabels('EMS').single.carrier, Carrier.thailandPost);
      expect(
        findCarrierLabels('ไปรษณีย์ไทย').single.carrier,
        Carrier.thailandPost,
      );
      expect(findCarrierLabels('รหัสไปรษณีย์ 23000'), isEmpty);
      final kerry = findCarrierLabels('KERRY EXPRESS');
      expect(kerry.single.carrier, Carrier.kex);
      expect(kerry.single.text, 'KERRY EXPRESS');
      final cases = {
        'KEX': Carrier.kex,
        'เคอรี่': Carrier.kex,
        'J&T Express': Carrier.jt,
        'เจแอนด์ที': Carrier.jt,
        'SPX Express': Carrier.spx,
        'Shopee Express': Carrier.spx,
        'Lazada Express': Carrier.lex,
        'LEX TH': Carrier.lex,
        'Ninja Van': Carrier.ninjaVan,
        'BEST Express': Carrier.best,
        'Nim Express': Carrier.nim,
        'นิ่มเอ็กซ์เพรส': Carrier.nim,
        'DHL eCommerce': Carrier.other,
        'SCG Express': Carrier.other,
      };
      for (final MapEntry(key: text, value: carrier) in cases.entries) {
        expect(findCarrierLabels(text).single.carrier, carrier, reason: text);
      }
      expect(findCarrierLabels('FLEXIBLE BESTSELLER'), isEmpty);
    });

    test('parseCarrierCell maps codes, names and unknown text', () {
      expect(parseCarrierCell('flash')!.carrier, Carrier.flash);
      expect(parseCarrierCell('thailandpost')!.carrier, Carrier.thailandPost);
      expect(parseCarrierCell('Flash Express')!.carrier, Carrier.flash);
      expect(parseCarrierCell('ไปรษณีย์ไทย')!.carrier, Carrier.thailandPost);
      expect(parseCarrierCell('ninjavan')!.carrier, Carrier.ninjaVan);
      expect(parseCarrierCell('J&T')!.carrier, Carrier.jt);
      final other = parseCarrierCell('ส่งเอง')!;
      expect(other.carrier, Carrier.other);
      expect(other.text, 'ส่งเอง');
      expect(parseCarrierCell('   '), isNull);
    });
  });

  group('CarrierCatalog', () {
    test('builds direct links only for valid numbers on official domains', () {
      final flash = CarrierCatalog.of(Carrier.flash);
      expect(
        flash.directUrl('TH10009SYN0009').toString(),
        'https://www.flashexpress.co.th/fle/tracking?se=TH10009SYN0009',
      );
      expect(flash.directUrl('EF000000001TH'), isNull);
      final post = CarrierCatalog.of(Carrier.thailandPost);
      expect(
        post.directUrl('EF000000001TH').toString(),
        'https://track.thailandpost.co.th/?trackNumber=EF000000001TH',
      );
      expect(post.searchUrl!.host, post.officialDomain);
    });

    test('every carrier has a profile and links stay on official domains', () {
      expect(CarrierCatalog.profiles.keys.toSet(), Carrier.values.toSet());
      for (final profile in CarrierCatalog.profiles.values) {
        if (profile.carrier == Carrier.other) {
          expect(profile.searchUrl, isNull);
          expect(profile.directUrl('SYN00000001'), isNull);
          continue;
        }
        expect(profile.searchUrl!.scheme, 'https');
        expect(profile.searchUrl!.host, profile.officialDomain);
      }
    });

    test('direct links use the formats verified on each carrier site', () {
      const want = {
        Carrier.thailandPost:
            'https://track.thailandpost.co.th/?trackNumber=SYN00000001',
        Carrier.flash:
            'https://www.flashexpress.co.th/fle/tracking?se=SYN00000001',
        Carrier.kex: 'https://th.kex-express.com/th/track/?track=SYN00000001',
        Carrier.jt:
            'https://www.jtexpress.co.th/service/track?waybillNo=SYN00000001',
        Carrier.spx: 'https://spx.co.th/track?SYN00000001',
        Carrier.lex: 'https://lex.th/tracking?references=SYN00000001',
        Carrier.ninjaVan:
            'https://www.ninjavan.co/th-th/tracking?id=SYN00000001',
        Carrier.best: 'https://www.best-inc.co.th/track?bills=SYN00000001',
        Carrier.nim:
            'https://www.nimexpress.com/web/p/tracking?h_i=SYN00000001',
      };
      for (final profile in CarrierCatalog.profiles.values) {
        final template = profile.directUrlTemplate;
        if (profile.carrier == Carrier.other) {
          expect(template, isNull);
          continue;
        }
        expect(
          template!.replaceFirst(
            CarrierProfile.numberPlaceholder,
            'SYN00000001',
          ),
          want[profile.carrier],
          reason: profile.carrier.name,
        );
        if (profile.numberPattern == CarrierProfile.genericPattern) {
          expect(
            profile.directUrl('SYN00000001').toString(),
            want[profile.carrier],
            reason: profile.carrier.name,
          );
        }
      }
    });

    test('generic carriers need 8 to 30 letters or digits with 4 digits', () {
      final other = CarrierCatalog.of(Carrier.other);
      expect(other.accepts('SYN00000001'), isTrue);
      expect(other.accepts('800000000001'), isTrue);
      expect(other.accepts('1234567'), isFalse);
      expect(other.accepts('ABCDEFGHIJ'), isFalse);
      expect(other.accepts('AB12CDEF'), isFalse);
      expect(other.accepts('1' * 31), isFalse);
      expect(CarrierCatalog.of(Carrier.kex).accepts('KEXSYN000000001'), isTrue);
    });
  });
}
