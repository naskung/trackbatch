import 'package:flutter/material.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/l10n/app_formats.dart';
import 'package:trackbatch/core/l10n/carrier_names.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_motion.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/bill_import/domain/parsed_parcel.dart';
import 'package:trackbatch/features/bill_import/widgets/entry_photo.dart';
import 'package:trackbatch/features/bill_import/widgets/source_texts.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/results/widgets/carrier_choice.dart';
import 'package:trackbatch/features/results/widgets/carrier_links.dart';
import 'package:trackbatch/features/results/widgets/result_texts.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/features/tracking/domain/tracking_result.dart';
import 'package:trackbatch/shared/widgets/atoms/app_button.dart';
import 'package:trackbatch/shared/widgets/atoms/carrier_logo.dart';
import 'package:trackbatch/shared/widgets/atoms/change_motion.dart';
import 'package:trackbatch/shared/widgets/atoms/reveal.dart';
import 'package:trackbatch/shared/widgets/atoms/smooth_size.dart';
import 'package:trackbatch/shared/widgets/atoms/status_badge.dart';
import 'package:trackbatch/shared/widgets/composites/error_box.dart';

const _lineColor = Color(0xFFCBD5E1);

class ParcelDetailView extends StatelessWidget {
  const ParcelDetailView({
    super.key,
    required this.row,
    required this.formats,
    required this.onEdit,
    required this.onRemove,
    required this.onOpen,
    required this.onCopy,
    required this.onClose,
    this.checkOption = CheckOption.checkAll,
    this.meteredAvailable = 0,
    this.usingCredits = false,
    this.freeMeteredOff = false,
    this.paidOnly = false,
    this.recheckDays = 0,
    this.onCheckInSite,
    this.onChooseCarrier,
  });

  final ResultRow row;
  final AppFormats formats;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  final ValueChanged<Uri> onOpen;
  final VoidCallback onCopy;
  final VoidCallback onClose;
  final CheckOption checkOption;
  final int meteredAvailable;
  final bool usingCredits;
  final bool freeMeteredOff;
  final bool paidOnly;
  final int recheckDays;
  final VoidCallback? onCheckInSite;
  final ValueChanged<Carrier>? onChooseCarrier;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final entry = row.entry;
    final (label, tone) = l10n.rowStatus(row);
    final (_, accent) = StatusBadge.colorsFor(tone);
    final result = row.result;
    final events = result?.events ?? const <TrackingEvent>[];
    final source = [
      l10n.sourceName(row.source),
      l10n.rowOrigin(row),
    ].where((part) => part.isNotEmpty).join(' · ');
    final recipient = entry.recipient;
    final photo = EntryPhoto.of(entry, row.source.imageOfPage(entry.page));
    final choose = onChooseCarrier;

