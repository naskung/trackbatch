import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/features/bill_import/bloc/bill_import_state.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/domain/parcel_entry.dart';
import 'package:trackbatch/features/results/bloc/results_filter_cubit.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/results/domain/result_selectors.dart';
import 'package:trackbatch/features/results/domain/results_filter.dart';
import 'package:trackbatch/features/tracking/bloc/tracking_check_state.dart';
import 'package:trackbatch/features/tracking/domain/shipment_status.dart';
import 'package:trackbatch/features/tracking/domain/tracking_result.dart';

import '../../helpers/fakes.dart';

const shared = TrackingKey(Carrier.flash, 'TH10002SYN0002');
const post = TrackingKey(Carrier.thailandPost, 'EF000000001TH');
const failing = TrackingKey(Carrier.flash, 'TH10004SYN0004');

final imports = const BillImportState(
  sources: [
    BillSource(
      id: 'pdf',
      fileName: 'a.pdf',
      kind: SourceKind.pdf,
      pageCount: 1,
    ),
    BillSource(id: 'xls', fileName: 'b.xlsx', kind: SourceKind.excel),
  ],
  entries: [
    ParcelEntry(
      id: '1',
      sourceId: 'pdf',
      trackingNumber: 'TH10002SYN0002',
      originalText: '',
      carrier: Carrier.flash,
      page: 1,
      recipient: 'ลูกค้าทดสอบ 1',
    ),
    ParcelEntry(
      id: '2',
      sourceId: 'pdf',
      trackingNumber: 'EF000000001TH',
      originalText: '',
      carrier: Carrier.thailandPost,
      page: 1,
    ),
    ParcelEntry(
      id: '3',
      sourceId: 'pdf',
      trackingNumber: 'KEX1',
      originalText: '',
      carrierLabel: 'KERRY',
      page: 1,
    ),
    ParcelEntry(
      id: '4',
      sourceId: 'xls',
      trackingNumber: 'TH10002SYN0002',
      originalText: '',
      carrier: Carrier.flash,
      row: 2,
      recipient: 'ลูกค้าทดสอบ 2',
    ),
    ParcelEntry(
      id: '5',
      sourceId: 'xls',
      trackingNumber: 'TH10004SYN0004',
      originalText: '',
      carrier: Carrier.flash,
      row: 3,
      recipient: 'Test Customer',
    ),
    ParcelEntry(
      id: '6',
      sourceId: 'xls',
      trackingNumber: 'TH10005SYN0005',
      originalText: '',
      carrier: Carrier.flash,
      row: 4,
    ),
  ],
);

final tracking = TrackingCheckState(
  records: {
    shared: TrackingRecord(
      phase: TrackingPhase.done,
      result: deliveredResult(shared),
    ),
    post: TrackingRecord(
      phase: TrackingPhase.done,
      result: TrackingResult(
        carrier: post.carrier,
        trackingNumber: post.trackingNumber,
        ok: true,
        status: ShipmentStatus.inTransit,
      ),
    ),
    failing: const TrackingRecord(
      phase: TrackingPhase.failed,
      errorCode: TrackingErrorCode.timeout,
    ),
  },
);

