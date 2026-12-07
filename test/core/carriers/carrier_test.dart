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
    test('recognises Flash and Thailand Post formats', () {
      expect(inferCarrier('TH10009SYN0009'), Carrier.flash);
      expect(inferCarrier('RR000000009TH'), Carrier.thailandPost);
      expect(inferCarrier('EF000000001CN'), isNull);
      expect(inferCarrier('THAILANDPOST'), isNull);
      expect(inferCarrier('1798962225244786690'), isNull);
    });
  });

  group('findCarrierLabels', () {
    test('finds supported and unsupported labels with word boundaries', () {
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
      expect(kerry.single.carrier, isNull);
      expect(kerry.single.text, 'KERRY EXPRESS');
      expect(findCarrierLabels('J&T Express').single.carrier, isNull);
    });

    test('parseCarrierCell maps codes, names and unknown text', () {
      expect(parseCarrierCell('flash')!.carrier, Carrier.flash);
      expect(parseCarrierCell('thailandpost')!.carrier, Carrier.thailandPost);
      expect(parseCarrierCell('Flash Express')!.carrier, Carrier.flash);
      expect(parseCarrierCell('ไปรษณีย์ไทย')!.carrier, Carrier.thailandPost);
      final other = parseCarrierCell('ส่งเอง')!;
      expect(other.carrier, isNull);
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
      expect(post.searchUrl.host, post.officialDomain);
      for (final profile in CarrierCatalog.profiles.values) {
        expect(profile.searchUrl.scheme, 'https');
        expect(profile.searchUrl.host, profile.officialDomain);
      }
    });
  });
}
