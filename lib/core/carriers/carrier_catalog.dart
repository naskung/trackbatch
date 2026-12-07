import 'carrier.dart';

class CarrierProfile {
  const CarrierProfile({
    required this.carrier,
    required this.officialDomain,
    required this.officialSearchUrl,
    required this.numberPattern,
    this.directUrlTemplate,
  });

  static const numberPlaceholder = '{number}';

  final Carrier carrier;
  final String officialDomain;
  final String officialSearchUrl;
  final String numberPattern;
  final String? directUrlTemplate;

  bool accepts(String number) => RegExp(numberPattern).hasMatch(number);

  Uri get searchUrl => Uri.parse(officialSearchUrl);

  Uri? directUrl(String number) {
    final template = directUrlTemplate;
    if (template == null || !accepts(number)) {
      return null;
    }
    final uri = Uri.parse(
      template.replaceFirst(
        numberPlaceholder,
        Uri.encodeQueryComponent(number),
      ),
    );
    if (uri.scheme != 'https' || uri.host != officialDomain) {
      return null;
    }
    return uri;
  }
}

abstract final class CarrierCatalog {
  static const Map<Carrier, CarrierProfile> profiles = {
    Carrier.flash: CarrierProfile(
      carrier: Carrier.flash,
      officialDomain: 'www.flashexpress.co.th',
      officialSearchUrl: 'https://www.flashexpress.co.th/fle/tracking',
      numberPattern: r'^TH[0-9A-Z]{8,16}$',
      directUrlTemplate:
          'https://www.flashexpress.co.th/fle/tracking?se={number}',
    ),
    Carrier.thailandPost: CarrierProfile(
      carrier: Carrier.thailandPost,
      officialDomain: 'track.thailandpost.co.th',
      officialSearchUrl: 'https://track.thailandpost.co.th/',
      numberPattern: r'^[A-Z]{2}[0-9]{9}[A-Z]{2}$',
      directUrlTemplate:
          'https://track.thailandpost.co.th/?trackNumber={number}',
    ),
  };

  static CarrierProfile of(Carrier carrier) => profiles[carrier]!;
}
