const maxRecipientLength = 60;

String _loose(String word) => word.split('').map(RegExp.escape).join(r'\s?');

final _thaiLabel = RegExp(
  '^\\s*(?:${_loose('ชื่อ')}\\s*)?${_loose('ผู้รับ')}'
  '(?:\\s*(?:${_loose('สินค้า')}|${_loose('พัสดุ')}))?'
  '\\s*(?:[:：]\\s*|\\s+)(.+)\$',
);

final _englishLabel = RegExp(
  r'^\s*(?:recipient|receiver|consignee)(?:\s*name)?\s*[:：]\s*(.+)$',
  caseSensitive: false,
);

final _chineseLabel = RegExp(r'^\s*(?:收件人|收货人)(?:姓名)?\s*[:：]?\s*(.+)$');

final _spaceBeforeThaiMark = RegExp(
  '\\s+(?=[\u0E30-\u0E3A\u0E45\u0E47-\u0E4E])',
);

final _spaceAfterThaiMark = RegExp(
  '(?<=[\u0E31\u0E34-\u0E3A\u0E47-\u0E4E])\\s+(?=[\u0E01-\u0E2E\u0E40-\u0E44])',
);

final _contactStart = RegExp(
  r'(?:โทร|เบอร์|ที่อยู่|电话|手机|地址|\b(?:tel|phone|mobile|address)\b)',
  caseSensitive: false,
);

final _phone = RegExp(r'\+?\d[\d\s\-]{7,}\d');
final _edges = RegExp(r'^[\s,;:|/\-–()]+|[\s,;:|/\-–()]+$');
final _spaces = RegExp(r'\s+');

String joinThaiPdfSpacing(String text) => text
    .replaceAll(_spaceBeforeThaiMark, '')
    .replaceAll(_spaceAfterThaiMark, '');

String? recipientOnLine(String line) {
  final text = joinThaiPdfSpacing(line);
  for (final label in [_thaiLabel, _englishLabel, _chineseLabel]) {
    final match = label.firstMatch(text);
    if (match != null) {
      return cleanRecipient(match.group(1)!);
    }
  }
  return null;
}

String? cleanRecipient(String raw) {
  var text = raw;
  final contact = _contactStart.firstMatch(text);
  if (contact != null) {
    text = text.substring(0, contact.start);
  }
  text = text
      .replaceAll(_phone, ' ')
      .replaceAll(_spaces, ' ')
      .replaceAll(_edges, '');
  if (text.isEmpty) {
    return null;
  }
  if (text.length > maxRecipientLength) {
    return '${text.substring(0, maxRecipientLength).trimRight()}…';
  }
  return text;
}
