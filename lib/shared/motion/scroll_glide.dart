import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:trackbatch/core/theme/app_motion.dart';

class ScrollGlide {
  ScrollGlide({required TickerProvider vsync, required this.controller}) {
    _ticker = vsync.createTicker(_tick);
  }

  final ScrollController controller;
  late final Ticker _ticker;
  GlobalKey? _target;
  double _above = 0;
  double _from = 0;
  double _last = 0;

  void to(GlobalKey target, {double above = 0, required bool still}) {
    _ticker.stop();
    if (!controller.hasClients) {
      return;
    }
    _target = target;
    _above = above;
    _from = _last = controller.position.pixels;
    if (still) {
      final end = _offsetOf(target);
      if (end != null) {
        controller.position.jumpTo(end);
      }
      return;
    }
    _ticker.start();
  }

  bool isVisible(GlobalKey target) {
    final place = _placeOf(target);
    if (place == null || !controller.hasClients) {
      return false;
    }
    final position = controller.position;
    return place >= position.pixels &&
        place < position.pixels + position.viewportDimension * 0.8;
  }

  double? _placeOf(GlobalKey target) {
    final box = target.currentContext?.findRenderObject();
    if (box == null || !box.attached) {
      return null;
    }
    return RenderAbstractViewport.maybeOf(
      box,
    )?.getOffsetToReveal(box, 0).offset;
  }

  double? _offsetOf(GlobalKey target) {
    final place = _placeOf(target);
    if (place == null) {
      return null;
    }
    final position = controller.position;
    return (place - _above).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
  }

  void _tick(Duration elapsed) {
    final target = _target;
    final end =
        target == null || !controller.hasClients ? null : _offsetOf(target);
    if (end == null || (controller.position.pixels - _last).abs() > 1) {
      _ticker.stop();
      return;
    }
    final part = (elapsed.inMicroseconds / AppMotion.glide.inMicroseconds)
        .clamp(0.0, 1.0);
    final position = controller.position;
    position.jumpTo(
      _from + (end - _from) * Curves.easeInOutCubic.transform(part),
    );
    _last = position.pixels;
    if (part >= 1) {
      _ticker.stop();
    }
  }

  void dispose() => _ticker.dispose();
}
