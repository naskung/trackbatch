import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/xlsx/xlsx_models.dart';
import 'package:trackbatch/core/xlsx/xlsx_reader.dart';
import 'package:trackbatch/core/xlsx/xlsx_writer.dart';
import 'package:trackbatch/features/bill_import/bloc/bill_import_bloc.dart';
import 'package:trackbatch/features/bill_import/data/bill_file_reader.dart';
import 'package:trackbatch/features/export/bloc/export_cubit.dart';
import 'package:trackbatch/features/export/data/export_workbook_builder.dart';
import 'package:trackbatch/features/export/widgets/export_labels_factory.dart';
import 'package:trackbatch/features/results/domain/result_selectors.dart';
import 'package:trackbatch/features/tracking/bloc/tracking_check_bloc.dart';
import 'package:trackbatch/l10n/generated/app_localizations_en.dart';
import 'package:trackbatch/l10n/generated/app_localizations_th.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';

Future<BillImportState> importFixtures(List<String> names) async {
  final bloc = BillImportBloc(
    reader: BillFileReader(pdfExtractor: FixturePdfExtractor()),
  );
  bloc.add(BillFilesAdded([for (final name in names) fixtureFile(name)]));
  final state = await bloc.stream.firstWhere(
    (s) => !s.isReading && s.sources.length == names.length,
  );
  await bloc.close();
  return state;
}

Future<TrackingCheckState> checkAll(
  BillImportState imports,
  FakeTrackingRepository repository,
) async {
  final bloc = TrackingCheckBloc(repository: repository);
  final keys = uniqueKeys(
    buildResultRows(imports, const TrackingCheckState()),
    trackable: (_) => true,
  );
  bloc.add(TrackingCheckRequested(keys: keys, batchSize: 10));
  final state = await bloc.stream.firstWhere(
    (s) => s.progress?.running == false,
  );
  await bloc.close();
  return state;
}

