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
}

class ImportNotice extends Equatable {
  const ImportNotice({required this.kind, required this.fileName, this.page});

  final ImportNoticeKind kind;
  final String fileName;
  final int? page;

  @override
  List<Object?> get props => [kind, fileName, page];
}