    return SmoothSize(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CarrierLogo(carrier: row.carrier, size: 48),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.detailTitle, style: textTheme.bodySmall),
                    SelectableText(
                      entry.trackingNumber,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      l10n.carrierDisplay(row.carrier, entry.carrierLabel),
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.closeButton,
                icon: const Icon(Icons.close),
                onPressed: onClose,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (recipient != null)
                _Fact(
                  icon: Icons.person_outline_rounded,
                  text: l10n.detailRecipient(recipient),
                  selectable: true,
                ),
              _Fact(
                icon: Icons.description_outlined,
                text: '${l10n.detailSource}: $source',
              ),
              if (row.duplicateCount > 1)
                _Fact(
                  icon: Icons.content_copy_rounded,
                  text: l10n.issueDuplicate(row.duplicateCount),
                ),
              if (entry.flags.contains(EntryFlag.leadingZerosRestored))
                _Fact(
                  icon: Icons.info_outline_rounded,
                  text: l10n.issueLeadingZerosRestored,
                ),
            ],
          ),
          if (photo != null) ...[const SizedBox(height: AppSpacing.md), photo],
          if (row.issues.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            ErrorBox(
              tone: ErrorBoxTone.warning,
              message: l10n.entryIssue(row.issues.first, entry),
              details: [
                for (final issue in row.issues.skip(1))
                  l10n.entryIssue(issue, entry),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          _StatusCard(
            row: row,
            label: label,
            tone: tone,
            formats: formats,
            checkOption: checkOption,
            freeMeteredOff: freeMeteredOff,
            paidOnly: paidOnly,
          ),
          if (row.pending && checkOption == CheckOption.inSite) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AppButton(
                  label:
                      usingCredits && meteredAvailable > 0
                          ? l10n.checkInSiteCreditButton
                          : l10n.checkInSiteButton,
                  icon: Icons.travel_explore,
                  onPressed: onCheckInSite,
                ),
                Text(
                  recheckDays > 0
                      ? l10n.checkInSiteRecheckHint(
                        meteredAvailable,
                        recheckDays,
                      )
                      : usingCredits
                      ? l10n.checkInSiteCreditHint(meteredAvailable)
                      : l10n.checkInSiteHint(meteredAvailable),
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ],
          if (row.needsCarrierChoice && choose != null) ...[
            const SizedBox(height: AppSpacing.md),
            CarrierChoiceCard(row: row, onChoose: choose),
          ],
          if (result != null) ...[
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: Text(l10n.detailTimeline, style: textTheme.titleSmall),
                ),
                if (events.isNotEmpty)
                  Text(
                    l10n.detailEventCount(events.length),
                    style: textTheme.bodySmall,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (events.isEmpty)
              Text(l10n.detailNoEvents, style: textTheme.bodySmall)
            else ...[
              for (var index = 0; index < events.length; index++)
                Reveal(
                  delay: AppMotion.stepOf(
                    index,
                    const Duration(milliseconds: 60),
                  ),
                  child: _TimelineEntry(
                    event: events[index],
                    formats: formats,
                    accent: accent,
                    first: index == 0,
                    last: index == events.length - 1,
                  ),
                ),
              if (events.length == 1)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    l10n.detailOnlyLatest,
                    style: textTheme.bodySmall,
                  ),
                ),
            ],
          ],
          const SizedBox(height: AppSpacing.xl),
          CarrierLinks(
            carrier: row.carrier,
            trackingNumber: entry.trackingNumber,
            onOpen: onOpen,
            onCopy: onCopy,
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              AppButton(
                label: l10n.editButton,
                icon: Icons.edit_outlined,
                variant: AppButtonVariant.text,
                onPressed: onEdit,
              ),
              AppButton(
                label: l10n.removeButton,
                icon: Icons.delete_outline,
                variant: AppButtonVariant.danger,
                onPressed: onRemove,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({
    required this.icon,
    required this.text,
    this.selectable = false,
  });

  final IconData icon;
  final String text;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: AppColors.ink);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.neutralSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.muted),
          const SizedBox(width: AppSpacing.xs + 2),
          Flexible(
            child:
                selectable
                    ? SelectableText(text, style: style)
                    : Text(text, style: style),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.row,
    required this.label,
    required this.tone,
    required this.formats,
    required this.checkOption,
    required this.freeMeteredOff,
    required this.paidOnly,
  });

  final ResultRow row;
  final String label;
  final BadgeTone tone;
  final AppFormats formats;
  final CheckOption checkOption;
  final bool freeMeteredOff;
  final bool paidOnly;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final (soft, accent) = StatusBadge.colorsFor(tone);
    final result = row.result;
    final checkedAt = result?.checkedAt;
    final statusText = result?.statusText ?? '';
    final meta = [
      if (checkedAt != null) l10n.detailCheckedAt(formats.dateTime(checkedAt)),
      if (result?.cached ?? false) l10n.detailFromCache,
    ].join(' · ');
    final note = switch (row.phase) {
      RowPhase.failed => l10n.trackingError(row.record?.errorCode),
      RowPhase.waiting => l10n.waitingDetailLong,
      RowPhase.notChecked => switch (checkOption) {
        CheckOption.checkAll => l10n.detailNotCheckedYet,
        CheckOption.inSite => l10n.detailNotCheckedMetered,
        CheckOption.inSiteUsedUp =>
          !freeMeteredOff
              ? l10n.meteredUsedUp
              : paidOnly
              ? l10n.meteredCreditsOnlyPaid
              : l10n.meteredCreditsOnly,
        CheckOption.carrierSiteOnly => l10n.detailNotCheckedLinkOnly,
      },
      _ => '',
    };
    return AnimatedContainer(
      duration: AppMotion.still(context) ? Duration.zero : AppMotion.quick,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ChangeMotion(
            value: tone,
            effect: ChangeEffect.pop,
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
              child:
                  tone == BadgeTone.progress
                      ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                      : Icon(_iconOf(tone), size: 22, color: Colors.white),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.detailCurrentStatus, style: textTheme.bodySmall),
                Text(
                  label,
                  style: textTheme.titleMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (statusText.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      l10n.detailStatusFromCarrier(statusText),
                      style: textTheme.bodyMedium,
                    ),
                  ),
                if (note.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      note,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                if (meta.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(meta, style: textTheme.bodySmall),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static IconData _iconOf(BadgeTone tone) => switch (tone) {
    BadgeTone.success => Icons.check_rounded,
    BadgeTone.info => Icons.local_shipping_outlined,
    BadgeTone.warning => Icons.priority_high_rounded,
    BadgeTone.danger => Icons.close_rounded,
    BadgeTone.neutral => Icons.schedule_rounded,
    BadgeTone.progress => Icons.sync_rounded,
  };
}

class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({
    required this.event,
    required this.formats,
    required this.accent,
    required this.first,
    required this.last,
  });

  final TrackingEvent event;
  final AppFormats formats;
  final Color accent;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final time = event.time;
    final node =
        first
            ? Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
            )
            : Container(
              width: 12,
              height: 12,
              margin: const EdgeInsets.symmetric(vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: _lineColor, width: 2),
              ),
            );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                node,
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.only(top: 3),
                      decoration: BoxDecoration(
                        color:
                            first ? accent.withValues(alpha: 0.45) : _lineColor,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: 1,
                bottom: last ? 0 : AppSpacing.lg + 2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.description,
                    style: textTheme.bodyMedium?.copyWith(
                      color: first ? AppColors.ink : const Color(0xFF334155),
                      fontWeight: first ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                  if (event.location.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.place_outlined,
                              size: 14,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Flexible(
                            child: Text(
                              event.location,
                              style: textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (time != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        formats.dateTime(time),
                        style: textTheme.bodySmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
