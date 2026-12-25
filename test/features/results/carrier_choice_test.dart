import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/carrier_badge.dart';
import 'package:trackbatch/core/carriers/tracking_key.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/domain/parcel_entry.dart';
import 'package:trackbatch/features/bill_import/domain/parsed_parcel.dart';
import 'package:trackbatch/features/results/domain/result_row.dart';
import 'package:trackbatch/features/tracking/bloc/tracking_check_state.dart';
import 'package:trackbatch/features/tracking/domain/shipment_status.dart';
import 'package:trackbatch/features/tracking/domain/tracking_result.dart';
import 'package:trackbatch/shared/widgets/composites/carrier_picker.dart';

import '../../helpers/fakes.dart';

const _number = '800000000017';

ResultRow _row(ParcelEntry entry, [TrackingRecord? record]) => ResultRow(
  entry: entry,
  source: const BillSource(id: 's', fileName: '', kind: SourceKind.manual),
  record: record,
  duplicateCount: 1,
);

ParcelEntry _entry({
  Carrier carrier = Carrier.other,
  String number = _number,
}) => ParcelEntry(
  id: 'e',
  sourceId: 's',
  trackingNumber: number,
  originalText: number,
  carrier: carrier,
);

TrackingRecord _done(TrackingResult result) =>
    TrackingRecord(phase: TrackingPhase.done, result: result);

void main() {
  test(
    'rows ask for a carrier when it is unknown, not found or unsupported',
    () {
      const jt = TrackingKey(Carrier.jt, _number);
      expect(_row(_entry()).needsCarrierChoice, isTrue);
      expect(_row(_entry(carrier: Carrier.jt)).needsCarrierChoice, isFalse);
      expect(
        _row(
          _entry(carrier: Carrier.jt),
          _done(
            const TrackingResult(
              carrier: Carrier.jt,
              trackingNumber: _number,
              ok: true,
              status: ShipmentStatus.notFound,
            ),
          ),
        ).needsCarrierChoice,
        isTrue,
      );
      expect(
        _row(
          _entry(carrier: Carrier.jt),
          _done(deliveredResult(jt)),
        ).needsCarrierChoice,
        isFalse,
      );
      expect(
        _row(
          _entry(carrier: Carrier.jt),
          const TrackingRecord(
            phase: TrackingPhase.failed,
            errorCode: TrackingErrorCode.unsupportedCarrier,
          ),
        ).needsCarrierChoice,
        isTrue,
      );
      expect(
        _row(
          _entry(carrier: Carrier.jt),
          const TrackingRecord(
            phase: TrackingPhase.failed,
            errorCode: TrackingErrorCode.timeout,
          ),
        ).needsCarrierChoice,
        isFalse,
      );
      expect(
        _row(
          _entry(carrier: Carrier.jt),
          const TrackingRecord(phase: TrackingPhase.waiting),
        ).needsCarrierChoice,
        isFalse,
      );
      expect(
        _row(
          _entry(carrier: Carrier.jt),
          const TrackingRecord(
            phase: TrackingPhase.failed,
            errorCode: TrackingErrorCode.providerPending,
          ),
        ).needsCarrierChoice,
        isTrue,
      );
      final detected = _row(
        _entry(),
        _done(
          const TrackingResult(
            carrier: Carrier.other,
            trackingNumber: _number,
            ok: true,
            status: ShipmentStatus.inTransit,
            detectedCarrier: Carrier.flash,
          ),
        ),
      );
      expect(detected.carrier, Carrier.flash);
      expect(detected.needsCarrierChoice, isFalse);
      expect(_row(_entry(number: 'AB12')).needsCarrierChoice, isFalse);
    },
  );

  test('the carrier grid only offers carriers that accept the number', () {
    expect(CarrierBadges.acceptingNumber(_number), [
      Carrier.jt,
      Carrier.kex,
      Carrier.spx,
      Carrier.lex,
      Carrier.ninjaVan,
      Carrier.best,
      Carrier.nim,
    ]);
    expect(
      CarrierBadges.acceptingNumber('EF000000001TH'),
      contains(Carrier.thailandPost),
    );
    expect(
      CarrierBadges.acceptingNumber('TH10001SYN0001'),
      contains(Carrier.flash),
    );
    expect(CarrierBadges.acceptingNumber('AB12'), isEmpty);
    expect(
      CarrierBadges.order.toSet(),
      Carrier.values.toSet()..remove(Carrier.other),
    );
    for (final carrier in Carrier.values) {
      expect(CarrierBadges.of(carrier).mark, isNotEmpty);
    }
  });

  test(
    'choosing a carrier keeps photo warnings but drops the label mismatch',
    () {
      const entry = ParcelEntry(
        id: 'e',
        sourceId: 's',
        trackingNumber: _number,
        originalText: _number,
        carrier: Carrier.flash,
        carrierLabel: 'Flash',
        page: 2,
        recipient: 'ลูกค้าทดสอบ 1',
        flags: {EntryFlag.photoUncertain, EntryFlag.labelMismatch},
      );
      final chosen = entry.withCarrier(Carrier.jt);
      expect(chosen.carrier, Carrier.jt);
      expect(chosen.flags, {EntryFlag.photoUncertain});
      expect(chosen.edited, isTrue);
      expect(chosen.carrierLabel, 'Flash');
      expect(chosen.page, 2);
      expect(chosen.recipient, 'ลูกค้าทดสอบ 1');
      expect(chosen.trackingKey, const TrackingKey(Carrier.jt, _number));
    },
  );

  testWidgets('screen readers can pick a carrier', (tester) async {
    final semantics = tester.ensureSemantics();
    final picked = <Carrier>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CarrierPicker(
            carriers: const [Carrier.jt, Carrier.kex],
            nameOf: (carrier) => carrier.name.toUpperCase(),
            selected: Carrier.jt,
            onSelected: picked.add,
          ),
        ),
      ),
    );
    final kex = find.semantics.byLabel('KEX');
    expect(
      kex.evaluate().single.getSemanticsData().hasAction(SemanticsAction.tap),
      isTrue,
    );
    expect(
      find.semantics
          .byLabel('JT')
          .evaluate()
          .single
          .getSemanticsData()
          .flagsCollection
          .isSelected,
      isTrue,
    );
    tester.semantics.tap(kex);
    expect(picked, [Carrier.kex]);
    semantics.dispose();
  });
}
