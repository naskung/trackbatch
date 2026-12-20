import 'package:flutter/material.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/carrier_badge.dart';

class CarrierLogo extends StatelessWidget {
  const CarrierLogo({super.key, required this.carrier, this.size = 28});

  final Carrier carrier;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = CarrierBadges.of(carrier);
    final asset = CarrierBadges.logoAsset(carrier);
    final radius = BorderRadius.circular(size * 0.28);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: const Color(0x1F0F172A)),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child:
                asset == null
                    ? _TextMark(carrier: carrier, style: style, size: size)
                    : ColoredBox(
                      color: Colors.white,
                      child: Image.asset(
                        asset,
                        key: ValueKey(asset),
                        width: size,
                        height: size,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.medium,
                        gaplessPlayback: true,
                        errorBuilder:
                            (context, error, stackTrace) => _TextMark(
                              carrier: carrier,
                              style: style,
                              size: size,
                            ),
                      ),
                    ),
          ),
        ),
      ),
    );
  }
}

class _TextMark extends StatelessWidget {
  const _TextMark({
    required this.carrier,
    required this.style,
    required this.size,
  });

  final Carrier carrier;
  final CarrierBadgeStyle style;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      padding: EdgeInsets.all(size * 0.14),
      color: style.background,
      child:
          carrier == Carrier.other
              ? Icon(
                Icons.question_mark_rounded,
                size: size * 0.55,
                color: style.foreground,
              )
              : FittedBox(
                child: Text(
                  style.mark,
                  maxLines: 1,
                  style: TextStyle(
                    color: style.foreground,
                    fontWeight: FontWeight.w800,
                    fontSize: size * 0.42,
                    height: 1,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
    );
  }
}
