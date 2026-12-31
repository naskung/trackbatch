// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'TrackBatch';

  @override
  String get navHome => 'Home';

  @override
  String get navNearby => 'Couriers near me';

  @override
  String get navGuide => 'Guide';

  @override
  String get navArticles => 'Articles';

  @override
  String get navPrivacy => 'Privacy';

  @override
  String get navTerms => 'Terms & refunds';

  @override
  String get languageLabel => 'Language';

  @override
  String get navStart => 'Start tracking';

  @override
  String get navAccount => 'My account';

  @override
  String get navSignIn => 'Sign in';

  @override
  String get accountMenuTooltip => 'Account menu';

  @override
  String get accountMenuBalance => 'Credit balance';

  @override
  String accountMenuCredits(String credits) {
    return '$credits credits';
  }

  @override
  String accountMenuCheckable(String credits) {
    return 'Enough for $credits more private-carrier numbers';
  }

  @override
  String accountMenuCheckablePaid(String credits) {
    return 'Enough for $credits more numbers';
  }

  @override
  String get accountWarnEmpty =>
      'You have no credits left. Private carriers can only be checked within the free daily quota until you top up.';

  @override
  String get accountWarnEmptyCredits =>
      'You have no credits left. Top up to keep checking private carriers here, or use “Open carrier website” for free.';

  @override
  String get accountWarnEmptyPaid =>
      'You have no credits left. Top up to keep checking here, or use “Open carrier website” for free.';

  @override
  String accountWarnLow(String credits) {
    return 'Credits are running low: $credits numbers left.';
  }

  @override
  String accountWarnExpiring(String credits, String date) {
    return '$credits credits expire on $date. Use them before then.';
  }

  @override
  String accountMenuPending(String count) {
    return 'Transfers waiting for review: $count';
  }

  @override
  String get accountMenuTopUp => 'Top up';

  @override
  String get accountMenuTransfer => 'Report a transfer';

  @override
  String get accountMenuSignOut => 'Sign out';

  @override
  String get footerFree => 'Free within the daily quota. No sign-up needed.';

  @override
  String get footerFreePaid =>
      'Reading bills and Excel export are free. Checking statuses here uses member credits.';

  @override
  String get footerSupport => 'Support:';

  @override
  String footerSupportHours(String hours, String days) {
    return '$hours, $days';
  }

  @override
  String get supportDaysMonSat => 'Monday–Saturday';

  @override
  String get supportDaysMonFri => 'Monday–Friday';

  @override
  String get supportDaysEveryday => 'every day';

  @override
  String footerOnline(int count) {
    final intl.NumberFormat countNumberFormat = intl
        .NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Online now: $countString';
  }

  @override
  String footerVisitors(int count) {
    final intl.NumberFormat countNumberFormat = intl
        .NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Total visitors: $countString';
  }

  @override
  String footerVersion(String version) {
    return 'Version $version';
  }

  @override
  String get footerCookies => 'Cookie settings';

  @override
  String get consentLabel => 'Cookie consent';

  @override
  String get consentBody =>
      'This site uses a cookie and browser storage to remember your language and to count new and returning visitors. If you decline, everything still works, but your language is only remembered until you close the browser.';

  @override
  String get consentBodyAds =>
      'This site uses cookies to remember your language, to count new and returning visitors, and to let Google show ads on its pages (never on the tracking page). If you decline, everything still works, but no Google ads are shown and your language is only remembered until you close the browser.';

  @override
  String get consentMore => 'Learn more';

  @override
  String get consentAccept => 'Accept';

  @override
  String get consentDecline => 'Decline';

  @override
  String get chatTitle => 'Chat with our team';

  @override
  String get chatOpen => 'Chat with us';

  @override
  String get chatClose => 'Close chat';

  @override
  String get chatNote =>
      'Ask us anything and the team will answer here. Please do not send customer names, addresses, phone numbers or tracking numbers in the chat.';

  @override
  String chatHours(String days, String hours) {
    return 'The team replies $days, $hours.';
  }

  @override
  String get chatYou => 'You';

  @override
  String get chatTeam => 'Team';

  @override
  String get chatUnread => 'New message from the team';

  @override
  String get chatErrorSend => 'Could not send the message. Please try again.';

  @override
  String get chatErrorLimit =>
      'You are sending too fast. Wait a moment and try again.';

  @override
  String get chatErrorLong => 'Messages can be at most 1,000 characters.';

  @override
  String get chatErrorClosed =>
      'Chat is closed for now. Please call us instead.';

  @override
  String get chatInputLabel => 'Message to the team';

  @override
  String get chatPlaceholder => 'Type a message…';

  @override
  String get chatSend => 'Send';

  @override
  String get adLabel => 'Advertisement';

  @override
  String get adClose => 'Close ad';

  @override
  String get sponsorEmptyTitle => 'Advertise here';

  @override
  String get sponsorEmptyBody => 'Want to advertise with us? Contact support.';

  @override
  String sponsorCall(String phone) {
    return 'Call $phone';
  }

  @override
  String adShowSlide(int n) {
    return 'Show ad $n';
  }

  @override
  String get dropZoneTitle =>
      'Drop PDF or Excel bills, or photos of bills, here';

  @override
  String get dropZoneSubtitle =>
      'Pick several files at once. Supports .pdf, .xlsx and .jpg, .png, .webp photos';

  @override
  String get dropZoneActive => 'Release to add the files';

  @override
  String get pickFilesButton => 'Choose files';

  @override
  String get addMoreFilesButton => 'Add files';

  @override
  String get clearAllButton => 'Clear all';

  @override
  String get clearAllConfirmTitle => 'Clear everything?';

  @override
  String get clearAllConfirmBody =>
      'All items and results on this page will be removed. Files on your device are not touched.';

  @override
  String get leavePageConfirmTitle => 'Leave this page?';

  @override
  String get leavePageConfirmBody =>
      'The items and results on this page will be cleared, so you will need to import your files and check again when you come back. Files on your device are not touched.';

  @override
  String get leavePageButton => 'Leave page';

  @override
  String get privacyNote =>
      'Files and photos are read in your browser. Only the carrier and tracking number are sent to check the status.';

  @override
  String readingFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reading $count files…',
      one: 'Reading 1 file…',
    );
    return '$_temp0';
  }

  @override
  String fileUnsupported(String fileName) {
    return '$fileName: only .pdf, .xlsx, .jpg, .png and .webp files are supported';
  }

  @override
  String fileTooLarge(String fileName, int limitMb) {
    return '$fileName: the file is larger than $limitMb MB';
  }

  @override
  String fileReadFailed(String fileName) {
    return '$fileName: the file could not be read';
  }

  @override
  String pdfPasswordProtected(String fileName) {
    return '$fileName: the PDF is password protected. Save it again without a password.';
  }

  @override
  String pdfUnreadable(String fileName) {
    return '$fileName: the PDF could not be opened';
  }

  @override
  String pdfNoText(String fileName) {
    return '$fileName: no readable text found. If it is a scan, scan or photograph it again more clearly.';
  }

  @override
  String pdfPageNoText(String fileName, int page) {
    return '$fileName page $page: no readable text';
  }

  @override
  String pdfPageUnreadable(String fileName, int page) {
    return '$fileName page $page: the page could not be read';
  }

  @override
  String pdfNoTrackingNumbers(String fileName) {
    return '$fileName: no supported tracking numbers found';
  }

  @override
  String xlsxUnreadable(String fileName) {
    return '$fileName: the Excel file could not be opened (.xlsx is supported)';
  }

  @override
  String xlsxNoSheets(String fileName) {
    return '$fileName: no sheet contains data';
  }

  @override
  String skippedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Skipped $count non-parcel rows',
      one: 'Skipped 1 non-parcel row',
    );
    return '$_temp0';
  }

  @override
  String sourcePdfLabel(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages pages',
      one: '1 page',
    );
    return 'PDF · $_temp0';
  }

  @override
  String sourceExcelLabel(String sheet) {
    return 'Excel · sheet $sheet';
  }

  @override
  String get removeSourceTooltip => 'Remove this bill';

  @override
  String get summaryTotal => 'Total';

  @override
  String get summaryDelivered => 'Delivered';

  @override
  String get summaryInTransit => 'On the way';

  @override
  String get summaryNeedsAttention => 'Needs review';

  @override
  String get summaryNotChecked => 'Not checked';

  @override
  String get excelMappingTitle => 'Column settings';

  @override
  String get excelSheetLabel => 'Sheet';

  @override
  String get excelHeaderRowLabel => 'Header row';

  @override
  String get excelNoHeaderRow => 'No header row';

  @override
  String excelRowNumber(int row) {
    return 'Row $row';
  }

  @override
  String get excelTrackingColumnLabel => 'Tracking number column';

  @override
  String get excelCarrierColumnLabel => 'Carrier column';

  @override
  String get excelNoCarrierColumn => 'No carrier column';

  @override
  String get excelNameColumnLabel => 'Recipient name column';

  @override
  String get excelNoNameColumn => 'No name column';

  @override
  String get excelNoColumnSelected => 'Not selected';

  @override
  String get excelDefaultCarrierLabel => 'Carrier for the whole file';

  @override
  String get excelDefaultCarrierNone => 'Guess from the number format';

  @override
  String excelColumnOption(String column, String header) {
    return '$column: $header';
  }

  @override
  String get excelChooseTrackingColumn =>
      'Choose the tracking number column to read the items';

  @override
  String get sectionBills => 'Imported bills';

  @override
  String get sectionParcels => 'Parcels';

  @override
  String checkAllButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Check all statuses ($count)',
    );
    return '$_temp0';
  }

  @override
  String retryFailedButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Retry failed items ($count)',
    );
    return '$_temp0';
  }

  @override
  String get downloadExcelButton => 'Download Excel';

  @override
  String checkingProgress(int done, int total) {
    return 'Checking $done/$total';
  }

  @override
  String checkFinished(int done, int total) {
    return 'Checked $done/$total';
  }

  @override
  String waitingNotice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count numbers are still waiting for the carrier. They update by themselves, so keep this page open.',
      one:
          '1 number is still waiting for the carrier. It updates by itself, so keep this page open.',
    );
    return '$_temp0';
  }

  @override
  String get nothingToCheck =>
      'Nothing is ready to check. Fix the items that need review first.';

  @override
  String get trackingNotConfiguredBanner =>
      'Tracking service is not set up. You can still import, review, export Excel and open carrier websites.';

  @override
  String trackingPartiallyConfigured(String carriers) {
    return '$carriers can\'t be checked on this site yet. Use “Open carrier website” on each item; it opens with the number filled in.';
  }

  @override
  String get serviceInfoFailed =>
      'Cannot reach the server. You can still import and export files.';

  @override
  String get retryButton => 'Try again';

  @override
  String get blockingQuotaExceeded =>
      'Today\'s check quota is used up. Checked items stay on screen. Open the carrier website for the rest, or try again tomorrow.';

  @override
  String get blockingCreditsRequired =>
      'Not enough credits. Checked items stay on screen. For the rest, top up on the member page and press “Check now” again, or use “Open carrier website”.';

  @override
  String get blockingRateLimited =>
      'Too many requests. Wait a moment and retry.';

  @override
  String get blockingServiceUnavailable =>
      'The tracking service is temporarily unavailable. Retry the failed items later.';

  @override
  String get blockingNetwork =>
      'Cannot reach the server. Check your connection and try again.';

  @override
  String meteredSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count private-carrier numbers',
      one: '1 private-carrier number',
    );
    return '$_temp0';
  }

  @override
  String meteredSectionTitlePaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count numbers not checked yet',
      one: '1 number not checked yet',
    );
    return '$_temp0';
  }

  @override
  String get meteredSectionBody =>
      'Use “Open carrier website” on any item: the carrier\'s page opens with the number filled in, free. Or check here, a limited number per day, because tracking private carriers costs money per number.';

  @override
  String get meteredSectionBodyCredits =>
      'Use “Open carrier website” on any item: the carrier\'s page opens with the number filled in, free. Or check here with member credits, 1 credit per number, because tracking private carriers costs money per number.';

  @override
  String meteredSectionBodyPaid(int days) {
    return 'Use “Check now” to check statuses with member credits, 1 credit per number for every carrier including Thailand Post. Numbers you already checked can be re-checked free for $days days. Failed checks give the credit back. Or use “Open carrier website” on any item to see it on the carrier’s site for free.';
  }

  @override
  String meteredAvailableToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You can check $count more numbers free today',
      one: 'You can check 1 more number free today',
    );
    return '$_temp0';
  }

  @override
  String get meteredUsedUp =>
      'Today\'s free checks are used up. “Open carrier website” still works.';

  @override
  String checkMeteredButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Check $count now',
    );
    return '$_temp0';
  }

  @override
  String checkMeteredCreditsButton(int count, int credits) {
    String _temp0 = intl.Intl.pluralLogic(
      credits,
      locale: localeName,
      other: 'Check $count now · up to $credits credits',
      one: 'Check $count now · up to 1 credit',
    );
    return '$_temp0';
  }

  @override
  String get checkMeteredFreeButton => 'Re-check past numbers free';

  @override
  String get checkInSiteButton => 'Check now';

  @override
  String get checkInSiteCreditButton => 'Check now · 1 credit';

  @override
  String checkInSiteHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Uses 1 free check. $count left today.',
      one: 'Uses 1 free check. 1 left today.',
    );
    return '$_temp0';
  }

  @override
  String get detailNotCheckedMetered =>
      'Not checked yet. Use “Open carrier website” or “Check now”.';

  @override
  String get detailNotCheckedLinkOnly =>
      'This site can\'t check this carrier yet. Use “Open carrier website” to see the status there.';

  @override
  String quotaInfo(int used, int limit) {
    return 'Quota used today $used/$limit';
  }

  @override
  String get searchHint => 'Search tracking number or recipient';

  @override
  String get searchClear => 'Clear search';

  @override
  String get filterAllBills => 'All bills';

  @override
  String get filterAllCarriers => 'All carriers';

  @override
  String get viewGroupedByBill => 'By bill';

  @override
  String get viewAllInOne => 'One list';

  @override
  String get noResultsForFilter => 'No items match the filters';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get columnTrackingNumber => 'Tracking number';

  @override
  String get columnCarrier => 'Carrier';

  @override
  String get columnStatus => 'Status';

  @override
  String get columnEventTime => 'Event time';

  @override
  String get columnCheckedAt => 'Checked at';

  @override
  String get columnSource => 'Source';

  @override
  String get columnNo => 'No.';

  @override
  String get columnRecipient => 'Recipient';

  @override
  String get carrierFlash => 'Flash Express';

  @override
  String get carrierThailandPost => 'Thailand Post';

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
  String get carrierOther => 'Detect carrier automatically';

  @override
  String carrierOtherWithLabel(String label) {
    return '$label (detect automatically)';
  }

  @override
  String get statusInfoReceived => 'Info received';

  @override
  String get statusInTransit => 'In transit';

  @override
  String get statusOutForDelivery => 'Out for delivery';

  @override
  String get statusAwaitingPickup => 'Awaiting pickup';

  @override
  String get statusDelivered => 'Delivered';

  @override
  String get statusDeliveryFailed => 'Delivery failed';

  @override
  String get statusReturning => 'Returning to sender';

  @override
  String get statusException => 'Exception';

  @override
  String get statusExpired => 'Expired';

  @override
  String get statusNotFound => 'Not found';

  @override
  String get statusUnknown => 'Unknown status';

  @override
  String get statusNotChecked => 'Not checked';

  @override
  String get statusChecking => 'Checking';

  @override
  String get statusWaiting => 'Waiting for data';

  @override
  String get statusNoDataYet => 'No data yet';

  @override
  String get waitingDetail =>
      'This row updates by itself, no need to click again';

  @override
  String get waitingDetailLong =>
      'We do not have data for this number yet. We ask again every half minute for up to 10 minutes. Keep this page open, or use “Open carrier website” to see the status now.';

  @override
  String get statusCheckFailed => 'Check failed';

  @override
  String get statusNeedsReview => 'Needs review';

  @override
  String get errorInvalidNumber => 'Invalid tracking number';

  @override
  String get errorUnsupportedCarrier => 'This carrier is not supported';

  @override
  String get errorCarrierNotDetected =>
      'The carrier of this number could not be detected. Choose a carrier for this row and check again.';

  @override
  String get errorNotConfigured => 'Tracking service is not set up';

  @override
  String get errorQuotaExceeded => 'Daily quota exceeded';

  @override
  String get errorCreditsRequired =>
      'Not enough credits. Top up, then check again.';

  @override
  String get errorProviderUnavailable => 'Tracking service unavailable';

  @override
  String get errorProviderRejected => 'The provider rejected this number';

  @override
  String get errorProviderRateLimited =>
      'The provider is rate limiting, try again';

  @override
  String get errorProviderPending =>
      'No data for this number yet and no credits used. Use “Open carrier website” to see the status now';

  @override
  String get errorTimeout => 'Timed out';

  @override
  String get errorNetwork => 'Cannot reach the server';

  @override
  String get errorRateLimited => 'Too many requests';

  @override
  String get errorUnknown => 'Something went wrong';

  @override
  String get issueInvalidNumber =>
      'The number does not match the chosen carrier';

  @override
  String issueCarrierMismatch(String label) {
    return 'The carrier label in the file ($label) does not match the number';
  }

  @override
  String get issuePrecisionLost =>
      'Excel rounded this number and lost digits. Compare with the original and fix it.';

  @override
  String get issueLeadingZerosMaybeLost =>
      'Leading zeros may be missing. Compare with the original.';

  @override
  String get issueLeadingZerosRestored =>
      'Leading zeros were restored from the cell format';

  @override
  String issueDuplicate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This number is on $count rows and is checked once',
    );
    return '$_temp0';
  }

  @override
  String originPdfPage(int page) {
    return 'Page $page';
  }

  @override
  String originExcelRow(int row) {
    return 'Row $row';
  }

  @override
  String get editEntryTitle => 'Edit item';

  @override
  String get editTrackingNumberLabel => 'Tracking number';

  @override
  String get editCarrierLabel => 'Carrier';

  @override
  String get saveButton => 'Save';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get editButton => 'Edit';

  @override
  String get removeEntryConfirmTitle => 'Remove this item?';

  @override
  String removeEntryConfirmBody(String trackingNumber) {
    return '$trackingNumber will not be checked and will not appear in the PDF export';
  }

  @override
  String get removeButton => 'Remove';

  @override
  String get trackingNumberRequired => 'Enter a tracking number';

  @override
  String get detailTitle => 'Parcel details';

  @override
  String get detailSource => 'Source';

  @override
  String detailRecipient(String name) {
    return 'Recipient: $name';
  }

  @override
  String get detailCurrentStatus => 'Current status';

  @override
  String get detailTimeline => 'Event history';

  @override
  String get detailOnlyLatest => 'The carrier only provided the latest event';

  @override
  String get detailNoEvents => 'No events from the carrier yet';

  @override
  String get detailNotCheckedYet =>
      'Not checked yet. Use “Check all statuses” to see the result.';

  @override
  String detailCheckedAt(String time) {
    return 'Checked $time';
  }

  @override
  String get detailFromCache => 'From cache';

  @override
  String detailStatusFromCarrier(String text) {
    return 'Carrier says: $text';
  }

  @override
  String get openCarrierWebsite => 'Open carrier website';

  @override
  String get openOfficialSearch => 'Open official search page';

  @override
  String get copyTrackingNumber => 'Copy number';

  @override
  String copiedTrackingNumber(String trackingNumber) {
    return 'Copied $trackingNumber';
  }

  @override
  String get closeButton => 'Close';

  @override
  String get noDirectLinkHint =>
      'No direct link for this carrier. Copy the number and paste it on the official search page.';

  @override
  String get carrierLinksUnavailable =>
      'The carrier of this number is not known yet. Copy the number and search on the carrier\'s website.';

  @override
  String get noEntriesTitle => 'No tracking numbers yet';

  @override
  String get noEntriesBody =>
      'Check the notes on each file, or see the guide for fixes';

  @override
  String get exportFailed => 'Could not create the Excel file';

  @override
  String exportReady(String fileName) {
    return 'Downloaded $fileName';
  }

  @override
  String get exportColumnNo => 'No.';

  @override
  String get exportColumnBill => 'Bill';

  @override
  String get exportColumnPage => 'Page';

  @override
  String get exportColumnBillLabel => 'Carrier label on bill';

  @override
  String get exportColumnStatus => 'Status';

  @override
  String get exportColumnDetail => 'Details';

  @override
  String get exportColumnEventTime => 'Latest event time';

  @override
  String get exportColumnCheckedAt => 'Checked at';

  @override
  String get exportColumnNote => 'Note';

  @override
  String exportEditedNumber(String trackingNumber) {
    return 'Number corrected to $trackingNumber';
  }

  @override
  String get exportRemovedRow => 'Not checked (removed from the list)';

  @override
  String get loading => 'Loading…';

  @override
  String get noValue => '—';

  @override
  String get sourceImageLabel => 'Photo';

  @override
  String get sourceManualTitle => 'Typed numbers';

  @override
  String get sourceManualLabel => 'Typed by hand';

  @override
  String get typedNumberTitle => 'Look up a tracking number, no carrier needed';

  @override
  String get typedNumberHelp =>
      'Type or paste a tracking number. Pick the carrier if you know it; otherwise we guess from the number\'s format or let the tracking service find it. Separate several numbers with commas.';

  @override
  String get typedNumberHint => 'e.g. EF123456789TH';

  @override
  String get typedNumberButton => 'Look up';

  @override
  String get typedNumberEmpty => 'Type a tracking number first.';

  @override
  String typedNumberInvalid(String numbers) {
    return '$numbers doesn\'t look like a tracking number (8–30 English letters and digits).';
  }

  @override
  String get chooseCarrierButton => 'Choose carrier';

  @override
  String get carrierChoiceTitle => 'Which carrier is this number from?';

  @override
  String get carrierChoiceUnknown =>
      'We couldn\'t tell which carrier this number belongs to. Pick one and we\'ll check again.';

  @override
  String carrierChoiceNotFound(String carrier) {
    return '$carrier couldn\'t find this number. If it belongs to another carrier, pick it here.';
  }

  @override
  String carrierChoiceNoData(String carrier) {
    return 'We have no data for this number from $carrier yet. If it belongs to another carrier, pick it here.';
  }

  @override
  String get carrierChoiceNone =>
      'No carrier accepts this number format. Check the number first.';

  @override
  String typedNumberInvalidForCarrier(String numbers, String carrier) {
    return '$numbers doesn\'t look like a $carrier number';
  }

  @override
  String get carrierLinksTitle => 'Track on the carrier\'s website';

  @override
  String carrierLinksDirectHint(String carrier) {
    return 'Opens $carrier\'s tracking page with this number filled in';
  }

  @override
  String detailEventCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count events',
      one: '1 event',
    );
    return '$_temp0';
  }

  @override
  String typedNumbersAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count numbers to the list',
      one: 'Added 1 number to the list',
      zero: 'These numbers are already in the list',
    );
    return '$_temp0';
  }

  @override
  String sourceOcrPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages read from images',
      one: '1 page read from an image',
    );
    return '$_temp0';
  }

  @override
  String duplicatesSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Skipped $count numbers already in earlier photos',
      one: 'Skipped 1 number already in an earlier photo',
    );
    return '$_temp0';
  }

  @override
  String get issuePhotoUncertain =>
      'Read from a photo. Some characters may be wrong, such as O and 0 or S and 5. Compare with the photo before checking.';

  @override
  String get photoSnippetLabel => 'From the bill image';

  @override
  String get photoSnippetHint =>
      'Underlined characters are often confused, such as O/0, S/5, B/8 and I/1';

  @override
  String get takePhotoButton => 'Take a photo';

  @override
  String imageUnreadable(String fileName) {
    return '$fileName: this image cannot be opened. Save it as .jpg or .png and try again.';
  }

  @override
  String imageNoText(String fileName) {
    return '$fileName: no text found in the photo. Retake it straight on, in good light, without shadows.';
  }

  @override
  String imageNoTrackingNumbers(String fileName) {
    return '$fileName: the photo was read but no tracking numbers were found. Move closer so the numbers are sharp, or see the photo tips in the guide.';
  }

  @override
  String ocrUnavailable(String fileName) {
    return '$fileName: the photo reader could not be loaded. Reload the page and add the file again.';
  }

  @override
  String ocrPageLimit(String fileName, int page) {
    return '$fileName: up to $page image pages are read per file; the rest were not read. Split the file and add the parts.';
  }

  @override
  String meteredCreditsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Using member credits: $count credits left',
      one: 'Using member credits: 1 credit left',
    );
    return '$_temp0';
  }

  @override
  String get meteredCreditsOnly =>
      'Checking private carriers here uses member credits. “Open carrier website” is still free.';

  @override
  String get meteredCreditsOnlyPaid =>
      'Checking statuses here uses member credits. “Open carrier website” is still free.';

  @override
  String meteredRecheckOnly(int days) {
    return 'No credits left. Numbers you checked in the last $days days can still be re-checked for free; new numbers need a top-up.';
  }

  @override
  String checkInSiteRecheckHint(int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count credits left. Free if you checked this number in the last $days days.',
      one:
          '1 credit left. Free if you checked this number in the last $days days.',
    );
    return '$_temp0';
  }

  @override
  String get meteredSignInButton => 'Sign in to use credits';

  @override
  String get meteredTopUpButton => 'Top up credits';

  @override
  String get meteredAccountNewTab =>
      'Opens in a new tab. Your list here stays.';

  @override
  String checkInSiteCreditHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count credits left.',
      one: '1 credit left.',
    );
    return '$_temp0';
  }

  @override
  String pageRange(String from, String to, String total) {
    return 'Showing $from–$to of $total';
  }

  @override
  String get pagePrevious => 'Previous page';

  @override
  String get pageNext => 'Next page';

  @override
  String pageNumber(int page) {
    return 'Page $page';
  }

  @override
  String get backToTop => 'Back to top';

  @override
  String billAlreadyAdded(String fileName) {
    return '“$fileName” is already here, so it was not added again. To read it again, remove the first one.';
  }

  @override
  String billSameAsAdded(String fileName, String addedName) {
    return '“$fileName” is the same bill as “$addedName”, so it was not added again.';
  }
}
