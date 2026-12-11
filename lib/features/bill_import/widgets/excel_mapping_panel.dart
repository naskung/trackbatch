import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/l10n/carrier_names.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/core/xlsx/xlsx_models.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';

class ExcelMappingPanel extends StatelessWidget {
  const ExcelMappingPanel({
    super.key,
    required this.source,
    required this.onSheetSelected,
    required this.onMappingChanged,
  });

  final BillSource source;
  final ValueChanged<int> onSheetSelected;
  final ValueChanged<ExcelMapping> onMappingChanged;

  static const _headerRowChoices = 15;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final workbook = source.workbook!;
    final mapping = source.mapping!;
    final sheet = source.sheet!;
    final columns = sheet.columnCount;
    final desktop = AppBreakpoints.isDesktop(context);

    String columnLabel(int column) {
      final headerRow = mapping.headerRow;
      var sample = headerRow == null ? '' : sheet.textAt(headerRow, column);
      if (sample.trim().isEmpty) {
        final start = headerRow == null ? 0 : headerRow + 1;
        for (
          var row = start;
          row < math.min(sheet.rows.length, start + 5);
          row++
        ) {
          sample = sheet.textAt(row, column);
          if (sample.trim().isNotEmpty) {
            break;
          }
        }
      }
      sample = sample.trim();
      if (sample.length > 24) {
        sample = '${sample.substring(0, 24)}…';
      }
      return l10n.excelColumnOption(xlsxColumnName(column), sample);
    }

    final fields = <Widget>[
      if (workbook.sheets.length > 1)
        DropdownButtonFormField<int>(
          initialValue: mapping.sheetIndex,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.excelSheetLabel),
          items: [
            for (var index = 0; index < workbook.sheets.length; index++)
              DropdownMenuItem(
                value: index,
                child: Text(
                  workbook.sheets[index].name,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (value) {
            if (value != null && value != mapping.sheetIndex) {
              onSheetSelected(value);
            }
          },
        ),
      DropdownButtonFormField<int>(
        initialValue: mapping.headerRow ?? -1,
        isExpanded: true,
        decoration: InputDecoration(labelText: l10n.excelHeaderRowLabel),
        items: [
          DropdownMenuItem(value: -1, child: Text(l10n.excelNoHeaderRow)),
          for (
            var row = 0;
            row < math.min(_headerRowChoices, sheet.rows.length);
            row++
          )
            DropdownMenuItem(
              value: row,
              child: Text(l10n.excelRowNumber(row + 1)),
            ),
        ],
        onChanged:
            (value) => onMappingChanged(
              mapping.copyWith(
                headerRow: () => value == null || value < 0 ? null : value,
              ),
            ),
      ),
      DropdownButtonFormField<int>(
        initialValue: mapping.trackingColumn ?? -1,
        isExpanded: true,
        decoration: InputDecoration(labelText: l10n.excelTrackingColumnLabel),
        items: [
          DropdownMenuItem(value: -1, child: Text(l10n.excelNoColumnSelected)),
          for (var column = 0; column < columns; column++)
            DropdownMenuItem(
              value: column,
              child: Text(columnLabel(column), overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged:
            (value) => onMappingChanged(
              mapping.copyWith(
                trackingColumn: () => value == null || value < 0 ? null : value,
              ),
            ),
      ),
      DropdownButtonFormField<int>(
        initialValue: mapping.carrierColumn ?? -1,
        isExpanded: true,
        decoration: InputDecoration(labelText: l10n.excelCarrierColumnLabel),
        items: [
          DropdownMenuItem(value: -1, child: Text(l10n.excelNoCarrierColumn)),
          for (var column = 0; column < columns; column++)
            DropdownMenuItem(
              value: column,
              child: Text(columnLabel(column), overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged:
            (value) => onMappingChanged(
              mapping.copyWith(
                carrierColumn: () => value == null || value < 0 ? null : value,
              ),
            ),
      ),
      DropdownButtonFormField<int>(
        initialValue: mapping.nameColumn ?? -1,
        isExpanded: true,
        decoration: InputDecoration(labelText: l10n.excelNameColumnLabel),
        items: [
          DropdownMenuItem(value: -1, child: Text(l10n.excelNoNameColumn)),
          for (var column = 0; column < columns; column++)
            DropdownMenuItem(
              value: column,
              child: Text(columnLabel(column), overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged:
            (value) => onMappingChanged(
              mapping.copyWith(
                nameColumn: () => value == null || value < 0 ? null : value,
              ),
            ),
      ),
      if (mapping.carrierColumn == null)
        DropdownButtonFormField<String>(
          initialValue: mapping.defaultCarrier?.code ?? '',
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.excelDefaultCarrierLabel),
          items: [
            DropdownMenuItem(
              value: '',
              child: Text(l10n.excelDefaultCarrierNone),
            ),
            for (final carrier in Carrier.values)
              DropdownMenuItem(
                value: carrier.code,
                child: Text(l10n.carrierName(carrier)),
              ),
          ],
          onChanged:
              (value) => onMappingChanged(
                mapping.copyWith(defaultCarrier: () => Carrier.fromCode(value)),
              ),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.excelMappingTitle,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final field in fields)
              SizedBox(width: desktop ? 230 : double.infinity, child: field),
          ],
        ),
        if (mapping.trackingColumn == null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.excelChooseTrackingColumn,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.attention),
          ),
        ],
      ],
    );
  }
}
