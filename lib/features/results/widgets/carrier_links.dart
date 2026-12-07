import 'package:flutter/material.dart';

import '../../../core/carriers/carrier.dart';
import '../../../core/carriers/carrier_catalog.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/atoms/app_button.dart';

Uri? carrierUrlFor(Carrier carrier, String trackingNumber) {
  final profile = CarrierCatalog.of(carrier);
  return profile.directUrl(trackingNumber) ?? profile.searchUrl;
}

class CarrierLinks extends StatelessWidget {
  const CarrierLinks({
    super.key,
    required this.carrier,
    required this.trackingNumber,
    required this.onOpen,
    required this.onCopy,
  });

  final Carrier carrier;
  final String trackingNumber;
  final ValueChanged<Uri> onOpen;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final copy = AppButton(
      label: l10n.copyTrackingNumber,
      icon: Icons.copy,
      variant: AppButtonVariant.secondary,
      onPressed: onCopy,
    );
    final profile = CarrierCatalog.of(carrier);
    final direct = profile.directUrl(trackingNumber);
    if (direct != null) {
      return Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          AppButton(
            label: l10n.openCarrierWebsite,
            icon: Icons.open_in_new,
            onPressed: () => onOpen(direct),
          ),
          copy,
        ],
      );
    }
    final search = profile.searchUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          search == null ? l10n.carrierLinksUnavailable : l10n.noDirectLinkHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            copy,
            if (search != null)
              AppButton(
                label: l10n.openOfficialSearch,
                icon: Icons.open_in_new,
                variant: AppButtonVariant.secondary,
                onPressed: () => onOpen(search),
              ),
          ],
        ),
      ],
    );
  }
}
