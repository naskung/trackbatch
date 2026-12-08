import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/features/bill_import/data/ocr/ocr_reading.dart';
import 'package:trackbatch/features/bill_import/domain/page_image.dart';
import 'package:trackbatch/features/bill_import/domain/parcel_entry.dart';
import 'package:trackbatch/features/bill_import/domain/parsed_parcel.dart';
import 'package:trackbatch/shared/widgets/composites/photo_snippet.dart';

class EntryPhoto extends StatelessWidget {
  const EntryPhoto({
    super.key,
    required this.entry,
    required this.image,
    required this.region,
  });

  final ParcelEntry entry;
  final PageImage image;
  final TextRegion region;

  static Widget? of(ParcelEntry entry, PageImage? image) {
    final region = entry.region;
    if (image == null || region == null) {
      return null;
    }
    return EntryPhoto(entry: entry, image: image, region: region);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final uncertain = entry.flags.contains(EntryFlag.photoUncertain);
    final highlights =
        uncertain
            ? OcrReading.confusablePositions(entry.trackingNumber)
            : const <int>[];
    return PhotoSnippet(
      bytes: image.bytes,
      imageWidth: image.width,
      imageHeight: image.height,
      region: Rect.fromLTRB(
        region.left,
        region.top,
        region.right,
        region.bottom,
      ),
      label: l10n.photoSnippetLabel,
      text: entry.trackingNumber,
      highlights: highlights,
      hint: uncertain ? l10n.photoSnippetHint : null,
    );
  }
}
