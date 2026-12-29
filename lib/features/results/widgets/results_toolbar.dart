import 'package:flutter/material.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/l10n/carrier_names.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/widgets/source_texts.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/results/domain/results_filter.dart';
import 'package:trackbatch/features/results/widgets/result_texts.dart';
import 'package:trackbatch/shared/widgets/atoms/app_text_field.dart';
import 'package:trackbatch/shared/widgets/atoms/status_badge.dart';

class ResultsToolbar extends StatefulWidget {
  const ResultsToolbar({
    super.key,
    required this.filter,
    required this.sources,
    required this.carriers,
    required this.onSearch,
    required this.onSourceSelected,
    required this.onCarrierSelected,
    required this.onGroupSelected,
    required this.onViewSelected,
  });

  final ResultsFilter filter;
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
    final desktop = AppBreakpoints.isDesktop(context);
    final fieldWidth = desktop ? 200.0 : double.infinity;
    final sourceIds = {for (final source in widget.sources) source.id};
    final selectedSource =
        sourceIds.contains(filter.sourceId) ? filter.sourceId ?? '' : '';

    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: desktop ? 300 : double.infinity,
          child: AppTextField(
            controller: _search,
            hint: l10n.searchHint,
            prefixIcon: Icons.search,
            onChanged: widget.onSearch,
          ),
        ),
        SizedBox(
          width: fieldWidth,
          child: DropdownButtonFormField<String>(
            initialValue: selectedSource,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.filterBillLabel),
            items: [
              DropdownMenuItem(value: '', child: Text(l10n.filterAll)),
              for (final source in widget.sources)
                DropdownMenuItem(
                  value: source.id,
                  child: Text(
                    l10n.sourceName(source),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged:
                (value) => widget.onSourceSelected(
                  value == null || value.isEmpty ? null : value,
                ),
          ),
        ),
        SizedBox(
          width: fieldWidth,
          child: DropdownButtonFormField<String>(
            initialValue: filter.carrier?.code ?? '',
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.filterCarrierLabel),
            items: [
              DropdownMenuItem(value: '', child: Text(l10n.filterAll)),
              for (final carrier in Carrier.values)
                if (widget.carriers.contains(carrier) ||
                    carrier == filter.carrier)
                  DropdownMenuItem(
                    value: carrier.code,
                    child: Text(
                      l10n.carrierName(carrier),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
            ],
            onChanged:
                (value) => widget.onCarrierSelected(Carrier.fromCode(value)),
          ),
        ),
        SizedBox(
          width: fieldWidth,
          child: DropdownButtonFormField<String>(
            initialValue: filter.group?.name ?? '',
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.filterStatusLabel),
            items: [
              DropdownMenuItem(value: '', child: Text(l10n.filterAll)),
              for (final group in StatusGroup.values)
                DropdownMenuItem(
                  value: group.name,
                  child: _StatusOption(
                    label: l10n.groupLabel(group),
                    tone: l10n.groupTone(group),
                  ),
                ),
            ],
            onChanged:
                (value) => widget.onGroupSelected(
                  StatusGroup.values
                      .where((group) => group.name == value)
                      .firstOrNull,
                ),
          ),
        ),
        SegmentedButton<ResultsView>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: ResultsView.bySource,
              icon: const Icon(Icons.view_agenda_outlined, size: 18),
              label: Text(l10n.viewGroupedByBill),
            ),
            ButtonSegment(
              value: ResultsView.combined,
              icon: const Icon(Icons.list, size: 18),
              label: Text(l10n.viewAllInOne),
            ),
          ],
          selected: {filter.view},
          onSelectionChanged:
              (selection) => widget.onViewSelected(selection.first),
        ),
      ],
    );
  }
}

class _StatusOption extends StatelessWidget {
  const _StatusOption({required this.label, required this.tone});

  final String label;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final (_, accent) = StatusBadge.colorsFor(tone);
    return Row(
      children: [
        Icon(StatusBadge.iconFor(tone), size: 18, color: accent),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}
