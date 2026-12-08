import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trackbatch/core/browser/browser_services.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/core/l10n/app_formats.dart';
import 'package:trackbatch/core/l10n/app_language.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/l10n/language_cubit.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/bill_import/bloc/bill_import_bloc.dart';
import 'package:trackbatch/features/bill_import/data/bill_file_reader.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/widgets/edit_entry_dialog.dart';
import 'package:trackbatch/features/bill_import/widgets/excel_mapping_panel.dart';
import 'package:trackbatch/features/bill_import/widgets/file_drop_zone.dart';
import 'package:trackbatch/features/bill_import/widgets/import_notices_panel.dart';
import 'package:trackbatch/features/bill_import/widgets/source_card.dart';
import 'package:trackbatch/features/export/bloc/export_cubit.dart';
import 'package:trackbatch/features/export/widgets/export_labels_factory.dart';
import 'package:trackbatch/features/results/bloc/results_filter_cubit.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/results/domain/result_selectors.dart';
import 'package:trackbatch/features/results/domain/results_filter.dart';
import 'package:trackbatch/features/results/widgets/carrier_links.dart';
import 'package:trackbatch/features/results/widgets/parcel_detail_view.dart';
import 'package:trackbatch/features/results/widgets/result_row_views.dart';
import 'package:trackbatch/features/results/widgets/results_toolbar.dart';
import 'package:trackbatch/features/results/widgets/summary_strip.dart';
import 'package:trackbatch/features/track_page/widgets/track_app_bar.dart';
import 'package:trackbatch/features/tracking/bloc/service_info_cubit.dart';
import 'package:trackbatch/features/tracking/bloc/tracking_check_bloc.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/features/tracking/widgets/check_actions_bar.dart';
import 'package:trackbatch/features/tracking/widgets/service_banner.dart';
import 'package:trackbatch/shared/widgets/composites/confirm_dialog.dart';
import 'package:trackbatch/shared/widgets/composites/empty_state.dart';

class TrackPage extends StatefulWidget {
  const TrackPage({super.key, required this.maxFileMb});

  final int maxFileMb;

  @override
  State<TrackPage> createState() => _TrackPageState();
}

class _TrackPageState extends State<TrackPage> {
  StreamSubscription<Object?>? _drops;

  BrowserServices get _services => context.read<BrowserServices>();

  @override
  void initState() {
    super.initState();
    final bloc = context.read<BillImportBloc>();
    _drops = context.read<BrowserServices>().dropTarget.drops.listen(
      (files) => bloc.add(BillFilesAdded(files)),
    );
  }

  @override
  void dispose() {
    _drops?.cancel();
    super.dispose();
  }

  Future<void> _pickFiles() async {
    final files = await _services.filePicker.pickFiles(
      accept: BillFileReader.acceptedTypes,
    );
    if (!mounted || files.isEmpty) {
      return;
    }
    context.read<BillImportBloc>().add(BillFilesAdded(files));
  }

  Future<void> _takePhoto() async {
    final files = await _services.filePicker.pickFiles(
      accept: BillFileReader.imageTypes,
      camera: true,
    );
    if (!mounted || files.isEmpty) {
      return;
    }
    context.read<BillImportBloc>().add(BillFilesAdded(files));
  }

  Future<void> _openSitePage(SitePage page) async {
    final path = switch (page) {
      SitePage.home => '/',
      SitePage.guide => '/guide',
      SitePage.privacy => '/privacy',
    };
    final imports = context.read<BillImportBloc>().state;
    if (!imports.isEmpty || imports.isReading) {
      final l10n = context.l10n;
      final confirmed = await ConfirmDialog.show(
        context,
        title: l10n.leavePageConfirmTitle,
        body: l10n.leavePageConfirmBody,
        confirmLabel: l10n.leavePageButton,
        cancelLabel: l10n.cancelButton,
        destructive: true,
      );
      if (!confirmed || !mounted) {
        return;
      }
    }
    _services.linkOpener.navigate(Uri.base.resolve(path));
  }

