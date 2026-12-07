import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:trackbatch/core/browser/browser_services.dart';
import 'package:trackbatch/core/xlsx/xlsx_writer.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/export/data/export_labels.dart';
import 'package:trackbatch/features/export/data/export_workbook_builder.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';

enum ExportStatus { idle, exporting, done, failed }

class ExportState extends Equatable {
  const ExportState({this.status = ExportStatus.idle, this.fileName});

  final ExportStatus status;
  final String? fileName;

  @override
  List<Object?> get props => [status, fileName];
}

class ExportCubit extends Cubit<ExportState> {
  ExportCubit({
    required FileSaver saver,
    ExportWorkbookBuilder builder = const ExportWorkbookBuilder(),
    XlsxWriter writer = const XlsxWriter(),
    DateTime Function() clock = DateTime.now,
  }) : _saver = saver,
       _builder = builder,
       _writer = writer,
       _clock = clock,
       super(const ExportState());

  final FileSaver _saver;
  final ExportWorkbookBuilder _builder;
  final XlsxWriter _writer;
  final DateTime Function() _clock;

  Future<void> export({
    required List<BillSource> sources,
    required List<ResultRow> rows,
    required ExportLabels labels,
  }) async {
    if (state.status == ExportStatus.exporting || sources.isEmpty) {
      return;
    }
    emit(const ExportState(status: ExportStatus.exporting));
    try {
      final sheets = _builder.build(
        sources: sources,
        rows: rows,
        labels: labels,
      );
      final bytes = _writer.encode(sheets);
      final fileName =
          'trackbatch-${DateFormat('yyyyMMdd-HHmm').format(_clock())}.xlsx';
      await _saver.save(
        fileName: fileName,
        bytes: bytes,
        mimeType: XlsxWriter.mimeType,
      );
      emit(ExportState(status: ExportStatus.done, fileName: fileName));
    } on Object {
      emit(const ExportState(status: ExportStatus.failed));
    }
  }
}
