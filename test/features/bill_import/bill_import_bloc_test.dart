import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/browser/picked_file.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/features/bill_import/bloc/bill_import_bloc.dart';
import 'package:trackbatch/features/bill_import/data/bill_file_reader.dart';
import 'package:trackbatch/features/bill_import/data/pdf/pdf_document_text.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/domain/import_notice.dart';
import 'package:trackbatch/features/bill_import/domain/parcel_entry.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';

BillImportBloc newBloc({Map<String, PdfFailure> failures = const {}}) =>
    BillImportBloc(
      reader: BillFileReader(
        pdfExtractor: FixturePdfExtractor(failures: failures),
      ),
    );

void main() {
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
      final kerry = loaded.entries.firstWhere((e) => e.carrier == null);
      expect(kerry.issues, [EntryIssue.unsupportedCarrier]);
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
