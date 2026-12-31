import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trackbatch/core/carriers/tracking_number.dart';
import 'package:trackbatch/features/bill_import/bloc/bill_import_event.dart';
import 'package:trackbatch/features/bill_import/bloc/bill_import_state.dart';
import 'package:trackbatch/features/bill_import/data/bill_file_reader.dart';
import 'package:trackbatch/features/bill_import/data/excel/excel_column_guesser.dart';
import 'package:trackbatch/features/bill_import/data/excel/excel_entry_builder.dart';
import 'package:trackbatch/features/bill_import/data/file_fingerprint.dart';
import 'package:trackbatch/features/bill_import/data/typed_numbers.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/domain/import_notice.dart';
import 'package:trackbatch/features/bill_import/domain/parcel_entry.dart';
import 'package:trackbatch/features/bill_import/domain/parsed_parcel.dart';

export 'package:trackbatch/features/bill_import/bloc/bill_import_event.dart';
export 'package:trackbatch/features/bill_import/bloc/bill_import_state.dart';

class BillImportBloc extends Bloc<BillImportEvent, BillImportState> {
  BillImportBloc({
    required BillFileReader reader,
    ExcelEntryBuilder entryBuilder = const ExcelEntryBuilder(),
    ExcelColumnGuesser columnGuesser = const ExcelColumnGuesser(),
  }) : _reader = reader,
       _entryBuilder = entryBuilder,
       _columnGuesser = columnGuesser,
       super(const BillImportState()) {
    on<BillFilesAdded>(_onFilesAdded, transformer: sequential());
    on<TrackingNumbersTyped>(_onNumbersTyped);
    on<BillSourceRemoved>(_onSourceRemoved);
    on<ExcelSheetSelected>(_onSheetSelected);
    on<ExcelMappingChanged>(_onMappingChanged);
    on<ParcelEntryEdited>(_onEntryEdited);
    on<ParcelCarrierChosen>(_onCarrierChosen);
    on<ParcelEntryRemoved>(_onEntryRemoved);
    on<ImportNoticesDismissed>(
      (event, emit) => emit(state.copyWith(notices: const [])),
    );
    on<ImportCleared>(_onCleared);
  }

  final BillFileReader _reader;
  final ExcelEntryBuilder _entryBuilder;
  final ExcelColumnGuesser _columnGuesser;
  var _nextId = 0;
  var _generation = 0;

  String _id(String prefix) => '$prefix${_nextId++}';

  List<ParcelEntry> _toEntries(String sourceId, List<ParsedParcel> parcels) => [
    for (final parcel in parcels)
      ParcelEntry.fromParsed(parcel, id: _id('e'), sourceId: sourceId),
  ];

  List<ParsedParcel> _withoutEarlierPhotos(List<ParsedParcel> parcels) {
    final photos = {
      for (final source in state.sources)
        if (source.kind == SourceKind.image) source.id,
    };
    final known = {
      for (final entry in state.entries)
        if (photos.contains(entry.sourceId)) entry.trackingNumber,
    };
    return [
      for (final parcel in parcels)
        if (!known.contains(parcel.trackingNumber)) parcel,
    ];
  }

  BillSource? _sameFile(String? fingerprint) =>
      fingerprint == null
          ? null
          : state.sources
              .where((source) => source.fingerprint == fingerprint)
              .firstOrNull;

  BillSource? _sameBill(SourceKind kind, List<String> numbers) =>
      numbers.isEmpty
          ? null
          : state.sources
              .where(
                (source) =>
                    source.kind == kind && listEquals(source.numbers, numbers),
              )
              .firstOrNull;

  void _skipRepeated(
    String fileName,
    BillSource added,
    Emitter<BillImportState> emit,
  ) {
    final notice = ImportNotice(
      kind: ImportNoticeKind.alreadyAdded,
      fileName: fileName,
      sameAs: added.fileName,
    );
    emit(
      state.copyWith(
        notices: [
          for (final earlier in state.notices)
            if (earlier != notice) earlier,
          notice,
        ],
        readingCount: state.readingCount - 1,
      ),
    );
  }

