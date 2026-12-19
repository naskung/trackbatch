import 'package:flutter/material.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/carrier_catalog.dart';
import 'package:trackbatch/core/l10n/carrier_names.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/shared/widgets/atoms/app_button.dart';
import 'package:trackbatch/shared/widgets/atoms/carrier_logo.dart';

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
    final textTheme = Theme.of(context).textTheme;
    final profile = CarrierCatalog.of(carrier);
    final direct = profile.directUrl(trackingNumber);
    final search = profile.searchUrl;
    final hint = switch ((direct, search)) {
      (final Uri _, _) => l10n.carrierLinksDirectHint(
        l10n.carrierName(carrier),
      ),
      (null, final Uri _) => l10n.noDirectLinkHint,
      _ => l10n.carrierLinksUnavailable,
    };
    final buttons = [
      if (direct != null)
        AppButton(
          label: l10n.openCarrierWebsite,
          icon: Icons.open_in_new,
          expand: true,
          onPressed: () => onOpen(direct),
        ),
      AppButton(
        label: l10n.copyTrackingNumber,
        icon: Icons.copy,
        variant: AppButtonVariant.secondary,
        expand: true,
        onPressed: onCopy,
      ),
      if (direct == null && search != null)
        AppButton(
          label: l10n.openOfficialSearch,
          icon: Icons.open_in_new,
          variant: AppButtonVariant.secondary,
          expand: true,
          onPressed: () => onOpen(search),
        ),
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0F172A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CarrierLogo(carrier: carrier, size: 36),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.carrierLinksTitle, style: textTheme.titleSmall),
                    Text(hint, style: textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 420) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var index = 0; index < buttons.length; index++) ...[
                      if (index > 0) const SizedBox(height: AppSpacing.sm),
                      buttons[index],
                    ],
                  ],
                );
              }
              return Row(
                children: [
                  for (var index = 0; index < buttons.length; index++) ...[
                    if (index > 0) const SizedBox(width: AppSpacing.sm),
                    Expanded(child: buttons[index]),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