  Future<void> _clearAll() async {
    final l10n = context.l10n;
    final confirmed = await ConfirmDialog.show(
      context,
      title: l10n.clearAllConfirmTitle,
      body: l10n.clearAllConfirmBody,
      confirmLabel: l10n.clearAllButton,
      cancelLabel: l10n.cancelButton,
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    context.read<BillImportBloc>().add(const ImportCleared());
    context.read<TrackingCheckBloc>().add(const TrackingResultsCleared());
    context.read<ResultsFilterCubit>().clearFilters();
  }

  void _copyNumber(String number) {
    Clipboard.setData(ClipboardData(text: number));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(context.l10n.copiedTrackingNumber(number))),
      );
  }

  void _checkInSite(TrackingKey key) {
    context.read<TrackingCheckBloc>().add(
      TrackingCheckRequested(keys: [key], batchSize: 1),
    );
  }

  void _openCarrier(ResultRow row) {
    final url = carrierUrlFor(row.carrier, row.entry.trackingNumber);
    if (url != null) {
      _services.linkOpener.openInNewTab(url);
    }
  }

  Future<void> _showDetail(String entryId) async {
    final desktop = AppBreakpoints.isDesktop(context);
    Widget content(BuildContext sheetContext) => _LiveDetail(
      entryId: entryId,
      onClose: () => Navigator.of(sheetContext).pop(),
      onOpen: _services.linkOpener.openInNewTab,
      onCopy: _copyNumber,
      onCheckInSite: _checkInSite,
      onEdit: (row) async {
        final correction = await EditEntryDialog.show(
          sheetContext,
          row.entry,
          image: row.source.imageOfPage(row.entry.page),
        );
        if (correction != null && mounted) {
          context.read<BillImportBloc>().add(
            ParcelEntryEdited(
              entryId: row.entry.id,
              trackingNumber: correction.trackingNumber,
              carrier: correction.carrier,
            ),
          );
        }
      },
      onRemove: (row) async {
        final l10n = context.l10n;
        final confirmed = await ConfirmDialog.show(
          sheetContext,
          title: l10n.removeEntryConfirmTitle,
          body: l10n.removeEntryConfirmBody(row.entry.trackingNumber),
          confirmLabel: l10n.removeButton,
          cancelLabel: l10n.cancelButton,
          destructive: true,
        );
        if (confirmed && mounted && sheetContext.mounted) {
          context.read<BillImportBloc>().add(ParcelEntryRemoved(row.entry.id));
          Navigator.of(sheetContext).pop();
        }
      },
    );
    if (desktop) {
      await showDialog<void>(
        context: context,
        builder:
            (dialogContext) => Dialog(
              insetPadding: const EdgeInsets.all(AppSpacing.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: content(dialogContext),
                ),
              ),
            ),
      );
    } else {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: AppColors.surface,
        builder:
            (sheetContext) => DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.75,
              maxChildSize: 0.95,
              builder:
                  (context, controller) => SingleChildScrollView(
                    controller: controller,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    child: content(sheetContext),
                  ),
            ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LanguageCubit>().state;
    return Scaffold(
      appBar: TrackAppBar(
        language: language,
        onLanguageSelected: context.read<LanguageCubit>().select,
        onOpenPage: _openSitePage,
      ),
      body: BlocListener<ExportCubit, ExportState>(
        listener: (context, state) {
          final l10n = context.l10n;
          final message = switch (state.status) {
            ExportStatus.done => l10n.exportReady(state.fileName ?? ''),
            ExportStatus.failed => l10n.exportFailed,
            _ => null,
          };
          if (message != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(message)));
          }
        },
        child: _TrackBody(
          language: language,
          maxFileMb: widget.maxFileMb,
          onPick: _pickFiles,
          onTakePhoto: _takePhoto,
          onClear: _clearAll,
          onShowDetail: _showDetail,
          onOpenCarrier: _openCarrier,
          onCheckInSite: _checkInSite,
        ),
      ),
    );
  }
}

class _TrackBody extends StatelessWidget {
  const _TrackBody({
    required this.language,
    required this.maxFileMb,
    required this.onPick,
    required this.onTakePhoto,
    required this.onClear,
    required this.onShowDetail,
    required this.onOpenCarrier,
    required this.onCheckInSite,
  });

  final AppLanguage language;
  final int maxFileMb;
  final VoidCallback onPick;
  final VoidCallback onTakePhoto;
  final VoidCallback onClear;
  final ValueChanged<String> onShowDetail;
  final ValueChanged<ResultRow> onOpenCarrier;
  final ValueChanged<TrackingKey> onCheckInSite;

