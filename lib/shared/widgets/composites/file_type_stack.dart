import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:trackbatch/shared/widgets/atoms/file_type_card.dart';

class FileTypeStack extends StatelessWidget {
  const FileTypeStack({super.key, this.cardWidth = 54, this.spread = false});

  final double cardWidth;
  final bool spread;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: spread ? 1 : 0),
      duration: still ? Duration.zero : const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      builder: (context, open, child) {
        final unit = cardWidth / 54;
        Widget card(FileCardKind kind, double side) {
          final middle = side == 0;
          return Transform.translate(
            offset: Offset(
              side * (cardWidth - 6 * unit + open * 8 * unit),
              (middle ? -3 - open * 7 : 3) * unit,
            ),
            child: Transform.rotate(
              angle: side * (9 + open * 4) * math.pi / 180,
              child: FileTypeCard(kind: kind, width: cardWidth, raised: true),
            ),
          );
        }

        return SizedBox(
          width: cardWidth * 3,
          height: FileTypeCard.heightFor(cardWidth) + 20 * unit,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              card(FileCardKind.pdf, -1),
              card(FileCardKind.image, 1),
              card(FileCardKind.excel, 0),
            ],
          ),
        );
      },
    );
  }
}
