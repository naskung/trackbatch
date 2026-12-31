import 'package:flutter/material.dart';
import 'package:trackbatch/core/theme/app_theme.dart';

enum FileCardKind { pdf, excel, image, typed }

class FileTypeCard extends StatelessWidget {
  const FileTypeCard({
    super.key,
    required this.kind,
    this.label,
    this.width = 40,
    this.raised = false,
  });

  final FileCardKind kind;
  final String? label;
  final double width;
  final bool raised;

  static double heightFor(double width) => width * 1.2;

  static (Color, Color) colorsFor(FileCardKind kind) => switch (kind) {
    FileCardKind.pdf => (AppColors.filePdfSoft, AppColors.filePdf),
    FileCardKind.excel => (AppColors.fileExcelSoft, AppColors.fileExcel),
    FileCardKind.image => (AppColors.fileImageSoft, AppColors.fileImage),
    FileCardKind.typed => (AppColors.brandSoft, AppColors.brand),
  };

  static String labelFor(FileCardKind kind) => switch (kind) {
    FileCardKind.pdf => 'PDF',
    FileCardKind.excel => 'XLSX',
    FileCardKind.image => 'JPG',
    FileCardKind.typed => '123',
  };

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = colorsFor(kind);
    return ExcludeSemantics(
      child: Container(
        width: width,
        height: heightFor(width),
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: width * 0.08),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(width * 0.18),
          boxShadow:
              raised
                  ? [
                    BoxShadow(
                      color: const Color(0x380F172A),
                      blurRadius: width * 0.28,
                      spreadRadius: width * -0.08,
                      offset: Offset(0, width * 0.14),
                    ),
                  ]
                  : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label ?? labelFor(kind),
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: raised ? width * 0.23 : width * 0.28,
              height: 1.2,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
              color: foreground,
            ),
          ),
        ),
      ),
    );
  }
}
