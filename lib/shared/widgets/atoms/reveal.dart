import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:trackbatch/core/theme/app_motion.dart';

class Reveal extends StatefulWidget {
  const Reveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = AppMotion.rise,
    this.offset = const Offset(0, 14),
    this.turn = 0,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset offset;
  final double turn;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.delay + widget.duration,
  );
  late final Animation<double> _shown = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      widget.delay.inMicroseconds /
          math.max(1, (widget.delay + widget.duration).inMicroseconds),
      1,
      curve: AppMotion.settle,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.still(context)) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _shown,
    alwaysIncludeSemantics: true,
    child: AnimatedBuilder(
      animation: _shown,
      builder: (context, child) {
        final left = 1 - _shown.value;
        return Transform.translate(
          offset: widget.offset * left,
          child: Transform.rotate(
            angle: widget.turn * left * math.pi / 180,
            child: child,
          ),
        );
      },
      child: widget.child,
    ),
  );
}