  Future<void> _onFilesAdded(
    BillFilesAdded event,
    Emitter<BillImportState> emit,
  ) async {
    if (event.files.isEmpty) {
      return;
    }
    final generation = _generation;
    emit(
      state.copyWith(
        notices: [
          for (final notice in state.notices)
            if (notice.kind != ImportNoticeKind.alreadyAdded) notice,
        ],
        readingCount: state.readingCount + event.files.length,
      ),
    );
    for (final file in event.files) {
      final bytes = file.bytes;
      final fingerprint = bytes == null ? null : fingerprintOf(bytes);
      if (_sameFile(fingerprint) case final added?) {
        _skipRepeated(file.name, added, emit);
        continue;
      }
      final result = await _reader.read(file);
      if (generation != _generation) {
        return;
      }
      final remaining = state.readingCount - 1;
      switch (result) {
        case BillReadFailed(:final notices):
          emit(
            state.copyWith(
              notices: [...state.notices, ...notices],
              readingCount: remaining,
            ),
          );
        case PdfBillRead(
          :final result,
          :final notices,
          :final kind,
          :final pageImages,
        ):
          final parcels =
              kind == SourceKind.image
                  ? _withoutEarlierPhotos(result.parcels)
                  : result.parcels;
          final numbers = [
            if (kind == SourceKind.pdf)
              for (final parcel in result.parcels) parcel.trackingNumber,
          ];
          if (_sameBill(kind, numbers) case final added?) {
            _skipRepeated(file.name, added, emit);
            continue;
          }
          final source = BillSource(
            id: _id('s'),
            fileName: file.name,
            kind: kind,
            pageCount: result.pageCount,
            skippedRows: result.skippedRows,
            notices: notices,
            pageImages: pageImages,
            duplicatesSkipped: result.parcels.length - parcels.length,
            fingerprint: fingerprint,
            numbers: numbers,
          );
          emit(
            state.copyWith(
              sources: [...state.sources, source],
              entries: [...state.entries, ..._toEntries(source.id, parcels)],
              readingCount: remaining,
            ),
          );
        case ExcelBillRead(:final workbook, :final mapping):
          final built = _entryBuilder.build(
            workbook.sheets[mapping.sheetIndex],
            mapping,
          );
          final numbers = [
            for (final parcel in built.parcels) parcel.trackingNumber,
          ];
          if (_sameBill(SourceKind.excel, numbers) case final added?) {
            _skipRepeated(file.name, added, emit);
            continue;
          }
          final source = BillSource(
            id: _id('s'),
            fileName: file.name,
            kind: SourceKind.excel,
            workbook: workbook,
            mapping: mapping,
            fingerprint: fingerprint,
            numbers: numbers,
          );
          emit(
            state.copyWith(
              sources: [
                ...state.sources,
                source.copyWith(skippedRows: built.skippedRows),
              ],
              entries: [
                ...state.entries,
                ..._toEntries(source.id, built.parcels),
              ],
              readingCount: remaining,
            ),
          );
      }
    }
  }

  void _onNumbersTyped(
    TrackingNumbersTyped event,
    Emitter<BillImportState> emit,
  ) {
    final chosen = event.carrier;
    final typed = event.numbers.toSet();
    final current = [
      for (final entry in state.entries)
        chosen != null &&
                entry.carrier != chosen &&
                typed.contains(entry.trackingNumber)
            ? entry.withCarrier(chosen)
            : entry,
    ];
    final known = {for (final entry in current) entry.trackingNumber};
    final fresh = [
      for (final number in event.numbers)
        if (number.isNotEmpty && known.add(number)) number,
    ];
    if (fresh.isEmpty) {
      if (chosen != null) {
        emit(state.copyWith(entries: current));
      }
      return;
    }
    final existing =
        state.sources
            .where((source) => source.kind == SourceKind.manual)
            .firstOrNull;
    final source =
        existing ??
        BillSource(id: _id('s'), fileName: '', kind: SourceKind.manual);
    emit(
      state.copyWith(
        sources: existing == null ? [...state.sources, source] : null,
        entries: [
          ...current,
          for (final number in fresh)
            ParcelEntry(
              id: _id('e'),
              sourceId: source.id,
              trackingNumber: number,
              originalText: number,
              carrier: chosen ?? carrierOfTyped(number),
            ),
        ],
      ),
    );
  }

