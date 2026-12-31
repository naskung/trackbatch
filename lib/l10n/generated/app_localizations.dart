import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_th.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('th'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In th, this message translates to:
  /// **'เช็กยกบิล'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In th, this message translates to:
  /// **'หน้าแรก'**
  String get navHome;

  /// No description provided for @navNearby.
  ///
  /// In th, this message translates to:
  /// **'ขนส่งใกล้ฉัน'**
  String get navNearby;

  /// No description provided for @navGuide.
  ///
  /// In th, this message translates to:
  /// **'คู่มือ'**
  String get navGuide;

  /// No description provided for @navArticles.
  ///
  /// In th, this message translates to:
  /// **'บทความ'**
  String get navArticles;

  /// No description provided for @navPrivacy.
  ///
  /// In th, this message translates to:
  /// **'ความเป็นส่วนตัว'**
  String get navPrivacy;

  /// No description provided for @navTerms.
  ///
  /// In th, this message translates to:
  /// **'ข้อตกลงและการคืนเงิน'**
  String get navTerms;

  /// No description provided for @languageLabel.
  ///
  /// In th, this message translates to:
  /// **'ภาษา'**
  String get languageLabel;

  /// No description provided for @navStart.
  ///
  /// In th, this message translates to:
  /// **'เริ่มเช็กพัสดุ'**
  String get navStart;

  /// No description provided for @navAccount.
  ///
  /// In th, this message translates to:
  /// **'บัญชีของฉัน'**
  String get navAccount;

  /// No description provided for @navSignIn.
  ///
  /// In th, this message translates to:
  /// **'เข้าสู่ระบบ'**
  String get navSignIn;

  /// Tooltip of the signed-in account menu button in the header.
  ///
  /// In th, this message translates to:
  /// **'เมนูบัญชี'**
  String get accountMenuTooltip;

  /// Label above the credit balance in the header account menu, same as the site's account.balance.
  ///
  /// In th, this message translates to:
  /// **'เครดิตคงเหลือ'**
  String get accountMenuBalance;

  /// Credit balance in the header account menu; credits is already formatted with digit grouping.
  ///
  /// In th, this message translates to:
  /// **'{credits} เครดิต'**
  String accountMenuCredits(String credits);

  /// How many private-carrier numbers the balance covers; same wording as the site's account.checkable.
  ///
  /// In th, this message translates to:
  /// **'เช็กขนส่งเอกชนได้อีก {credits} เลข'**
  String accountMenuCheckable(String credits);

  /// How many numbers the balance covers when every carrier costs credits; same wording as the site's account.checkable_paid.
  ///
  /// In th, this message translates to:
  /// **'เช็กพัสดุได้อีก {credits} เลข'**
  String accountMenuCheckablePaid(String credits);

  /// Warning in the header account menu when the member has no credits; same as the site's account.warn_empty.
  ///
  /// In th, this message translates to:
  /// **'เครดิตหมดแล้ว ตอนนี้เช็กขนส่งเอกชนในเว็บได้เฉพาะโควตาฟรีรายวัน เติมเครดิตเพื่อเช็กต่อ'**
  String get accountWarnEmpty;

  /// Warning in the header account menu when the member has no credits and the site has no free private-carrier quota; same as the site's account.warn_empty_credits.
  ///
  /// In th, this message translates to:
  /// **'เครดิตหมดแล้ว เติมเครดิตเพื่อเช็กขนส่งเอกชนในเว็บต่อ หรือกด “เปิดเว็บขนส่ง” ได้ฟรี'**
  String get accountWarnEmptyCredits;

  /// Warning in the header account menu when the member has no credits and every carrier costs credits; same as the site's account.warn_empty_paid.
  ///
  /// In th, this message translates to:
  /// **'เครดิตหมดแล้ว เติมเครดิตเพื่อเช็กสถานะในเว็บต่อ หรือกด “เปิดเว็บขนส่ง” ได้ฟรี'**
  String get accountWarnEmptyPaid;

  /// Warning when 20 or fewer credits are left; same as the site's account.warn_low.
  ///
  /// In th, this message translates to:
  /// **'เครดิตใกล้หมด เหลือเช็กได้อีก {credits} เลข'**
  String accountWarnLow(String credits);

  /// Warning when credits expire within 14 days; same as the site's account.warn_expiring.
  ///
  /// In th, this message translates to:
  /// **'{credits} เครดิตจะหมดอายุวันที่ {date} ใช้ให้ทันก่อนวันนั้น'**
  String accountWarnExpiring(String credits, String date);

  /// Count of transfer reports the team has not reviewed yet; same as the site's account.menu_pending.
  ///
  /// In th, this message translates to:
  /// **'รอตรวจยอดโอน {count} รายการ'**
  String accountMenuPending(String count);

  /// Header account menu item that opens the top-up section of the account page.
  ///
  /// In th, this message translates to:
  /// **'เติมเครดิต'**
  String get accountMenuTopUp;

  /// Header account menu item that opens the transfer report form on the account page.
  ///
  /// In th, this message translates to:
  /// **'แจ้งโอนเงิน'**
  String get accountMenuTransfer;

  /// Header account menu item that signs the member out.
  ///
  /// In th, this message translates to:
  /// **'ออกจากระบบ'**
  String get accountMenuSignOut;

  /// No description provided for @footerFree.
  ///
  /// In th, this message translates to:
  /// **'ใช้ฟรีตามโควตารายวัน ไม่ต้องสมัครสมาชิก'**
  String get footerFree;

  /// Footer line when every carrier costs credits; same as the site's footer.free_paid.
  ///
  /// In th, this message translates to:
  /// **'อ่านบิลและส่งออก Excel ได้ฟรี เช็กสถานะในเว็บใช้เครดิตสมาชิก'**
  String get footerFreePaid;

  /// No description provided for @footerSupport.
  ///
  /// In th, this message translates to:
  /// **'ติดต่อ support'**
  String get footerSupport;

  /// Support hours in the footer, same wording as the site footer.
  ///
  /// In th, this message translates to:
  /// **'เวลา {hours} {days}'**
  String footerSupportHours(String hours, String days);

  /// No description provided for @supportDaysMonSat.
  ///
  /// In th, this message translates to:
  /// **'วันจันทร์–เสาร์'**
  String get supportDaysMonSat;

  /// No description provided for @supportDaysMonFri.
  ///
  /// In th, this message translates to:
  /// **'วันจันทร์–ศุกร์'**
  String get supportDaysMonFri;

  /// No description provided for @supportDaysEveryday.
  ///
  /// In th, this message translates to:
  /// **'ทุกวัน'**
  String get supportDaysEveryday;

  /// No description provided for @footerOnline.
  ///
  /// In th, this message translates to:
  /// **'ออนไลน์ตอนนี้ {count} คน'**
  String footerOnline(int count);

  /// No description provided for @footerVisitors.
  ///
  /// In th, this message translates to:
  /// **'ผู้เข้าชมทั้งหมด {count} คน'**
  String footerVisitors(int count);

  /// Small version line in the footer, same wording as footer.version on the site pages.
  ///
  /// In th, this message translates to:
  /// **'เวอร์ชัน {version}'**
  String footerVersion(String version);

  /// No description provided for @footerCookies.
  ///
  /// In th, this message translates to:
  /// **'ตั้งค่าคุกกี้'**
  String get footerCookies;

  /// No description provided for @consentLabel.
  ///
  /// In th, this message translates to:
  /// **'การยินยอมใช้คุกกี้'**
  String get consentLabel;

  /// No description provided for @consentBody.
  ///
  /// In th, this message translates to:
  /// **'เว็บนี้ใช้คุกกี้และพื้นที่จัดเก็บในเบราว์เซอร์เพื่อจำภาษาที่คุณเลือก และนับว่ามีคนใหม่กับคนที่เคยมาแล้วกี่คน ถ้าไม่ยอมรับ ยังใช้งานเว็บได้ทุกอย่าง แต่เว็บจะจำภาษาไว้แค่จนกว่าจะปิดเบราว์เซอร์'**
  String get consentBody;

  /// Cookie bar text when Google ads are on; must match consent.body_ads on the site pages.
  ///
  /// In th, this message translates to:
  /// **'เว็บนี้ใช้คุกกี้เพื่อจำภาษาที่คุณเลือก นับว่ามีคนใหม่กับคนที่เคยมาแล้วกี่คน และให้ Google แสดงโฆษณาในหน้าเว็บ ถ้าไม่ยอมรับ ยังใช้งานเว็บได้ทุกอย่าง แต่จะไม่มีโฆษณาของ Google และเว็บจะจำภาษาไว้แค่จนกว่าจะปิดเบราว์เซอร์'**
  String get consentBodyAds;

  /// No description provided for @consentMore.
  ///
  /// In th, this message translates to:
  /// **'อ่านรายละเอียด'**
  String get consentMore;

  /// No description provided for @consentAccept.
  ///
  /// In th, this message translates to:
  /// **'ยอมรับ'**
  String get consentAccept;

  /// No description provided for @consentDecline.
  ///
  /// In th, this message translates to:
  /// **'ไม่ยอมรับ'**
  String get consentDecline;

  /// No description provided for @chatTitle.
  ///
  /// In th, this message translates to:
  /// **'แชทกับทีมงาน'**
  String get chatTitle;

  /// No description provided for @chatOpen.
  ///
  /// In th, this message translates to:
  /// **'แชทกับเรา'**
  String get chatOpen;

  /// No description provided for @chatClose.
  ///
  /// In th, this message translates to:
  /// **'ปิดแชท'**
  String get chatClose;

  /// Must match chat.note on the site pages.
  ///
  /// In th, this message translates to:
  /// **'พิมพ์คำถามได้เลย ทีมงานจะตอบในช่องนี้ อย่าส่งชื่อ ที่อยู่ เบอร์โทร หรือเลขพัสดุของลูกค้าในแชท'**
  String get chatNote;

  /// No description provided for @chatHours.
  ///
  /// In th, this message translates to:
  /// **'ทีมงานตอบ{days} เวลา {hours}'**
  String chatHours(String days, String hours);

  /// No description provided for @chatYou.
  ///
  /// In th, this message translates to:
  /// **'คุณ'**
  String get chatYou;

  /// No description provided for @chatTeam.
  ///
  /// In th, this message translates to:
  /// **'ทีมงาน'**
  String get chatTeam;

  /// No description provided for @chatUnread.
  ///
  /// In th, this message translates to:
  /// **'มีข้อความใหม่จากทีมงาน'**
  String get chatUnread;

  /// No description provided for @chatErrorSend.
  ///
  /// In th, this message translates to:
  /// **'ส่งข้อความไม่สำเร็จ ลองใหม่อีกครั้ง'**
  String get chatErrorSend;

  /// No description provided for @chatErrorLimit.
  ///
  /// In th, this message translates to:
  /// **'ส่งถี่เกินไป รอสักครู่แล้วส่งใหม่'**
  String get chatErrorLimit;

  /// No description provided for @chatErrorLong.
  ///
  /// In th, this message translates to:
  /// **'ข้อความยาวได้ไม่เกิน 1,000 ตัวอักษร'**
  String get chatErrorLong;

  /// No description provided for @chatErrorClosed.
  ///
  /// In th, this message translates to:
  /// **'ปิดแชทชั่วคราว ติดต่อทางโทรศัพท์แทน'**
  String get chatErrorClosed;

  /// No description provided for @chatInputLabel.
  ///
  /// In th, this message translates to:
  /// **'ข้อความถึงทีมงาน'**
  String get chatInputLabel;

  /// No description provided for @chatPlaceholder.
  ///
  /// In th, this message translates to:
  /// **'พิมพ์ข้อความ…'**
  String get chatPlaceholder;

  /// No description provided for @chatSend.
  ///
  /// In th, this message translates to:
  /// **'ส่ง'**
  String get chatSend;

  /// No description provided for @adLabel.
  ///
  /// In th, this message translates to:
  /// **'โฆษณา'**
  String get adLabel;

  /// No description provided for @adClose.
  ///
  /// In th, this message translates to:
  /// **'ปิดโฆษณา'**
  String get adClose;

  /// No description provided for @sponsorEmptyTitle.
  ///
  /// In th, this message translates to:
  /// **'พื้นที่โฆษณา'**
  String get sponsorEmptyTitle;

  /// No description provided for @sponsorEmptyBody.
  ///
  /// In th, this message translates to:
  /// **'สนใจลงโฆษณากับเรา ติดต่อ support'**
  String get sponsorEmptyBody;

  /// No description provided for @sponsorCall.
  ///
  /// In th, this message translates to:
  /// **'โทร {phone}'**
  String sponsorCall(String phone);

  /// No description provided for @adShowSlide.
  ///
  /// In th, this message translates to:
  /// **'ดูโฆษณาที่ {n}'**
  String adShowSlide(int n);

  /// No description provided for @dropZoneTitle.
  ///
  /// In th, this message translates to:
  /// **'ลากไฟล์บิล PDF, Excel หรือรูปถ่ายบิลมาวางที่นี่'**
  String get dropZoneTitle;

  /// No description provided for @dropZoneSubtitle.
  ///
  /// In th, this message translates to:
  /// **'เลือกได้หลายไฟล์พร้อมกัน รองรับ .pdf .xlsx และรูป .jpg .png .webp'**
  String get dropZoneSubtitle;

  /// No description provided for @dropZoneActive.
  ///
  /// In th, this message translates to:
  /// **'ปล่อยไฟล์เพื่อเพิ่ม'**
  String get dropZoneActive;

  /// No description provided for @pickFilesButton.
  ///
  /// In th, this message translates to:
  /// **'เลือกไฟล์'**
  String get pickFilesButton;

  /// No description provided for @addMoreFilesButton.
  ///
  /// In th, this message translates to:
  /// **'เพิ่มไฟล์'**
  String get addMoreFilesButton;

  /// No description provided for @clearAllButton.
  ///
  /// In th, this message translates to:
  /// **'ล้างทั้งหมด'**
  String get clearAllButton;

  /// No description provided for @clearAllConfirmTitle.
  ///
  /// In th, this message translates to:
  /// **'ล้างข้อมูลทั้งหมด?'**
  String get clearAllConfirmTitle;

  /// No description provided for @clearAllConfirmBody.
  ///
  /// In th, this message translates to:
  /// **'รายการและผลเช็กทั้งหมดในหน้านี้จะถูกลบ ไฟล์ในเครื่องของคุณไม่ถูกแตะต้อง'**
  String get clearAllConfirmBody;

  /// No description provided for @leavePageConfirmTitle.
  ///
  /// In th, this message translates to:
  /// **'ออกจากหน้านี้?'**
  String get leavePageConfirmTitle;

  /// No description provided for @leavePageConfirmBody.
  ///
  /// In th, this message translates to:
  /// **'รายการและผลเช็กในหน้านี้จะหายไป ถ้ากลับมาต้องนำเข้าไฟล์และเช็กใหม่ ไฟล์ในเครื่องของคุณไม่ถูกแตะต้อง'**
  String get leavePageConfirmBody;

  /// No description provided for @leavePageButton.
  ///
  /// In th, this message translates to:
  /// **'ออกจากหน้านี้'**
  String get leavePageButton;

  /// No description provided for @privacyNote.
  ///
  /// In th, this message translates to:
  /// **'ไฟล์และรูปถูกอ่านในเบราว์เซอร์ของคุณ ระบบส่งเฉพาะรหัสขนส่งและเลขพัสดุไปเช็กสถานะ'**
  String get privacyNote;

  /// No description provided for @readingFiles.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{กำลังอ่าน {count} ไฟล์…}}'**
  String readingFiles(int count);

  /// No description provided for @fileUnsupported.
  ///
  /// In th, this message translates to:
  /// **'{fileName}: รองรับเฉพาะไฟล์ .pdf .xlsx .jpg .png และ .webp'**
  String fileUnsupported(String fileName);

  /// No description provided for @fileTooLarge.
  ///
  /// In th, this message translates to:
  /// **'{fileName}: ไฟล์ใหญ่เกิน {limitMb} MB'**
  String fileTooLarge(String fileName, int limitMb);

  /// No description provided for @fileReadFailed.
  ///
  /// In th, this message translates to:
  /// **'{fileName}: อ่านไฟล์ไม่ได้'**
  String fileReadFailed(String fileName);

  /// No description provided for @pdfPasswordProtected.
  ///
  /// In th, this message translates to:
  /// **'{fileName}: PDF ติดรหัสผ่าน บันทึกใหม่โดยไม่ใส่รหัสผ่านก่อน'**
  String pdfPasswordProtected(String fileName);

  /// No description provided for @pdfUnreadable.
  ///
  /// In th, this message translates to:
  /// **'{fileName}: เปิด PDF ไม่ได้'**
  String pdfUnreadable(String fileName);

  /// No description provided for @pdfNoText.
  ///
  /// In th, this message translates to:
  /// **'{fileName}: ไม่พบข้อความที่อ่านได้ ถ้าเป็นภาพสแกน ลองสแกนหรือถ่ายรูปใหม่ให้ชัดขึ้น'**
  String pdfNoText(String fileName);

  /// No description provided for @pdfPageNoText.
  ///
  /// In th, this message translates to:
  /// **'{fileName} หน้า {page}: ไม่พบข้อความที่อ่านได้'**
  String pdfPageNoText(String fileName, int page);

  /// No description provided for @pdfPageUnreadable.
  ///
  /// In th, this message translates to:
  /// **'{fileName} หน้า {page}: อ่านหน้านี้ไม่ได้'**
  String pdfPageUnreadable(String fileName, int page);

  /// No description provided for @pdfNoTrackingNumbers.
  ///
  /// In th, this message translates to:
  /// **'{fileName}: ไม่พบเลขพัสดุที่รองรับ'**
  String pdfNoTrackingNumbers(String fileName);

  /// No description provided for @xlsxUnreadable.
  ///
  /// In th, this message translates to:
  /// **'{fileName}: เปิดไฟล์ Excel ไม่ได้ (รองรับ .xlsx)'**
  String xlsxUnreadable(String fileName);

  /// No description provided for @xlsxNoSheets.
  ///
  /// In th, this message translates to:
  /// **'{fileName}: ไม่มีชีตที่มีข้อมูล'**
  String xlsxNoSheets(String fileName);

  /// No description provided for @skippedRows.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{ข้ามรายการที่ไม่ใช่พัสดุ {count} แถว}}'**
  String skippedRows(int count);

  /// No description provided for @sourcePdfLabel.
  ///
  /// In th, this message translates to:
  /// **'PDF · {pages, plural, other{{pages} หน้า}}'**
  String sourcePdfLabel(int pages);

  /// No description provided for @sourceExcelLabel.
  ///
  /// In th, this message translates to:
  /// **'Excel · ชีต {sheet}'**
  String sourceExcelLabel(String sheet);

  /// No description provided for @removeSourceTooltip.
  ///
  /// In th, this message translates to:
  /// **'นำบิลนี้ออก'**
  String get removeSourceTooltip;

  /// No description provided for @summaryTotal.
  ///
  /// In th, this message translates to:
  /// **'ทั้งหมด'**
  String get summaryTotal;

  /// No description provided for @summaryDelivered.
  ///
  /// In th, this message translates to:
  /// **'ส่งถึงแล้ว'**
  String get summaryDelivered;

  /// No description provided for @summaryInTransit.
  ///
  /// In th, this message translates to:
  /// **'กำลังส่ง'**
  String get summaryInTransit;

  /// No description provided for @summaryNeedsAttention.
  ///
  /// In th, this message translates to:
  /// **'ต้องตรวจ'**
  String get summaryNeedsAttention;

  /// No description provided for @summaryNotChecked.
  ///
  /// In th, this message translates to:
  /// **'ยังไม่เช็ก'**
  String get summaryNotChecked;

  /// No description provided for @excelMappingTitle.
  ///
  /// In th, this message translates to:
  /// **'ตั้งค่าคอลัมน์'**
  String get excelMappingTitle;

  /// No description provided for @excelSheetLabel.
  ///
  /// In th, this message translates to:
  /// **'ชีต'**
  String get excelSheetLabel;

  /// No description provided for @excelHeaderRowLabel.
  ///
  /// In th, this message translates to:
  /// **'แถวหัวตาราง'**
  String get excelHeaderRowLabel;

  /// No description provided for @excelNoHeaderRow.
  ///
  /// In th, this message translates to:
  /// **'ไม่มีหัวตาราง'**
  String get excelNoHeaderRow;

  /// No description provided for @excelRowNumber.
  ///
  /// In th, this message translates to:
  /// **'แถว {row}'**
  String excelRowNumber(int row);

  /// No description provided for @excelTrackingColumnLabel.
  ///
  /// In th, this message translates to:
  /// **'คอลัมน์เลขพัสดุ'**
  String get excelTrackingColumnLabel;

  /// No description provided for @excelCarrierColumnLabel.
  ///
  /// In th, this message translates to:
  /// **'คอลัมน์ขนส่ง'**
  String get excelCarrierColumnLabel;

  /// No description provided for @excelNoCarrierColumn.
  ///
  /// In th, this message translates to:
  /// **'ไม่มีคอลัมน์ขนส่ง'**
  String get excelNoCarrierColumn;

  /// No description provided for @excelNameColumnLabel.
  ///
  /// In th, this message translates to:
  /// **'คอลัมน์ชื่อผู้รับ'**
  String get excelNameColumnLabel;

  /// No description provided for @excelNoNameColumn.
  ///
  /// In th, this message translates to:
  /// **'ไม่มีคอลัมน์ชื่อ'**
  String get excelNoNameColumn;

  /// No description provided for @excelNoColumnSelected.
  ///
  /// In th, this message translates to:
  /// **'ยังไม่ได้เลือก'**
  String get excelNoColumnSelected;

  /// No description provided for @excelDefaultCarrierLabel.
  ///
  /// In th, this message translates to:
  /// **'ขนส่งสำหรับทั้งไฟล์'**
  String get excelDefaultCarrierLabel;

  /// No description provided for @excelDefaultCarrierNone.
  ///
  /// In th, this message translates to:
  /// **'เดาจากรูปแบบเลข'**
  String get excelDefaultCarrierNone;

  /// No description provided for @excelColumnOption.
  ///
  /// In th, this message translates to:
  /// **'{column}: {header}'**
  String excelColumnOption(String column, String header);

  /// No description provided for @excelChooseTrackingColumn.
  ///
  /// In th, this message translates to:
  /// **'เลือกคอลัมน์เลขพัสดุเพื่อเริ่มอ่านรายการ'**
  String get excelChooseTrackingColumn;

  /// No description provided for @sectionBills.
  ///
  /// In th, this message translates to:
  /// **'บิลที่นำเข้า'**
  String get sectionBills;

  /// No description provided for @sectionParcels.
  ///
  /// In th, this message translates to:
  /// **'รายการพัสดุ'**
  String get sectionParcels;

  /// No description provided for @checkAllButton.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{เช็กสถานะทั้งหมด ({count})}}'**
  String checkAllButton(int count);

  /// No description provided for @retryFailedButton.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{เช็กซ้ำเฉพาะที่ไม่สำเร็จ ({count})}}'**
  String retryFailedButton(int count);

  /// No description provided for @downloadExcelButton.
  ///
  /// In th, this message translates to:
  /// **'ดาวน์โหลด Excel'**
  String get downloadExcelButton;

  /// No description provided for @checkingProgress.
  ///
  /// In th, this message translates to:
  /// **'กำลังเช็ก {done}/{total}'**
  String checkingProgress(int done, int total);

  /// No description provided for @checkFinished.
  ///
  /// In th, this message translates to:
  /// **'เช็กแล้ว {done}/{total}'**
  String checkFinished(int done, int total);

  /// No description provided for @waitingNotice.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{อีก {count} เลขกำลังรอข้อมูลจากขนส่ง ระบบจะอัปเดตให้เอง ไม่ต้องกดซ้ำ เปิดหน้านี้ค้างไว้ได้เลย}}'**
  String waitingNotice(int count);

  /// No description provided for @nothingToCheck.
  ///
  /// In th, this message translates to:
  /// **'ไม่มีรายการที่พร้อมเช็ก แก้รายการที่ต้องตรวจก่อน'**
  String get nothingToCheck;

  /// No description provided for @trackingNotConfiguredBanner.
  ///
  /// In th, this message translates to:
  /// **'ยังไม่ได้ตั้งค่าบริการติดตาม คุณยังนำเข้า ตรวจรายการ ส่งออก Excel และเปิดเว็บขนส่งได้ตามปกติ'**
  String get trackingNotConfiguredBanner;

  /// No description provided for @trackingPartiallyConfigured.
  ///
  /// In th, this message translates to:
  /// **'{carriers} ยังเช็กในเว็บนี้ไม่ได้ กด “เปิดเว็บขนส่ง” ในแต่ละรายการ ระบบเปิดเว็บขนส่งพร้อมเลขพัสดุให้'**
  String trackingPartiallyConfigured(String carriers);

  /// No description provided for @serviceInfoFailed.
  ///
  /// In th, this message translates to:
  /// **'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ ยังนำเข้าและส่งออกไฟล์ได้'**
  String get serviceInfoFailed;

  /// No description provided for @retryButton.
  ///
  /// In th, this message translates to:
  /// **'ลองอีกครั้ง'**
  String get retryButton;

  /// No description provided for @blockingQuotaExceeded.
  ///
  /// In th, this message translates to:
  /// **'เกินโควตาการเช็กของวันนี้ รายการที่เช็กแล้วยังแสดงอยู่ รายการที่เหลือกด “เปิดเว็บขนส่ง” หรือเช็กอีกครั้งวันถัดไป'**
  String get blockingQuotaExceeded;

  /// No description provided for @blockingCreditsRequired.
  ///
  /// In th, this message translates to:
  /// **'เครดิตไม่พอ รายการที่เช็กแล้วยังแสดงอยู่ เลขที่เหลือให้เติมเครดิตที่หน้าสมาชิกแล้วกด “เช็กเลย” อีกครั้ง หรือกด “เปิดเว็บขนส่ง”'**
  String get blockingCreditsRequired;

  /// No description provided for @blockingRateLimited.
  ///
  /// In th, this message translates to:
  /// **'ส่งคำขอถี่เกินไป รอสักครู่แล้วกดเช็กซ้ำ'**
  String get blockingRateLimited;

  /// No description provided for @blockingServiceUnavailable.
  ///
  /// In th, this message translates to:
  /// **'บริการติดตามขัดข้องชั่วคราว กดเช็กซ้ำเฉพาะที่ไม่สำเร็จได้ภายหลัง'**
  String get blockingServiceUnavailable;

  /// No description provided for @blockingNetwork.
  ///
  /// In th, this message translates to:
  /// **'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ ตรวจอินเทอร์เน็ตแล้วลองอีกครั้ง'**
  String get blockingNetwork;

  /// No description provided for @meteredSectionTitle.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{ขนส่งเอกชน {count} เลข}}'**
  String meteredSectionTitle(int count);

  /// Title of the credit check section when every carrier costs credits, so the rows are not only private carriers.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{ยังไม่ได้เช็ก {count} เลข}}'**
  String meteredSectionTitlePaid(int count);

  /// No description provided for @meteredSectionBody.
  ///
  /// In th, this message translates to:
  /// **'กด “เปิดเว็บขนส่ง” ที่รายการไหนก็ได้ ระบบเปิดเว็บขนส่งพร้อมเลขพัสดุให้ฟรี หรือเช็กในเว็บนี้ได้วันละจำนวนจำกัด เพราะบริการติดตามของขนส่งเอกชนคิดค่าใช้จ่ายต่อเลข'**
  String get meteredSectionBody;

  /// Private-carrier section text when the site has no free private-carrier quota and in-site checks need member credits.
  ///
  /// In th, this message translates to:
  /// **'กด “เปิดเว็บขนส่ง” ที่รายการไหนก็ได้ ระบบเปิดเว็บขนส่งพร้อมเลขพัสดุให้ฟรี หรือเช็กในเว็บนี้ด้วยเครดิตสมาชิก 1 เครดิตต่อ 1 เลข เพราะบริการติดตามของขนส่งเอกชนคิดค่าใช้จ่ายต่อเลข'**
  String get meteredSectionBodyCredits;

  /// Credit check section text when every carrier, Thailand Post included, costs member credits and a member re-checks a number free for some days after paying for it.
  ///
  /// In th, this message translates to:
  /// **'กด “เช็กเลย” เพื่อเช็กสถานะด้วยเครดิตสมาชิก 1 เครดิตต่อ 1 เลข ทุกขนส่งรวมไปรษณีย์ไทย เลขที่คุณเคยเช็กแล้วเช็กซ้ำฟรี {days} วัน เลขที่เช็กไม่สำเร็จได้เครดิตคืน หรือกด “เปิดเว็บขนส่ง” ที่รายการไหนก็ได้เพื่อดูบนเว็บขนส่งฟรี'**
  String meteredSectionBodyPaid(int days);

  /// No description provided for @meteredAvailableToday.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{วันนี้เช็กฟรีได้อีก {count} เลข}}'**
  String meteredAvailableToday(int count);

  /// No description provided for @meteredUsedUp.
  ///
  /// In th, this message translates to:
  /// **'วันนี้ใช้โควตาเช็กฟรีครบแล้ว ยังกด “เปิดเว็บขนส่ง” ได้ตามปกติ'**
  String get meteredUsedUp;

  /// No description provided for @checkMeteredButton.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{เช็กเลย {count} เลข}}'**
  String checkMeteredButton(int count);

  /// Bulk check button when the member pays with credits; credits is the most it can cost (numbers re-checked free cost nothing).
  ///
  /// In th, this message translates to:
  /// **'{credits, plural, other{เช็กเลย {count} เลข · ไม่เกิน {credits} เครดิต}}'**
  String checkMeteredCreditsButton(int count, int credits);

  /// Bulk check button when the member has no credits left but numbers paid for recently re-check free. The app cannot tell which numbers were paid for, so it shows no count and never promises that new numbers are free.
  ///
  /// In th, this message translates to:
  /// **'เช็กซ้ำเลขเดิมฟรี'**
  String get checkMeteredFreeButton;

  /// No description provided for @checkInSiteButton.
  ///
  /// In th, this message translates to:
  /// **'เช็กเลย'**
  String get checkInSiteButton;

  /// Check button in the detail view when the member pays with credits.
  ///
  /// In th, this message translates to:
  /// **'เช็กเลย · 1 เครดิต'**
  String get checkInSiteCreditButton;

  /// No description provided for @checkInSiteHint.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{ใช้โควตาฟรี 1 เลข วันนี้เหลือ {count} เลข}}'**
  String checkInSiteHint(int count);

  /// No description provided for @detailNotCheckedMetered.
  ///
  /// In th, this message translates to:
  /// **'ยังไม่ได้เช็กสถานะ กด “เปิดเว็บขนส่ง” หรือ “เช็กเลย”'**
  String get detailNotCheckedMetered;

  /// No description provided for @detailNotCheckedLinkOnly.
  ///
  /// In th, this message translates to:
  /// **'เว็บนี้ยังเช็กขนส่งนี้ไม่ได้ กด “เปิดเว็บขนส่ง” เพื่อดูสถานะบนเว็บขนส่ง'**
  String get detailNotCheckedLinkOnly;

  /// No description provided for @quotaInfo.
  ///
  /// In th, this message translates to:
  /// **'ใช้โควตาวันนี้ {used}/{limit}'**
  String quotaInfo(int used, int limit);

  /// No description provided for @searchHint.
  ///
  /// In th, this message translates to:
  /// **'ค้นหาเลขพัสดุหรือชื่อผู้รับ'**
  String get searchHint;

  /// No description provided for @searchClear.
  ///
  /// In th, this message translates to:
  /// **'ล้างคำค้น'**
  String get searchClear;

  /// No description provided for @filterAllBills.
  ///
  /// In th, this message translates to:
  /// **'ทุกบิล'**
  String get filterAllBills;

  /// No description provided for @filterAllCarriers.
  ///
  /// In th, this message translates to:
  /// **'ทุกขนส่ง'**
  String get filterAllCarriers;

  /// No description provided for @viewGroupedByBill.
  ///
  /// In th, this message translates to:
  /// **'แยกตามบิล'**
  String get viewGroupedByBill;

  /// No description provided for @viewAllInOne.
  ///
  /// In th, this message translates to:
  /// **'ลิสต์รวม'**
  String get viewAllInOne;

  /// No description provided for @noResultsForFilter.
  ///
  /// In th, this message translates to:
  /// **'ไม่มีรายการที่ตรงกับตัวกรอง'**
  String get noResultsForFilter;

  /// No description provided for @clearFilters.
  ///
  /// In th, this message translates to:
  /// **'ล้างตัวกรอง'**
  String get clearFilters;

  /// No description provided for @resultsCount.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{{count} รายการ}}'**
  String resultsCount(int count);

  /// No description provided for @columnTrackingNumber.
  ///
  /// In th, this message translates to:
  /// **'เลขพัสดุ'**
  String get columnTrackingNumber;

  /// No description provided for @columnCarrier.
  ///
  /// In th, this message translates to:
  /// **'ขนส่ง'**
  String get columnCarrier;

  /// No description provided for @columnStatus.
  ///
  /// In th, this message translates to:
  /// **'สถานะ'**
  String get columnStatus;

  /// No description provided for @columnEventTime.
  ///
  /// In th, this message translates to:
  /// **'เวลาเหตุการณ์'**
  String get columnEventTime;

  /// No description provided for @columnCheckedAt.
  ///
  /// In th, this message translates to:
  /// **'เวลาที่เช็ก'**
  String get columnCheckedAt;

  /// No description provided for @columnSource.
  ///
  /// In th, this message translates to:
  /// **'ที่มา'**
  String get columnSource;

  /// No description provided for @columnNo.
  ///
  /// In th, this message translates to:
  /// **'ลำดับ'**
  String get columnNo;

  /// No description provided for @columnRecipient.
  ///
  /// In th, this message translates to:
  /// **'ชื่อผู้รับ'**
  String get columnRecipient;

  /// No description provided for @carrierFlash.
  ///
  /// In th, this message translates to:
  /// **'Flash Express'**
  String get carrierFlash;

  /// No description provided for @carrierThailandPost.
  ///
  /// In th, this message translates to:
  /// **'ไปรษณีย์ไทย'**
  String get carrierThailandPost;

  /// No description provided for @carrierKex.
  ///
  /// In th, this message translates to:
  /// **'KEX Express (Kerry)'**
  String get carrierKex;

  /// No description provided for @carrierJt.
  ///
  /// In th, this message translates to:
  /// **'J&T Express'**
  String get carrierJt;

  /// No description provided for @carrierSpx.
  ///
  /// In th, this message translates to:
  /// **'Shopee Express (SPX)'**
  String get carrierSpx;

  /// No description provided for @carrierLex.
  ///
  /// In th, this message translates to:
  /// **'Lazada Express (LEX)'**
  String get carrierLex;

  /// No description provided for @carrierNinjaVan.
  ///
  /// In th, this message translates to:
  /// **'Ninja Van'**
  String get carrierNinjaVan;

  /// No description provided for @carrierBest.
  ///
  /// In th, this message translates to:
  /// **'BEST Express'**
  String get carrierBest;

  /// No description provided for @carrierNim.
  ///
  /// In th, this message translates to:
  /// **'Nim Express'**
  String get carrierNim;

  /// No description provided for @carrierOther.
  ///
  /// In th, this message translates to:
  /// **'ให้ระบบหาขนส่ง'**
  String get carrierOther;

  /// No description provided for @carrierOtherWithLabel.
  ///
  /// In th, this message translates to:
  /// **'{label} (ให้ระบบหาขนส่ง)'**
  String carrierOtherWithLabel(String label);

  /// No description provided for @statusInfoReceived.
  ///
  /// In th, this message translates to:
  /// **'รับข้อมูลพัสดุแล้ว'**
  String get statusInfoReceived;

  /// No description provided for @statusInTransit.
  ///
  /// In th, this message translates to:
  /// **'กำลังขนส่ง'**
  String get statusInTransit;

  /// No description provided for @statusOutForDelivery.
  ///
  /// In th, this message translates to:
  /// **'กำลังนำจ่าย'**
  String get statusOutForDelivery;

  /// No description provided for @statusAwaitingPickup.
  ///
  /// In th, this message translates to:
  /// **'รอรับที่จุดบริการ'**
  String get statusAwaitingPickup;

  /// No description provided for @statusDelivered.
  ///
  /// In th, this message translates to:
  /// **'ส่งถึงแล้ว'**
  String get statusDelivered;

  /// No description provided for @statusDeliveryFailed.
  ///
  /// In th, this message translates to:
  /// **'นำจ่ายไม่สำเร็จ'**
  String get statusDeliveryFailed;

  /// No description provided for @statusReturning.
  ///
  /// In th, this message translates to:
  /// **'กำลังตีกลับ'**
  String get statusReturning;

  /// No description provided for @statusException.
  ///
  /// In th, this message translates to:
  /// **'มีปัญหา'**
  String get statusException;

  /// No description provided for @statusExpired.
  ///
  /// In th, this message translates to:
  /// **'ข้อมูลหมดอายุ'**
  String get statusExpired;

  /// No description provided for @statusNotFound.
  ///
  /// In th, this message translates to:
  /// **'ไม่พบข้อมูล'**
  String get statusNotFound;

  /// No description provided for @statusUnknown.
  ///
  /// In th, this message translates to:
  /// **'ไม่ทราบสถานะ'**
  String get statusUnknown;

  /// No description provided for @statusNotChecked.
  ///
  /// In th, this message translates to:
  /// **'ยังไม่ได้เช็ก'**
  String get statusNotChecked;

  /// No description provided for @statusChecking.
  ///
  /// In th, this message translates to:
  /// **'กำลังเช็ก'**
  String get statusChecking;

  /// No description provided for @statusWaiting.
  ///
  /// In th, this message translates to:
  /// **'กำลังรอข้อมูล'**
  String get statusWaiting;

  /// No description provided for @statusNoDataYet.
  ///
  /// In th, this message translates to:
  /// **'ยังไม่มีข้อมูล'**
  String get statusNoDataYet;

  /// No description provided for @waitingDetail.
  ///
  /// In th, this message translates to:
  /// **'ระบบจะอัปเดตแถวนี้ให้เอง ไม่ต้องกดซ้ำ'**
  String get waitingDetail;

  /// No description provided for @waitingDetailLong.
  ///
  /// In th, this message translates to:
  /// **'ระบบยังไม่ได้ข้อมูลของเลขนี้ จะถามซ้ำให้เองทุกครึ่งนาที นานไม่เกิน 10 นาที เปิดหน้านี้ค้างไว้ หรือกด “เปิดเว็บขนส่ง” เพื่อดูสถานะตอนนี้ได้เลย'**
  String get waitingDetailLong;

  /// No description provided for @statusCheckFailed.
  ///
  /// In th, this message translates to:
  /// **'เช็กไม่สำเร็จ'**
  String get statusCheckFailed;

  /// No description provided for @statusNeedsReview.
  ///
  /// In th, this message translates to:
  /// **'ต้องตรวจ'**
  String get statusNeedsReview;

  /// No description provided for @errorInvalidNumber.
  ///
  /// In th, this message translates to:
  /// **'รูปแบบเลขพัสดุไม่ถูกต้อง'**
  String get errorInvalidNumber;

  /// No description provided for @errorUnsupportedCarrier.
  ///
  /// In th, this message translates to:
  /// **'ขนส่งนี้ยังไม่รองรับ'**
  String get errorUnsupportedCarrier;

  /// No description provided for @errorCarrierNotDetected.
  ///
  /// In th, this message translates to:
  /// **'ระบบหาขนส่งของเลขนี้ไม่เจอ เลือกขนส่งให้แถวนี้แล้วเช็กอีกครั้ง'**
  String get errorCarrierNotDetected;

  /// No description provided for @errorNotConfigured.
  ///
  /// In th, this message translates to:
  /// **'ยังไม่ได้ตั้งค่าบริการติดตาม'**
  String get errorNotConfigured;

  /// No description provided for @errorQuotaExceeded.
  ///
  /// In th, this message translates to:
  /// **'เกินโควตาวันนี้'**
  String get errorQuotaExceeded;

  /// No description provided for @errorCreditsRequired.
  ///
  /// In th, this message translates to:
  /// **'เครดิตไม่พอ เติมเครดิตแล้วเช็กอีกครั้ง'**
  String get errorCreditsRequired;

  /// No description provided for @errorProviderUnavailable.
  ///
  /// In th, this message translates to:
  /// **'บริการติดตามขัดข้อง'**
  String get errorProviderUnavailable;

  /// No description provided for @errorProviderRejected.
  ///
  /// In th, this message translates to:
  /// **'ผู้ให้บริการไม่รับเลขนี้'**
  String get errorProviderRejected;

  /// No description provided for @errorProviderRateLimited.
  ///
  /// In th, this message translates to:
  /// **'ผู้ให้บริการจำกัดความถี่ ลองใหม่อีกครั้ง'**
  String get errorProviderRateLimited;

  /// No description provided for @errorProviderPending.
  ///
  /// In th, this message translates to:
  /// **'ระบบยังไม่ได้ข้อมูลเลขนี้ ไม่หักเครดิต กด “เปิดเว็บขนส่ง” เพื่อดูสถานะตอนนี้'**
  String get errorProviderPending;

  /// No description provided for @errorTimeout.
  ///
  /// In th, this message translates to:
  /// **'หมดเวลารอผล'**
  String get errorTimeout;

  /// No description provided for @errorNetwork.
  ///
  /// In th, this message translates to:
  /// **'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้'**
  String get errorNetwork;

  /// No description provided for @errorRateLimited.
  ///
  /// In th, this message translates to:
  /// **'ส่งคำขอถี่เกินไป'**
  String get errorRateLimited;

  /// No description provided for @errorUnknown.
  ///
  /// In th, this message translates to:
  /// **'เกิดข้อผิดพลาด'**
  String get errorUnknown;

  /// No description provided for @issueInvalidNumber.
  ///
  /// In th, this message translates to:
  /// **'รูปแบบเลขไม่ตรงกับขนส่งที่เลือก'**
  String get issueInvalidNumber;

  /// No description provided for @issueCarrierMismatch.
  ///
  /// In th, this message translates to:
  /// **'ป้ายขนส่งในไฟล์ ({label}) ไม่ตรงกับรูปแบบเลข'**
  String issueCarrierMismatch(String label);

  /// No description provided for @issuePrecisionLost.
  ///
  /// In th, this message translates to:
  /// **'Excel ปัดตัวเลขจนข้อมูลหาย ตรวจเลขกับต้นฉบับแล้วแก้ไข'**
  String get issuePrecisionLost;

  /// No description provided for @issueLeadingZerosMaybeLost.
  ///
  /// In th, this message translates to:
  /// **'เลขอาจหายศูนย์ข้างหน้า ตรวจกับต้นฉบับ'**
  String get issueLeadingZerosMaybeLost;

  /// No description provided for @issueLeadingZerosRestored.
  ///
  /// In th, this message translates to:
  /// **'กู้เลขศูนย์ข้างหน้าจากรูปแบบเซลล์แล้ว'**
  String get issueLeadingZerosRestored;

  /// No description provided for @issueDuplicate.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{เลขนี้อยู่ใน {count} แถว เช็กครั้งเดียว}}'**
  String issueDuplicate(int count);

  /// No description provided for @originPdfPage.
  ///
  /// In th, this message translates to:
  /// **'หน้า {page}'**
  String originPdfPage(int page);

  /// No description provided for @originExcelRow.
  ///
  /// In th, this message translates to:
  /// **'แถว {row}'**
  String originExcelRow(int row);

  /// No description provided for @editEntryTitle.
  ///
  /// In th, this message translates to:
  /// **'แก้ไขรายการ'**
  String get editEntryTitle;

  /// No description provided for @editTrackingNumberLabel.
  ///
  /// In th, this message translates to:
  /// **'เลขพัสดุ'**
  String get editTrackingNumberLabel;

  /// No description provided for @editCarrierLabel.
  ///
  /// In th, this message translates to:
  /// **'ขนส่ง'**
  String get editCarrierLabel;

  /// No description provided for @saveButton.
  ///
  /// In th, this message translates to:
  /// **'บันทึก'**
  String get saveButton;

  /// No description provided for @cancelButton.
  ///
  /// In th, this message translates to:
  /// **'ยกเลิก'**
  String get cancelButton;

  /// No description provided for @editButton.
  ///
  /// In th, this message translates to:
  /// **'แก้ไข'**
  String get editButton;

  /// No description provided for @removeEntryConfirmTitle.
  ///
  /// In th, this message translates to:
  /// **'ลบรายการนี้?'**
  String get removeEntryConfirmTitle;

  /// No description provided for @removeEntryConfirmBody.
  ///
  /// In th, this message translates to:
  /// **'{trackingNumber} จะไม่ถูกเช็กและไม่อยู่ในรายการส่งออกจาก PDF'**
  String removeEntryConfirmBody(String trackingNumber);

  /// No description provided for @removeButton.
  ///
  /// In th, this message translates to:
  /// **'ลบ'**
  String get removeButton;

  /// No description provided for @trackingNumberRequired.
  ///
  /// In th, this message translates to:
  /// **'กรอกเลขพัสดุ'**
  String get trackingNumberRequired;

  /// No description provided for @detailTitle.
  ///
  /// In th, this message translates to:
  /// **'รายละเอียดพัสดุ'**
  String get detailTitle;

  /// No description provided for @detailSource.
  ///
  /// In th, this message translates to:
  /// **'ที่มา'**
  String get detailSource;

  /// Recipient name read from the bill, shown in the parcel details.
  ///
  /// In th, this message translates to:
  /// **'ผู้รับ: {name}'**
  String detailRecipient(String name);

  /// No description provided for @detailCurrentStatus.
  ///
  /// In th, this message translates to:
  /// **'สถานะปัจจุบัน'**
  String get detailCurrentStatus;

  /// No description provided for @detailTimeline.
  ///
  /// In th, this message translates to:
  /// **'ลำดับเหตุการณ์'**
  String get detailTimeline;

  /// No description provided for @detailOnlyLatest.
  ///
  /// In th, this message translates to:
  /// **'ขนส่งส่งมาเฉพาะเหตุการณ์ล่าสุด'**
  String get detailOnlyLatest;

  /// No description provided for @detailNoEvents.
  ///
  /// In th, this message translates to:
  /// **'ยังไม่มีเหตุการณ์จากขนส่ง'**
  String get detailNoEvents;

  /// No description provided for @detailNotCheckedYet.
  ///
  /// In th, this message translates to:
  /// **'ยังไม่ได้เช็กสถานะ กด “เช็กสถานะทั้งหมด” เพื่อดูผล'**
  String get detailNotCheckedYet;

  /// No description provided for @detailCheckedAt.
  ///
  /// In th, this message translates to:
  /// **'เช็กเมื่อ {time}'**
  String detailCheckedAt(String time);

  /// No description provided for @detailFromCache.
  ///
  /// In th, this message translates to:
  /// **'ผลจากแคช'**
  String get detailFromCache;

  /// No description provided for @detailStatusFromCarrier.
  ///
  /// In th, this message translates to:
  /// **'ข้อความจากขนส่ง: {text}'**
  String detailStatusFromCarrier(String text);

  /// No description provided for @openCarrierWebsite.
  ///
  /// In th, this message translates to:
  /// **'เปิดเว็บขนส่ง'**
  String get openCarrierWebsite;

  /// No description provided for @openOfficialSearch.
  ///
  /// In th, this message translates to:
  /// **'เปิดหน้าค้นหาทางการ'**
  String get openOfficialSearch;

  /// No description provided for @copyTrackingNumber.
  ///
  /// In th, this message translates to:
  /// **'คัดลอกเลข'**
  String get copyTrackingNumber;

  /// No description provided for @copiedTrackingNumber.
  ///
  /// In th, this message translates to:
  /// **'คัดลอก {trackingNumber} แล้ว'**
  String copiedTrackingNumber(String trackingNumber);

  /// No description provided for @closeButton.
  ///
  /// In th, this message translates to:
  /// **'ปิด'**
  String get closeButton;

  /// No description provided for @noDirectLinkHint.
  ///
  /// In th, this message translates to:
  /// **'ขนส่งนี้ไม่มีลิงก์ตรง คัดลอกเลขแล้ววางในหน้าค้นหาทางการ'**
  String get noDirectLinkHint;

  /// No description provided for @carrierLinksUnavailable.
  ///
  /// In th, this message translates to:
  /// **'ยังไม่รู้ว่าเลขนี้เป็นของขนส่งเจ้าไหน คัดลอกเลขไปค้นในเว็บขนส่งได้'**
  String get carrierLinksUnavailable;

  /// No description provided for @noEntriesTitle.
  ///
  /// In th, this message translates to:
  /// **'ยังไม่มีเลขพัสดุ'**
  String get noEntriesTitle;

  /// No description provided for @noEntriesBody.
  ///
  /// In th, this message translates to:
  /// **'ตรวจข้อความแจ้งเตือนของแต่ละไฟล์ หรือดูวิธีแก้ในคู่มือ'**
  String get noEntriesBody;

  /// No description provided for @exportFailed.
  ///
  /// In th, this message translates to:
  /// **'สร้างไฟล์ Excel ไม่สำเร็จ'**
  String get exportFailed;

  /// No description provided for @exportReady.
  ///
  /// In th, this message translates to:
  /// **'ดาวน์โหลด {fileName} แล้ว'**
  String exportReady(String fileName);

  /// No description provided for @exportColumnNo.
  ///
  /// In th, this message translates to:
  /// **'ลำดับ'**
  String get exportColumnNo;

  /// No description provided for @exportColumnBill.
  ///
  /// In th, this message translates to:
  /// **'บิล'**
  String get exportColumnBill;

  /// No description provided for @exportColumnPage.
  ///
  /// In th, this message translates to:
  /// **'หน้า'**
  String get exportColumnPage;

  /// No description provided for @exportColumnBillLabel.
  ///
  /// In th, this message translates to:
  /// **'ป้ายขนส่งในบิล'**
  String get exportColumnBillLabel;

  /// No description provided for @exportColumnStatus.
  ///
  /// In th, this message translates to:
  /// **'สถานะ'**
  String get exportColumnStatus;

  /// No description provided for @exportColumnDetail.
  ///
  /// In th, this message translates to:
  /// **'รายละเอียด'**
  String get exportColumnDetail;

  /// No description provided for @exportColumnEventTime.
  ///
  /// In th, this message translates to:
  /// **'เวลาเหตุการณ์ล่าสุด'**
  String get exportColumnEventTime;

  /// No description provided for @exportColumnCheckedAt.
  ///
  /// In th, this message translates to:
  /// **'เวลาที่เช็ก'**
  String get exportColumnCheckedAt;

  /// No description provided for @exportColumnNote.
  ///
  /// In th, this message translates to:
  /// **'หมายเหตุ'**
  String get exportColumnNote;

  /// No description provided for @exportEditedNumber.
  ///
  /// In th, this message translates to:
  /// **'แก้เลขเป็น {trackingNumber}'**
  String exportEditedNumber(String trackingNumber);

  /// No description provided for @exportRemovedRow.
  ///
  /// In th, this message translates to:
  /// **'ไม่ถูกเช็ก (ลบออกจากรายการ)'**
  String get exportRemovedRow;

  /// No description provided for @loading.
  ///
  /// In th, this message translates to:
  /// **'กำลังโหลด…'**
  String get loading;

  /// No description provided for @noValue.
  ///
  /// In th, this message translates to:
  /// **'—'**
  String get noValue;

  /// No description provided for @sourceImageLabel.
  ///
  /// In th, this message translates to:
  /// **'รูปภาพ'**
  String get sourceImageLabel;

  /// No description provided for @sourceManualTitle.
  ///
  /// In th, this message translates to:
  /// **'เลขที่พิมพ์เอง'**
  String get sourceManualTitle;

  /// No description provided for @sourceManualLabel.
  ///
  /// In th, this message translates to:
  /// **'พิมพ์เอง'**
  String get sourceManualLabel;

  /// No description provided for @typedNumberTitle.
  ///
  /// In th, this message translates to:
  /// **'เช็กเลขพัสดุ ไม่ต้องรู้ว่าขนส่งไหน'**
  String get typedNumberTitle;

  /// Help text for the box where users type one tracking number without choosing a carrier.
  ///
  /// In th, this message translates to:
  /// **'พิมพ์หรือวางเลขพัสดุ ถ้ารู้ขนส่งเลือกได้เลย ถ้าไม่รู้ระบบจะดูจากรูปแบบเลขหรือให้บริการติดตามหาให้ ใส่หลายเลขได้โดยคั่นด้วยจุลภาค'**
  String get typedNumberHelp;

  /// No description provided for @typedNumberHint.
  ///
  /// In th, this message translates to:
  /// **'เช่น EF123456789TH'**
  String get typedNumberHint;

  /// No description provided for @typedNumberButton.
  ///
  /// In th, this message translates to:
  /// **'ค้นหา'**
  String get typedNumberButton;

  /// No description provided for @typedNumberEmpty.
  ///
  /// In th, this message translates to:
  /// **'พิมพ์เลขพัสดุก่อน'**
  String get typedNumberEmpty;

  /// Shown under the typed tracking number field when a value is not a tracking number.
  ///
  /// In th, this message translates to:
  /// **'{numbers} ไม่ใช่รูปแบบเลขพัสดุ (ตัวอักษรอังกฤษและตัวเลข 8–30 ตัว)'**
  String typedNumberInvalid(String numbers);

  /// Button on a row or in the detail sheet that opens the carrier choice for a number the system could not match.
  ///
  /// In th, this message translates to:
  /// **'เลือกขนส่ง'**
  String get chooseCarrierButton;

  /// Title above the grid of carriers the user can pick for one tracking number.
  ///
  /// In th, this message translates to:
  /// **'เลือกขนส่งของเลขนี้'**
  String get carrierChoiceTitle;

  /// Explains the carrier choice when the carrier is unknown.
  ///
  /// In th, this message translates to:
  /// **'ระบบยังไม่รู้ว่าเลขนี้เป็นของขนส่งไหน เลือกขนส่งแล้วเราจะเช็กให้ใหม่'**
  String get carrierChoiceUnknown;

  /// Explains the carrier choice when the chosen carrier did not find the number.
  ///
  /// In th, this message translates to:
  /// **'{carrier} ไม่พบเลขนี้ ถ้าเป็นของขนส่งอื่น เลือกใหม่ได้เลย'**
  String carrierChoiceNotFound(String carrier);

  /// No description provided for @carrierChoiceNoData.
  ///
  /// In th, this message translates to:
  /// **'ระบบยังไม่ได้ข้อมูลเลขนี้จาก {carrier} ถ้าเป็นของขนส่งอื่น เลือกใหม่ได้เลย'**
  String carrierChoiceNoData(String carrier);

  /// Shown instead of the carrier grid when no carrier accepts the number.
  ///
  /// In th, this message translates to:
  /// **'ไม่มีขนส่งที่รับรูปแบบเลขนี้ ลองแก้เลขให้ถูกก่อน'**
  String get carrierChoiceNone;

  /// Shown under the typed tracking number field when a value does not match the carrier the user picked.
  ///
  /// In th, this message translates to:
  /// **'{numbers} ไม่ใช่รูปแบบเลขของ {carrier}'**
  String typedNumberInvalidForCarrier(String numbers, String carrier);

  /// Heading of the card with the button that opens the carrier website.
  ///
  /// In th, this message translates to:
  /// **'ดูต่อที่เว็บขนส่ง'**
  String get carrierLinksTitle;

  /// Explains what the open carrier website button does.
  ///
  /// In th, this message translates to:
  /// **'เปิดหน้าติดตามของ {carrier} พร้อมใส่เลขนี้ให้แล้ว'**
  String carrierLinksDirectHint(String carrier);

  /// Number of tracking events next to the timeline heading.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{{count} เหตุการณ์}}'**
  String detailEventCount(int count);

  /// Snackbar after several typed numbers are added to the list.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, =0{เลขเหล่านี้อยู่ในรายการแล้ว} other{เพิ่ม {count} เลขในรายการแล้ว}}'**
  String typedNumbersAdded(int count);

  /// No description provided for @sourceOcrPages.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{อ่านจากภาพ {count} หน้า}}'**
  String sourceOcrPages(int count);

  /// No description provided for @duplicatesSkipped.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{ข้ามเลขที่ซ้ำกับรูปก่อนหน้า {count} รายการ}}'**
  String duplicatesSkipped(int count);

  /// No description provided for @issuePhotoUncertain.
  ///
  /// In th, this message translates to:
  /// **'อ่านจากรูป ตัวอักษรบางตัวอาจผิด เช่น O กับ 0 หรือ S กับ 5 เทียบกับรูปก่อนเช็ก'**
  String get issuePhotoUncertain;

  /// No description provided for @photoSnippetLabel.
  ///
  /// In th, this message translates to:
  /// **'ภาพจากบิล'**
  String get photoSnippetLabel;

  /// No description provided for @photoSnippetHint.
  ///
  /// In th, this message translates to:
  /// **'ตัวที่ขีดเส้นใต้เป็นตัวที่มักอ่านสลับกัน เช่น O/0, S/5, B/8, I/1'**
  String get photoSnippetHint;

  /// No description provided for @takePhotoButton.
  ///
  /// In th, this message translates to:
  /// **'ถ่ายรูปบิล'**
  String get takePhotoButton;

  /// No description provided for @imageUnreadable.
  ///
  /// In th, this message translates to:
  /// **'{fileName}: เปิดรูปนี้ไม่ได้ ลองบันทึกเป็น .jpg หรือ .png แล้วเลือกใหม่'**
  String imageUnreadable(String fileName);

  /// No description provided for @imageNoText.
  ///
  /// In th, this message translates to:
  /// **'{fileName}: ไม่พบข้อความในรูป ลองถ่ายใหม่ให้ตรง สว่าง และไม่มีเงา'**
  String imageNoText(String fileName);

  /// No description provided for @imageNoTrackingNumbers.
  ///
  /// In th, this message translates to:
  /// **'{fileName}: อ่านรูปได้แต่ไม่พบเลขพัสดุ ลองถ่ายใกล้ขึ้นให้ตัวเลขชัด หรือดูวิธีถ่ายในคู่มือ'**
  String imageNoTrackingNumbers(String fileName);

  /// No description provided for @ocrUnavailable.
  ///
  /// In th, this message translates to:
  /// **'{fileName}: โหลดตัวอ่านข้อความจากรูปไม่สำเร็จ ลองโหลดหน้าใหม่แล้วเลือกไฟล์อีกครั้ง'**
  String ocrUnavailable(String fileName);

  /// No description provided for @ocrPageLimit.
  ///
  /// In th, this message translates to:
  /// **'{fileName}: อ่านหน้าที่เป็นภาพได้สูงสุด {page} หน้าต่อไฟล์ หน้าที่เหลือไม่ได้อ่าน แยกไฟล์แล้วเพิ่มใหม่'**
  String ocrPageLimit(String fileName, int page);

  /// Shown in the private-carrier box when a signed-in member is spending credits instead of the free quota.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{ใช้เครดิตสมาชิกอยู่ เหลือ {count} เครดิต}}'**
  String meteredCreditsLeft(int count);

  /// Shown when the site gives no free in-site checks for private carriers, so only member credits work.
  ///
  /// In th, this message translates to:
  /// **'การเช็กขนส่งเอกชนในเว็บนี้ใช้เครดิตสมาชิก ยังกด “เปิดเว็บขนส่ง” ได้ฟรีเหมือนเดิม'**
  String get meteredCreditsOnly;

  /// Shown when every carrier costs member credits and the visitor has none.
  ///
  /// In th, this message translates to:
  /// **'การเช็กสถานะในเว็บนี้ใช้เครดิตสมาชิก ยังกด “เปิดเว็บขนส่ง” ได้ฟรีเหมือนเดิม'**
  String get meteredCreditsOnlyPaid;

  /// Credit check section status when a signed-in member has no credits left but can still re-check numbers paid for in the last days.
  ///
  /// In th, this message translates to:
  /// **'เครดิตหมดแล้ว เลขที่คุณเคยเช็กภายใน {days} วันยังเช็กซ้ำได้ฟรี เลขใหม่ต้องเติมเครดิตก่อน'**
  String meteredRecheckOnly(int days);

  /// Next to the 'Check now' button in the detail view when every carrier costs credits and paid numbers re-check free.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{เหลือ {count} เครดิต ถ้าเคยเช็กเลขนี้ภายใน {days} วัน ไม่หักซ้ำ}}'**
  String checkInSiteRecheckHint(int count, int days);

  /// Opens the member page (/account) in a new tab.
  ///
  /// In th, this message translates to:
  /// **'เข้าสู่ระบบเพื่อใช้เครดิต'**
  String get meteredSignInButton;

  /// Opens the member page's top-up section in a new tab.
  ///
  /// In th, this message translates to:
  /// **'เติมเครดิต'**
  String get meteredTopUpButton;

  /// Small note next to the sign-in or top-up button.
  ///
  /// In th, this message translates to:
  /// **'เปิดในแท็บใหม่ รายการในหน้านี้ยังอยู่ครบ'**
  String get meteredAccountNewTab;

  /// Next to the 'Check now' button in the detail view when a member spends credits.
  ///
  /// In th, this message translates to:
  /// **'{count, plural, other{เหลือ {count} เครดิต}}'**
  String checkInSiteCreditHint(int count);

  /// No description provided for @pageRange.
  ///
  /// In th, this message translates to:
  /// **'แสดง {from}–{to} จาก {total} รายการ'**
  String pageRange(String from, String to, String total);

  /// No description provided for @pagePrevious.
  ///
  /// In th, this message translates to:
  /// **'หน้าก่อนหน้า'**
  String get pagePrevious;

  /// No description provided for @pageNext.
  ///
  /// In th, this message translates to:
  /// **'หน้าถัดไป'**
  String get pageNext;

  /// No description provided for @pageNumber.
  ///
  /// In th, this message translates to:
  /// **'หน้า {page}'**
  String pageNumber(int page);

  /// No description provided for @backToTop.
  ///
  /// In th, this message translates to:
  /// **'ขึ้นบนสุด'**
  String get backToTop;

  /// No description provided for @billAlreadyAdded.
  ///
  /// In th, this message translates to:
  /// **'“{fileName}” ใส่ไปแล้ว ระบบจึงไม่เพิ่มซ้ำ ถ้าต้องการอ่านใหม่ ให้ลบบิลเดิมออกก่อน'**
  String billAlreadyAdded(String fileName);

  /// No description provided for @billSameAsAdded.
  ///
  /// In th, this message translates to:
  /// **'“{fileName}” เป็นบิลเดียวกับ “{addedName}” ที่ใส่ไปแล้ว ระบบจึงไม่เพิ่มซ้ำ'**
  String billSameAsAdded(String fileName, String addedName);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'th', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'th':
      return AppLocalizationsTh();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
