import 'package:flutter/widgets.dart';

abstract final class AppMotion {
  static const settle = Cubic(0.22, 1, 0.36, 1);
  static const pop = Cubic(0.34, 1.56, 0.64, 1);

  static const rise = Duration(milliseconds: 420);
  static const popTime = Duration(milliseconds: 380);
  static const resize = Duration(milliseconds: 280);
  static const quick = Duration(milliseconds: 240);
  static const glide = Duration(milliseconds: 620);
  static const statusStep = Duration(milliseconds: 40);
  static const lastStep = 12;

  static bool still(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  static Duration stepOf(int index, Duration step) =>
      step * (index < lastStep ? index : lastStep);
}
