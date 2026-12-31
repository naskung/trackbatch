import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:trackbatch/core/theme/app_motion.dart';

enum ChangeEffect { fade, pop, bump }

class ChangeMotion extends StatefulWidget {
  const ChangeMotion({
    super.key,
    required this.value,
    required this.child,
    this.delay = Duration.zero,
    this.effect = ChangeEffect.fade,
    this.alignment = Alignment.center,
  });

  final Object? value;
  final Widget child;
  final Duration delay;
  final ChangeEffect effect;
  final Alignment alignment;

  @override
  State<ChangeMotion> createState() => _ChangeMotionState();
}

class _ChangeMotionState extends State<ChangeMotion>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Widget? _before;
  double _hold = 0;

  @override
  void didUpdateWidget(ChangeMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == oldWidget.value) {
      return;
    }
    if (AppMotion.still(context)) {
      _before = null;
      _controller?.value = 1;
      return;
    }
    final time =
        widget.effect == ChangeEffect.fade
            ? AppMotion.quick
            : AppMotion.popTime;
    final total = widget.delay + time;
    final controller = _controller ??= AnimationController(vsync: this);
    final holding = _before != null && controller.value < _hold;
    _before = holding ? _before : oldWidget.child;
    _hold = widget.delay.inMicroseconds / total.inMicroseconds;
    controller
      ..duration = total
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Widget _shown(double opacity, double scale, Widget child) => Opacity(
    opacity: opacity,
    alwaysIncludeSemantics: true,
    child: Transform.scale(
      scale: scale,
      alignment: widget.alignment,
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return ListenableBuilder(
      listenable: controller ?? const AlwaysStoppedAnimation(1),
      builder: (context, _) {
        final value = controller?.value ?? 1;
        final before = _before;
        if (value >= 1) {
          return _shown(1, 1, widget.child);
        }
        if (value < _hold && before != null) {
          return _shown(1, 1, before);
        }
        final part = ((value - _hold) / (1 - _hold)).clamp(0.0, 1.0);
        return switch (widget.effect) {
          ChangeEffect.fade => _shown(
            Curves.easeOut.transform(part),
            1,
            widget.child,
          ),
          ChangeEffect.pop => _shown(
            math.min(1, part * 3),
            0.6 + 0.4 * AppMotion.pop.transform(part),
            widget.child,
          ),
          ChangeEffect.bump => _shown(
            1,
            1.35 - 0.35 * AppMotion.settle.transform(part),
            widget.child,
          ),
        };
      },
    );
  }
}
