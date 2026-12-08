import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/tracking_number.dart';

class CarrierProfile {
  const CarrierProfile({
    required this.carrier,
    required this.numberPattern,
    this.officialDomain,
    this.officialSearchUrl,
    this.directUrlTemplate,
  });

  static const numberPlaceholder = '{number}';
  static const minDigits = 4;
  static const genericPattern = r'^[A-Z0-9]{8,30}$';

  final Carrier carrier;
  final String numberPattern;
  final String? officialDomain;
  final String? officialSearchUrl;
  final String? directUrlTemplate;

  bool accepts(String number) =>
      RegExp(numberPattern).hasMatch(number) && digitCount(number) >= minDigits;

  Uri? get searchUrl {
    final url = officialSearchUrl;
    return url == null ? null : _official(Uri.parse(url));
  }

  Uri? directUrl(String number) {
    final template = directUrlTemplate;
    if (template == null || !accepts(number)) {
      return null;
    }
    return _official(
      Uri.parse(
        template.replaceFirst(
          numberPlaceholder,
          Uri.encodeQueryComponent(number),
        ),
      ),
    );
  }

  Uri? _official(Uri uri) =>
      uri.scheme == 'https' && uri.host == officialDomain ? uri : null;
}

abstract final class CarrierCatalog {
  static const Map<Carrier, CarrierProfile> profiles = {
    Carrier.thailandPost: CarrierProfile(
      carrier: Carrier.thailandPost,
      officialDomain: 'track.thailandpost.co.th',
      officialSearchUrl: 'https://track.thailandpost.co.th/',
      numberPattern: r'^[A-Z]{2}[0-9]{9}[A-Z]{2}$',
      directUrlTemplate:
          'https://track.thailandpost.co.th/?trackNumber={number}',
    ),
    Carrier.flash: CarrierProfile(
      carrier: Carrier.flash,
      officialDomain: 'www.flashexpress.co.th',
      officialSearchUrl: 'https://www.flashexpress.co.th/fle/tracking',
      numberPattern: r'^TH[0-9A-Z]{8,16}$',
      directUrlTemplate:
          'https://www.flashexpress.co.th/fle/tracking?se={number}',
    ),
    Carrier.kex: CarrierProfile(
      carrier: Carrier.kex,
      officialDomain: 'th.kex-express.com',
      officialSearchUrl: 'https://th.kex-express.com/th/track/',
      numberPattern: CarrierProfile.genericPattern,
      directUrlTemplate: 'https://th.kex-express.com/th/track/?track={number}',
    ),
    Carrier.jt: CarrierProfile(
      carrier: Carrier.jt,
      officialDomain: 'www.jtexpress.co.th',
      officialSearchUrl: 'https://www.jtexpress.co.th/service/track',
      numberPattern: CarrierProfile.genericPattern,
      directUrlTemplate:
          'https://www.jtexpress.co.th/service/track?waybillNo={number}',
    ),
    Carrier.spx: CarrierProfile(
      carrier: Carrier.spx,
      officialDomain: 'spx.co.th',
      officialSearchUrl: 'https://spx.co.th/track',
      numberPattern: CarrierProfile.genericPattern,
      directUrlTemplate: 'https://spx.co.th/track?{number}',
    ),
    Carrier.lex: CarrierProfile(
      carrier: Carrier.lex,
      officialDomain: 'lex.th',
      officialSearchUrl: 'https://lex.th/tracking',
      numberPattern: CarrierProfile.genericPattern,
      directUrlTemplate: 'https://lex.th/tracking?references={number}',
    ),
    Carrier.ninjaVan: CarrierProfile(
      carrier: Carrier.ninjaVan,
      officialDomain: 'www.ninjavan.co',
      officialSearchUrl: 'https://www.ninjavan.co/th-th/tracking',
      numberPattern: CarrierProfile.genericPattern,
      directUrlTemplate: 'https://www.ninjavan.co/th-th/tracking?id={number}',
    ),
    Carrier.best: CarrierProfile(
      carrier: Carrier.best,
      officialDomain: 'www.best-inc.co.th',
      officialSearchUrl: 'https://www.best-inc.co.th/track',
      numberPattern: CarrierProfile.genericPattern,
      directUrlTemplate: 'https://www.best-inc.co.th/track?bills={number}',
    ),
    Carrier.nim: CarrierProfile(
      carrier: Carrier.nim,
      officialDomain: 'www.nimexpress.com',
      officialSearchUrl: 'https://www.nimexpress.com/web/p/tracking',
      numberPattern: CarrierProfile.genericPattern,
      directUrlTemplate:
          'https://www.nimexpress.com/web/p/tracking?h_i={number}',
    ),
    Carrier.other: CarrierProfile(
      carrier: Carrier.other,
      numberPattern: CarrierProfile.genericPattern,
    ),
  };

  static CarrierProfile of(Carrier carrier) => profiles[carrier]!;
}
