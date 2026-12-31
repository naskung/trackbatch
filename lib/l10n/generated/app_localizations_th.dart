// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Thai (`th`).
class AppLocalizationsTh extends AppLocalizations {
  AppLocalizationsTh([String locale = 'th']) : super(locale);

  @override
  String get appTitle => 'เช็กยกบิล';

  @override
  String get navHome => 'หน้าแรก';

  @override
  String get navNearby => 'ขนส่งใกล้ฉัน';

  @override
  String get navGuide => 'คู่มือ';

  @override
  String get navArticles => 'บทความ';

  @override
  String get navPrivacy => 'ความเป็นส่วนตัว';

  @override
  String get navTerms => 'ข้อตกลงและการคืนเงิน';

  @override
  String get languageLabel => 'ภาษา';

  @override
  String get navStart => 'เริ่มเช็กพัสดุ';

  @override
  String get navAccount => 'บัญชีของฉัน';

  @override
  String get navSignIn => 'เข้าสู่ระบบ';

  @override
  String get accountMenuTooltip => 'เมนูบัญชี';

  @override
  String get accountMenuBalance => 'เครดิตคงเหลือ';

  @override
  String accountMenuCredits(String credits) {
    return '$credits เครดิต';
  }

  @override
  String accountMenuCheckable(String credits) {
    return 'เช็กขนส่งเอกชนได้อีก $credits เลข';
  }

  @override
  String accountMenuCheckablePaid(String credits) {
    return 'เช็กพัสดุได้อีก $credits เลข';
  }

  @override
  String get accountWarnEmpty =>
      'เครดิตหมดแล้ว ตอนนี้เช็กขนส่งเอกชนในเว็บได้เฉพาะโควตาฟรีรายวัน เติมเครดิตเพื่อเช็กต่อ';

  @override
  String get accountWarnEmptyCredits =>
      'เครดิตหมดแล้ว เติมเครดิตเพื่อเช็กขนส่งเอกชนในเว็บต่อ หรือกด “เปิดเว็บขนส่ง” ได้ฟรี';

  @override
  String get accountWarnEmptyPaid =>
      'เครดิตหมดแล้ว เติมเครดิตเพื่อเช็กสถานะในเว็บต่อ หรือกด “เปิดเว็บขนส่ง” ได้ฟรี';

  @override
  String accountWarnLow(String credits) {
    return 'เครดิตใกล้หมด เหลือเช็กได้อีก $credits เลข';
  }

  @override
  String accountWarnExpiring(String credits, String date) {
    return '$credits เครดิตจะหมดอายุวันที่ $date ใช้ให้ทันก่อนวันนั้น';
  }

  @override
  String accountMenuPending(String count) {
    return 'รอตรวจยอดโอน $count รายการ';
  }

  @override
  String get accountMenuTopUp => 'เติมเครดิต';

  @override
  String get accountMenuTransfer => 'แจ้งโอนเงิน';

  @override
  String get accountMenuSignOut => 'ออกจากระบบ';

  @override
  String get footerFree => 'ใช้ฟรีตามโควตารายวัน ไม่ต้องสมัครสมาชิก';

  @override
  String get footerFreePaid =>
      'อ่านบิลและส่งออก Excel ได้ฟรี เช็กสถานะในเว็บใช้เครดิตสมาชิก';

  @override
  String get footerSupport => 'ติดต่อ support';

  @override
  String footerSupportHours(String hours, String days) {
    return 'เวลา $hours $days';
  }

  @override
  String get supportDaysMonSat => 'วันจันทร์–เสาร์';

  @override
  String get supportDaysMonFri => 'วันจันทร์–ศุกร์';

  @override
  String get supportDaysEveryday => 'ทุกวัน';

  @override
  String footerOnline(int count) {
    final intl.NumberFormat countNumberFormat = intl
        .NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'ออนไลน์ตอนนี้ $countString คน';
  }

  @override
  String footerVisitors(int count) {
    final intl.NumberFormat countNumberFormat = intl
        .NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'ผู้เข้าชมทั้งหมด $countString คน';
  }

  @override
  String footerVersion(String version) {
    return 'เวอร์ชัน $version';
  }

  @override
  String get footerCookies => 'ตั้งค่าคุกกี้';

  @override
  String get consentLabel => 'การยินยอมใช้คุกกี้';

  @override
  String get consentBody =>
      'เว็บนี้ใช้คุกกี้และพื้นที่จัดเก็บในเบราว์เซอร์เพื่อจำภาษาที่คุณเลือก และนับว่ามีคนใหม่กับคนที่เคยมาแล้วกี่คน ถ้าไม่ยอมรับ ยังใช้งานเว็บได้ทุกอย่าง แต่เว็บจะจำภาษาไว้แค่จนกว่าจะปิดเบราว์เซอร์';