void main() {
  const reader = XlsxReader();

  test('exports one sheet per source and the file opens again', () async {
    final imports = await importFixtures([
      'synthetic_bill.pdf',
      'orders_no_carrier.xlsx',
      'orders_with_carrier.xlsx',
    ]);
    final repository = FakeTrackingRepository(
      respond:
          (key) =>
              key.carrier == Carrier.thailandPost
                  ? failedResult(key, 'provider_unavailable')
                  : deliveredResult(key),
    );
    final tracking = await checkAll(imports, repository);
    final rows = buildResultRows(imports, tracking);
    final sheets = const ExportWorkbookBuilder().build(
      sources: imports.sources,
      rows: rows,
      labels: exportLabelsFor(AppLocalizationsEn()),
    );
    final book = reader.read(const XlsxWriter().encode(sheets));
    expect(book.sheets.map((s) => s.name), [
      'synthetic_bill',
      'orders_no_carrier - Sheet1',
      'orders_with_carrier - Orders',
    ]);

    final pdf = book.sheets[0];
    expect(pdf.rows.first.map((c) => c?.text), [
      'No.',
      'Tracking number',
      'Recipient',
      'Carrier',
      'Carrier label on bill',
      'Bill',
      'Page',
      'Status',
      'Details',
      'Latest event time',
      'Checked at',
      'Note',
    ]);
    expect(pdf.rows, hasLength(7));
    expect(pdf.textAt(1, 1), 'TH10001SYN0001');
    expect(pdf.textAt(1, 2), 'ลูกค้าทดสอบ 1');
    expect(pdf.textAt(1, 7), 'Delivered');
    expect(pdf.textAt(1, 8), 'ผู้รับได้รับพัสดุแล้ว · ตราด');
    expect(pdf.textAt(1, 9), isNotEmpty);
    expect(pdf.textAt(3, 7), 'Check failed');
    expect(pdf.textAt(3, 8), 'Tracking service unavailable');
    expect(pdf.textAt(4, 3), 'KEX Express (Kerry)');
    expect(pdf.textAt(4, 4), 'KERRY');
    expect(pdf.textAt(4, 7), 'Delivered');
    expect(pdf.textAt(6, 6), '2');

    final noCarrier = book.sheets[1];
    expect(noCarrier.rows.first.map((c) => c?.text), [
      'Order No',
      'Tracking',
      'Amount',
      'Status',
      'Details',
      'Latest event time',
      'Checked at',
      'Note',
    ]);
    expect(noCarrier.textAt(1, 0), '000001');
    expect(noCarrier.cell(1, 0)!.type, XlsxCellType.text);
    expect(noCarrier.cell(1, 2)!.type, XlsxCellType.number);
    expect(noCarrier.textAt(1, 3), 'Delivered');

    final orders = book.sheets[2];
    expect(orders.textAt(0, 0), 'รายการส่งของตัวอย่าง');
    expect(orders.textAt(1, 6), 'Status');
    expect(orders.textAt(2, 2), 'TH10002SYN0002');
    expect(orders.textAt(2, 6), 'Delivered');
    expect(orders.textAt(2, 10), contains('2 rows'));
    expect(orders.textAt(4, 2), 'th10007syn0007');
    expect(orders.textAt(5, 2), 'KEXSYN000000002');
    expect(orders.textAt(5, 6), 'Delivered');
    expect(orders.textAt(8, 1), 'รวม');
    expect(orders.textAt(8, 6), '');
    expect(orders.rows, hasLength(9));
  });

  test('exports before any check and without a tracking service', () async {
    final imports = await importFixtures(['orders_with_carrier.xlsx']);
    final rows = buildResultRows(imports, const TrackingCheckState());
    final saver = FakeFileSaver();
    final cubit = ExportCubit(
      saver: saver,
      clock: () => DateTime(2026, 1, 2, 3, 4),
    );
    await cubit.export(
      sources: imports.sources,
      rows: rows,
      labels: exportLabelsFor(AppLocalizationsTh()),
    );
    expect(cubit.state.status, ExportStatus.done);
    expect(saver.saved.single.fileName, 'trackbatch-20260102-0304.xlsx');
    expect(saver.saved.single.mimeType, XlsxWriter.mimeType);
    final sheet = reader.read(saver.saved.single.bytes).sheets.single;
    expect(sheet.textAt(1, 6), 'สถานะ');
    expect(sheet.textAt(2, 6), 'ยังไม่ได้เช็ก');
    await cubit.close();
  });

  test('typed numbers export to their own sheet', () async {
    final bloc = BillImportBloc(
      reader: BillFileReader(pdfExtractor: FixturePdfExtractor()),
    )..add(const TrackingNumbersTyped(['EF000000009TH', 'KEXSYN000000009']));
    final typed = await bloc.stream.firstWhere((s) => s.sources.isNotEmpty);
    await bloc.close();
    final sheets = const ExportWorkbookBuilder().build(
      sources: typed.sources,
      rows: buildResultRows(typed, const TrackingCheckState()),
      labels: exportLabelsFor(AppLocalizationsEn()),
    );
    final sheet = reader.read(const XlsxWriter().encode(sheets)).sheets.single;
    expect(sheet.name, 'Typed numbers');
    expect(sheet.rows, hasLength(3));
    expect(sheet.textAt(1, 1), 'EF000000009TH');
    expect(sheet.textAt(1, 2), '');
    expect(sheet.textAt(2, 1), 'KEXSYN000000009');
    expect(sheet.textAt(2, 5), 'Typed numbers');
    expect(sheet.textAt(2, 7), 'Not checked');
  });

  test('removed Excel rows stay in place with a note', () async {
    final imports = await importFixtures(['orders_with_carrier.xlsx']);
    final bloc = BillImportBloc(
      reader: BillFileReader(pdfExtractor: FixturePdfExtractor()),
    )..add(BillFilesAdded([fixtureFile('orders_with_carrier.xlsx')]));
    final loaded = await bloc.stream.firstWhere(
      (s) => !s.isReading && s.sources.isNotEmpty,
    );
    bloc.add(ParcelEntryRemoved(loaded.entries.first.id));
    final removed = await bloc.stream.first;
    await bloc.close();
    final sheets = const ExportWorkbookBuilder().build(
      sources: removed.sources,
      rows: buildResultRows(removed, const TrackingCheckState()),
      labels: exportLabelsFor(AppLocalizationsEn()),
    );
    final sheet = reader.read(const XlsxWriter().encode(sheets)).sheets.single;
    expect(sheet.textAt(2, 2), 'TH10002SYN0002');
    expect(sheet.textAt(2, 6), '');
    expect(sheet.textAt(2, 10), 'Not checked (removed from the list)');
    expect(imports.sources.single.removedRows, isEmpty);
  });
}
