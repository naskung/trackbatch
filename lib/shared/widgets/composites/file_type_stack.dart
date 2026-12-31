import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:trackbatch/core/theme/app_motion.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/shared/widgets/atoms/file_type_card.dart';

class FileTypeStack extends StatelessWidget {
  const FileTypeStack({
    super.key,
    this.cardWidth = 54,
    this.spread = false,
    this.scanning = false,
  });

  final double cardWidth;
  final bool spread;
  final bool scanning;

  @override
  Widget build(BuildContext context) {
    final still = AppMotion.still(context);
    return _ScanLine(
      active: scanning && !still,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: spread || scanning ? 1 : 0),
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
      ),
    );
  }
}

class _ScanLine extends StatefulWidget {
  const _ScanLine({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<_ScanLine> createState() => _ScanLineState();
}

class _ScanLineState extends State<_ScanLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(_ScanLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.active && oldWidget.active) {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _ScanPainter(_controller),
    child: widget.child,
  );
}

class _ScanPainter extends CustomPainter {
  _ScanPainter(this.position) : super(repaint: position);

  final Animation<double> position;

  @override
  void paint(Canvas canvas, Size size) {
    final value = position.value;
    if (value == 0) {
      return;
    }
    final trail = size.height * 0.45;
    final y = Curves.easeInOut.transform(value) * size.height;
    final fade = math.min(1.0, math.min(value, 1 - value) * 6);
    final glow = Rect.fromLTRB(0, math.max(0, y - trail), size.width, y);
    canvas
      ..drawRect(
        glow,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.brand.withValues(alpha: 0),
              AppColors.brand.withValues(alpha: 0.18 * fade),
            ],
          ).createShader(glow),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, y - 1.25, size.width, 2.5),
          const Radius.circular(2),
        ),
        Paint()..color = AppColors.brand.withValues(alpha: fade),
      );
  }

  @override
  bool shouldRepaint(_ScanPainter oldDelegate) =>
      oldDelegate.position != position;
}
