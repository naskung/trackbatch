import 'package:flutter/widgets.dart';
import 'package:trackbatch/core/theme/app_motion.dart';

class SmoothSize extends StatelessWidget {
  const SmoothSize({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      AppMotion.still(context)
          ? child
          : AnimatedSize(
            duration: AppMotion.resize,
            curve: AppMotion.settle,
            alignment: Alignment.topLeft,
            child: child,
          );
}
