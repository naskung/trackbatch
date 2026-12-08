import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:trackbatch/core/theme/app_theme.dart';

class PhotoSnippet extends StatelessWidget {
  const PhotoSnippet({
    super.key,
    required this.bytes,
    required this.imageWidth,
    required this.imageHeight,
    required this.region,
    required this.label,
    this.text,
    this.highlights = const [],
    this.hint,
    this.maxHeight = 120,
  });

  final Uint8List bytes;
  final int imageWidth;
  final int imageHeight;
  final Rect region;
  final String label;
  final String? text;
  final List<int> highlights;
  final String? hint;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final text = this.text;
    final hint = this.hint;
    return Semantics(
      label: label,
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: textTheme.bodySmall),
          const SizedBox(height: AppSpacing.xs),
          _crop(),
          if (text != null && text.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text.rich(
              TextSpan(
                children: [
                  for (var index = 0; index < text.length; index++)
                    TextSpan(
                      text: text[index],
                      style:
                          highlights.contains(index)
                              ? const TextStyle(
                                color: AppColors.attention,
                                decoration: TextDecoration.underline,
                                decorationThickness: 2,
                                fontWeight: FontWeight.w700,
                              )
                              : null,
                    ),
                ],
              ),
              style: textTheme.titleMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
                letterSpacing: 1.5,
              ),
            ),
          ],
          if (hint != null && highlights.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(hint, style: textTheme.bodySmall),
          ],
        ],
      ),
    );
  }

  Widget _crop() {
    final width = imageWidth.toDouble();
    final height = imageHeight.toDouble();
    final box = Rect.fromLTRB(
      region.left * width,
      region.top * height,
      region.right * width,
      region.bottom * height,
    );
    final pad = math.max(box.height, 8.0);
    final crop = Rect.fromLTRB(
      math.max(0, box.left - pad * 2),
      math.max(0, box.top - pad),
      math.min(width, box.right + pad * 2),
      math.min(height, box.bottom + pad),
    );
    if (crop.width <= 0 || crop.height <= 0) {
      return const SizedBox.shrink();
    }
    final aspect = crop.width / crop.height;
    final mark = box.shift(-crop.topLeft).inflate(box.height * 0.1);
    final stroke = math.max(1.0, box.height * 0.08);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: maxHeight,
        maxWidth: maxHeight * aspect,
      ),
      child: AspectRatio(
        aspectRatio: aspect,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(AppRadius.small),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.small),
            child: FittedBox(
              fit: BoxFit.fill,
              child: SizedBox(
                width: crop.width,
                height: crop.height,
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned(
                      left: -crop.left,
                      top: -crop.top,
                      width: width,
                      height: height,
                      child: Image.memory(
                        bytes,
                        fit: BoxFit.fill,
                        gaplessPlayback: true,
                        filterQuality: FilterQuality.medium,
                        excludeFromSemantics: true,
                      ),
                    ),
                    Positioned.fromRect(
                      rect: mark,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: AppColors.brand,
                              width: stroke,
                            ),
                            borderRadius: BorderRadius.circular(stroke * 1.5),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
