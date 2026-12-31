import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:trackbatch/shared/motion/list_motion.dart';

class ListMotionItem extends StatelessWidget {
  const ListMotionItem({
    super.key,
    required this.motion,
    required this.id,
    required this.child,
  });

  final ListMotion motion;
  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) => _PaintNotifier(
    onPaint: () => motion.seen(id),
    child: ListenableBuilder(
      listenable: motion,
      child: child,
      builder: (context, child) {
        final value = motion.valueOf(id);
        return FractionalTranslation(
          translation: Offset(0, value.rows),
          child: Opacity(
            opacity: value.opacity,
            alwaysIncludeSemantics: true,
            child: Transform.translate(
              offset: Offset(0, value.rise),
              child: child,
            ),
          ),
        );
      },
    ),
  );
}

class _PaintNotifier extends SingleChildRenderObjectWidget {
  const _PaintNotifier({required this.onPaint, required super.child});

  final VoidCallback onPaint;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPaintNotifier(onPaint);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderPaintNotifier renderObject,
  ) => renderObject.onPaint = onPaint;
}

class _RenderPaintNotifier extends RenderProxyBox {
  _RenderPaintNotifier(this.onPaint);

  VoidCallback onPaint;

  @override
  void paint(PaintingContext context, Offset offset) {
    onPaint();
    super.paint(context, offset);
  }
}