  @override
  String get consentBodyAds =>
      'เว็บนี้ใช้คุกกี้เพื่อจำภาษาที่คุณเลือก นับว่ามีคนใหม่กับคนที่เคยมาแล้วกี่คน และให้ Google แสดงโฆษณาในหน้าเว็บ ถ้าไม่ยอมรับ ยังใช้งานเว็บได้ทุกอย่าง แต่จะไม่มีโฆษณาของ Google และเว็บจะจำภาษาไว้แค่จนกว่าจะปิดเบราว์เซอร์';

  @override
  String get consentMore => 'อ่านรายละเอียด';

  @override
  String get consentAccept => 'ยอมรับ';

  @override
  String get consentDecline => 'ไม่ยอมรับ';

  @override
  String get chatTitle => 'แชทกับทีมงาน';

  @override
  String get chatOpen => 'แชทกับเรา';

  @override
  String get chatClose => 'ปิดแชท';

  @override
  String get chatNote =>
      'พิมพ์คำถามได้เลย ทีมงานจะตอบในช่องนี้ อย่าส่งชื่อ ที่อยู่ เบอร์โทร หรือเลขพัสดุของลูกค้าในแชท';

  @override
  String chatHours(String days, String hours) {
    return 'ทีมงานตอบ$days เวลา $hours';
  }

  @override
  String get chatYou => 'คุณ';

  @override
  String get chatTeam => 'ทีมงาน';

  @override
  String get chatUnread => 'มีข้อความใหม่จากทีมงาน';

  @override
  String get chatErrorSend => 'ส่งข้อความไม่สำเร็จ ลองใหม่อีกครั้ง';

  @override
  String get chatErrorLimit => 'ส่งถี่เกินไป รอสักครู่แล้วส่งใหม่';

  @override
  String get chatErrorLong => 'ข้อความยาวได้ไม่เกิน 1,000 ตัวอักษร';

  @override
  String get chatErrorClosed => 'ปิดแชทชั่วคราว ติดต่อทางโทรศัพท์แทน';

  @override
  String get chatInputLabel => 'ข้อความถึงทีมงาน';

  @override
  String get chatPlaceholder => 'พิมพ์ข้อความ…';

  @override
  String get chatSend => 'ส่ง';

  @override
  String get adLabel => 'โฆษณา';

  @override
  String get adClose => 'ปิดโฆษณา';

  @override
  String get sponsorEmptyTitle => 'พื้นที่โฆษณา';

  @override
  String get sponsorEmptyBody => 'สนใจลงโฆษณากับเรา ติดต่อ support';

  @override
  String sponsorCall(String phone) {
    return 'โทร $phone';
  }

  @override
  String adShowSlide(int n) {
    return 'ดูโฆษณาที่ $n';
  }

  @override
  String get dropZoneTitle => 'ลากไฟล์บิล PDF, Excel หรือรูปถ่ายบิลมาวางที่นี่';

  @override
  String get dropZoneSubtitle =>
      'เลือกได้หลายไฟล์พร้อมกัน รองรับ .pdf .xlsx และรูป .jpg .png .webp';

  @override
  String get dropZoneActive => 'ปล่อยไฟล์เพื่อเพิ่ม';

  @override
  String get pickFilesButton => 'เลือกไฟล์';

  @override
  String get addMoreFilesButton => 'เพิ่มไฟล์';

  @override
  String get clearAllButton => 'ล้างทั้งหมด';

  @override
  String get clearAllConfirmTitle => 'ล้างข้อมูลทั้งหมด?';

  @override
  String get clearAllConfirmBody =>
      'รายการและผลเช็กทั้งหมดในหน้านี้จะถูกลบ ไฟล์ในเครื่องของคุณไม่ถูกแตะต้อง';

  @override
  String get leavePageConfirmTitle => 'ออกจากหน้านี้?';

  @override
  String get leavePageConfirmBody =>
      'รายการและผลเช็กในหน้านี้จะหายไป ถ้ากลับมาต้องนำเข้าไฟล์และเช็กใหม่ ไฟล์ในเครื่องของคุณไม่ถูกแตะต้อง';

  @override
  String get leavePageButton => 'ออกจากหน้านี้';

  @override
  String get privacyNote =>
      'ไฟล์และรูปถูกอ่านในเบราว์เซอร์ของคุณ ระบบส่งเฉพาะรหัสขนส่งและเลขพัสดุไปเช็กสถานะ';

