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
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        padding: EdgeInsets.all(size * 0.14),
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: BorderRadius.circular(size * 0.28),
          border: Border.all(color: const Color(0x1F0F172A)),
        ),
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
      ),
    );
  }
}
