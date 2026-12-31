import 'package:equatable/equatable.dart';

enum ImportNoticeKind {
  unsupportedType,
  tooLarge,
  readFailed,
  pdfPassword,
  pdfUnreadable,
  pdfNoText,
  pdfPageNoText,
  pdfPageUnreadable,
  pdfNoTrackingNumbers,
  xlsxUnreadable,
  xlsxNoSheets,
  imageUnreadable,
  imageNoText,
  imageNoTrackingNumbers,
  ocrUnavailable,
  ocrPageLimit,
  alreadyAdded,
}

class ImportNotice extends Equatable {
  const ImportNotice({
    required this.kind,
    required this.fileName,
    this.page,
    this.sameAs,
  });

  final ImportNoticeKind kind;
  final String fileName;
  final int? page;
  final String? sameAs;

  @override
  List<Object?> get props => [kind, fileName, page, sameAs];
}
