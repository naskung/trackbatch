import 'package:flutter/material.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/carrier_badge.dart';
import 'package:trackbatch/core/l10n/carrier_names.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/shared/widgets/atoms/app_button.dart';
import 'package:trackbatch/shared/widgets/composites/carrier_picker.dart';

class CarrierChoiceCard extends StatelessWidget {
  const CarrierChoiceCard({
    super.key,
    required this.row,
    required this.onChoose,
  });

  final ResultRow row;
  final ValueChanged<Carrier> onChoose;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.attentionSoft,
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(color: const Color(0xFFFBD3B8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.alt_route_rounded,
                size: 20,
                color: AppColors.attention,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  context.l10n.carrierChoiceTitle,
                  style: textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          _CarrierChoiceBody(row: row, onChoose: onChoose),
        ],
      ),
    );
  }
}

abstract final class CarrierChoiceDialog {
  static Future<Carrier?> show(BuildContext context, ResultRow row) =>
      showDialog<Carrier>(
        context: context,
        builder: (dialogContext) {
          final l10n = dialogContext.l10n;
          return AlertDialog(
            title: Text(l10n.carrierChoiceTitle),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SelectableText(
                      row.entry.trackingNumber,
                      style: Theme.of(
                        dialogContext,
                      ).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    _CarrierChoiceBody(
                      row: row,
                      onChoose:
                          (carrier) => Navigator.of(dialogContext).pop(carrier),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              AppButton(
                label: l10n.cancelButton,
                variant: AppButtonVariant.text,
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
            ],
          );
        },
      );
}

class _CarrierChoiceBody extends StatelessWidget {
  const _CarrierChoiceBody({required this.row, required this.onChoose});

  final ResultRow row;
  final ValueChanged<Carrier> onChoose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final options = CarrierBadges.acceptingNumber(row.entry.trackingNumber);
    final current = row.entry.carrier;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          row.carrier == Carrier.other
              ? l10n.carrierChoiceUnknown
              : row.noDataYet
              ? l10n.carrierChoiceNoData(l10n.carrierName(row.carrier))
              : row.carrierNotFound
              ? l10n.carrierChoiceNotFound(l10n.carrierName(row.carrier))
              : l10n.carrierChoiceUnknown,
          style: textTheme.bodySmall?.copyWith(color: AppColors.ink),
        ),
        const SizedBox(height: AppSpacing.md),
        if (options.isEmpty)
          Text(l10n.carrierChoiceNone, style: textTheme.bodySmall)
        else
          CarrierPicker(
            carriers: options,
            nameOf: l10n.carrierName,
            selected: current == Carrier.other ? null : current,
            onSelected: onChoose,
          ),
      ],
    );
  }
}
