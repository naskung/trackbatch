import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:trackbatch/core/theme/app_theme.dart';

enum SitePage {
  home,
  nearby,
  guide,
  articles,
  privacy,
  terms,
  account,
  cookies,
  track,
}

abstract final class SiteLayout {
  static const containerWidth = 1120.0;
  static const compactWidth = 640.0;
  static const railWidth = 1544.0;
  static const railBoxWidth = 180.0;
  static const rowAdWidth = 970.0;
  static const inlineAdWidth = 728.0;
  static const cornerAdWidth = 318.0;
  static const railBesideCornerHeight = 800.0;
  static const railCornerSpace = 580.0;
  static const tightHeaderWidth = 1159.0;

  static bool headerHasCta(
    double width, {
    required bool member,
    required bool longLabels,
  }) =>
      width >=
      switch ((member, longLabels)) {
        (true, true) => double.infinity,
        (true, false) => 1110,
        (false, true) => 1020,
        (false, false) => 970,
      };

  static double twoRowHeaderWidth({
    required bool account,
    required bool member,
  }) =>
      member
          ? 1019
          : account
          ? 859
          : 739;

  static bool memberNameInFull(double width) =>
      width > tightHeaderWidth ||
      (width > compactWidth &&
          width <= twoRowHeaderWidth(account: true, member: true));

  static double memberNameWidth(double width) =>
      width <= twoRowHeaderWidth(account: true, member: true)
          ? 168
          : width <= tightHeaderWidth
          ? 84
          : 140;

  static double brandMinWidth(double width, {required bool longLabels}) =>
      width < 360
          ? 96
          : longLabels
          ? 144
          : 120;

  static double sideOf(double width) =>
      math.max(20, (width - containerWidth) / 2);

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width <= compactWidth;

  static bool hasRail(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= railWidth;

  static const shadow = [
    BoxShadow(color: Color(0x0F0F172A), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0F0F172A), blurRadius: 24, offset: Offset(0, 8)),
  ];

  static const pill = StadiumBorder();

  static ButtonStyle pillButton({double minWidth = 0}) =>
      FilledButton.styleFrom(
        backgroundColor: AppColors.brand,
        foregroundColor: Colors.white,
        minimumSize: Size(minWidth, 48),
        visualDensity: VisualDensity.standard,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        shape: pill,
        textStyle: const TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      );
}

class SiteCloseButton extends StatelessWidget {
  const SiteCloseButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    this.light = false,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final color = light ? Colors.white : AppColors.muted;
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        container: true,
        button: true,
        label: tooltip,
        onTap: onPressed,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onPressed,
          radius: 18,
          child: Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: light ? Colors.transparent : AppColors.surface,
              border: Border.all(
                color: light ? const Color(0x80FFFFFF) : AppColors.border,
              ),
            ),
            child: Icon(Icons.close, size: 16, color: color),
          ),
        ),
      ),
    );
  }
}
