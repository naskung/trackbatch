import 'package:flutter/material.dart';
import 'package:trackbatch/core/theme/app_theme.dart';

class LoadingIndicator extends StatelessWidget {
  const LoadingIndicator({super.key, this.label, this.value, this.size = 20});

  final String? label;
  final double? value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final indicator = SizedBox.square(
      dimension: size,
      child: CircularProgressIndicator(strokeWidth: 2.4, value: value),
    );
    final text = label;
    if (text == null) {
      return indicator;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        indicator,
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}
