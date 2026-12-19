import 'package:flutter/material.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/shared/widgets/atoms/carrier_logo.dart';

class CarrierDropdown extends StatelessWidget {
  const CarrierDropdown({
    super.key,
    required this.value,
    required this.carriers,
    required this.nameOf,
    required this.label,
    required this.onChanged,
  });

  final Carrier value;
  final List<Carrier> carriers;
  final String Function(Carrier carrier) nameOf;
  final String label;
  final ValueChanged<Carrier> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget option(Carrier carrier) => Row(
      children: [
        CarrierLogo(carrier: carrier, size: 24),
        const SizedBox(width: AppSpacing.sm),
        Flexible(child: Text(nameOf(carrier), overflow: TextOverflow.ellipsis)),
      ],
    );
    return DropdownButtonFormField<Carrier>(
      key: ValueKey(value),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      selectedItemBuilder:
          (context) => [for (final carrier in carriers) option(carrier)],
      items: [
        for (final carrier in carriers)
          DropdownMenuItem(value: carrier, child: option(carrier)),
      ],
      onChanged: (carrier) {
        if (carrier != null) {
          onChanged(carrier);
        }
      },
    );
  }
}
