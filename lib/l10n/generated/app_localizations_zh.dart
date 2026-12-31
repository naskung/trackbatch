// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => '整单查件';

  @override
  String get navHome => '首页';

  @override
  String get navNearby => '附近快递点';

  @override
  String get navGuide => '使用指南';

  @override
  String get navArticles => '文章';

  @override
  String get navPrivacy => '隐私';

  @override
  String get navTerms => '条款与退款';

  @override
  String get languageLabel => '语言';

  @override
  String get navStart => '开始查件';

  @override
  String get navAccount => '我的账户';

  @override
  String get navSignIn => '登录';

  @override
  String get accountMenuTooltip => '账户菜单';

  @override
  String get accountMenuBalance => '剩余点数';

  @override
  String accountMenuCredits(String credits) {
    return '$credits 点';
  }

  @override
  String accountMenuCheckable(String credits) {
    return '还可以查询 $credits 个私营快递单号';
  }

  @override
  String accountMenuCheckablePaid(String credits) {
    return '还可以查询 $credits 个单号';
  }

  @override
  String get accountWarnEmpty => '点数已用完。充值前只能在每日免费额度内查询私营快递。';

  @override
  String get accountWarnEmptyCredits =>
      '点数已用完。充值后可继续在本站查询民营快递，也可以免费点击“打开快递官网”。';

  @override
  String get accountWarnEmptyPaid => '点数已用完。充值后可继续在本站查询，也可以免费点击“打开快递官网”。';

  @override
  String accountWarnLow(String credits) {
    return '点数快用完了，只能再查 $credits 个单号。';
  }

  @override
  String accountWarnExpiring(String credits, String date) {
    return '$credits 点将于 $date 到期，请在此之前用完。';
  }

  @override
  String accountMenuPending(String count) {
    return '$count 笔转账待核实';
  }

  @override
  String get accountMenuTopUp => '充值';

  @override
  String get accountMenuTransfer => '提交转账';

  @override
  String get accountMenuSignOut => '退出登录';

  @override
  String get footerFree => '在每日额度内免费使用，无需注册。';

  @override
  String get footerFreePaid => '读取账单和导出 Excel 免费，在本站查询状态需使用会员点数。';

  @override
  String get footerSupport => '客服：';

  @override
  String footerSupportHours(String hours, String days) {
    return '$days $hours';
  }

  @override
  String get supportDaysMonSat => '周一至周六';

  @override
  String get supportDaysMonFri => '周一至周五';

  @override
  String get supportDaysEveryday => '每天';

  @override
  String footerOnline(int count) {
    final intl.NumberFormat countNumberFormat = intl
        .NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '当前在线 $countString 人';
  }

  @override
  String footerVisitors(int count) {
    final intl.NumberFormat countNumberFormat = intl
        .NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '累计访客 $countString 人';
  }

  @override
  String footerVersion(String version) {
    return '版本 $version';
  }

  @override
  String get footerCookies => 'Cookie 设置';

  @override
  String get consentLabel => 'Cookie 同意';

  @override
  String get consentBody =>
      '本站使用 Cookie 和浏览器存储来记住你选择的语言，并统计新访客和回访者的人数。如果拒绝，网站仍可正常使用，只是语言设置在关闭浏览器后就会失效。';

  @override
  String get consentBodyAds =>
      '本站使用 Cookie 来记住你选择的语言、统计新访客和回访者的人数，并允许 Google 在网站页面上展示广告。如果拒绝，网站仍可正常使用，但不会展示 Google 广告，语言设置在关闭浏览器后就会失效。';

  @override
  String get consentMore => '了解详情';

  @override
  String get consentAccept => '接受';

  @override
  String get consentDecline => '拒绝';

  @override
  String get chatTitle => '联系客服';

  @override
  String get chatOpen => '在线咨询';

  @override
  String get chatClose => '关闭聊天';

  @override
  String get chatNote => '直接提问即可，客服会在这里回复。请勿在聊天中发送客户姓名、地址、电话或单号。';

  @override
  String chatHours(String days, String hours) {
    return '客服回复时间：$days $hours。';
  }

  @override
  String get chatYou => '你';

  @override
  String get chatTeam => '客服';

  @override
  String get chatUnread => '客服有新消息';

  @override
  String get chatErrorSend => '消息发送失败，请重试。';

  @override
  String get chatErrorLimit => '发送太频繁，请稍后再试。';

  @override
  String get chatErrorLong => '消息不能超过 1,000 个字符。';

  @override
  String get chatErrorClosed => '聊天暂时关闭，请改用电话联系。';

  @override
  String get chatInputLabel => '发给客服的消息';

  @override
  String get chatPlaceholder => '输入消息…';

  @override
  String get chatSend => '发送';

  @override
  String get adLabel => '广告';

  @override
  String get adClose => '关闭广告';

  @override
  String get sponsorEmptyTitle => '广告位招租';

  @override
  String get sponsorEmptyBody => '想在这里投放广告？请联系客服。';

  @override
  String sponsorCall(String phone) {
    return '电话 $phone';
  }

  @override
  String adShowSlide(int n) {
    return '查看第 $n 个广告';
  }

  @override
  String get dropZoneTitle => '把 PDF、Excel 账单或账单照片拖到这里';

  @override
  String get dropZoneSubtitle =>
      '可一次选择多个文件，支持 .pdf、.xlsx 以及 .jpg、.png、.webp 图片';

  @override
  String get dropZoneActive => '松开即可添加文件';

  @override
  String get pickFilesButton => '选择文件';

  @override
  String get addMoreFilesButton => '添加文件';

  @override
  String get clearAllButton => '全部清除';

  @override
  String get clearAllConfirmTitle => '清除全部数据？';

  @override
  String get clearAllConfirmBody => '本页的所有项目和查询结果都会被清除，你设备上的文件不受影响。';

  @override
  String get leavePageConfirmTitle => '离开此页面？';

  @override
  String get leavePageConfirmBody =>
      '本页的项目和查询结果将被清除，返回后需要重新导入文件并查询。你设备上的文件不受影响。';

  @override
  String get leavePageButton => '离开页面';

  @override
  String get privacyNote => '文件和图片在浏览器中读取，只发送快递公司和单号用于查询状态。';

  @override
  String readingFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '正在读取 $count 个文件…',
    );
    return '$_temp0';
  }

  @override
  String fileUnsupported(String fileName) {
    return '$fileName：只支持 .pdf、.xlsx、.jpg、.png 和 .webp 文件';
  }

  @override
  String fileTooLarge(String fileName, int limitMb) {
    return '$fileName：文件超过 $limitMb MB';
  }

  @override
  String fileReadFailed(String fileName) {
    return '$fileName：无法读取文件';
  }

  @override
  String pdfPasswordProtected(String fileName) {
    return '$fileName：PDF 有密码，请先另存为无密码文件';
  }

  @override
  String pdfUnreadable(String fileName) {
    return '$fileName：无法打开 PDF';
  }

  @override
  String pdfNoText(String fileName) {
    return '$fileName：没有找到可读取的文字。如果是扫描件，请重新扫描或拍得更清晰。';
  }

  @override
  String pdfPageNoText(String fileName, int page) {
    return '$fileName 第 $page 页：没有可读取的文字';
  }

  @override
  String pdfPageUnreadable(String fileName, int page) {
    return '$fileName 第 $page 页：无法读取此页';
  }

  @override
  String pdfNoTrackingNumbers(String fileName) {
    return '$fileName：未找到支持的单号';
  }

  @override
  String xlsxUnreadable(String fileName) {
    return '$fileName：无法打开 Excel 文件（支持 .xlsx）';
  }

  @override
  String xlsxNoSheets(String fileName) {
    return '$fileName：没有包含数据的工作表';
  }

  @override
  String skippedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已跳过 $count 行非包裹项目',
    );
    return '$_temp0';
  }

  @override
  String sourcePdfLabel(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages 页',
    );
    return 'PDF · $_temp0';
  }

  @override
  String sourceExcelLabel(String sheet) {
    return 'Excel · 工作表 $sheet';
  }

  @override
  String get removeSourceTooltip => '移除此账单';

  @override
  String get summaryTotal => '全部';

  @override
  String get summaryDelivered => '已签收';

  @override
  String get summaryInTransit => '运输中';

  @override
  String get summaryNeedsAttention => '需核对';

  @override
  String get summaryNotChecked => '未查询';

  @override
  String get excelMappingTitle => '列设置';

  @override
  String get excelSheetLabel => '工作表';

  @override
  String get excelHeaderRowLabel => '表头行';

  @override
  String get excelNoHeaderRow => '无表头';

  @override
  String excelRowNumber(int row) {
    return '第 $row 行';
  }

  @override
  String get excelTrackingColumnLabel => '单号列';

  @override
  String get excelCarrierColumnLabel => '快递公司列';

  @override
  String get excelNoCarrierColumn => '没有快递公司列';

  @override
  String get excelNameColumnLabel => '收件人姓名列';

  @override
  String get excelNoNameColumn => '没有姓名列';

  @override
  String get excelNoColumnSelected => '未选择';

  @override
  String get excelDefaultCarrierLabel => '整个文件使用的快递公司';

  @override
  String get excelDefaultCarrierNone => '按单号格式推断';

  @override
  String excelColumnOption(String column, String header) {
    return '$column：$header';
  }

  @override
  String get excelChooseTrackingColumn => '请选择单号列以读取项目';

  @override
  String get sectionBills => '已导入的账单';

  @override
  String get sectionParcels => '包裹列表';

  @override
  String checkAllButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '查询全部状态（$count）',
    );
    return '$_temp0';
  }

  @override
  String retryFailedButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '仅重试失败项（$count）',
    );
    return '$_temp0';
  }

  @override
  String get downloadExcelButton => '下载 Excel';

  @override
  String checkingProgress(int done, int total) {
    return '正在查询 $done/$total';
  }

  @override
  String checkFinished(int done, int total) {
    return '已查询 $done/$total';
  }

  @override
  String waitingNotice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还有 $count 个单号在等待快递公司的数据，系统会自动更新，请保持页面打开，无需再次点击。',
    );
    return '$_temp0';
  }

  @override
  String get nothingToCheck => '没有可查询的项目，请先修改需核对的项目。';

  @override
  String get trackingNotConfiguredBanner =>
      '尚未设置物流查询服务。你仍可导入、核对、导出 Excel 并打开快递官网。';

  @override
  String trackingPartiallyConfigured(String carriers) {
    return '本站暂时无法查询 $carriers。请在各项目点击“打开快递官网”，会自动带上单号。';
  }

  @override
  String get serviceInfoFailed => '无法连接服务器，仍可导入和导出文件。';

  @override
  String get retryButton => '重试';

  @override
  String get blockingQuotaExceeded =>
      '今日查询额度已用完。已查询的项目会继续显示，其余项目可打开快递官网查看，或明天再试。';

  @override
  String get blockingCreditsRequired =>
      '点数不足。已查询的项目会继续显示，其余单号请在会员页面充值后再次点击“立即查询”，或点击“打开快递官网”。';

  @override
  String get blockingRateLimited => '请求过于频繁，请稍后重试。';

  @override
  String get blockingServiceUnavailable => '物流查询服务暂时不可用，请稍后重试失败项。';

  @override
  String get blockingNetwork => '无法连接服务器，请检查网络后重试。';

  @override
  String meteredSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '民营快递 $count 个单号',
    );
    return '$_temp0';
  }

  @override
  String meteredSectionTitlePaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '尚未查询 $count 个单号',
    );
    return '$_temp0';
  }

  @override
  String get meteredSectionBody =>
      '在任一项目点击“打开快递官网”，会免费打开已填好单号的快递官网。也可以在本站查询，但每天数量有限，因为民营快递的查询服务按单号收费。';

  @override
  String get meteredSectionBodyCredits =>
      '在任一项目点击“打开快递官网”，会免费打开已填好单号的快递官网。也可以使用会员点数在本站查询，每个单号 1 点，因为民营快递的查询服务按单号收费。';

  @override
  String meteredSectionBodyPaid(int days) {
    return '点击“立即查询”即可用会员点数查询状态，每个单号 1 点，所有快递（包括泰国邮政）都一样。查询过的单号 $days 天内重复查询免费，查询失败会退回点数。也可以在任一项目点击“打开快递官网”免费在官网查看。';
  }

  @override
  String meteredAvailableToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '今天还可免费查询 $count 个单号',
    );
    return '$_temp0';
  }

  @override
  String get meteredUsedUp => '今天的免费查询额度已用完，仍可点击“打开快递官网”。';

  @override
  String checkMeteredButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '立即查询 $count 个',
    );
    return '$_temp0';
  }

  @override
  String checkMeteredCreditsButton(int count, int credits) {
    String _temp0 = intl.Intl.pluralLogic(
      credits,
      locale: localeName,
      other: '立即查询 $count 个 · 最多 $credits 点',
    );
    return '$_temp0';
  }

  @override
  String get checkMeteredFreeButton => '免费重查已查过的单号';

  @override
  String get checkInSiteButton => '立即查询';

  @override
  String get checkInSiteCreditButton => '立即查询 · 1 点';

  @override
  String checkInSiteHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '使用 1 次免费查询额度，今天剩余 $count 次。',
    );
    return '$_temp0';
  }

  @override
  String get detailNotCheckedMetered => '尚未查询。点击“打开快递官网”或“立即查询”。';

  @override
  String get detailNotCheckedLinkOnly => '本站暂时无法查询该快递，请点击“打开快递官网”查看状态。';

  @override
  String quotaInfo(int used, int limit) {
    return '今日已用额度 $used/$limit';
  }

  @override
  String get searchHint => '搜索单号或收件人';

  @override
  String get searchClear => '清除搜索';

  @override
  String get filterAllBills => '全部账单';

  @override
  String get filterAllCarriers => '全部快递';

  @override
  String get viewGroupedByBill => '按账单';

  @override
  String get viewAllInOne => '合并列表';

  @override
  String get noResultsForFilter => '没有符合筛选条件的项目';

  @override
  String get clearFilters => '清除筛选';

  @override
  String resultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 项',
    );
    return '$_temp0';
  }

  @override
  String get columnTrackingNumber => '单号';

  @override
  String get columnCarrier => '快递公司';

  @override
  String get columnStatus => '状态';

  @override
  String get columnEventTime => '事件时间';

  @override
  String get columnCheckedAt => '查询时间';

  @override
  String get columnSource => '来源';

  @override
  String get columnNo => '序号';

  @override
  String get columnRecipient => '收件人';

  @override
  String get carrierFlash => 'Flash Express';

  @override
  String get carrierThailandPost => '泰国邮政';

  @override
  String get carrierKex => 'KEX Express（Kerry）';

  @override
  String get carrierJt => 'J&T Express';

  @override
  String get carrierSpx => 'Shopee Express（SPX）';

  @override
  String get carrierLex => 'Lazada Express（LEX）';

  @override
  String get carrierNinjaVan => 'Ninja Van';

  @override
  String get carrierBest => 'BEST Express';

  @override
  String get carrierNim => 'Nim Express';

  @override
  String get carrierOther => '自动识别快递公司';

  @override
  String carrierOtherWithLabel(String label) {
    return '$label（自动识别）';
  }

  @override
  String get statusInfoReceived => '已收到信息';

  @override
  String get statusInTransit => '运输中';

  @override
  String get statusOutForDelivery => '派送中';

  @override
  String get statusAwaitingPickup => '待自提';

  @override
  String get statusDelivered => '已签收';

  @override
  String get statusDeliveryFailed => '派送失败';

  @override
  String get statusReturning => '退回中';

  @override
  String get statusException => '异常';

  @override
  String get statusExpired => '信息过期';

  @override
  String get statusNotFound => '查无信息';

  @override
  String get statusUnknown => '状态未知';

  @override
  String get statusNotChecked => '未查询';

  @override
  String get statusChecking => '查询中';

  @override
  String get statusWaiting => '等待数据';

  @override
  String get statusNoDataYet => '暂无数据';

  @override
  String get waitingDetail => '此行会自动更新，无需再次点击';

  @override
  String get waitingDetailLong =>
      '系统尚未取得该单号的数据，每半分钟自动重新查询，最长 10 分钟。请保持页面打开，或点击“打开快递官网”查看当前状态。';

  @override
  String get statusCheckFailed => '查询失败';

  @override
  String get statusNeedsReview => '需核对';

  @override
  String get errorInvalidNumber => '单号格式无效';

  @override
  String get errorUnsupportedCarrier => '暂不支持此快递公司';

  @override
  String get errorCarrierNotDetected => '无法识别此单号的快递公司，请为此行选择快递公司后重新查询';

  @override
  String get errorNotConfigured => '尚未设置物流查询服务';

  @override
  String get errorQuotaExceeded => '超出今日额度';

  @override
  String get errorCreditsRequired => '点数不足，请充值后重新查询';

  @override
  String get errorProviderUnavailable => '物流查询服务不可用';

  @override
  String get errorProviderRejected => '服务商拒绝了此单号';

  @override
  String get errorProviderRateLimited => '服务商限制频率，请重试';

  @override
  String get errorProviderPending => '尚未取得该单号的数据，未扣点数。可点击“打开快递官网”查看当前状态';

  @override
  String get errorTimeout => '请求超时';

  @override
  String get errorNetwork => '无法连接服务器';

  @override
  String get errorRateLimited => '请求过于频繁';

  @override
  String get errorUnknown => '发生错误';

  @override
  String get issueInvalidNumber => '单号格式与所选快递公司不符';

  @override
  String issueCarrierMismatch(String label) {
    return '文件中的快递标签（$label）与单号格式不符';
  }

  @override
  String get issuePrecisionLost => 'Excel 已对该数字四舍五入导致数据丢失，请对照原始数据修改。';

  @override
  String get issueLeadingZerosMaybeLost => '可能缺少前导 0，请对照原始数据。';

  @override
  String get issueLeadingZerosRestored => '已根据单元格格式恢复前导 0';

  @override
  String issueDuplicate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此单号出现在 $count 行，只查询一次',
    );
    return '$_temp0';
  }

  @override
  String originPdfPage(int page) {
    return '第 $page 页';
  }

  @override
  String originExcelRow(int row) {
    return '第 $row 行';
  }

  @override
  String get editEntryTitle => '编辑项目';

  @override
  String get editTrackingNumberLabel => '单号';

  @override
  String get editCarrierLabel => '快递公司';

  @override
  String get saveButton => '保存';

  @override
  String get cancelButton => '取消';

  @override
  String get editButton => '编辑';

  @override
  String get removeEntryConfirmTitle => '删除此项目？';

  @override
  String removeEntryConfirmBody(String trackingNumber) {
    return '$trackingNumber 将不会被查询，也不会出现在 PDF 导出中';
  }

  @override
  String get removeButton => '删除';

  @override
  String get trackingNumberRequired => '请输入单号';

  @override
  String get detailTitle => '包裹详情';

  @override
  String get detailSource => '来源';

  @override
  String detailRecipient(String name) {
    return '收件人：$name';
  }

  @override
  String get detailCurrentStatus => '当前状态';

  @override
  String get detailTimeline => '物流轨迹';

  @override
  String get detailOnlyLatest => '快递公司只提供了最新事件';

  @override
  String get detailNoEvents => '快递公司暂无事件';

  @override
  String get detailNotCheckedYet => '尚未查询，点击“查询全部状态”查看结果。';

  @override
  String detailCheckedAt(String time) {
    return '查询于 $time';
  }

  @override
  String get detailFromCache => '来自缓存';

  @override
  String detailStatusFromCarrier(String text) {
    return '快递公司信息：$text';
  }

  @override
  String get openCarrierWebsite => '打开快递官网';

  @override
  String get openOfficialSearch => '打开官方查询页';

  @override
  String get copyTrackingNumber => '复制单号';

  @override
  String copiedTrackingNumber(String trackingNumber) {
    return '已复制 $trackingNumber';
  }

  @override
  String get closeButton => '关闭';

  @override
  String get noDirectLinkHint => '此快递公司没有直达链接，请复制单号后粘贴到官方查询页。';

  @override
  String get carrierLinksUnavailable => '尚不知道此单号属于哪家快递公司，可复制单号到快递官网查询';

  @override
  String get noEntriesTitle => '还没有单号';

  @override
  String get noEntriesBody => '请查看每个文件的提示，或参阅使用指南';

  @override
  String get exportFailed => '无法生成 Excel 文件';

  @override
  String exportReady(String fileName) {
    return '已下载 $fileName';
  }

  @override
  String get exportColumnNo => '序号';

  @override
  String get exportColumnBill => '账单';

  @override
  String get exportColumnPage => '页码';

  @override
  String get exportColumnBillLabel => '账单上的快递标签';

  @override
  String get exportColumnStatus => '状态';

  @override
  String get exportColumnDetail => '详情';

  @override
  String get exportColumnEventTime => '最新事件时间';

  @override
  String get exportColumnCheckedAt => '查询时间';

  @override
  String get exportColumnNote => '备注';

  @override
  String exportEditedNumber(String trackingNumber) {
    return '单号已更正为 $trackingNumber';
  }

  @override
  String get exportRemovedRow => '未查询（已从列表删除）';

  @override
  String get loading => '加载中…';

  @override
  String get noValue => '—';

  @override
  String get sourceImageLabel => '图片';

  @override
  String get sourceManualTitle => '手动输入的单号';

  @override
  String get sourceManualLabel => '手动输入';

  @override
  String get typedNumberTitle => '查询单号，无需知道快递公司';

  @override
  String get typedNumberHelp =>
      '输入或粘贴单号。知道快递公司可直接选择；不知道的话，系统会根据单号格式判断或交给查询服务识别。多个单号用逗号分隔。';

  @override
  String get typedNumberHint => '例如 EF123456789TH';

  @override
  String get typedNumberButton => '查询';

  @override
  String get typedNumberEmpty => '请先输入单号。';

  @override
  String typedNumberInvalid(String numbers) {
    return '$numbers 不是有效的单号格式（8–30 位英文字母和数字）。';
  }

  @override
  String get chooseCarrierButton => '选择快递';

  @override
  String get carrierChoiceTitle => '这个单号属于哪家快递？';

  @override
  String get carrierChoiceUnknown => '系统无法判断该单号属于哪家快递。选择后我们会重新查询。';

  @override
  String carrierChoiceNotFound(String carrier) {
    return '$carrier未找到该单号。如属于其他快递，请在此重新选择。';
  }

  @override
  String carrierChoiceNoData(String carrier) {
    return '尚未从$carrier取得该单号的数据。如属于其他快递，请在此重新选择。';
  }

  @override
  String get carrierChoiceNone => '没有快递公司接受这种单号格式，请先检查单号。';

  @override
  String typedNumberInvalidForCarrier(String numbers, String carrier) {
    return '$numbers 不是$carrier的单号格式';
  }

  @override
  String get carrierLinksTitle => '在快递官网查看';

  @override
  String carrierLinksDirectHint(String carrier) {
    return '打开$carrier的查询页面，并自动填入该单号';
  }

  @override
  String detailEventCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条记录',
    );
    return '$_temp0';
  }

  @override
  String typedNumbersAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $count 个单号加入列表',
      zero: '这些单号已在列表中',
    );
    return '$_temp0';
  }

  @override
  String sourceOcrPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 页从图片识别',
    );
    return '$_temp0';
  }

  @override
  String duplicatesSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已跳过与之前图片重复的 $count 个单号',
    );
    return '$_temp0';
  }

  @override
  String get issuePhotoUncertain => '从图片识别，部分字符可能有误，如 O 与 0、S 与 5。查询前请对照图片。';

  @override
  String get photoSnippetLabel => '账单图片';

  @override
  String get photoSnippetHint => '带下划线的字符容易混淆，如 O/0、S/5、B/8、I/1';

  @override
  String get takePhotoButton => '拍摄账单';

  @override
  String imageUnreadable(String fileName) {
    return '$fileName：无法打开此图片，请另存为 .jpg 或 .png 后重试。';
  }

  @override
  String imageNoText(String fileName) {
    return '$fileName：图片中没有找到文字。请正对账单、光线充足、无阴影重新拍摄。';
  }

  @override
  String imageNoTrackingNumbers(String fileName) {
    return '$fileName：已读取图片，但没有找到单号。请靠近拍摄让数字清晰，或查看指南中的拍摄技巧。';
  }

  @override
  String ocrUnavailable(String fileName) {
    return '$fileName：无法加载图片识别组件，请刷新页面后重新添加文件。';
  }

  @override
  String ocrPageLimit(String fileName, int page) {
    return '$fileName：每个文件最多识别 $page 个图片页面，其余页面未读取。请拆分文件后再添加。';
  }

  @override
  String meteredCreditsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '正在使用会员点数，剩余 $count 点',
    );
    return '$_temp0';
  }

  @override
  String get meteredCreditsOnly => '在本站查询民营快递需使用会员点数，“打开快递官网”仍然免费。';

  @override
  String get meteredCreditsOnlyPaid => '在本站查询状态需使用会员点数，“打开快递官网”仍然免费。';

  @override
  String meteredRecheckOnly(int days) {
    return '点数已用完。最近 $days 天内查询过的单号仍可免费重复查询，新单号需要先充值。';
  }

  @override
  String checkInSiteRecheckHint(int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '剩余 $count 点。若 $days 天内查询过此单号，不重复扣点。',
    );
    return '$_temp0';
  }

  @override
  String get meteredSignInButton => '登录以使用点数';

  @override
  String get meteredTopUpButton => '充值点数';

  @override
  String get meteredAccountNewTab => '在新标签页打开，本页列表会保留。';

  @override
  String checkInSiteCreditHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '剩余 $count 点。',
    );
    return '$_temp0';
  }

  @override
  String pageRange(String from, String to, String total) {
    return '第 $from–$to 条，共 $total 条';
  }

  @override
  String get pagePrevious => '上一页';

  @override
  String get pageNext => '下一页';

  @override
  String pageNumber(int page) {
    return '第 $page 页';
  }

  @override
  String get backToTop => '回到顶部';

  @override
  String billAlreadyAdded(String fileName) {
    return '“$fileName”已经添加过，未重复添加。如需重新读取，请先移除原来的账单。';
  }

  @override
  String billSameAsAdded(String fileName, String addedName) {
    return '“$fileName”与已添加的“$addedName”是同一份账单，未重复添加。';
  }
}
