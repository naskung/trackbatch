import 'package:trackbatch/core/carriers/carrier_label.dart';
import 'package:trackbatch/core/carriers/tracking_number.dart';
import 'package:trackbatch/core/xlsx/xlsx_models.dart';
import 'package:trackbatch/features/bill_import/domain/bill_source.dart';

class ExcelColumnGuesser {
  const ExcelColumnGuesser();

  static const _scanRows = 15;

  static const _trackingWords = [
    'trackingnumber',
    'trackingno',
    'tracking',
    'trackno',
    'awb',
    'waybill',
    'parcelno',
    'consignment',
    'เลขพัสดุ',
    'เลขติดตาม',
    'เลขแทร็ก',
    'เลขแทรค',
    'หมายเลขพัสดุ',
    'หมายเลขติดตาม',
    'เลขที่พัสดุ',
    'รหัสพัสดุ',
    'เลขที่ติดตาม',
    '快递单号',
    '物流单号',
    '运单',
    '单号',
    '追踪号',
    '跟踪号',
  ];

  static const _carrierWords = [
    'carrier',
    'courier',
    'logistics',
    'shippingcompany',
    'บริษัทขนส่ง',
    'ผู้ให้บริการขนส่ง',
    'ขนส่ง',
    'ผู้ให้บริการ',
    '快递公司',
    '物流公司',
    '承运商',
    '快递',
  ];

  static const _recipientWords = [
    'ชื่อผู้รับ',
    'ผู้รับ',
    'recipient',
    'receiver',
    'consignee',
    '收件人',
    '收货人',
  ];

  static const _nameWords = [
    'ชื่อลูกค้า',
    'ลูกค้า',
    'ชื่อ',
    'customer',
    'name',
    '姓名',
    '客户',
  ];

  static const _notNameWords = [
    'เบอร์',
    'โทร',
    'phone',
    'tel',
    'mobile',
    'ที่อยู่',
    'address',
    'ผู้ส่ง',
    'sender',
    'ร้าน',
    'shop',
    'store',
    'สินค้า',
    'product',
    'item',
    'sku',
    'ไฟล์',
    'file',
    'sheet',
    'ชีต',
    'ขนส่ง',
    'carrier',
    'courier',
    'id',
    'รหัส',
    'code',
    'อีเมล',
    'email',
    '电话',
    '手机',
    '地址',
    '寄件',
    '发件',
    '商品',
    '快递',
  ];

  static const _notCarrierWords = [
    'ค่า',
    'ราคา',
    'fee',
    'cost',
    'price',
    'status',
    'สถานะ',
    'date',
    'วันที่',
    '费',
  ];

  static String _normalizeHeader(String text) =>
      text.toLowerCase().replaceAll(RegExp(r'[\s_\-.#:()/]'), '');

  static bool isTrackingHeader(String text) {
    final header = _normalizeHeader(text);
    return header.isNotEmpty && _trackingWords.any(header.contains);
  }

  static int? nameHeaderRank(String text) {
    final header = _normalizeHeader(text);
    if (header.isEmpty || _notNameWords.any(header.contains)) {
      return null;
    }
    if (_recipientWords.any(header.contains)) {
      return 0;
    }
    if (_nameWords.any(header.contains)) {
      return 1;
    }
    return null;
  }

  static bool isCarrierHeader(String text) {
    final header = _normalizeHeader(text);
    return header.isNotEmpty &&
        _carrierWords.any(header.contains) &&
        !_notCarrierWords.any(header.contains);
  }

  int preferredSheet(XlsxWorkbook workbook) {
    for (var index = 0; index < workbook.sheets.length; index++) {
      final sheet = workbook.sheets[index];
      final mapping = guess(sheet, index);
      final column = mapping.trackingColumn;
      if (column != null &&
          _candidateCount(sheet, column, _dataStart(mapping)) > 0) {
        return index;
      }
    }
    for (var index = 0; index < workbook.sheets.length; index++) {
      if (!workbook.sheets[index].isEmpty) {
        return index;
      }
    }
    return 0;
  }

