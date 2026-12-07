import 'package:flutter/material.dart';

import '../../../core/carriers/carrier_catalog.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/atoms/app_button.dart';
import '../../bill_import/domain/parcel_entry.dart';

Uri? carrierUrlFor(ParcelEntry entry) {
  final carrier = entry.carrier;
  if (carrier == null) {
    return null;
  }
  final profile = CarrierCatalog.of(carrier);
  return profile.directUrl(entry.trackingNumber) ?? profile.searchUrl;
}

class CarrierLinks extends StatelessWidget {
  const CarrierLinks({
    super.key,
    required this.entry,
    required this.onOpen,
    required this.onCopy,
  });

  final ParcelEntry entry;
  final ValueChanged<Uri> onOpen;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final carrier = entry.carrier;
    final copy = AppButton(
      label: l10n.copyTrackingNumber,
      icon: Icons.copy,
      variant: AppButtonVariant.secondary,
      onPressed: onCopy,
    );
    if (carrier == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.carrierLinksUnavailable,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          copy,
        ],
      );
    }
    final profile = CarrierCatalog.of(carrier);
    final direct = profile.directUrl(entry.trackingNumber);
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.noDirectLinkHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            copy,
            AppButton(
              label: l10n.openOfficialSearch,
              icon: Icons.open_in_new,
              variant: AppButtonVariant.secondary,
              onPressed: () => onOpen(profile.searchUrl),
            ),
          ],
        ),
      ],
    );
  }
}
