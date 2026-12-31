import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/browser/picked_file.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/features/bill_import/bloc/bill_import_bloc.dart';
import 'package:trackbatch/features/bill_import/data/bill_file_reader.dart';
import 'package:trackbatch/features/bill_import/data/file_fingerprint.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_document_text.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/domain/import_notice.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';

BillImportBloc newBloc({Map<String, PdfFailure> failures = const {}}) =>
    BillImportBloc(
      reader: BillFileReader(
        pdfExtractor: FixturePdfExtractor(failures: failures),
      ),
    );

void main() {
  group('the same bill twice', () {
    Future<BillImportState> after(
      BillImportBloc bloc,
      List<PickedFile> files,
    ) async {
      bloc.add(BillFilesAdded(files));
      return bloc.stream.firstWhere((s) => !s.isReading);
    }

    for (final (label, name) in [
      ('PDF', 'synthetic_bill.pdf'),
      ('Excel', 'orders_with_carrier.xlsx'),
    ]) {
      test('$label: the second one is skipped and explained', () async {
        final bloc = newBloc();
        final first = await after(bloc, [fixtureFile(name)]);
        final entries = first.entries.length;
        for (final (again, sameAs) in [
          (fixtureFile(name), name),
          (fixtureFile(name, as: 'copy-$name'), name),
          (resavedFixture(name, as: 'saved-$name'), name),
        ]) {
          final state = await after(bloc, [again]);
          expect(state.sources, hasLength(1), reason: again.name);
          expect(state.entries, hasLength(entries), reason: again.name);
          expect(state.notices, [
            ImportNotice(
              kind: ImportNoticeKind.alreadyAdded,
              fileName: again.name,
              sameAs: sameAs,
            ),
          ]);
        }
        await bloc.close();
      });
    }

    test('one drop with the bill twice adds it once', () async {
      final bloc = newBloc();
      final state = await after(bloc, [
        fixtureFile('synthetic_bill.pdf'),
        fixtureFile('synthetic_bill.pdf'),
        fixtureFile('orders_with_carrier.xlsx'),
      ]);
      expect(state.sources.map((s) => s.kind), [
        SourceKind.pdf,
        SourceKind.excel,
      ]);
      expect(state.notices, hasLength(1));
      final later = await after(bloc, [fixtureFile('long_bill.pdf')]);
      expect(later.sources, hasLength(3));
      expect(later.notices, isEmpty);
      await bloc.close();
    });

    test('a removed bill can be added again', () async {
      final bloc = newBloc();
      final first = await after(bloc, [fixtureFile('synthetic_bill.pdf')]);
      bloc.add(BillSourceRemoved(first.sources.single.id));
      await bloc.stream.firstWhere((s) => s.sources.isEmpty);
      final state = await after(bloc, [fixtureFile('synthetic_bill.pdf')]);
      expect(state.sources, hasLength(1));
      expect(state.notices, isEmpty);
      await bloc.close();
    });

    test('a bill whose rows were removed still counts as added', () async {
      final bloc = newBloc();
      final first = await after(bloc, [fixtureFile('synthetic_bill.pdf')]);
      bloc.add(ParcelEntryRemoved(first.entries.first.id));
      final state = await after(bloc, [resavedFixture('synthetic_bill.pdf')]);
      expect(state.sources, hasLength(1));
      expect(state.entries, hasLength(first.entries.length - 1));
      await bloc.close();
    });
  });

  test('a file fingerprint follows its size, bytes and their order', () {
    final prints = {
      for (final bytes in [
        <int>[],
        [0],
        [0, 0],
        [1, 2, 3],
        [3, 2, 1],
        List.filled(5000, 255),
        [...List.filled(4999, 255), 254],
      ])
        fingerprintOf(Uint8List.fromList(bytes)),
    };
    expect(prints, hasLength(7));
    expect(
      fingerprintOf(fixtureBytes('synthetic_bill.pdf')),
      fingerprintOf(fixtureBytes('synthetic_bill.pdf')),
    );
  });

  test(
    'typed numbers go into one source, skip numbers already listed and leave with their last entry',
    () async {
      final bloc = newBloc();
      bloc.add(BillFilesAdded([fixtureFile('synthetic_bill.pdf')]));
      await bloc.stream.firstWhere((s) => !s.isReading && s.sources.isNotEmpty);

      bloc.add(const TrackingNumbersTyped(['EF000000009TH', 'TH10001SYN0001']));
      var state = await bloc.stream.firstWhere((s) => s.sources.length == 2);
      final typed = state.sources.last;
      expect(typed.kind, SourceKind.manual);
      final added = state.entriesOf(typed.id);
      expect(added.map((e) => e.trackingNumber), ['EF000000009TH']);
      expect(added.single.carrier, Carrier.thailandPost);
      expect(added.single.isCheckable, isTrue);

      bloc.add(const TrackingNumbersTyped(['KEXSYN000000009']));
      state = await bloc.stream.firstWhere(
        (s) => s.entriesOf(typed.id).length == 2,
      );
      expect(state.sources, hasLength(2));
      expect(state.entriesOf(typed.id).last.carrier, Carrier.other);

      for (final entry in state.entriesOf(typed.id)) {
        bloc.add(ParcelEntryRemoved(entry.id));
      }
      state = await bloc.stream.firstWhere((s) => s.sources.length == 1);
      expect(state.sources.single.kind, SourceKind.pdf);
      await bloc.close();
    },
  );

  test(
    'a chosen carrier applies to typed numbers and to the row the user picks it for',
    () async {
      final bloc = newBloc();
      bloc.add(
        const TrackingNumbersTyped(['800000000017'], carrier: Carrier.jt),
      );
      var state = await bloc.stream.firstWhere((s) => s.entries.isNotEmpty);
      expect(state.entries.single.carrier, Carrier.jt);
      expect(state.entries.single.edited, isFalse);

      bloc.add(
        const TrackingNumbersTyped([
          '800000000017',
          '800000000024',
        ], carrier: Carrier.kex),
      );
      state = await bloc.stream.firstWhere((s) => s.entries.length == 2);
      expect(state.entries.map((e) => e.carrier), [Carrier.kex, Carrier.kex]);
      expect(state.entries.first.edited, isTrue);

      bloc.add(const TrackingNumbersTyped(['800000000017']));
      bloc.add(
        ParcelCarrierChosen(
          entryId: state.entries.last.id,
          carrier: Carrier.spx,
        ),
      );
      state = await bloc.stream.firstWhere(
        (s) => s.entries.last.carrier == Carrier.spx,
      );
      expect(state.entries.map((e) => e.carrier), [Carrier.kex, Carrier.spx]);
      await bloc.close();
    },
  );

  test(
    'imports several PDF and Excel files in order with links to each source',
    () async {
      final bloc = newBloc();
      bloc.add(
        BillFilesAdded([
          fixtureFile('synthetic_bill.pdf', as: 'บิลทดสอบ.pdf'),
          fixtureFile('orders_with_carrier.xlsx'),
        ]),
      );
      final state = await bloc.stream.firstWhere(
        (s) => !s.isReading && s.sources.length == 2,
      );
      expect(state.sources.map((s) => s.kind), [
        SourceKind.pdf,
        SourceKind.excel,
      ]);
      expect(state.sources.first.fileName, 'บิลทดสอบ.pdf');
      expect(state.sources.first.skippedRows, 2);
      expect(state.sources.last.sheetName, 'Orders');
      expect(state.entriesOf(state.sources.first.id), hasLength(6));
      expect(state.entriesOf(state.sources.last.id), hasLength(5));
      expect(state.entries.first.page, 1);
      expect(state.entries.last.row, 7);
      await bloc.close();
    },
  );

  test('reports unreadable files and pages but keeps good items', () async {
    final bloc = newBloc(failures: {'locked': PdfFailure.password});
    final locked = Uint8List.fromList('locked pdf'.codeUnits);
    bloc.add(
      BillFilesAdded([
        fixtureFile('scanned_bill.pdf', as: 'scan.pdf'),
        fixtureFile('mixed_bill.pdf', as: 'mixed.pdf'),
        fixtureFile('corrupted.xlsx'),
        fixtureFile('notes.txt'),
        PickedFile(name: 'locked.pdf', size: locked.length, bytes: locked),
        const PickedFile(name: 'huge.pdf', size: 99999999),
      ]),
    );
    final state = await bloc.stream.firstWhere(
      (s) => !s.isReading && s.notices.length >= 5,
    );
    expect(state.notices.map((n) => (n.kind, n.fileName)), [
      (ImportNoticeKind.pdfNoText, 'scan.pdf'),
      (ImportNoticeKind.xlsxUnreadable, 'corrupted.xlsx'),
      (ImportNoticeKind.unsupportedType, 'notes.txt'),
      (ImportNoticeKind.pdfPassword, 'locked.pdf'),
      (ImportNoticeKind.tooLarge, 'huge.pdf'),
    ]);
    final mixed = state.sources.single;
    expect(mixed.notices.single.kind, ImportNoticeKind.pdfPageNoText);
    expect(mixed.notices.single.page, 2);
    expect(state.entries.single.trackingNumber, 'TH10005SYN0005');
    await bloc.close();
  });

  group('editing', () {
    late BillImportBloc bloc;
    late BillImportState loaded;

    setUp(() async {
      bloc = newBloc();
      bloc.add(BillFilesAdded([fixtureFile('orders_with_carrier.xlsx')]));
      loaded = await bloc.stream.firstWhere(
        (s) => !s.isReading && s.sources.isNotEmpty,
      );
    });

    tearDown(() => bloc.close());

    test('edits a row and clears its flags', () async {
      final kerry = loaded.entries.firstWhere((e) => e.carrier == Carrier.kex);
      expect(kerry.carrierLabel, 'Kerry Express');
      expect(kerry.issues, isEmpty);
      expect(kerry.isCheckable, isTrue);
      bloc.add(
        ParcelEntryEdited(
          entryId: kerry.id,
          trackingNumber: 'th10008 syn0008',
          carrier: Carrier.flash,
        ),
      );
      final state = await bloc.stream.first;
      final edited = state.entries.firstWhere((e) => e.id == kerry.id);
      expect(edited.trackingNumber, 'TH10008SYN0008');
      expect(edited.carrier, Carrier.flash);
      expect(edited.edited, isTrue);
      expect(edited.isCheckable, isTrue);
      expect(edited.row, kerry.row);
    });

    test('removes a row and remembers it for the export', () async {
      final first = loaded.entries.first;
      bloc.add(ParcelEntryRemoved(first.id));
      final state = await bloc.stream.first;
      expect(state.entries.map((e) => e.id), isNot(contains(first.id)));
      expect(state.sources.single.removedRows, {first.row});
    });

    test('changing the mapping rebuilds that source only', () async {
      final source = loaded.sources.single;
      bloc.add(
        ExcelMappingChanged(
          source.id,
          source.mapping!.copyWith(
            carrierColumn: () => null,
            defaultCarrier: () => Carrier.flash,
          ),
        ),
      );
      final state = await bloc.stream.first;
      expect(state.entries.every((e) => e.carrier == Carrier.flash), isTrue);
      expect(state.sources.single.mapping!.defaultCarrier, Carrier.flash);
    });

    test('choosing another sheet re-guesses the columns', () async {
      bloc.add(ExcelSheetSelected(loaded.sources.single.id, 1));
      final state = await bloc.stream.first;
      expect(state.sources.single.sheetName, 'Summary');
      expect(state.entries, isEmpty);
    });

    test('removing a source drops its entries', () async {
      bloc.add(BillSourceRemoved(loaded.sources.single.id));
      final state = await bloc.stream.first;
      expect(state.isEmpty, isTrue);
    });
  });

  blocTest<BillImportBloc, BillImportState>(
    'clearing while files are being read drops the late results',
    build: newBloc,
    act: (bloc) {
      bloc
        ..add(BillFilesAdded([fixtureFile('synthetic_bill.pdf')]))
        ..add(const ImportCleared());
    },
    wait: const Duration(milliseconds: 100),
    verify: (bloc) => expect(bloc.state.isEmpty, isTrue),
  );
}
