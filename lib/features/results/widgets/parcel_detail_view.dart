import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/app_formats.dart';
import 'package:trackbatch/core/l10n/carrier_names.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/bill_import/domain/parsed_parcel.dart';
import 'package:trackbatch/features/bill_import/widgets/entry_photo.dart';
import 'package:trackbatch/features/bill_import/widgets/source_texts.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/results/widgets/carrier_links.dart';
import 'package:trackbatch/features/results/widgets/result_texts.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/features/tracking/domain/tracking_result.dart';
import 'package:trackbatch/shared/widgets/atoms/app_button.dart';
import 'package:trackbatch/shared/widgets/atoms/status_badge.dart';
import 'package:trackbatch/shared/widgets/composites/error_box.dart';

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
    this.onCheckInSite,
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
  final VoidCallback? onCheckInSite;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final entry = row.entry;
    final (label, tone) = l10n.rowStatus(row);
    final result = row.result;
    final events = result?.events ?? const <TrackingEvent>[];
    final checkedAt = result?.checkedAt;
    final source = [
      l10n.sourceName(row.source),
      l10n.rowOrigin(row),
    ].where((part) => part.isNotEmpty).join(' · ');
    final recipient = entry.recipient;
    final photo = EntryPhoto.of(entry, row.source.imageOfPage(entry.page));

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.detailTitle, style: textTheme.bodySmall),
                  SelectableText(
                    entry.trackingNumber,
                    style: textTheme.titleLarge?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    l10n.carrierDisplay(row.carrier, entry.carrierLabel),
                    style: textTheme.bodyMedium,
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
        if (recipient != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: SelectableText(
              l10n.detailRecipient(recipient),
              style: textTheme.bodyMedium,
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        Text('${l10n.detailSource}: $source', style: textTheme.bodySmall),
        if (row.duplicateCount > 1)
          Text(
            l10n.issueDuplicate(row.duplicateCount),
            style: textTheme.bodySmall,
          ),
        if (entry.flags.contains(EntryFlag.leadingZerosRestored))
          Text(l10n.issueLeadingZerosRestored, style: textTheme.bodySmall),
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
        Text(l10n.detailCurrentStatus, style: textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StatusBadge(label: label, tone: tone),
            if (checkedAt != null)
              Text(
                l10n.detailCheckedAt(formats.dateTime(checkedAt)),
                style: textTheme.bodySmall,
              ),
            if (result?.cached ?? false)
              Text(l10n.detailFromCache, style: textTheme.bodySmall),
          ],
        ),
        if ((result?.statusText ?? '').isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.detailStatusFromCarrier(result!.statusText),
            style: textTheme.bodyMedium,
          ),
        ],
        if (row.phase == RowPhase.failed) ...[
          const SizedBox(height: AppSpacing.sm),
          ErrorBox(message: l10n.trackingError(row.record?.errorCode)),
        ],
        if (row.phase == RowPhase.notChecked) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(switch (checkOption) {
            CheckOption.checkAll => l10n.detailNotCheckedYet,
            CheckOption.inSite => l10n.detailNotCheckedMetered,
            CheckOption.inSiteUsedUp =>
              freeMeteredOff ? l10n.meteredCreditsOnly : l10n.meteredUsedUp,
            CheckOption.carrierSiteOnly => l10n.detailNotCheckedLinkOnly,
          }, style: textTheme.bodySmall),
        ],
        if (result != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.detailTimeline, style: textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          if (events.isEmpty)
            Text(l10n.detailNoEvents, style: textTheme.bodySmall)
          else ...[
            for (var index = 0; index < events.length; index++)
              _TimelineEntry(
                event: events[index],
                formats: formats,
                first: index == 0,
                last: index == events.length - 1,
              ),
            if (events.length == 1)
              Text(l10n.detailOnlyLatest, style: textTheme.bodySmall),
          ],
        ],
        if (row.pending && checkOption == CheckOption.inSite) ...[
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppButton(
                label: l10n.checkInSiteButton,
                icon: Icons.travel_explore,
                onPressed: onCheckInSite,
              ),
              Text(
                usingCredits
                    ? l10n.checkInSiteCreditHint(meteredAvailable)
                    : l10n.checkInSiteHint(meteredAvailable),
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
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
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({
    required this.event,
    required this.formats,
    required this.first,
    required this.last,
  });

  final TrackingEvent event;
  final AppFormats formats;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final time = event.time;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(top: 5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: first ? AppColors.brand : AppColors.border,
                  ),
                ),
                if (!last)
                  Expanded(child: Container(width: 2, color: AppColors.border)),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (time != null)
                    Text(formats.dateTime(time), style: textTheme.bodySmall),
                  Text(
                    event.description,
                    style:
                        first
                            ? textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            )
                            : textTheme.bodyMedium,
                  ),
                  if (event.location.isNotEmpty)
                    Text(event.location, style: textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
