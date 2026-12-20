import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/carriers/carrier_badge.dart';
import 'package:trackbatch/shared/widgets/atoms/carrier_logo.dart';

void main() {
  test('every named carrier has a bundled logo and other has none', () async {
    for (final carrier in Carrier.values) {
      final asset = CarrierBadges.logoAsset(carrier);
      if (carrier == Carrier.other) {
        expect(asset, isNull);
        continue;
      }
      expect(asset, 'assets/carriers/${carrier.code}.png');
      final bytes = await rootBundle.load(asset!);
      expect(bytes.buffer.asUint8List(0, 8), [
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
      ], reason: carrier.code);
    }
  });

  Future<void> pumpLogo(WidgetTester tester, Carrier carrier) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: CarrierLogo(carrier: carrier, size: 36)),
        ),
      ),
    );
  }

  testWidgets('a carrier shows its logo image at the asked size', (
    tester,
  ) async {
    await pumpLogo(tester, Carrier.flash);
    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName, 'assets/carriers/flash.png');
    expect(tester.getSize(find.byType(CarrierLogo)), const Size(36, 36));
    expect(find.text('FLASH'), findsNothing);
  });

  testWidgets('other keeps the question mark', (tester) async {
    await pumpLogo(tester, Carrier.other);
    expect(find.byType(Image), findsNothing);
    expect(find.byIcon(Icons.question_mark_rounded), findsOneWidget);
  });
}