  static const _maxContentWidth = 1180.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final imports = context.watch<BillImportBloc>().state;
    final tracking = context.watch<TrackingCheckBloc>().state;
    final service = context.watch<ServiceInfoCubit>().state;
    final filter = context.watch<ResultsFilterCubit>().state;
    final exporting = context.select<ExportCubit, bool>(
      (cubit) => cubit.state.status == ExportStatus.exporting,
    );
    final formats = AppFormats(language);
    final info = service.info;
    bool trackable(Carrier carrier) => info?.canTrack(carrier) ?? false;
    bool free(Carrier carrier) => info?.canCheckFree(carrier) ?? false;
    bool metered(Carrier carrier) => info?.canCheckMetered(carrier) ?? false;

    final rows = buildResultRows(imports, tracking);
    final visible = filterRows(rows, filter);
    final configured = info?.trackingConfigured ?? false;
    final quota = configured ? tracking.quota ?? info?.quota : null;
    final meteredAvailable = quota?.meteredAvailable ?? 0;
    final checkKeys = uniqueKeys(rows, trackable: free);
    final meteredKeys = uniqueKeys(rows, trackable: metered, onlyPending: true);
    final checkableCount =
        configured
            ? checkKeys.length
            : uniqueKeys(rows, trackable: (_) => true).length;
    final retryKeys = uniqueKeys(rows, trackable: free, onlyFailed: true);
    VoidCallback? checkInSite(ResultRow row) {
      final key = row.key;
      if (key == null ||
          tracking.isRunning ||
          _checkOptionOf(row, info, meteredAvailable) != CheckOption.inSite ||
          !row.pending) {
        return null;
      }
      return () => onCheckInSite(key);
    }