  @override
  String readingFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'กำลังอ่าน $count ไฟล์…',
    );
    return '$_temp0';
  }

  @override
  String fileUnsupported(String fileName) {
    return '$fileName: รองรับเฉพาะไฟล์ .pdf .xlsx .jpg .png และ .webp';
  }

  @override
  String fileTooLarge(String fileName, int limitMb) {
    return '$fileName: ไฟล์ใหญ่เกิน $limitMb MB';
  }

  @override
  String fileReadFailed(String fileName) {
    return '$fileName: อ่านไฟล์ไม่ได้';
  }

  @override
  String pdfPasswordProtected(String fileName) {
    return '$fileName: PDF ติดรหัสผ่าน บันทึกใหม่โดยไม่ใส่รหัสผ่านก่อน';
  }

  @override
  String pdfUnreadable(String fileName) {
    return '$fileName: เปิด PDF ไม่ได้';
  }

  @override
  String pdfNoText(String fileName) {
    return '$fileName: ไม่พบข้อความที่อ่านได้ ถ้าเป็นภาพสแกน ลองสแกนหรือถ่ายรูปใหม่ให้ชัดขึ้น';
  }

  @override
  String pdfPageNoText(String fileName, int page) {
    return '$fileName หน้า $page: ไม่พบข้อความที่อ่านได้';
  }

  @override
  String pdfPageUnreadable(String fileName, int page) {
    return '$fileName หน้า $page: อ่านหน้านี้ไม่ได้';
  }

  @override
  String pdfNoTrackingNumbers(String fileName) {
    return '$fileName: ไม่พบเลขพัสดุที่รองรับ';
  }

  @override
  String xlsxUnreadable(String fileName) {
    return '$fileName: เปิดไฟล์ Excel ไม่ได้ (รองรับ .xlsx)';
  }

  @override
  String xlsxNoSheets(String fileName) {
    return '$fileName: ไม่มีชีตที่มีข้อมูล';
  }

  @override
  String skippedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ข้ามรายการที่ไม่ใช่พัสดุ $count แถว',
    );
    return '$_temp0';
  }

  @override
  String sourcePdfLabel(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages หน้า',
    );
    return 'PDF · $_temp0';
  }

  @override
  String sourceExcelLabel(String sheet) {
    return 'Excel · ชีต $sheet';
  }

  @override
  String get removeSourceTooltip => 'นำบิลนี้ออก';

  @override
  String get summaryTotal => 'ทั้งหมด';

  @override
  String get summaryDelivered => 'ส่งถึงแล้ว';

  @override
  String get summaryInTransit => 'กำลังส่ง';

  @override
  String get summaryNeedsAttention => 'ต้องตรวจ';

  @override
  String get summaryNotChecked => 'ยังไม่เช็ก';

  @override
  String get excelMappingTitle => 'ตั้งค่าคอลัมน์';

  @override
  String get excelSheetLabel => 'ชีต';

  @override
  String get excelHeaderRowLabel => 'แถวหัวตาราง';

  @override
  String get excelNoHeaderRow => 'ไม่มีหัวตาราง';

  @override
  String excelRowNumber(int row) {
    return 'แถว $row';
  }

  @override
  String get excelTrackingColumnLabel => 'คอลัมน์เลขพัสดุ';

  @override
  String get excelCarrierColumnLabel => 'คอลัมน์ขนส่ง';

  @override
  String get excelNoCarrierColumn => 'ไม่มีคอลัมน์ขนส่ง';

  @override
  String get excelNameColumnLabel => 'คอลัมน์ชื่อผู้รับ';

  @override
  String get excelNoNameColumn => 'ไม่มีคอลัมน์ชื่อ';

  @override
  String get excelNoColumnSelected => 'ยังไม่ได้เลือก';

  @override
  String get excelDefaultCarrierLabel => 'ขนส่งสำหรับทั้งไฟล์';

  @override
  String get excelDefaultCarrierNone => 'เดาจากรูปแบบเลข';

  @override
  String excelColumnOption(String column, String header) {
    return '$column: $header';
  }

  @override
  String get excelChooseTrackingColumn =>
      'เลือกคอลัมน์เลขพัสดุเพื่อเริ่มอ่านรายการ';

  @override
  String get sectionBills => 'บิลที่นำเข้า';

  @override
  String get sectionParcels => 'รายการพัสดุ';

  @override
  String checkAllButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'เช็กสถานะทั้งหมด ($count)',
    );
    return '$_temp0';
  }

  @override
  String retryFailedButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'เช็กซ้ำเฉพาะที่ไม่สำเร็จ ($count)',
    );
    return '$_temp0';
  }

  @override
  String get downloadExcelButton => 'ดาวน์โหลด Excel';

  @override
  String checkingProgress(int done, int total) {
    return 'กำลังเช็ก $done/$total';
  }

  @override
  String checkFinished(int done, int total) {
    return 'เช็กแล้ว $done/$total';
  }

  @override
  String waitingNotice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'อีก $count เลขกำลังรอข้อมูลจากขนส่ง ระบบจะอัปเดตให้เอง ไม่ต้องกดซ้ำ เปิดหน้านี้ค้างไว้ได้เลย',
    );
    return '$_temp0';
  }

  @override
  String get nothingToCheck =>
      'ไม่มีรายการที่พร้อมเช็ก แก้รายการที่ต้องตรวจก่อน';

  @override
  String get trackingNotConfiguredBanner =>
      'ยังไม่ได้ตั้งค่าบริการติดตาม คุณยังนำเข้า ตรวจรายการ ส่งออก Excel และเปิดเว็บขนส่งได้ตามปกติ';

  @override
  String trackingPartiallyConfigured(String carriers) {
    return '$carriers ยังเช็กในเว็บนี้ไม่ได้ กด “เปิดเว็บขนส่ง” ในแต่ละรายการ ระบบเปิดเว็บขนส่งพร้อมเลขพัสดุให้';
  }

  @override
  String get serviceInfoFailed =>
      'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ ยังนำเข้าและส่งออกไฟล์ได้';

  @override
  String get retryButton => 'ลองอีกครั้ง';

  @override
  String get blockingQuotaExceeded =>
      'เกินโควตาการเช็กของวันนี้ รายการที่เช็กแล้วยังแสดงอยู่ รายการที่เหลือกด “เปิดเว็บขนส่ง” หรือเช็กอีกครั้งวันถัดไป';

  @override
  String get blockingCreditsRequired =>
      'เครดิตไม่พอ รายการที่เช็กแล้วยังแสดงอยู่ เลขที่เหลือให้เติมเครดิตที่หน้าสมาชิกแล้วกด “เช็กเลย” อีกครั้ง หรือกด “เปิดเว็บขนส่ง”';

  @override
  String get blockingRateLimited => 'ส่งคำขอถี่เกินไป รอสักครู่แล้วกดเช็กซ้ำ';

  @override
  String get blockingServiceUnavailable =>
      'บริการติดตามขัดข้องชั่วคราว กดเช็กซ้ำเฉพาะที่ไม่สำเร็จได้ภายหลัง';

  @override
  String get blockingNetwork =>
      'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ ตรวจอินเทอร์เน็ตแล้วลองอีกครั้ง';

  @override
  String meteredSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ขนส่งเอกชน $count เลข',
    );
    return '$_temp0';
  }

  @override
  String meteredSectionTitlePaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ยังไม่ได้เช็ก $count เลข',
    );
    return '$_temp0';
  }

  @override
  String get meteredSectionBody =>
      'กด “เปิดเว็บขนส่ง” ที่รายการไหนก็ได้ ระบบเปิดเว็บขนส่งพร้อมเลขพัสดุให้ฟรี หรือเช็กในเว็บนี้ได้วันละจำนวนจำกัด เพราะบริการติดตามของขนส่งเอกชนคิดค่าใช้จ่ายต่อเลข';

  @override
  String get meteredSectionBodyCredits =>
      'กด “เปิดเว็บขนส่ง” ที่รายการไหนก็ได้ ระบบเปิดเว็บขนส่งพร้อมเลขพัสดุให้ฟรี หรือเช็กในเว็บนี้ด้วยเครดิตสมาชิก 1 เครดิตต่อ 1 เลข เพราะบริการติดตามของขนส่งเอกชนคิดค่าใช้จ่ายต่อเลข';

  @override
  String meteredSectionBodyPaid(int days) {
    return 'กด “เช็กเลย” เพื่อเช็กสถานะด้วยเครดิตสมาชิก 1 เครดิตต่อ 1 เลข ทุกขนส่งรวมไปรษณีย์ไทย เลขที่คุณเคยเช็กแล้วเช็กซ้ำฟรี $days วัน เลขที่เช็กไม่สำเร็จได้เครดิตคืน หรือกด “เปิดเว็บขนส่ง” ที่รายการไหนก็ได้เพื่อดูบนเว็บขนส่งฟรี';
  }

  @override
  String meteredAvailableToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'วันนี้เช็กฟรีได้อีก $count เลข',
    );
    return '$_temp0';
  }

  @override
  String get meteredUsedUp =>
      'วันนี้ใช้โควตาเช็กฟรีครบแล้ว ยังกด “เปิดเว็บขนส่ง” ได้ตามปกติ';

  @override
  String checkMeteredButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'เช็กเลย $count เลข',
    );
    return '$_temp0';
  }

  @override
  String checkMeteredCreditsButton(int count, int credits) {
    String _temp0 = intl.Intl.pluralLogic(
      credits,
      locale: localeName,
      other: 'เช็กเลย $count เลข · ไม่เกิน $credits เครดิต',
    );
    return '$_temp0';
  }

  @override
  String get checkMeteredFreeButton => 'เช็กซ้ำเลขเดิมฟรี';

  @override
  String get checkInSiteButton => 'เช็กเลย';

  @override
  String get checkInSiteCreditButton => 'เช็กเลย · 1 เครดิต';

  @override
  String checkInSiteHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ใช้โควตาฟรี 1 เลข วันนี้เหลือ $count เลข',
    );
    return '$_temp0';
  }

  @override
  String get detailNotCheckedMetered =>
      'ยังไม่ได้เช็กสถานะ กด “เปิดเว็บขนส่ง” หรือ “เช็กเลย”';

  @override
  String get detailNotCheckedLinkOnly =>
      'เว็บนี้ยังเช็กขนส่งนี้ไม่ได้ กด “เปิดเว็บขนส่ง” เพื่อดูสถานะบนเว็บขนส่ง';

  @override
  String quotaInfo(int used, int limit) {
    return 'ใช้โควตาวันนี้ $used/$limit';
  }

  @override
  String get searchHint => 'ค้นหาเลขพัสดุหรือชื่อผู้รับ';

  @override
  String get searchClear => 'ล้างคำค้น';

  @override
  String get filterAllBills => 'ทุกบิล';

  @override
  String get filterAllCarriers => 'ทุกขนส่ง';

  @override
  String get viewGroupedByBill => 'แยกตามบิล';

  @override
  String get viewAllInOne => 'ลิสต์รวม';

  @override
  String get noResultsForFilter => 'ไม่มีรายการที่ตรงกับตัวกรอง';

  @override
  String get clearFilters => 'ล้างตัวกรอง';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count รายการ',
    );
    return '$_temp0';
  }

  @override
  String get columnTrackingNumber => 'เลขพัสดุ';

  @override
  String get columnCarrier => 'ขนส่ง';

  @override
  String get columnStatus => 'สถานะ';

  @override
  String get columnEventTime => 'เวลาเหตุการณ์';

  @override
  String get columnCheckedAt => 'เวลาที่เช็ก';

  @override
  String get columnSource => 'ที่มา';

  @override
  String get columnNo => 'ลำดับ';

  @override
  String get columnRecipient => 'ชื่อผู้รับ';

  @override
  String get carrierFlash => 'Flash Express';

  @override
  String get carrierThailandPost => 'ไปรษณีย์ไทย';

  @override
  String get carrierKex => 'KEX Express (Kerry)';

  @override
  String get carrierJt => 'J&T Express';

  @override
  String get carrierSpx => 'Shopee Express (SPX)';

  @override
  String get carrierLex => 'Lazada Express (LEX)';

  @override
  String get carrierNinjaVan => 'Ninja Van';

  @override
  String get carrierBest => 'BEST Express';

  @override
  String get carrierNim => 'Nim Express';

  @override
  String get carrierOther => 'ให้ระบบหาขนส่ง';

  @override
  String carrierOtherWithLabel(String label) {
    return '$label (ให้ระบบหาขนส่ง)';
  }

  @override
  String get statusInfoReceived => 'รับข้อมูลพัสดุแล้ว';

  @override
  String get statusInTransit => 'กำลังขนส่ง';

  @override
  String get statusOutForDelivery => 'กำลังนำจ่าย';

  @override
  String get statusAwaitingPickup => 'รอรับที่จุดบริการ';

  @override
  String get statusDelivered => 'ส่งถึงแล้ว';

  @override
  String get statusDeliveryFailed => 'นำจ่ายไม่สำเร็จ';

  @override
  String get statusReturning => 'กำลังตีกลับ';

  @override
  String get statusException => 'มีปัญหา';

  @override
  String get statusExpired => 'ข้อมูลหมดอายุ';

  @override
  String get statusNotFound => 'ไม่พบข้อมูล';

  @override
  String get statusUnknown => 'ไม่ทราบสถานะ';

  @override
  String get statusNotChecked => 'ยังไม่ได้เช็ก';

  @override
  String get statusChecking => 'กำลังเช็ก';

  @override
  String get statusWaiting => 'กำลังรอข้อมูล';

  @override
  String get statusNoDataYet => 'ยังไม่มีข้อมูล';

  @override
  String get waitingDetail => 'ระบบจะอัปเดตแถวนี้ให้เอง ไม่ต้องกดซ้ำ';

  @override
  String get waitingDetailLong =>
      'ระบบยังไม่ได้ข้อมูลของเลขนี้ จะถามซ้ำให้เองทุกครึ่งนาที นานไม่เกิน 10 นาที เปิดหน้านี้ค้างไว้ หรือกด “เปิดเว็บขนส่ง” เพื่อดูสถานะตอนนี้ได้เลย';

  @override
  String get statusCheckFailed => 'เช็กไม่สำเร็จ';

  @override
  String get statusNeedsReview => 'ต้องตรวจ';

  @override
  String get errorInvalidNumber => 'รูปแบบเลขพัสดุไม่ถูกต้อง';

  @override
  String get errorUnsupportedCarrier => 'ขนส่งนี้ยังไม่รองรับ';

  @override
  String get errorCarrierNotDetected =>
      'ระบบหาขนส่งของเลขนี้ไม่เจอ เลือกขนส่งให้แถวนี้แล้วเช็กอีกครั้ง';

  @override
  String get errorNotConfigured => 'ยังไม่ได้ตั้งค่าบริการติดตาม';

  @override
  String get errorQuotaExceeded => 'เกินโควตาวันนี้';

  @override
  String get errorCreditsRequired => 'เครดิตไม่พอ เติมเครดิตแล้วเช็กอีกครั้ง';

  @override
  String get errorProviderUnavailable => 'บริการติดตามขัดข้อง';

  @override
  String get errorProviderRejected => 'ผู้ให้บริการไม่รับเลขนี้';

  @override
  String get errorProviderRateLimited =>
      'ผู้ให้บริการจำกัดความถี่ ลองใหม่อีกครั้ง';

  @override
  String get errorProviderPending =>
      'ระบบยังไม่ได้ข้อมูลเลขนี้ ไม่หักเครดิต กด “เปิดเว็บขนส่ง” เพื่อดูสถานะตอนนี้';

  @override
  String get errorTimeout => 'หมดเวลารอผล';

  @override
  String get errorNetwork => 'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้';

  @override
  String get errorRateLimited => 'ส่งคำขอถี่เกินไป';

  @override
  String get errorUnknown => 'เกิดข้อผิดพลาด';

  @override
  String get issueInvalidNumber => 'รูปแบบเลขไม่ตรงกับขนส่งที่เลือก';

  @override
  String issueCarrierMismatch(String label) {
    return 'ป้ายขนส่งในไฟล์ ($label) ไม่ตรงกับรูปแบบเลข';
  }

  @override
  String get issuePrecisionLost =>
      'Excel ปัดตัวเลขจนข้อมูลหาย ตรวจเลขกับต้นฉบับแล้วแก้ไข';

  @override
  String get issueLeadingZerosMaybeLost =>
      'เลขอาจหายศูนย์ข้างหน้า ตรวจกับต้นฉบับ';

  @override
  String get issueLeadingZerosRestored =>
      'กู้เลขศูนย์ข้างหน้าจากรูปแบบเซลล์แล้ว';

  @override
  String issueDuplicate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'เลขนี้อยู่ใน $count แถว เช็กครั้งเดียว',
    );
    return '$_temp0';
  }

  @override
  String originPdfPage(int page) {
    return 'หน้า $page';
  }

  @override
  String originExcelRow(int row) {
    return 'แถว $row';
  }

  @override
  String get editEntryTitle => 'แก้ไขรายการ';

  @override
  String get editTrackingNumberLabel => 'เลขพัสดุ';

  @override
  String get editCarrierLabel => 'ขนส่ง';

  @override
  String get saveButton => 'บันทึก';

  @override
  String get cancelButton => 'ยกเลิก';

  @override
  String get editButton => 'แก้ไข';

  @override
  String get removeEntryConfirmTitle => 'ลบรายการนี้?';

  @override
  String removeEntryConfirmBody(String trackingNumber) {
    return '$trackingNumber จะไม่ถูกเช็กและไม่อยู่ในรายการส่งออกจาก PDF';
  }

  @override
  String get removeButton => 'ลบ';

  @override
  String get trackingNumberRequired => 'กรอกเลขพัสดุ';

  @override
  String get detailTitle => 'รายละเอียดพัสดุ';

  @override
  String get detailSource => 'ที่มา';

  @override
  String detailRecipient(String name) {
    return 'ผู้รับ: $name';
  }

  @override
  String get detailCurrentStatus => 'สถานะปัจจุบัน';

  @override
  String get detailTimeline => 'ลำดับเหตุการณ์';

  @override
  String get detailOnlyLatest => 'ขนส่งส่งมาเฉพาะเหตุการณ์ล่าสุด';

  @override
  String get detailNoEvents => 'ยังไม่มีเหตุการณ์จากขนส่ง';

  @override
  String get detailNotCheckedYet =>
      'ยังไม่ได้เช็กสถานะ กด “เช็กสถานะทั้งหมด” เพื่อดูผล';

  @override
  String detailCheckedAt(String time) {
    return 'เช็กเมื่อ $time';
  }

  @override
  String get detailFromCache => 'ผลจากแคช';

  @override
  String detailStatusFromCarrier(String text) {
    return 'ข้อความจากขนส่ง: $text';
  }

  @override
  String get openCarrierWebsite => 'เปิดเว็บขนส่ง';

  @override
  String get openOfficialSearch => 'เปิดหน้าค้นหาทางการ';

  @override
  String get copyTrackingNumber => 'คัดลอกเลข';

  @override
  String copiedTrackingNumber(String trackingNumber) {
    return 'คัดลอก $trackingNumber แล้ว';
  }

  @override
  String get closeButton => 'ปิด';

  @override
  String get noDirectLinkHint =>
      'ขนส่งนี้ไม่มีลิงก์ตรง คัดลอกเลขแล้ววางในหน้าค้นหาทางการ';

  @override
  String get carrierLinksUnavailable =>
      'ยังไม่รู้ว่าเลขนี้เป็นของขนส่งเจ้าไหน คัดลอกเลขไปค้นในเว็บขนส่งได้';

  @override
  String get noEntriesTitle => 'ยังไม่มีเลขพัสดุ';

  @override
  String get noEntriesBody =>
      'ตรวจข้อความแจ้งเตือนของแต่ละไฟล์ หรือดูวิธีแก้ในคู่มือ';

  @override
  String get exportFailed => 'สร้างไฟล์ Excel ไม่สำเร็จ';

  @override
  String exportReady(String fileName) {
    return 'ดาวน์โหลด $fileName แล้ว';
  }

  @override
  String get exportColumnNo => 'ลำดับ';

  @override
  String get exportColumnBill => 'บิล';

  @override
  String get exportColumnPage => 'หน้า';

  @override
  String get exportColumnBillLabel => 'ป้ายขนส่งในบิล';

  @override
  String get exportColumnStatus => 'สถานะ';

  @override
  String get exportColumnDetail => 'รายละเอียด';

  @override
  String get exportColumnEventTime => 'เวลาเหตุการณ์ล่าสุด';

  @override
  String get exportColumnCheckedAt => 'เวลาที่เช็ก';

  @override
  String get exportColumnNote => 'หมายเหตุ';

  @override
  String exportEditedNumber(String trackingNumber) {
    return 'แก้เลขเป็น $trackingNumber';
  }

  @override
  String get exportRemovedRow => 'ไม่ถูกเช็ก (ลบออกจากรายการ)';

  @override
  String get loading => 'กำลังโหลด…';

  @override
  String get noValue => '—';

  @override
  String get sourceImageLabel => 'รูปภาพ';

  @override
  String get sourceManualTitle => 'เลขที่พิมพ์เอง';

  @override
  String get sourceManualLabel => 'พิมพ์เอง';

  @override
  String get typedNumberTitle => 'เช็กเลขพัสดุ ไม่ต้องรู้ว่าขนส่งไหน';

  @override
  String get typedNumberHelp =>
      'พิมพ์หรือวางเลขพัสดุ ถ้ารู้ขนส่งเลือกได้เลย ถ้าไม่รู้ระบบจะดูจากรูปแบบเลขหรือให้บริการติดตามหาให้ ใส่หลายเลขได้โดยคั่นด้วยจุลภาค';

  @override
  String get typedNumberHint => 'เช่น EF123456789TH';

  @override
  String get typedNumberButton => 'ค้นหา';

  @override
  String get typedNumberEmpty => 'พิมพ์เลขพัสดุก่อน';

  @override
  String typedNumberInvalid(String numbers) {
    return '$numbers ไม่ใช่รูปแบบเลขพัสดุ (ตัวอักษรอังกฤษและตัวเลข 8–30 ตัว)';
  }

  @override
  String get chooseCarrierButton => 'เลือกขนส่ง';

  @override
  String get carrierChoiceTitle => 'เลือกขนส่งของเลขนี้';

  @override
  String get carrierChoiceUnknown =>
      'ระบบยังไม่รู้ว่าเลขนี้เป็นของขนส่งไหน เลือกขนส่งแล้วเราจะเช็กให้ใหม่';

  @override
  String carrierChoiceNotFound(String carrier) {
    return '$carrier ไม่พบเลขนี้ ถ้าเป็นของขนส่งอื่น เลือกใหม่ได้เลย';
  }

  @override
  String carrierChoiceNoData(String carrier) {
    return 'ระบบยังไม่ได้ข้อมูลเลขนี้จาก $carrier ถ้าเป็นของขนส่งอื่น เลือกใหม่ได้เลย';
  }

  @override
  String get carrierChoiceNone =>
      'ไม่มีขนส่งที่รับรูปแบบเลขนี้ ลองแก้เลขให้ถูกก่อน';

  @override
  String typedNumberInvalidForCarrier(String numbers, String carrier) {
    return '$numbers ไม่ใช่รูปแบบเลขของ $carrier';
  }

  @override
  String get carrierLinksTitle => 'ดูต่อที่เว็บขนส่ง';

  @override
  String carrierLinksDirectHint(String carrier) {
    return 'เปิดหน้าติดตามของ $carrier พร้อมใส่เลขนี้ให้แล้ว';
  }

  @override
  String detailEventCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count เหตุการณ์',
    );
    return '$_temp0';
  }

  @override
  String typedNumbersAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'เพิ่ม $count เลขในรายการแล้ว',
      zero: 'เลขเหล่านี้อยู่ในรายการแล้ว',
    );
    return '$_temp0';
  }

  @override
  String sourceOcrPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'อ่านจากภาพ $count หน้า',
    );
    return '$_temp0';
  }

  @override
  String duplicatesSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ข้ามเลขที่ซ้ำกับรูปก่อนหน้า $count รายการ',
    );
    return '$_temp0';
  }

  @override
  String get issuePhotoUncertain =>
      'อ่านจากรูป ตัวอักษรบางตัวอาจผิด เช่น O กับ 0 หรือ S กับ 5 เทียบกับรูปก่อนเช็ก';

  @override
  String get photoSnippetLabel => 'ภาพจากบิล';

  @override
  String get photoSnippetHint =>
      'ตัวที่ขีดเส้นใต้เป็นตัวที่มักอ่านสลับกัน เช่น O/0, S/5, B/8, I/1';

  @override
  String get takePhotoButton => 'ถ่ายรูปบิล';

  @override
  String imageUnreadable(String fileName) {
    return '$fileName: เปิดรูปนี้ไม่ได้ ลองบันทึกเป็น .jpg หรือ .png แล้วเลือกใหม่';
  }

  @override
  String imageNoText(String fileName) {
    return '$fileName: ไม่พบข้อความในรูป ลองถ่ายใหม่ให้ตรง สว่าง และไม่มีเงา';
  }

  @override
  String imageNoTrackingNumbers(String fileName) {
    return '$fileName: อ่านรูปได้แต่ไม่พบเลขพัสดุ ลองถ่ายใกล้ขึ้นให้ตัวเลขชัด หรือดูวิธีถ่ายในคู่มือ';
  }

  @override
  String ocrUnavailable(String fileName) {
    return '$fileName: โหลดตัวอ่านข้อความจากรูปไม่สำเร็จ ลองโหลดหน้าใหม่แล้วเลือกไฟล์อีกครั้ง';
  }

  @override
  String ocrPageLimit(String fileName, int page) {
    return '$fileName: อ่านหน้าที่เป็นภาพได้สูงสุด $page หน้าต่อไฟล์ หน้าที่เหลือไม่ได้อ่าน แยกไฟล์แล้วเพิ่มใหม่';
  }

  @override
  String meteredCreditsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ใช้เครดิตสมาชิกอยู่ เหลือ $count เครดิต',
    );
    return '$_temp0';
  }

  @override
  String get meteredCreditsOnly =>
      'การเช็กขนส่งเอกชนในเว็บนี้ใช้เครดิตสมาชิก ยังกด “เปิดเว็บขนส่ง” ได้ฟรีเหมือนเดิม';

  @override
  String get meteredCreditsOnlyPaid =>
      'การเช็กสถานะในเว็บนี้ใช้เครดิตสมาชิก ยังกด “เปิดเว็บขนส่ง” ได้ฟรีเหมือนเดิม';

  @override
  String meteredRecheckOnly(int days) {
    return 'เครดิตหมดแล้ว เลขที่คุณเคยเช็กภายใน $days วันยังเช็กซ้ำได้ฟรี เลขใหม่ต้องเติมเครดิตก่อน';
  }

  @override
  String checkInSiteRecheckHint(int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'เหลือ $count เครดิต ถ้าเคยเช็กเลขนี้ภายใน $days วัน ไม่หักซ้ำ',
    );
    return '$_temp0';
  }

  @override
  String get meteredSignInButton => 'เข้าสู่ระบบเพื่อใช้เครดิต';

  @override
  String get meteredTopUpButton => 'เติมเครดิต';

  @override
  String get meteredAccountNewTab => 'เปิดในแท็บใหม่ รายการในหน้านี้ยังอยู่ครบ';

  @override
  String checkInSiteCreditHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'เหลือ $count เครดิต',
    );
    return '$_temp0';
  }

  @override
  String pageRange(String from, String to, String total) {
    return 'แสดง $from–$to จาก $total รายการ';
  }

  @override
  String get pagePrevious => 'หน้าก่อนหน้า';

  @override
  String get pageNext => 'หน้าถัดไป';

  @override
  String pageNumber(int page) {
    return 'หน้า $page';
  }

  @override
  String get backToTop => 'ขึ้นบนสุด';

  @override
  String billAlreadyAdded(String fileName) {
    return '“$fileName” ใส่ไปแล้ว ระบบจึงไม่เพิ่มซ้ำ ถ้าต้องการอ่านใหม่ ให้ลบบิลเดิมออกก่อน';
  }

  @override
  String billSameAsAdded(String fileName, String addedName) {
    return '“$fileName” เป็นบิลเดียวกับ “$addedName” ที่ใส่ไปแล้ว ระบบจึงไม่เพิ่มซ้ำ';
  }
}
