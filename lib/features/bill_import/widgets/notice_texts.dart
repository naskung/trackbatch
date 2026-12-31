import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/features/bill_import/domain/import_notice.dart';

extension NoticeTexts on AppLocalizations {
  String importNotice(ImportNotice notice, {required int maxFileMb}) {
    final name = notice.fileName;
    final page = notice.page ?? 0;
    final sameAs = notice.sameAs ?? name;
    return switch (notice.kind) {
      ImportNoticeKind.unsupportedType => fileUnsupported(name),
      ImportNoticeKind.tooLarge => fileTooLarge(name, maxFileMb),
      ImportNoticeKind.readFailed => fileReadFailed(name),
      ImportNoticeKind.pdfPassword => pdfPasswordProtected(name),
      ImportNoticeKind.pdfUnreadable => pdfUnreadable(name),
      ImportNoticeKind.pdfNoText => pdfNoText(name),
      ImportNoticeKind.pdfPageNoText => pdfPageNoText(name, page),
      ImportNoticeKind.pdfPageUnreadable => pdfPageUnreadable(name, page),
      ImportNoticeKind.pdfNoTrackingNumbers => pdfNoTrackingNumbers(name),
      ImportNoticeKind.xlsxUnreadable => xlsxUnreadable(name),
      ImportNoticeKind.xlsxNoSheets => xlsxNoSheets(name),
      ImportNoticeKind.imageUnreadable => imageUnreadable(name),
      ImportNoticeKind.imageNoText => imageNoText(name),
      ImportNoticeKind.imageNoTrackingNumbers => imageNoTrackingNumbers(name),
      ImportNoticeKind.ocrUnavailable => ocrUnavailable(name),
      ImportNoticeKind.ocrPageLimit => ocrPageLimit(name, page),
      ImportNoticeKind.alreadyAdded =>
        sameAs == name ? billAlreadyAdded(name) : billSameAsAdded(name, sameAs),
    };
  }
}
