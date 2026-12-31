import 'package:flutter/material.dart';
import 'package:trackbatch/core/theme/app_theme.dart';

class PageBar extends StatelessWidget {
  const PageBar({
    super.key,
    required this.index,
    required this.count,
    required this.rangeLabel,
    required this.previousLabel,
    required this.nextLabel,
    required this.pageLabel,
    required this.onPage,
    this.compact = false,
  });

  final int index;
  final int count;
  final String rangeLabel;
  final String previousLabel;
  final String nextLabel;
  final String Function(int number) pageLabel;
  final ValueChanged<int> onPage;
  final bool compact;

  static List<int?> slotsFor(int index, int count, {required int max}) {
    if (count <= max) {
      return [for (var page = 0; page < count; page++) page];
    }
    final last = count - 1;
    final edge = max - 2;
    if (index < edge - 1) {
      return [for (var page = 0; page < edge; page++) page, null, last];
    }
    if (index > last - edge + 1) {
      return [
        0,
        null,
        for (var page = count - edge; page < count; page++) page,
      ];
    }
    final around = (max - 5) ~/ 2;
    return [
      0,
      null,
      for (var page = index - around; page <= index + around; page++) page,
      null,
      last,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodySmall;
    final buttons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PageButton(
          label: previousLabel,
          onPressed: index == 0 ? null : () => onPage(index - 1),
          child: const Icon(Icons.chevron_left, size: 22),
        ),
        for (final slot in slotsFor(index, count, max: compact ? 5 : 7))
          if (slot == null)
            SizedBox(
              width: 24,
              child: ExcludeSemantics(
                child: Text('…', textAlign: TextAlign.center, style: muted),
              ),
            )
          else
            _PageButton(
              label: pageLabel(slot + 1),
              selected: slot == index,
              onPressed: () => onPage(slot),
              child: Text('${slot + 1}'),
            ),
        _PageButton(
          label: nextLabel,
          onPressed: index == count - 1 ? null : () => onPage(index + 1),
          child: const Icon(Icons.chevron_right, size: 22),
        ),
      ],
    );
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: compact ? WrapAlignment.center : WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: AppSpacing.xs,
        children: [Text(rangeLabel, style: muted), buttons],
      ),
    );
  }
}

class _PageButton extends StatelessWidget {
  const _PageButton({
    required this.label,
    required this.onPressed,
    required this.child,
    this.selected = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Widget child;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color =
        onPressed == null
            ? AppColors.border
            : selected
            ? Colors.white
            : AppColors.ink;
    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null,
      selected: selected,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: selected ? AppColors.brand : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.small),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(AppRadius.small),
            child: Container(
              constraints: const BoxConstraints(minWidth: 36, minHeight: 40),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              child: IconTheme.merge(
                data: IconThemeData(color: color),
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
