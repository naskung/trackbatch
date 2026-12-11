import 'package:flutter_test/flutter_test.dart';
import 'package:trackbatch/features/bill_import/data/recipient_name.dart';

void main() {
  test('recipient labels in three languages give the name only', () {
    expect(recipientOnLine('ผู้รับ: ลูกค้าทดสอบ 1'), 'ลูกค้าทดสอบ 1');
    expect(
      recipientOnLine('ชื่อผู้รับ นายทดสอบ ใจดี โทร 081-234-5678'),
      'นายทดสอบ ใจดี',
    );
    expect(recipientOnLine('ผู้รับสินค้า: ลูกค้าทดสอบ B'), 'ลูกค้าทดสอบ B');
    expect(
      recipientOnLine('Recipient: Test Customer, Tel 0812345678'),
      'Test Customer',
    );
    expect(recipientOnLine('Consignee name: Test Shop'), 'Test Shop');
    expect(recipientOnLine('收件人：测试客户 13800000000'), '测试客户');
  });

  test('other lines are not recipients', () {
    expect(recipientOnLine('ผู้ส่ง: ร้านทดสอบ'), isNull);
    expect(recipientOnLine('ที่อยู่ผู้รับ: 1 ถนนทดสอบ'), isNull);
    expect(recipientOnLine('1. TH10001SYN0001 FLASH'), isNull);
    expect(recipientOnLine('ผู้รับ: 0812345678'), isNull);
    expect(recipientOnLine('Receiver Tel: 0812345678'), isNull);
  });

  test('spaces that pdf.js puts around Thai marks are removed', () {
    expect(recipientOnLine('ผู้รั บ: ลู กค้าทดสอบ 1'), 'ลูกค้าทดสอบ 1');
    expect(joinThaiPdfSpacing('ร้ านทดสอบ'), 'ร้านทดสอบ');
    expect(joinThaiPdfSpacing('ลูกค้าทดสอบ 1'), 'ลูกค้าทดสอบ 1');
    expect(joinThaiPdfSpacing('Test Customer'), 'Test Customer');
  });

  test('long names are shortened', () {
    final name = cleanRecipient('ก' * 80)!;
    expect(name.length, maxRecipientLength + 1);
    expect(name.endsWith('…'), isTrue);
    expect(cleanRecipient('  , '), isNull);
  });
}