  void _onSourceRemoved(
    BillSourceRemoved event,
    Emitter<BillImportState> emit,
  ) {
    emit(
      state.copyWith(
        sources: [
          for (final source in state.sources)
            if (source.id != event.sourceId) source,
        ],
        entries: [
          for (final entry in state.entries)
            if (entry.sourceId != event.sourceId) entry,
        ],
      ),
    );
  }

  void _onSheetSelected(
    ExcelSheetSelected event,
    Emitter<BillImportState> emit,
  ) {
    final source = state.sourceById(event.sourceId);
    final workbook = source?.workbook;
    if (source == null ||
        workbook == null ||
        event.sheetIndex < 0 ||
        event.sheetIndex >= workbook.sheets.length) {
      return;
    }
    _rebuild(
      source,
      _columnGuesser.guess(workbook.sheets[event.sheetIndex], event.sheetIndex),
      emit,
    );
  }

  void _onMappingChanged(
    ExcelMappingChanged event,
    Emitter<BillImportState> emit,
  ) {
    final source = state.sourceById(event.sourceId);
    if (source == null || source.kind != SourceKind.excel) {
      return;
    }
    _rebuild(source, event.mapping, emit);
  }

  void _rebuild(
    BillSource source,
    ExcelMapping mapping,
    Emitter<BillImportState> emit,
  ) {
    final updated = source.copyWith(mapping: mapping, removedRows: const {});
    final built = _entryBuilder.build(updated.sheet!, mapping);
    final fresh = _toEntries(source.id, built.parcels);
    final entries = <ParcelEntry>[];
    var inserted = false;
    for (final entry in state.entries) {
      if (entry.sourceId == source.id) {
        if (!inserted) {
          entries.addAll(fresh);
          inserted = true;
        }
        continue;
      }
      entries.add(entry);
    }
    if (!inserted) {
      final sourceIndex = state.sources.indexOf(source);
      final insertAt = entries.indexWhere(
        (entry) =>
            state.sources.indexWhere((s) => s.id == entry.sourceId) >
            sourceIndex,
      );
      entries.insertAll(insertAt < 0 ? entries.length : insertAt, fresh);
    }
    emit(
      state.copyWith(
        sources: [
          for (final item in state.sources)
            item.id == source.id
                ? updated.copyWith(skippedRows: built.skippedRows)
                : item,
        ],
        entries: entries,
      ),
    );
  }

  void _onEntryEdited(ParcelEntryEdited event, Emitter<BillImportState> emit) {
    final number = normalizeTrackingNumber(event.trackingNumber);
    if (number.isEmpty) {
      return;
    }
    emit(
      state.copyWith(
        entries: [
          for (final entry in state.entries)
            entry.id == event.entryId
                ? entry.corrected(
                  trackingNumber: number,
                  carrier: event.carrier,
                )
                : entry,
        ],
      ),
    );
  }

  void _onCarrierChosen(
    ParcelCarrierChosen event,
    Emitter<BillImportState> emit,
  ) {
    emit(
      state.copyWith(
        entries: [
          for (final entry in state.entries)
            entry.id == event.entryId && entry.carrier != event.carrier
                ? entry.withCarrier(event.carrier)
                : entry,
        ],
      ),
    );
  }

  void _onEntryRemoved(
    ParcelEntryRemoved event,
    Emitter<BillImportState> emit,
  ) {
    ParcelEntry? removed;
    for (final entry in state.entries) {
      if (entry.id == event.entryId) {
        removed = entry;
      }
    }
    if (removed == null) {
      return;
    }
    final row = removed.row;
    final sourceId = removed.sourceId;
    final entries = [
      for (final entry in state.entries)
        if (entry.id != event.entryId) entry,
    ];
    final emptied =
        state.sourceById(sourceId)?.kind == SourceKind.manual &&
        !entries.any((entry) => entry.sourceId == sourceId);
    emit(
      state.copyWith(
        entries: entries,
        sources: [
          for (final source in state.sources)
            if (source.id != sourceId)
              source
            else if (!emptied)
              row == null
                  ? source
                  : source.copyWith(removedRows: {...source.removedRows, row}),
        ],
      ),
    );
  }

  void _onCleared(ImportCleared event, Emitter<BillImportState> emit) {
    _generation++;
    emit(const BillImportState());
  }
}
