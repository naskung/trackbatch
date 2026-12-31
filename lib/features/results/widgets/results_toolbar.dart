import 'package:flutter/material.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/l10n/carrier_names.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/widgets/source_texts.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/results/domain/results_filter.dart';
import 'package:trackbatch/features/results/widgets/status_tabs.dart';
import 'package:trackbatch/shared/widgets/atoms/app_text_field.dart';
import 'package:trackbatch/shared/widgets/atoms/carrier_logo.dart';

class ResultsToolbar extends StatefulWidget {
  const ResultsToolbar({
    super.key,
    required this.filter,
    required this.summary,
    required this.sources,
    required this.carriers,
    required this.onSearch,
    required this.onSourceSelected,
    required this.onCarrierSelected,
    required this.onGroupSelected,
    required this.onViewSelected,
  });

  final ResultsFilter filter;
  final StatusSummary summary;
  final List<BillSource> sources;
  final Set<Carrier> carriers;
  final ValueChanged<String> onSearch;
  final ValueChanged<String?> onSourceSelected;
  final ValueChanged<Carrier?> onCarrierSelected;
  final ValueChanged<StatusGroup?> onGroupSelected;
  final ValueChanged<ResultsView> onViewSelected;

  @override
  State<ResultsToolbar> createState() => _ResultsToolbarState();
}

class _ResultsToolbarState extends State<ResultsToolbar> {
  late final TextEditingController _search = TextEditingController(
    text: widget.filter.query,
  );

  @override
  void didUpdateWidget(ResultsToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filter.query != _search.text) {
      _search.text = widget.filter.query;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final filter = widget.filter;
    final severalBills = widget.sources.length > 1;
    final carriers = [
      for (final carrier in Carrier.values)
        if (widget.carriers.contains(carrier) || carrier == filter.carrier)
          carrier,
    ];
    final sourceIds = {for (final source in widget.sources) source.id};

    final title = Text(
      l10n.sectionParcels,
      style: Theme.of(context).textTheme.titleMedium,
    );
    final search = AppTextField(
      controller: _search,
      hint: l10n.searchHint,
      prefixIcon: Icons.search,
      onChanged: widget.onSearch,
      onClear: filter.query.isEmpty ? null : () => widget.onSearch(''),
      clearLabel: l10n.searchClear,
    );
    final bills =
        severalBills
            ? _FilterDropdown(
              value:
                  sourceIds.contains(filter.sourceId)
                      ? filter.sourceId ?? ''
                      : '',
              options: [
                ('', l10n.filterAllBills, null),
                for (final source in widget.sources)
                  (source.id, l10n.sourceName(source), null),
              ],
              onChanged:
                  (value) =>
                      widget.onSourceSelected(value.isEmpty ? null : value),
            )
            : null;
    final byCarrier =
        carriers.length > 1
            ? _FilterDropdown(
              value: filter.carrier?.code ?? '',
              options: [
                ('', l10n.filterAllCarriers, null),
                for (final carrier in carriers)
                  (carrier.code, l10n.carrierName(carrier), carrier),
              ],
              onChanged:
                  (value) => widget.onCarrierSelected(Carrier.fromCode(value)),
            )
            : null;
    Widget? toggle({required bool labels}) =>
        severalBills
            ? _ViewToggle(
              view: filter.view,
              labels: labels,
              onSelected: widget.onViewSelected,
            )
            : null;
    StatusTabs tabs({required bool stacked}) => StatusTabs(
      summary: widget.summary,
      selected: filter.group,
      onSelected: widget.onGroupSelected,
      stacked: stacked,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width >= 720) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                spacing: AppSpacing.md,
                children: [
                  title,
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 340),
                        child: search,
                      ),
                    ),
                  ),
                  if (bills != null) SizedBox(width: 170, child: bills),
                  if (byCarrier != null) SizedBox(width: 170, child: byCarrier),
                  if (toggle(labels: width >= 1040) case final toggle?) toggle,
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              tabs(stacked: false),
            ],
          );
        }
        final corner = toggle(labels: width >= 560) ?? byCarrier;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Row(
              spacing: AppSpacing.md,
              children: [
                Expanded(child: title),
                if (corner is _FilterDropdown)
                  SizedBox(width: 172, child: corner)
                else if (corner != null)
                  corner,
              ],
            ),
            search,
            if (severalBills)
              Row(
                spacing: AppSpacing.sm,
                children: [
                  for (final field in [bills, byCarrier].nonNulls)
                    Expanded(child: field),
                ],
              ),
            tabs(stacked: width < 560),
          ],
        );
      },
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String value;
  final List<(String, String, Carrier?)> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final active = value.isNotEmpty;
    Widget option(String label, Carrier? carrier) => Row(
      children: [
        if (carrier != null) ...[
          CarrierLogo(carrier: carrier, size: 22),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      ],
    );
    return DropdownButtonFormField<String>(
      key: ValueKey(value),
      initialValue: value,
      isExpanded: true,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: active ? AppColors.brand : AppColors.ink,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        contentPadding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
        fillColor: active ? AppColors.brandSoft : null,
        enabledBorder:
            active
                ? OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.small),
                  borderSide: const BorderSide(color: AppColors.brand),
                )
                : null,
      ),
      selectedItemBuilder:
          (context) => [
            for (final (_, label, carrier) in options) option(label, carrier),
          ],
      items: [
        for (final (value, label, carrier) in options)
          DropdownMenuItem(
            value: value,
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: AppColors.ink),
              child: option(label, carrier),
            ),
          ),
      ],
      onChanged: (value) => onChanged(value ?? ''),
    );
  }
}

class _ViewToggle extends StatelessWidget {
  const _ViewToggle({
    required this.view,
    required this.labels,
    required this.onSelected,
  });

  final ResultsView view;
  final bool labels;
  final ValueChanged<ResultsView> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SegmentedButton<ResultsView>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        minimumSize: const Size(48, 40),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.muted,
        selectedBackgroundColor: AppColors.brandSoft,
        selectedForegroundColor: AppColors.brand,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
      ),
      segments: [
        for (final (value, icon, label) in [
          (
            ResultsView.bySource,
            Icons.view_agenda_outlined,
            l10n.viewGroupedByBill,
          ),
          (ResultsView.combined, Icons.list, l10n.viewAllInOne),
        ])
          ButtonSegment(
            value: value,
            icon: Icon(icon, size: 18),
            label: labels ? Text(label) : null,
            tooltip: labels ? null : label,
          ),
      ],
      selected: {view},
      onSelectionChanged: (selection) => onSelected(selection.first),
    );
  }
}
