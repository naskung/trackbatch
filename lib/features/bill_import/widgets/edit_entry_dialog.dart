import 'package:flutter/material.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/carrier_catalog.dart';
import 'package:trackbatch/core/carriers/tracking_number.dart';
import 'package:trackbatch/core/l10n/carrier_names.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/bill_import/domain/page_image.dart';
import 'package:trackbatch/features/bill_import/domain/parcel_entry.dart';
import 'package:trackbatch/features/bill_import/widgets/entry_photo.dart';
import 'package:trackbatch/shared/widgets/atoms/app_button.dart';
import 'package:trackbatch/shared/widgets/atoms/app_text_field.dart';

class EntryCorrection {
  const EntryCorrection({required this.trackingNumber, required this.carrier});

  final String trackingNumber;
  final Carrier carrier;
}

class EditEntryDialog extends StatefulWidget {
  const EditEntryDialog({super.key, required this.entry, this.image});

  final ParcelEntry entry;
  final PageImage? image;

  static Future<EntryCorrection?> show(
    BuildContext context,
    ParcelEntry entry, {
    PageImage? image,
  }) => showDialog<EntryCorrection>(
    context: context,
    builder: (_) => EditEntryDialog(entry: entry, image: image),
  );

  @override
  State<EditEntryDialog> createState() => _EditEntryDialogState();
}

class _EditEntryDialogState extends State<EditEntryDialog> {
  late final TextEditingController _number = TextEditingController(
    text: widget.entry.trackingNumber,
  );
  late Carrier _carrier = widget.entry.carrier;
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
        number.isNotEmpty && !CarrierCatalog.of(carrier).accepts(number);
    final photo = EntryPhoto.of(widget.entry, widget.image);
    return AlertDialog(
      title: Text(l10n.editEntryTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 280, maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (photo != null) ...[
              photo,
              const SizedBox(height: AppSpacing.lg),
            ],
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
            DropdownButtonFormField<Carrier>(
              initialValue: carrier,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.editCarrierLabel),
              items: [
                for (final option in Carrier.values)
                  DropdownMenuItem(
                    value: option,
                    child: Text(l10n.carrierName(option)),
                  ),
              ],
              onChanged: (value) => setState(() => _carrier = value ?? carrier),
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
