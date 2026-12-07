import 'package:equatable/equatable.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/features/bill_import/domain/import_notice.dart';
import 'package:trackbatch/features/bill_import/domain/parcel_entry.dart';

class BillImportState extends Equatable {
  const BillImportState({
    this.sources = const [],
    this.entries = const [],
    this.notices = const [],
    this.readingCount = 0,
  });

  final List<BillSource> sources;
  final List<ParcelEntry> entries;
  final List<ImportNotice> notices;
  final int readingCount;

  bool get isReading => readingCount > 0;

  bool get isEmpty => sources.isEmpty && entries.isEmpty;

  BillSource? sourceById(String id) {
    for (final source in sources) {
      if (source.id == id) {
        return source;
      }
    }
    return null;
  }

  List<ParcelEntry> entriesOf(String sourceId) => [
    for (final entry in entries)
      if (entry.sourceId == sourceId) entry,
  ];

  BillImportState copyWith({
    List<BillSource>? sources,
    List<ParcelEntry>? entries,
    List<ImportNotice>? notices,
    int? readingCount,
  }) => BillImportState(
    sources: sources ?? this.sources,
    entries: entries ?? this.entries,
    notices: notices ?? this.notices,
    readingCount: readingCount ?? this.readingCount,
  );

  @override
  List<Object?> get props => [sources, entries, notices, readingCount];
}
