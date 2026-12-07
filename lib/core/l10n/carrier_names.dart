import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/l10n/l10n.dart';

extension CarrierNames on AppLocalizations {
  String carrierName(Carrier carrier) => switch (carrier) {
    Carrier.flash => carrierFlash,
    Carrier.thailandPost => carrierThailandPost,
    Carrier.kex => carrierKex,
    Carrier.jt => carrierJt,
    Carrier.spx => carrierSpx,
    Carrier.lex => carrierLex,
    Carrier.ninjaVan => carrierNinjaVan,
    Carrier.best => carrierBest,
    Carrier.nim => carrierNim,
    Carrier.other => carrierOther,
  };

  String carrierDisplay(Carrier carrier, String? label) {
    if (carrier == Carrier.other && label != null && label.isNotEmpty) {
      return carrierOtherWithLabel(label);
    }
    return carrierName(carrier);
  }
}