void main() {
  final rows = buildResultRows(imports, tracking);

  test('one result fans out to every row and bill with the same number', () {
    final sharedRows = rows.where((r) => r.key == shared).toList();
    expect(sharedRows.map((r) => r.source.id), ['pdf', 'xls']);
    expect(
      sharedRows.every((r) => r.status == ShipmentStatus.delivered),
      isTrue,
    );
    expect(sharedRows.every((r) => r.duplicateCount == 2), isTrue);
    expect(uniqueKeys(rows, trackable: (_) => true), [
      shared,
      post,
      failing,
      const TrackingKey(Carrier.flash, 'TH10005SYN0005'),
    ]);
  });

  test(
    'groups count delivered, moving, review and unchecked rows per bill',
    () {
      final pdf = StatusSummary.of(rows.where((r) => r.source.id == 'pdf'));
      expect(
        pdf,
        const StatusSummary(
          total: 3,
          delivered: 1,
          inTransit: 1,
          needsReview: 1,
        ),
      );
      final excel = StatusSummary.of(rows.where((r) => r.source.id == 'xls'));
      expect(
        excel,
        const StatusSummary(
          total: 3,
          delivered: 1,
          needsReview: 1,
          notChecked: 1,
        ),
      );
    },
  );

  test('retry only picks failed keys for carriers that can be tracked', () {
    expect(uniqueKeys(rows, trackable: (_) => true, onlyFailed: true), [
      failing,
    ]);
    expect(uniqueKeys(rows, trackable: (c) => c == Carrier.thailandPost), [
      post,
    ]);
  });

  test('pending keys are the unchecked and failed ones', () {
    expect(uniqueKeys(rows, trackable: (_) => true, onlyPending: true), [
      failing,
      const TrackingKey(Carrier.flash, 'TH10005SYN0005'),
    ]);
  });

  test('filters by text, bill, carrier and status', () {
    final cubit = ResultsFilterCubit();
    List<String> ids() =>
        filterRows(rows, cubit.state).map((r) => r.entry.id).toList();
    cubit.search('syn0002');
    expect(ids(), ['1', '4']);
    cubit.selectSource('xls');
    expect(ids(), ['4']);
    cubit.clearFilters();
    cubit.selectCarrier(Carrier.other);
    expect(ids(), ['3']);
    cubit.selectCarrier(null);
    cubit.selectGroup(StatusGroup.needsReview);
    expect(ids(), ['3', '5']);
    cubit.selectView(ResultsView.combined);
    cubit.clearFilters();
    expect(cubit.state.view, ResultsView.combined);
    expect(cubit.state.isActive, isFalse);
    cubit.selectSource('pdf');
    cubit.sourceRemoved('pdf');
    expect(cubit.state.sourceId, isNull);
  });

  test('search finds recipient names as well as numbers', () {
    final cubit = ResultsFilterCubit();
    List<String> ids() =>
        filterRows(rows, cubit.state).map((r) => r.entry.id).toList();
    cubit.search('ลูกค้าทดสอบ');
    expect(ids(), ['1', '4']);
    cubit.search('ลูกค้า ทดสอบ 2');
    expect(ids(), ['4']);
    cubit.search('ลูกค้าทดสอบ 9');
    expect(ids(), isEmpty);
    cubit.search('test customer');
    expect(ids(), ['5']);
    cubit.search('syn0004');
    expect(ids(), ['5']);
    cubit.search('  ');
    expect(ids(), hasLength(rows.length));
  });

  test('rows of other carriers show and filter by the detected carrier', () {
    const key = TrackingKey(Carrier.other, 'SYN00000009');
    final detected = buildResultRows(
      const BillImportState(
        sources: [
          BillSource(id: 'xls', fileName: 'b.xlsx', kind: SourceKind.excel),
        ],
        entries: [
          ParcelEntry(
            id: '1',
            sourceId: 'xls',
            trackingNumber: 'SYN00000009',
            originalText: '',
            carrierLabel: 'ส่งเอง',
            row: 1,
          ),
          ParcelEntry(
            id: '2',
            sourceId: 'xls',
            trackingNumber: 'SYN00000010',
            originalText: '',
            row: 2,
          ),
        ],
      ),
      TrackingCheckState(
        records: {
          key: TrackingRecord(
            phase: TrackingPhase.done,
            result: TrackingResult(
              carrier: key.carrier,
              trackingNumber: key.trackingNumber,
              ok: true,
              status: ShipmentStatus.inTransit,
              detectedCarrier: Carrier.jt,
            ),
          ),
        },
      ),
    );
    expect(detected.map((r) => r.key), [
      key,
      const TrackingKey(Carrier.other, 'SYN00000010'),
    ]);
    expect(detected.map((r) => r.carrier), [Carrier.jt, Carrier.other]);
    final cubit = ResultsFilterCubit()..selectCarrier(Carrier.jt);
    expect(filterRows(detected, cubit.state).map((r) => r.entry.id), ['1']);
  });
}
