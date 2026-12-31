import 'package:flutter/material.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';
import 'package:trackbatch/shared/widgets/atoms/file_type_card.dart';

class SourceBadge extends StatelessWidget {
  const SourceBadge({super.key, required this.source, this.width = 40});

  final BillSource source;
  final double width;

  static FileCardKind kindOf(SourceKind kind) => switch (kind) {
    SourceKind.pdf => FileCardKind.pdf,
    SourceKind.excel => FileCardKind.excel,
    SourceKind.image => FileCardKind.image,
    SourceKind.manual => FileCardKind.typed,
  };

  static String? labelOf(BillSource source) {
    if (source.kind != SourceKind.image) {
      return null;
    }
    final name = source.fileName.toLowerCase();
    return name.endsWith('.png')
        ? 'PNG'
        : name.endsWith('.webp')
        ? 'WEBP'
        : null;
  }

  @override
  Widget build(BuildContext context) => FileTypeCard(
    kind: kindOf(source.kind),
    label: labelOf(source),
    width: width,
  );
}
