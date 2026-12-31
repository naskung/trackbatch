import 'package:flutter/material.dart';

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.errorText,
    this.prefixIcon,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.clearLabel,
    this.autofocus = false,
    this.monospace = false,
    this.textCapitalization = TextCapitalization.none,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? errorText;
  final IconData? prefixIcon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final String? clearLabel;
  final bool autofocus;
  final bool monospace;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textCapitalization: textCapitalization,
      style:
          monospace
              ? const TextStyle(fontFeatures: [FontFeature.tabularFigures()])
              : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        errorText: errorText,
        prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, size: 20),
        suffixIcon:
            onClear == null
                ? null
                : IconButton(
                  onPressed: onClear,
                  tooltip: clearLabel,
                  icon: const Icon(Icons.close, size: 18),
                  visualDensity: VisualDensity.compact,
                ),
        suffixIconConstraints: const BoxConstraints(
          minWidth: 40,
          maxHeight: 40,
        ),
      ),
    );
  }
}
