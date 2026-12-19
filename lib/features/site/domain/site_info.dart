import 'package:equatable/equatable.dart';

String _text(Object? value) => value is String ? value : '';

enum SupportDays {
  monSat('mon-sat'),
  monFri('mon-fri'),
  everyday('everyday');

  const SupportDays(this.code);

  final String code;

  static SupportDays? fromCode(Object? code) {
    for (final days in values) {
      if (days.code == code) {
        return days;
      }
    }
    return null;
  }
}

class SupportInfo extends Equatable {
  const SupportInfo({this.phone = '', this.tel, this.hours = '', this.days});

  factory SupportInfo.fromJson(Map<String, Object?> json) {
    final tel = Uri.tryParse(_text(json['tel']));
    return SupportInfo(
      phone: (_text(json['phone'])).trim(),
      tel: tel != null && tel.scheme == 'tel' ? tel : null,
      hours: (_text(json['hours'])).trim(),
      days: SupportDays.fromCode(json['days']),
    );
  }

  final String phone;
  final Uri? tel;
  final String hours;
  final SupportDays? days;

  @override
  List<Object?> get props => [phone, tel, hours, days];
}

class SponsorInfo extends Equatable {
  const SponsorInfo({this.title = '', this.link, this.image});

  factory SponsorInfo.fromJson(Map<String, Object?> json) {
    final link = Uri.tryParse(_text(json['link']));
    final image = _text(json['imageUrl']);
    return SponsorInfo(
      title: (_text(json['title'])).trim(),
      link:
          link != null &&
                  link.hasAuthority &&
                  (link.scheme == 'https' || link.scheme == 'http')
              ? link
              : null,
      image: image.startsWith('/media/sponsor/') ? image : null,
    );
  }

  final String title;
  final Uri? link;
  final String? image;

  bool get hasAd => image != null;

  @override
  List<Object?> get props => [title, link, image];
}

class AdBoxSize extends Equatable {
  const AdBoxSize(this.width, this.height);

  static AdBoxSize? parse(Object? text) {
    final match = RegExp(r'^(\d{1,4})x(\d{1,4})$').firstMatch(_text(text));
    if (match == null) {
      return null;
    }
    final width = int.parse(match.group(1)!);
    final height = int.parse(match.group(2)!);
    return width > 0 && height > 0 ? AdBoxSize(width, height) : null;
  }

  final int width;
  final int height;

  String get text => '${width}x$height';

  @override
  List<Object?> get props => [width, height];
}

class GoogleAdInfo extends Equatable {
  const GoogleAdInfo({
    required this.frame,
    required this.desktop,
    required this.mobile,
  });

  static const framePath = '/ads/frame';
  static const desktopWidth = 768.0;

  static GoogleAdInfo? fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      return null;
    }
    final desktop = AdBoxSize.parse(json['desktop']);
    final mobile = AdBoxSize.parse(json['mobile']);
    if (json['frame'] != framePath || desktop == null || mobile == null) {
      return null;
    }
    return GoogleAdInfo(frame: framePath, desktop: desktop, mobile: mobile);
  }

  final String frame;
  final AdBoxSize desktop;
  final AdBoxSize mobile;

  AdBoxSize sizeFor(double screenWidth) =>
      screenWidth >= desktopWidth ? desktop : mobile;

  Uri source(AdBoxSize size) =>
      Uri(path: frame, queryParameters: {'size': size.text});

  @override
  List<Object?> get props => [frame, desktop, mobile];
}

enum CreditWarning { empty, low, expiring }

class MemberSummary extends Equatable {
  const MemberSummary({
    required this.credits,
    this.lowCredits = 20,
    this.expiringCredits = 0,
    this.expiresOn,
    this.expiringSoon = false,
    this.pendingTransfers = 0,
    this.transferOpen = false,
  });

  static MemberSummary? fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      return null;
    }
    int whole(String key) => (json[key] as num?)?.toInt() ?? 0;
    return MemberSummary(
      credits: whole('credits'),
      lowCredits: whole('lowCredits'),
      expiringCredits: whole('expiringCredits'),
      expiresOn: DateTime.tryParse(_text(json['expiresOn'])),
      expiringSoon: json['expiringSoon'] == true,
      pendingTransfers: whole('pendingTransfers'),
      transferOpen: json['transferOpen'] == true,
    );
  }

  final int credits;
  final int lowCredits;
  final int expiringCredits;
  final DateTime? expiresOn;
  final bool expiringSoon;
  final int pendingTransfers;
  final bool transferOpen;

  MemberSummary withCredits(int? live) =>
      live == null || live == credits
          ? this
          : MemberSummary(
            credits: live,
            lowCredits: lowCredits,
            expiringCredits: expiringCredits,
            expiresOn: expiresOn,
            expiringSoon: expiringSoon,
            pendingTransfers: pendingTransfers,
            transferOpen: transferOpen,
          );

  List<CreditWarning> get warnings => [
    if (credits <= 0)
      CreditWarning.empty
    else if (credits <= lowCredits)
      CreditWarning.low,
    if (expiringSoon && expiringCredits > 0 && expiresOn != null)
      CreditWarning.expiring,
  ];

  @override
  List<Object?> get props => [
    credits,
    lowCredits,
    expiringCredits,
    expiresOn,
    expiringSoon,
    pendingTransfers,
    transferOpen,
  ];
}

class SiteInfo extends Equatable {
  const SiteInfo({
    this.adsEnabled = false,
    this.membersEnabled = false,
    this.signedIn = false,
    this.member,
    this.support,
    this.chatEnabled = false,
    this.chatActive = false,
    this.sponsor,
    this.googleAd,
  });

  factory SiteInfo.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      return const SiteInfo();
    }
    final support = json['support'];
    final chat = json['chat'];
    final sponsor = json['sponsor'];
    return SiteInfo(
      adsEnabled: json['adsEnabled'] == true,
      membersEnabled: json['membersEnabled'] == true,
      signedIn: json['signedIn'] == true,
      member:
          json['signedIn'] == true
              ? MemberSummary.fromJson(json['member'])
              : null,
      support:
          support is Map<String, Object?>
              ? SupportInfo.fromJson(support)
              : null,
      chatEnabled: chat is Map<String, Object?>,
      chatActive: chat is Map<String, Object?> && chat['active'] == true,
      sponsor:
          sponsor is Map<String, Object?>
              ? SponsorInfo.fromJson(sponsor)
              : null,
      googleAd: GoogleAdInfo.fromJson(json['googleAd']),
    );
  }

  final bool adsEnabled;
  final bool membersEnabled;
  final bool signedIn;
  final MemberSummary? member;
  final SupportInfo? support;
  final bool chatEnabled;
  final bool chatActive;
  final SponsorInfo? sponsor;
  final GoogleAdInfo? googleAd;

  @override
  List<Object?> get props => [
    adsEnabled,
    membersEnabled,
    signedIn,
    member,
    support,
    chatEnabled,
    chatActive,
    sponsor,
    googleAd,
  ];
}