    final unavailable = {
      for (final row in rows)
        if (info != null &&
            info.trackingConfigured &&
            !trackable(row.entry.carrier))
          row.entry.carrier,
    };
    final batchSize = math.min(
      info?.maxItemsPerRequest ?? TrackingCheckBloc.maxBatchSize,
      TrackingCheckBloc.maxBatchSize,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop = constraints.maxWidth >= AppBreakpoints.desktop;
        final side = math.max(
          AppSpacing.lg,
          (constraints.maxWidth - _maxContentWidth) / 2,
        );
        final padding = EdgeInsets.symmetric(horizontal: side);
        final header = <Widget>[
          const SizedBox(height: AppSpacing.lg),
          ServiceBanner(
            state: service,
            unavailableCarriers: unavailable,
            onRetry: context.read<ServiceInfoCubit>().load,
          ),
          if (service.status == ServiceInfoStatus.failed ||
              unavailable.isNotEmpty ||
              (info != null && !info.trackingConfigured))
            const SizedBox(height: AppSpacing.md),
          FileDropZone(
            hovering: context.read<BrowserServices>().dropTarget.hovering,
            onPick: onPick,
            onTakePhoto: desktop ? null : onTakePhoto,
            compact: !imports.isEmpty,
            readingCount: imports.readingCount,
          ),
          ImportNoticesPanel(
            notices: imports.notices,
            maxFileMb: maxFileMb,
            onDismiss:
                () => context.read<BillImportBloc>().add(
                  const ImportNoticesDismissed(),
                ),
          ),
          if (imports.sources.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Text(
              l10n.sectionBills,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            for (final source in imports.sources) ...[
              SourceCard(
                source: source,
                maxFileMb: maxFileMb,
                summary: StatusSummary.of(
                  rows.where((row) => row.source.id == source.id),
                ),
                onRemove: () {
                  context.read<BillImportBloc>().add(
                    BillSourceRemoved(source.id),
                  );
                  context.read<ResultsFilterCubit>().sourceRemoved(source.id);
                },
                mappingPanel:
                    source.kind == SourceKind.excel
                        ? ExcelMappingPanel(
                          source: source,
                          onSheetSelected:
                              (index) => context.read<BillImportBloc>().add(
                                ExcelSheetSelected(source.id, index),
                              ),
                          onMappingChanged:
                              (mapping) => context.read<BillImportBloc>().add(
                                ExcelMappingChanged(source.id, mapping),
                              ),
                        )
                        : null,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            CheckActionsBar(
              checkCount: checkableCount,
              meteredCount: meteredKeys.length,
              retryCount: retryKeys.length,
              trackingEnabled: configured,
              progress: tracking.progress,
              blocking: tracking.blocking,
              quota: quota,
              exporting: exporting,
              canExport: imports.sources.isNotEmpty && !imports.isReading,
              onCheck:
                  () => context.read<TrackingCheckBloc>().add(
                    TrackingCheckRequested(
                      keys: checkKeys,
                      batchSize: batchSize,
                    ),
                  ),
              onCheckMetered:
                  () => context.read<TrackingCheckBloc>().add(
                    TrackingCheckRequested(
                      keys: meteredKeys.take(meteredAvailable).toList(),
                      batchSize: batchSize,
                    ),
                  ),
              onRetry:
                  () => context.read<TrackingCheckBloc>().add(
                    TrackingCheckRequested(
                      keys: retryKeys,
                      batchSize: batchSize,
                    ),
                  ),
              onExport:
                  () => context.read<ExportCubit>().export(
                    sources: imports.sources,
                    rows: rows,
                    labels: exportLabelsFor(l10n),
                  ),
              onClear: onClear,
            ),
          ],
          if (rows.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Text(
              l10n.sectionParcels,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            if (imports.sources.length > 1 ||
                filter.view == ResultsView.combined) ...[
              SummaryStrip(summary: StatusSummary.of(rows)),
              const SizedBox(height: AppSpacing.md),
            ],
            ResultsToolbar(
              filter: filter,
              sources: imports.sources,
              carriers: {for (final row in rows) row.carrier},
              onSearch: context.read<ResultsFilterCubit>().search,
              onSourceSelected: context.read<ResultsFilterCubit>().selectSource,
              onCarrierSelected:
                  context.read<ResultsFilterCubit>().selectCarrier,
              onGroupSelected: context.read<ResultsFilterCubit>().selectGroup,
              onViewSelected: context.read<ResultsFilterCubit>().selectView,
            ),
          ] else if (imports.sources.isNotEmpty && !imports.isReading) ...[
            const SizedBox(height: AppSpacing.lg),
            EmptyState(
              icon: Icons.search_off,
              title: l10n.noEntriesTitle,
              body: l10n.noEntriesBody,
            ),
          ],
        ];

        final items = _resultItems(
          visible,
          imports.sources,
          filter,
          desktop,
          l10n,
        );

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: padding,
              sliver: SliverList.list(children: header),
            ),
            if (rows.isNotEmpty && visible.isEmpty)
              SliverPadding(
                padding: padding,
                sliver: SliverToBoxAdapter(
                  child: EmptyState(
                    icon: Icons.filter_alt_off_outlined,
                    title: l10n.noResultsForFilter,
                    body: l10n.resultsCount(0),
                    action: TextButton(
                      onPressed:
                          context.read<ResultsFilterCubit>().clearFilters,
                      child: Text(l10n.clearFilters),
                    ),
                  ),
                ),
              ),
            SliverPadding(
              padding: padding,
              sliver: SliverList.builder(
                itemCount: items.length,
                itemBuilder:
                    (context, index) => switch (items[index]) {
                      _SpacerItem() => const SizedBox(height: AppSpacing.lg),
                      _GroupItem(
                        :final title,
                        :final subtitle,
                        :final summary,
                      ) =>
                        SourceGroupHeader(
                          title: title,
                          subtitle: subtitle,
                          child: SummaryStrip(summary: summary),
                        ),
                      _TableHeaderItem(:final showSource, :final topRounded) =>
                        ClipRRect(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(
                              topRounded ? AppRadius.medium : 0,
                            ),
                          ),
                          child: _Bordered(
                            child: ResultsTableHeader(showSource: showSource),
                          ),
                        ),
                      _RowItem(:final row, :final showSource) => _Bordered(
                        child:
                            desktop
                                ? ResultTableRow(
                                  row: row,
                                  showSource: showSource,
                                  formats: formats,
                                  onTap: () => onShowDetail(row.entry.id),
                                  onOpenCarrier: () => onOpenCarrier(row),
                                  onCheckInSite: checkInSite(row),
                                )
                                : ResultListTile(
                                  row: row,
                                  showSource: showSource,
                                  formats: formats,
                                  onTap: () => onShowDetail(row.entry.id),
                                ),
                      ),
                    },
              ),
            ),
            const SliverToBoxAdapter(
              child: SizedBox(height: AppSpacing.xxl * 2),
            ),
          ],
        );
      },
    );
  }

  List<_ResultItem> _resultItems(
    List<ResultRow> visible,
    List<BillSource> sources,
    ResultsFilter filter,
    bool desktop,
    AppLocalizations l10n,
  ) {
    if (visible.isEmpty) {
      return const [];
    }
    if (filter.view == ResultsView.combined) {
      return [
        const _SpacerItem(),
        if (desktop) const _TableHeaderItem(showSource: true, topRounded: true),
        for (final row in visible) _RowItem(row, showSource: true),
      ];
    }
    final items = <_ResultItem>[];
    for (final source in sources) {
      final group = [
        for (final row in visible)
          if (row.source.id == source.id) row,
      ];
      if (group.isEmpty) {
        continue;
      }
      items.add(
        _GroupItem(
          title: source.fileName,
          subtitle: switch (source.kind) {
            SourceKind.pdf => l10n.sourcePdfLabel(source.pageCount),
            SourceKind.excel => l10n.sourceExcelLabel(source.sheetName ?? ''),
            SourceKind.image => l10n.sourceImageLabel,
          },
          summary: StatusSummary.of(group),
        ),
      );
      if (desktop) {
        items.add(const _TableHeaderItem(showSource: false, topRounded: false));
      }
      items.addAll([for (final row in group) _RowItem(row, showSource: false)]);
    }
    return items;
  }
}

