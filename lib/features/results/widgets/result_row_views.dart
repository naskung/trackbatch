import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/app_formats.dart';
import 'package:trackbatch/core/l10n/carrier_names.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/bill_import/widgets/source_texts.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/results/widgets/carrier_links.dart';
import 'package:trackbatch/features/results/widgets/result_texts.dart';
import 'package:trackbatch/shared/widgets/atoms/carrier_logo.dart';
import 'package:trackbatch/shared/widgets/atoms/change_motion.dart';
import 'package:trackbatch/shared/widgets/atoms/smooth_size.dart';
import 'package:trackbatch/shared/widgets/atoms/status_badge.dart';

const _numberStyle = TextStyle(
  fontWeight: FontWeight.w600,
  fontFeatures: [FontFeature.tabularFigures()],
  letterSpacing: 0.2,
);

const _actionsWidth = 80.0;
const _orderWidth = 52.0;
const _fullTimeWidth = 144.0;
const _shortTimeWidth = 96.0;

bool _fitsFullTimes(double width, {required bool showSource}) =>
    width >= (showSource ? 1050 : 950);

class _TimeCell extends StatelessWidget {
  const _TimeCell({
    required this.time,
    required this.full,
    required this.formats,
  });

  final DateTime? time;
  final bool full;
  final AppFormats formats;

