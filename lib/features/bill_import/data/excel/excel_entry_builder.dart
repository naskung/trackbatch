import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/carrier_label.dart';
import 'package:trackbatch/core/carriers/tracking_number.dart';
import 'package:trackbatch/core/xlsx/xlsx_models.dart';
import 'package:trackbatch/features/bill_import/data/recipient_name.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/domain/parsed_parcel.dart';

class ExcelEntryBuildResult {
  const ExcelEntryBuildResult({
    required this.parcels,
    required this.skippedRows,
  });

  final List<ParsedParcel> parcels;
  final int skippedRows;
}

class ExcelEntryBuilder {
  const ExcelEntryBuilder();

  static final _allDigits = RegExp(r'^[0-9]+$');

  ExcelEntryBuildResult build(XlsxSheet sheet, ExcelMapping mapping) {
    final trackingColumn = mapping.trackingColumn;
    if (trackingColumn == null) {
      return const ExcelEntryBuildResult(parcels: [], skippedRows: 0);
    }
    final start = mapping.headerRow == null ? 0 : mapping.headerRow! + 1;
    final typicalLength = _typicalDigitLength(sheet, trackingColumn, start);
    final parcels = <ParsedParcel>[];
    var skipped = 0;
    for (var row = start; row < sheet.rows.length; row++) {
      final cell = sheet.cell(row, trackingColumn);
      final original = cell?.text.trim() ?? '';
      if (original.isEmpty) {
        continue;
      }
      final number = normalizeTrackingNumber(original);
      if (digitCount(number) == 0) {
        skipped++;
        continue;
      }
      final flags = <EntryFlag>{};
      if (cell != null && cell.isNumber) {
        if (cell.precisionLost) {
          flags.add(EntryFlag.precisionLost);
        } else if (cell.paddedByFormat) {
          flags.add(EntryFlag.leadingZerosRestored);
        } else if (typicalLength != null &&
            _allDigits.hasMatch(number) &&
            number.length < typicalLength) {
          flags.add(EntryFlag.leadingZerosMaybeLost);
        }
      }
      final inferred = inferCarrier(number);
      final nameColumn = mapping.nameColumn;
      final recipient =
          nameColumn == null || nameColumn == trackingColumn
              ? null
              : cleanRecipient(sheet.textAt(row, nameColumn));
      final carrierColumn = mapping.carrierColumn;
      final label =
          carrierColumn == null
              ? null
              : parseCarrierCell(sheet.textAt(row, carrierColumn));
      if (label == null) {
        parcels.add(
          ParsedParcel(
            trackingNumber: number,
            originalText: original,
            carrier: mapping.defaultCarrier ?? inferred ?? Carrier.other,
            row: row,
            flags: flags,
            recipient: recipient,
          ),
        );
        continue;
      }
      if (label.carrier != Carrier.other &&
          inferred != null &&
          inferred != label.carrier) {
        flags.add(EntryFlag.labelMismatch);
      }
      parcels.add(
        ParsedParcel(
          trackingNumber: number,
          originalText: original,
          carrier: label.carrier,
          carrierLabel: label.text,
          row: row,
          flags: flags,
          recipient: recipient,
        ),
      );
    }
    return ExcelEntryBuildResult(parcels: parcels, skippedRows: skipped);
  }

  int? _typicalDigitLength(XlsxSheet sheet, int column, int start) {
    final counts = <int, int>{};
    for (var row = start; row < sheet.rows.length; row++) {
      final cell = sheet.cell(row, column);
      if (cell == null || cell.isNumber) {
        continue;
      }
      final value = normalizeTrackingNumber(cell.text);
      if (_allDigits.hasMatch(value)) {
        counts.update(value.length, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    if (counts.isEmpty) {
      return null;
    }
    return counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }
}
