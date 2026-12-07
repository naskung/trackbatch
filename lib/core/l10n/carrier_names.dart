import '../carriers/carrier.dart';
import 'l10n.dart';

extension CarrierNames on AppLocalizations {
  String carrierName(Carrier carrier) => switch (carrier) {
    Carrier.flash => carrierFlash,
    Carrier.thailandPost => carrierThailandPost,
  };

  String carrierDisplay(Carrier? carrier, String? label) {
    if (carrier != null) {
      return carrierName(carrier);
    }
    if (label != null && label.isNotEmpty) {
      return carrierUnsupported(label);
    }
    return carrierUnknown;
  }
}
