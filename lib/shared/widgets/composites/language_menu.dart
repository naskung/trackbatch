import 'package:flutter/material.dart';
import 'package:trackbatch/core/theme/app_theme.dart';

class LanguageOption<T> {
  const LanguageOption({required this.value, required this.label});

  final T value;
  final String label;
}

class LanguageMenu<T> extends StatelessWidget {
  const LanguageMenu({
    super.key,
    required this.current,
    required this.options,
    required this.tooltip,
    required this.onSelected,
  });

  final T current;
  final List<LanguageOption<T>> options;
  final String tooltip;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final currentLabel =
        options
            .firstWhere(
              (option) => option.value == current,
              orElse: () => options.first,
            )
            .label;
    return PopupMenuButton<T>(
      tooltip: tooltip,
      initialValue: current,
      onSelected: onSelected,
      position: PopupMenuPosition.under,
      offset: const Offset(0, 4),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shadowColor: const Color(0x330F172A),
      menuPadding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.small),
        side: const BorderSide(color: AppColors.border),
      ),
      itemBuilder:
          (context) => [
            for (final option in options)
              CheckedPopupMenuItem<T>(
                value: option.value,
                checked: option.value == current,
                child: Text(option.label),
              ),
          ],
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.translate, size: 20),
            const SizedBox(width: AppSpacing.xs),
            Text(currentLabel),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }
}
