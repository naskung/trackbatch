import 'package:flutter/material.dart';

import '../../../core/carriers/carrier.dart';
import '../../../core/carriers/carrier_catalog.dart';
import '../../../core/carriers/tracking_number.dart';
import '../../../core/l10n/carrier_names.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/atoms/app_button.dart';
import '../../../shared/widgets/atoms/app_text_field.dart';
import '../domain/parcel_entry.dart';

class EntryCorrection {
  const EntryCorrection({required this.trackingNumber, required this.carrier});

  final String trackingNumber;
  final Carrier? carrier;
}

class EditEntryDialog extends StatefulWidget {
  const EditEntryDialog({super.key, required this.entry});

  final ParcelEntry entry;

  static Future<EntryCorrection?> show(
    BuildContext context,
    ParcelEntry entry,
  ) => showDialog<EntryCorrection>(
    context: context,
    builder: (_) => EditEntryDialog(entry: entry),
  );

  @override
  State<EditEntryDialog> createState() => _EditEntryDialogState();
}

class _EditEntryDialogState extends State<EditEntryDialog> {
  late final TextEditingController _number = TextEditingController(
    text: widget.entry.trackingNumber,
  );
  late Carrier? _carrier = widget.entry.carrier;
  String? _error;

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  void _save() {
    final l10n = context.l10n;
    final number = normalizeTrackingNumber(_number.text);
    if (number.isEmpty) {
      setState(() => _error = l10n.trackingNumberRequired);
      return;
    }
    Navigator.of(
      context,
    ).pop(EntryCorrection(trackingNumber: number, carrier: _carrier));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final carrier = _carrier;
    final number = normalizeTrackingNumber(_number.text);
    final mismatch =
        carrier != null &&
        number.isNotEmpty &&
        !CarrierCatalog.of(carrier).accepts(number);
    return AlertDialog(
      title: Text(l10n.editEntryTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 280, maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _number,
              label: l10n.editTrackingNumberLabel,
              errorText: _error,
              autofocus: true,
              monospace: true,
              textCapitalization: TextCapitalization.characters,
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: AppSpacing.lg),
            DropdownButtonFormField<String>(
              value: carrier?.code ?? '',
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.editCarrierLabel),
              items: [
                for (final option in Carrier.values)
                  DropdownMenuItem(
                    value: option.code,
                    child: Text(l10n.carrierName(option)),
                  ),
                DropdownMenuItem(
                  value: '',
                  child: Text(
                    l10n.carrierDisplay(null, widget.entry.carrierLabel),
                  ),
                ),
              ],
              onChanged:
                  (value) => setState(() => _carrier = Carrier.fromCode(value)),
            ),
            if (mismatch) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.issueInvalidNumber,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.attention),
              ),
            ],
          ],
        ),
      ),
      actions: [
        AppButton(
          label: l10n.cancelButton,
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.of(context).pop(),
        ),
        AppButton(label: l10n.saveButton, onPressed: _save),
      ],
    );
  }
}
