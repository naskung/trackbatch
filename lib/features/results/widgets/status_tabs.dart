import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_motion.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/results/widgets/result_texts.dart';
import 'package:trackbatch/shared/widgets/atoms/change_motion.dart';
import 'package:trackbatch/shared/widgets/atoms/status_badge.dart';

class StatusTabs extends StatelessWidget {
  const StatusTabs({
    super.key,
    required this.summary,
    required this.selected,
    required this.onSelected,
    this.stacked = false,
  });

  final StatusSummary summary;
  final StatusGroup? selected;
  final ValueChanged<StatusGroup?> onSelected;
  final bool stacked;

  static const _labelSize = 12.0;
  static const _stackedPadding = 7.0;
  static const _stackedGap = 6.0;

  double _widthOf(BuildContext context) {
    final l10n = context.l10n;
    final style = DefaultTextStyle.of(context).style
        .merge(Theme.of(context).textTheme.bodySmall)
        .copyWith(fontSize: _labelSize);
    final labels = [
      l10n.summaryTotal,
      ...StatusGroup.values.map(l10n.groupLabel),
    ];
    var width = _stackedGap * (labels.length - 1);
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      width += painter.width + _stackedPadding * 2;
      painter.dispose();
    }
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    List<Widget> tabs({bool tight = false}) => [
      _StatusTab(
        label: l10n.summaryTotal,
        count: summary.total,
        background: AppColors.brandSoft,
        color: AppColors.brand,
        selected: selected == null,
        stacked: stacked,
        tight: tight,
        onTap: () => onSelected(null),
      ),
      for (final group in StatusGroup.values)
        _StatusTab(
          label: l10n.groupLabel(group),
          count: summary.countOf(group),
          icon: StatusBadge.iconFor(l10n.groupTone(group)),
          background:
              group == StatusGroup.notChecked
                  ? AppColors.surface
                  : StatusBadge.colorsFor(l10n.groupTone(group)).$1,
          color: StatusBadge.colorsFor(l10n.groupTone(group)).$2,
          selected: selected == group,
          stacked: stacked,
          tight: tight,
          onTap:
              selected == group
                  ? () => onSelected(null)
                  : summary.countOf(group) == 0
                  ? null
                  : () => onSelected(group),
        ),
    ];
    if (!stacked) {
      return Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: tabs(),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final tight = _widthOf(context) > constraints.maxWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: tight ? 4 : _stackedGap,
              children: tabs(tight: tight),
            ),
          ),
        );
      },
    );
  }
}

class _StatusTab extends StatelessWidget {
  const _StatusTab({
    required this.label,
    required this.count,
    required this.background,
    required this.color,
    required this.selected,
    required this.stacked,
    required this.tight,
    required this.onTap,
    this.icon,
  });

  final String label;
  final int count;
  final IconData? icon;
  final Color background;
  final Color color;
  final bool selected;
  final bool stacked;
  final bool tight;
  final VoidCallback? onTap;

  Widget _content(BuildContext context, double chosen) {
    final textTheme = Theme.of(context).textTheme;
    final strong = Color.lerp(color, Colors.white, chosen);
    final number = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: stacked ? 15 : 18, color: strong),
          const SizedBox(width: AppSpacing.xs),
        ],
        ChangeMotion(
          value: count,
          effect: ChangeEffect.bump,
          child: Text(
            '$count',
            style: textTheme.titleSmall?.copyWith(
              color: strong,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
    final name = Text(
      label,
      maxLines: 1,
      softWrap: false,
      style: textTheme.bodySmall?.copyWith(
        color: Color.lerp(AppColors.muted, Colors.white, chosen),
        fontSize:
            tight
                ? 11.5
                : stacked
                ? StatusTabs._labelSize
                : null,
        fontWeight: selected ? FontWeight.w600 : null,
      ),
    );
    return Material(
      color: Color.lerp(background, color, chosen),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.small),
        side:
            background == AppColors.surface && !selected
                ? const BorderSide(color: AppColors.border)
                : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.small),
        child: Container(
          constraints: BoxConstraints(minHeight: stacked ? 50 : 36),
          padding: EdgeInsets.symmetric(
            horizontal:
                tight
                    ? 3
                    : stacked
                    ? StatusTabs._stackedPadding
                    : AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child:
              stacked
                  ? Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [number, name],
                  )
                  : Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [number, name],
                  ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    enabled: onTap != null,
    selected: selected,
    label: '$label $count',
    onTap: onTap,
    excludeSemantics: true,
    child: Opacity(
      opacity: onTap == null ? 0.7 : 1,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: selected ? 1 : 0),
        duration:
            AppMotion.still(context)
                ? Duration.zero
                : const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        builder: (context, chosen, _) => _content(context, chosen),
      ),
    ),
  );
}

class StatusCounts extends StatelessWidget {
  const StatusCounts({super.key, required this.summary});

  final StatusSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = Theme.of(context).textTheme.labelMedium;
    return Wrap(
      spacing: 10,
      runSpacing: 2,
      children: [
        for (final group in StatusGroup.values)
          if (summary.countOf(group) case final count when count > 0)
            Tooltip(
              message: l10n.groupLabel(group),
              excludeFromSemantics: true,
              child: Semantics(
                label: '${l10n.groupLabel(group)} $count',
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 3,
                  children: [
                    Icon(
                      StatusBadge.iconFor(l10n.groupTone(group)),
                      size: 16,
                      color: StatusBadge.colorsFor(l10n.groupTone(group)).$2,
                    ),
                    Text(
                      '$count',
                      style: style?.copyWith(
                        color: StatusBadge.colorsFor(l10n.groupTone(group)).$2,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
