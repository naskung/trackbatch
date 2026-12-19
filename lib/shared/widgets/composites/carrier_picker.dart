import 'package:flutter/material.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/shared/widgets/atoms/carrier_logo.dart';

class CarrierPicker extends StatelessWidget {
  const CarrierPicker({
    super.key,
    required this.carriers,
    required this.nameOf,
    required this.onSelected,
    this.selected,
  });

  final List<Carrier> carriers;
  final String Function(Carrier carrier) nameOf;
  final ValueChanged<Carrier> onSelected;
  final Carrier? selected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.sm;
        final columns = constraints.maxWidth >= 480 ? 3 : 2;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final carrier in carriers)
              SizedBox(
                width: width,
                child: _CarrierOption(
                  carrier: carrier,
                  name: nameOf(carrier),
                  selected: carrier == selected,
                  onTap: () => onSelected(carrier),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CarrierOption extends StatelessWidget {
  const _CarrierOption({
    required this.carrier,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final Carrier carrier;
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.brandSoft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.small),
          side: BorderSide(
            color: selected ? AppColors.brand : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm + 2,
              vertical: AppSpacing.sm + 2,
            ),
            child: Row(
              children: [
                CarrierLogo(carrier: carrier, size: 30),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                ),
                if (selected)
                  const Icon(
                    Icons.check_circle,
                    size: 18,
                    color: AppColors.brand,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