sealed class _ResultItem {
  const _ResultItem();
}

class _SpacerItem extends _ResultItem {
  const _SpacerItem();
}

class _GroupItem extends _ResultItem {
  const _GroupItem({
    required this.title,
    required this.subtitle,
    required this.summary,
  });

  final String title;
  final String subtitle;
  final StatusSummary summary;
}

class _TableHeaderItem extends _ResultItem {
  const _TableHeaderItem({required this.showSource, required this.topRounded});

  final bool showSource;
  final bool topRounded;
}

class _RowItem extends _ResultItem {
  const _RowItem(this.row, {required this.showSource});

  final ResultRow row;
  final bool showSource;
}

class _Bordered extends StatelessWidget {
  const _Bordered({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border.symmetric(vertical: BorderSide(color: AppColors.border)),
    ),
    child: child,
  );
}

CheckOption _checkOptionOf(
  ResultRow row,
  ServiceInfo? info,
  int meteredAvailable,
) {
  final key = row.key;
  if (info == null || key == null) {
    return CheckOption.checkAll;
  }
  return info.optionFor(key.carrier, meteredAvailable: meteredAvailable);
}

class _LiveDetail extends StatelessWidget {
  const _LiveDetail({
    required this.entryId,
    required this.onClose,
    required this.onOpen,
    required this.onCopy,
    required this.onCheckInSite,
    required this.onEdit,
    required this.onRemove,
  });

  final String entryId;
  final VoidCallback onClose;
  final ValueChanged<Uri> onOpen;
  final ValueChanged<String> onCopy;
  final ValueChanged<TrackingKey> onCheckInSite;
  final ValueChanged<ResultRow> onEdit;
  final ValueChanged<ResultRow> onRemove;

  @override
  Widget build(BuildContext context) {
    final imports = context.watch<BillImportBloc>().state;
    final tracking = context.watch<TrackingCheckBloc>().state;
    final info = context.watch<ServiceInfoCubit>().state.info;
    final language = context.watch<LanguageCubit>().state;
    final row =
        buildResultRows(
          imports,
          tracking,
        ).where((row) => row.entry.id == entryId).firstOrNull;
    if (row == null) {
      return const SizedBox.shrink();
    }
    final quota =
        (info?.trackingConfigured ?? false)
            ? tracking.quota ?? info?.quota
            : null;
    final meteredAvailable = quota?.meteredAvailable ?? 0;
    final key = row.key;
    return ParcelDetailView(
      row: row,
      formats: AppFormats(language),
      checkOption: _checkOptionOf(row, info, meteredAvailable),
      meteredAvailable: meteredAvailable,
      onCheckInSite:
          key == null || tracking.isRunning ? null : () => onCheckInSite(key),
      onClose: onClose,
      onOpen: onOpen,
      onCopy: () => onCopy(row.entry.trackingNumber),
      onEdit: () => onEdit(row),
      onRemove: () => onRemove(row),
    );
  }
}