  ExcelMapping guess(XlsxSheet sheet, int sheetIndex) {
    final headerRow = _headerRow(sheet);
    final start = headerRow == null ? 0 : headerRow + 1;
    int? tracking;
    int? carrier;
    int? name;
    if (headerRow != null) {
      final row = sheet.rows[headerRow];
      for (var column = 0; column < row.length; column++) {
        final text = row[column]?.text ?? '';
        if (tracking == null && isTrackingHeader(text)) {
          tracking = column;
        }
      }
      for (var column = 0; column < row.length; column++) {
        final text = row[column]?.text ?? '';
        if (carrier == null && column != tracking && isCarrierHeader(text)) {
          carrier = column;
        }
      }
      int? bestRank;
      for (var column = 0; column < row.length; column++) {
        if (column == tracking || column == carrier) {
          continue;
        }
        final rank = nameHeaderRank(row[column]?.text ?? '');
        if (rank != null && (bestRank == null || rank < bestRank)) {
          name = column;
          bestRank = rank;
        }
      }
    }
    tracking ??= _trackingByContent(sheet, start);
    carrier ??= _carrierByContent(sheet, start, tracking);
    return ExcelMapping(
      sheetIndex: sheetIndex,
      headerRow: headerRow,
      trackingColumn: tracking,
      carrierColumn: carrier,
      nameColumn: name == tracking || name == carrier ? null : name,
    );
  }

  int _dataStart(ExcelMapping mapping) =>
      mapping.headerRow == null ? 0 : mapping.headerRow! + 1;

  int? _headerRow(XlsxSheet sheet) {
    final limit = sheet.rows.length < _scanRows ? sheet.rows.length : _scanRows;
    for (var row = 0; row < limit; row++) {
      if (sheet.rows[row].any((cell) => isTrackingHeader(cell?.text ?? ''))) {
        return row;
      }
    }
    int? firstFilled;
    for (var row = 0; row < limit; row++) {
      if (sheet.rows[row].any((cell) => (cell?.text ?? '').trim().isNotEmpty)) {
        firstFilled = row;
        break;
      }
    }
    if (firstFilled == null) {
      return null;
    }
    final firstHasNumbers = sheet.rows[firstFilled].any(
      (cell) => isTrackingCandidate(normalizeTrackingNumber(cell?.text ?? '')),
    );
    final allText = sheet.rows[firstFilled].every(
      (cell) => cell == null || cell.type == XlsxCellType.text,
    );
    if (firstHasNumbers || !allText) {
      return null;
    }
    for (var row = firstFilled + 1; row < limit; row++) {
      if (sheet.rows[row].any(
        (cell) =>
            isTrackingCandidate(normalizeTrackingNumber(cell?.text ?? '')),
      )) {
        return firstFilled;
      }
    }
    return null;
  }

  int _candidateCount(XlsxSheet sheet, int column, int start) {
    var count = 0;
    for (var row = start; row < sheet.rows.length; row++) {
      if (isTrackingCandidate(
        normalizeTrackingNumber(sheet.textAt(row, column)),
      )) {
        count++;
      }
    }
    return count;
  }

  int? _trackingByContent(XlsxSheet sheet, int start) {
    int? best;
    var bestCount = 0;
    for (var column = 0; column < sheet.columnCount; column++) {
      final count = _candidateCount(sheet, column, start);
      if (count > bestCount) {
        best = column;
        bestCount = count;
      }
    }
    return best;
  }

  int? _carrierByContent(XlsxSheet sheet, int start, int? tracking) {
    int? best;
    var bestCount = 0;
    for (var column = 0; column < sheet.columnCount; column++) {
      if (column == tracking) {
        continue;
      }
      var filled = 0;
      var labelled = 0;
      for (var row = start; row < sheet.rows.length; row++) {
        final text = sheet.textAt(row, column).trim();
        if (text.isEmpty) {
          continue;
        }
        filled++;
        if (findCarrierLabels(text).isNotEmpty) {
          labelled++;
        }
      }
      if (labelled > 0 && labelled * 10 >= filled * 6 && labelled > bestCount) {
        best = column;
        bestCount = labelled;
      }
    }
    return best;
  }
}
