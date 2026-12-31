import 'package:equatable/equatable.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/xlsx/xlsx_models.dart';
import 'package:trackbatch/features/bill_import/domain/import_notice.dart';
import 'package:trackbatch/features/bill_import/domain/page_image.dart';

enum SourceKind { pdf, excel, image, manual }

class ExcelMapping extends Equatable {
  const ExcelMapping({
    required this.sheetIndex,
    this.headerRow,
    this.trackingColumn,
    this.carrierColumn,
    this.nameColumn,
    this.defaultCarrier,
  });

  final int sheetIndex;
  final int? headerRow;
  final int? trackingColumn;
  final int? carrierColumn;
  final int? nameColumn;
  final Carrier? defaultCarrier;

  ExcelMapping copyWith({
    int? Function()? headerRow,
    int? Function()? trackingColumn,
    int? Function()? carrierColumn,
    int? Function()? nameColumn,
    Carrier? Function()? defaultCarrier,
  }) => ExcelMapping(
    sheetIndex: sheetIndex,
    headerRow: headerRow == null ? this.headerRow : headerRow(),
    trackingColumn:
        trackingColumn == null ? this.trackingColumn : trackingColumn(),
    carrierColumn: carrierColumn == null ? this.carrierColumn : carrierColumn(),
    nameColumn: nameColumn == null ? this.nameColumn : nameColumn(),
    defaultCarrier:
        defaultCarrier == null ? this.defaultCarrier : defaultCarrier(),
  );

  @override
  List<Object?> get props => [
    sheetIndex,
    headerRow,
    trackingColumn,
    carrierColumn,
    nameColumn,
    defaultCarrier,
  ];
}

class BillSource extends Equatable {
  const BillSource({
    required this.id,
    required this.fileName,
    required this.kind,
    this.pageCount = 0,
    this.skippedRows = 0,
    this.notices = const [],
    this.workbook,
    this.mapping,
    this.removedRows = const {},
    this.pageImages = const {},
    this.duplicatesSkipped = 0,
    this.fingerprint,
    this.numbers = const [],
  });

  final String id;
  final String fileName;
  final SourceKind kind;
  final int pageCount;
  final int skippedRows;
  final List<ImportNotice> notices;
  final XlsxWorkbook? workbook;
  final ExcelMapping? mapping;
  final Set<int> removedRows;
  final Map<int, PageImage> pageImages;
  final int duplicatesSkipped;
  final String? fingerprint;
  final List<String> numbers;

  PageImage? imageOfPage(int? page) => page == null ? null : pageImages[page];

  XlsxSheet? get sheet {
    final workbook = this.workbook;
    final mapping = this.mapping;
    if (workbook == null || mapping == null) {
      return null;
    }
    if (mapping.sheetIndex < 0 ||
        mapping.sheetIndex >= workbook.sheets.length) {
      return null;
    }
    return workbook.sheets[mapping.sheetIndex];
  }

  String? get sheetName => sheet?.name;

  BillSource copyWith({
    int? skippedRows,
    ExcelMapping? mapping,
    Set<int>? removedRows,
  }) => BillSource(
    id: id,
    fileName: fileName,
    kind: kind,
    pageCount: pageCount,
    skippedRows: skippedRows ?? this.skippedRows,
    notices: notices,
    workbook: workbook,
    mapping: mapping ?? this.mapping,
    removedRows: removedRows ?? this.removedRows,
    pageImages: pageImages,
    duplicatesSkipped: duplicatesSkipped,
    fingerprint: fingerprint,
    numbers: numbers,
  );

  @override
  List<Object?> get props => [
    id,
    fileName,
    kind,
    pageCount,
    skippedRows,
    notices,
    workbook,
    mapping,
    removedRows,
    pageImages,
    duplicatesSkipped,
    fingerprint,
    numbers,
  ];
}