  @override
  Widget build(BuildContext context) {
    final time = this.time;
    return SizedBox(
      width: full ? _fullTimeWidth : _shortTimeWidth,
      child: Text(
        time == null
            ? context.l10n.noValue
            : full
            ? formats.dateTime(time)
            : formats.shortDateTime(time),
        style: Theme.of(context).textTheme.bodySmall,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class ResultsTableHeader extends StatelessWidget {
  const ResultsTableHeader({super.key, required this.showSource});

  final bool showSource;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: AppColors.muted,
      fontWeight: FontWeight.w600,
    );
    Widget cell(String text, int flex) => Expanded(
      flex: flex,
      child: Text(text, style: style, overflow: TextOverflow.ellipsis),
    );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: const BoxDecoration(
        color: AppColors.neutralSoft,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final fullTimes = _fitsFullTimes(
            constraints.maxWidth,
            showSource: showSource,
          );
          Widget timeCell(String text) => SizedBox(
            width: fullTimes ? _fullTimeWidth : _shortTimeWidth,
            child: Text(text, style: style, overflow: TextOverflow.ellipsis),
          );
          return Row(
            children: [
              SizedBox(
                width: _orderWidth,
                child: Text(
                  l10n.columnNo,
                  style: style,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              cell(l10n.columnTrackingNumber, 18),
              cell(l10n.columnRecipient, 16),
              cell(l10n.columnCarrier, 12),
              cell(l10n.columnStatus, 26),
              timeCell(l10n.columnEventTime),
              timeCell(l10n.columnCheckedAt),
              if (showSource) cell(l10n.columnSource, 14),
              const SizedBox(width: _actionsWidth),
            ],
          );
        },
      ),
    );
  }
}

class ResultTableRow extends StatelessWidget {
  const ResultTableRow({
    super.key,
    required this.row,
    required this.order,
    required this.showSource,
    required this.formats,
    required this.onTap,
    required this.onOpenCarrier,
    this.onCheckInSite,
    this.onChooseCarrier,
    this.changeDelay = Duration.zero,
  });

  final ResultRow row;
  final int order;
  final bool showSource;
  final AppFormats formats;
  final VoidCallback onTap;
  final VoidCallback onOpenCarrier;
  final VoidCallback? onCheckInSite;
  final VoidCallback? onChooseCarrier;
  final Duration changeDelay;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final (label, tone) = l10n.rowStatus(row);
    final detail = l10n.rowDetail(row);
    final eventTime = row.latestEvent?.time;
    final checkedAt = row.result?.checkedAt;
    final muted = textTheme.bodySmall;
    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm + 2,
          ),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final fullTimes = _fitsFullTimes(
                constraints.maxWidth,
                showSource: showSource,
              );
              return Row(
                children: [
                  SizedBox(
                    width: _orderWidth,
                    child: Text(
                      '$order',
                      style: muted?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 18,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(row.entry.trackingNumber, style: _numberStyle),
                        Text(l10n.rowOrigin(row), style: muted),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 16,
                    child: Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.md),
                      child: Text(
                        row.entry.recipient ?? l10n.noValue,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 12,
                    child: Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CarrierLogo(carrier: row.carrier, size: 24),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  l10n.carrierDisplay(
                                    row.carrier,
                                    row.entry.carrierLabel,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          if (onChooseCarrier case final choose?)
                            ChooseCarrierLink(onPressed: choose),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 26,
                    child: Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ChangeMotion(
                            value: (label, tone),
                            effect: ChangeEffect.pop,
                            delay: changeDelay,
                            alignment: Alignment.centerLeft,
                            child: StatusBadge(label: label, tone: tone),
                          ),
                          ChangeMotion(
                            value: detail,
                            delay: changeDelay,
                            child:
                                detail.isEmpty
                                    ? const SizedBox.shrink()
                                    : Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Text(
                                        detail,
                                        style: muted,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  for (final time in [eventTime, checkedAt])
                    ChangeMotion(
                      value: time,
                      delay: changeDelay,
                      child: _TimeCell(
                        time: time,
                        full: fullTimes,
                        formats: formats,
                      ),
                    ),
                  if (showSource)
                    Expanded(
                      flex: 14,
                      child: Text(
                        l10n.sourceName(row.source),
                        style: muted,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  SizedBox(
                    width: _actionsWidth,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (onCheckInSite != null)
                          SizedBox(
                            width: _actionsWidth / 2,
                            child: IconButton(
                              tooltip: l10n.checkInSiteButton,
                              icon: const Icon(Icons.travel_explore, size: 18),
                              onPressed: onCheckInSite,
                            ),
                          ),
                        SizedBox(
                          width: _actionsWidth / 2,
                          child: IconButton(
                            tooltip: l10n.openCarrierWebsite,
                            icon: const Icon(Icons.open_in_new, size: 18),
                            onPressed:
                                carrierUrlFor(
                                          row.carrier,
                                          row.entry.trackingNumber,
                                        ) ==
                                        null
                                    ? null
                                    : onOpenCarrier,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class ResultListTile extends StatelessWidget {
  const ResultListTile({
    super.key,
    required this.row,
    required this.order,
    required this.showSource,
    required this.formats,
    required this.onTap,
    this.onChooseCarrier,
    this.changeDelay = Duration.zero,
  });

  final ResultRow row;
  final int order;
  final bool showSource;
  final AppFormats formats;
  final VoidCallback onTap;
  final VoidCallback? onChooseCarrier;
  final Duration changeDelay;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final (label, tone) = l10n.rowStatus(row);
    final detail = l10n.rowDetail(row);
    final eventTime = row.latestEvent?.time;
    final meta = [
      l10n.carrierDisplay(row.carrier, row.entry.carrierLabel),
      l10n.rowOrigin(row),
      if (showSource) l10n.sourceName(row.source),
      if (eventTime != null) formats.dateTime(eventTime),
    ].where((part) => part.isNotEmpty).join(' · ');
    final recipient = row.entry.recipient;
    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('$order.', style: textTheme.bodySmall),
                        Text(row.entry.trackingNumber, style: _numberStyle),
                        ChangeMotion(
                          value: (label, tone),
                          effect: ChangeEffect.pop,
                          delay: changeDelay,
                          alignment: Alignment.centerLeft,
                          child: StatusBadge(label: label, tone: tone),
                        ),
                      ],
                    ),
                    if (recipient != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          recipient,
                          style: textTheme.bodyMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        CarrierLogo(carrier: row.carrier, size: 20),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: ChangeMotion(
                            value: meta,
                            delay: changeDelay,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(meta, style: textTheme.bodySmall),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SmoothSize(
                      child: ChangeMotion(
                        value: detail,
                        delay: changeDelay,
                        child:
                            detail.isEmpty
                                ? const SizedBox(width: double.infinity)
                                : Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    detail,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.ink,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                      ),
                    ),
                    if (onChooseCarrier case final choose?)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: ChooseCarrierLink(onPressed: choose),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class ChooseCarrierLink extends StatelessWidget {
  const ChooseCarrierLink({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.alt_route_rounded, size: 16),
      label: Text(context.l10n.chooseCarrierButton),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.attention,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        textStyle: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class SourceGroupHeader extends StatelessWidget {
  const SourceGroupHeader({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.wide,
    this.counts,
    this.pager,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final bool wide;
  final Widget? counts;
  final Widget? pager;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final name = Text(
      title,
      style: textTheme.titleSmall,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final about =
        subtitle.isEmpty ? null : Text(subtitle, style: textTheme.bodySmall);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: wide ? AppSpacing.sm : 10,
      ),
      constraints: const BoxConstraints(minHeight: 56),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.medium),
        ),
      ),
      child:
          wide
              ? Row(
                spacing: AppSpacing.md,
                children: [
                  leading,
                  Expanded(
                    child: Row(
                      spacing: AppSpacing.md,
                      children: [
                        Flexible(child: name),
                        if (about != null) about,
                        if (counts case final counts?) counts,
                      ],
                    ),
                  ),
                  if (pager case final pager?) pager,
                ],
              )
              : Column(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.xs,
                children: [
                  Row(
                    spacing: AppSpacing.md,
                    children: [
                      leading,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            name,
                            Wrap(
                              spacing: AppSpacing.md,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [about, counts].nonNulls.toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (pager case final pager?) pager,
                ],
              ),
    );
  }
}
