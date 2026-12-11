import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/features/bill_import/data/typed_numbers.dart';

void main() {
  test('one typed number is cleaned up', () {
    expect(
      parseTypedNumbers('  ef000000001th '),
      const TypedNumbers(numbers: ['EF000000001TH']),
    );
    expect(
      parseTypedNumbers('TH1000 1SYN 0001'),
      const TypedNumbers(numbers: ['TH10001SYN0001']),
    );
    expect(
      parseTypedNumbers('KEX-SYN-000000001'),
      const TypedNumbers(numbers: ['KEXSYN000000001']),
    );
  });

  test('several numbers can be separated by commas, lines or spaces', () {
    expect(
      parseTypedNumbers('EF000000001TH, TH10001SYN0001\nKEXSYN000000001'),
      const TypedNumbers(
        numbers: ['EF000000001TH', 'TH10001SYN0001', 'KEXSYN000000001'],
      ),
    );
    expect(
      parseTypedNumbers('EF000000001TH EF000000002TH EF000000001TH'),
      const TypedNumbers(numbers: ['EF000000001TH', 'EF000000002TH']),
    );
  });

  test('values that are not tracking numbers are reported', () {
    expect(parseTypedNumbers('ABC'), const TypedNumbers(invalid: ['ABC']));
    expect(
      parseTypedNumbers('สวัสดี'),
      const TypedNumbers(invalid: ['สวัสดี']),
    );
    expect(
      parseTypedNumbers('EF000000001TH, 12'),
      const TypedNumbers(numbers: ['EF000000001TH'], invalid: ['12']),
    );
    expect(parseTypedNumbers('  ').isEmpty, isTrue);
  });

  test(
    'the carrier comes from the number format or is left to the service',
    () {
      expect(carrierOfTyped('EF000000001TH'), Carrier.thailandPost);
      expect(carrierOfTyped('TH10001SYN0001'), Carrier.other);
      expect(carrierOfTyped('KEXSYN000000001'), Carrier.other);
    },
  );
}
