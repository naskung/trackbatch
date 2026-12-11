import 'package:trackbatch/core/xlsx/xlsx_models.dart';
import 'package:trackbatch/core/xlsx/xlsx_writer.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/export/data/export_labels.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';

class ExportWorkbookBuilder {
  const ExportWorkbookBuilder();

  List<XlsxOutSheet> build({
    required List<BillSource> sources,
    required List<ResultRow> rows,
    required ExportLabels labels,
  }) {
    return [
      for (final source in sources)
        switch (source.kind) {
          SourceKind.pdf || SourceKind.image || SourceKind.manual => _pdfSheet(
            source,
            [
              for (final row in rows)
                if (row.source.id == source.id) row,
            ],
            labels,
          ),
          SourceKind.excel => _excelSheet(source, [
            for (final row in rows)
              if (row.source.id == source.id) row,
          ], labels),
        },
    ];
  }

  static String _baseName(String fileName) {
    final dot = fileName.lastIndexOf('.');
    return dot > 0 ? fileName.substring(0, dot) : fileName;
  }

  List<XlsxOutCell?> _statusCells(ResultRow row, ExportLabels labels) {
    final event = row.latestEvent;
    final eventTime = event?.time;
    final checkedAt = row.result?.checkedAt;
    return [
      XlsxOutCell.text(labels.statusOf(row)),
      XlsxOutCell.text(labels.detailOf(row)),
      XlsxOutCell.text(eventTime == null ? '' : labels.formatTime(eventTime)),
      XlsxOutCell.text(checkedAt == null ? '' : labels.formatTime(checkedAt)),
      XlsxOutCell.text(labels.noteOf(row)),
    ];
  }

  List<XlsxOutCell> _statusHeaders(ExportLabels labels) => [
    for (final text in [
      labels.status,
      labels.detail,
      labels.eventTime,
      labels.checkedAt,
      labels.note,
    ])
      XlsxOutCell.text(text, style: XlsxOutStyle.header),
  ];

  XlsxOutSheet _pdfSheet(
    BillSource source,
    List<ResultRow> rows,
    ExportLabels labels,
  ) {
    final bill =
        source.kind == SourceKind.manual
            ? labels.manualSource
            : source.fileName;
    final header = [
      for (final text in [
        labels.number,
        labels.trackingNumber,
        labels.recipient,
        labels.carrier,
        labels.billLabel,
        labels.bill,
        labels.page,
      ])
        XlsxOutCell.text(text, style: XlsxOutStyle.header),
      ..._statusHeaders(labels),
    ];
    final body = <List<XlsxOutCell?>>[];
    for (var index = 0; index < rows.length; index++) {
      final row = rows[index];
      final page = row.entry.page;
      body.add([
        XlsxOutCell.number(index + 1),
        XlsxOutCell.text(row.entry.trackingNumber),
        XlsxOutCell.text(row.entry.recipient ?? ''),
        XlsxOutCell.text(
          labels.carrierName(row.carrier, row.entry.carrierLabel),
        ),
        XlsxOutCell.text(row.entry.carrierLabel ?? ''),
        XlsxOutCell.text(bill),
        page == null ? null : XlsxOutCell.number(page),
        ..._statusCells(row, labels),
      ]);
    }
    return XlsxOutSheet(
      name:
          source.kind == SourceKind.manual
              ? labels.manualSource
              : _baseName(source.fileName),
      rows: [header, ...body],
      columnWidths: const [7, 22, 24, 16, 14, 24, 7, 18, 40, 18, 18, 30],
      frozenRows: 1,
    );
  }

  XlsxOutSheet _excelSheet(
    BillSource source,
    List<ResultRow> rows,
    ExportLabels labels,
  ) {
    final sheet = source.sheet!;
    final mapping = source.mapping!;
    final width = sheet.columnCount;
    final byRow = {
      for (final row in rows)
        if (row.entry.row != null) row.entry.row!: row,
    };

    List<XlsxOutCell?> original(int rowIndex) {
      final cells = <XlsxOutCell?>[];
      for (var column = 0; column < width; column++) {
        cells.add(
          _copyCell(
            sheet.cell(rowIndex, column),
            asText: column == mapping.trackingColumn,
          ),
        );
      }
      return cells;
    }

    final output = <List<XlsxOutCell?>>[];
    if (mapping.headerRow == null) {
      output.add([
        for (var column = 0; column < width; column++) null,
        ..._statusHeaders(labels),
      ]);
    }
    for (var rowIndex = 0; rowIndex < sheet.rows.length; rowIndex++) {
      final cells = original(rowIndex);
      if (rowIndex == mapping.headerRow) {
        output.add([...cells, ..._statusHeaders(labels)]);
        continue;
      }
      final row = byRow[rowIndex];
      if (row != null) {
        output.add([...cells, ..._statusCells(row, labels)]);
      } else if (source.removedRows.contains(rowIndex)) {
        output.add([
          ...cells,
          null,
          null,
          null,
          null,
          XlsxOutCell.text(labels.removedRow),
        ]);
      } else {
        output.add(cells);
      }
    }
    return XlsxOutSheet(
      name: '${_baseName(source.fileName)} - ${sheet.name}',
      rows: output,
      columnWidths: [
        for (var column = 0; column < width; column++) 16,
        18,
        40,
        18,
        18,
        30,
      ],
      frozenRows: mapping.headerRow == null ? 1 : mapping.headerRow! + 1,
    );
  }

  XlsxOutCell? _copyCell(XlsxCell? cell, {required bool asText}) {
    if (cell == null || cell.text.isEmpty) {
      return null;
    }
    if (!asText && cell.isNumber && !cell.paddedByFormat) {
      final value = num.tryParse(cell.raw ?? cell.text);
      if (value != null) {
        return XlsxOutCell.number(value);
      }
    }
    return XlsxOutCell.text(cell.text);
  }
}
