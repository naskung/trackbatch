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

enum AdZone {
  top,
  left,
  right,
  middle,
  bottom,
  corner;

  static AdZone? fromCode(String code) {
    for (final zone in values) {
      if (zone.name == code) {
        return zone;
      }
    }
    return null;
  }
}

class ZoneInfo extends Equatable {
  const ZoneInfo({required this.close, this.items = const []});

  static final _closeKey = RegExp(r'^[a-z]{1,16}$');

  static ZoneInfo? fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      return null;
    }
    final close = _text(json['close']);
    final items = json['items'];
    if (!_closeKey.hasMatch(close)) {
      return null;
    }
    return ZoneInfo(
      close: close,
      items: [
        if (items is List)
          for (final item in items)
            if (item is Map<String, Object?>)
              if (SponsorInfo.fromJson(item) case final ad when ad.hasAd) ad,
      ],
    );
  }

  final String close;
  final List<SponsorInfo> items;

  bool get isEmpty => items.isEmpty;

  @override
  List<Object?> get props => [close, items];
}

enum CreditWarning { empty, low, expiring }

class MemberSummary extends Equatable {
  const MemberSummary({
    required this.credits,
    this.name = '',
    this.picture,
    this.lowCredits = 20,
    this.expiringCredits = 0,
    this.expiresOn,
    this.expiringSoon = false,
    this.pendingTransfers = 0,
    this.transferOpen = false,
    this.creditsOnly = false,
    this.paidOnly = false,
  });

  static MemberSummary? fromJson(Object? json, {bool paidOnly = false}) {
    if (json is! Map<String, Object?>) {
      return null;
    }
    int whole(String key) => (json[key] as num?)?.toInt() ?? 0;
    final picture = _text(json['picture']);
    return MemberSummary(
      name: _text(json['name']).trim(),
      picture: picture.startsWith('/account/picture?') ? picture : null,
      credits: whole('credits'),
      lowCredits: whole('lowCredits'),
      expiringCredits: whole('expiringCredits'),
      expiresOn: DateTime.tryParse(_text(json['expiresOn'])),
      expiringSoon: json['expiringSoon'] == true,
      pendingTransfers: whole('pendingTransfers'),
      transferOpen: json['transferOpen'] == true,
      creditsOnly: json['creditsOnly'] == true,
      paidOnly: paidOnly,
    );
  }

  final int credits;
  final String name;
  final String? picture;
  final int lowCredits;
  final int expiringCredits;
  final DateTime? expiresOn;
  final bool expiringSoon;
  final int pendingTransfers;
  final bool transferOpen;
  final bool creditsOnly;
  final bool paidOnly;

  MemberSummary withCredits(int? live) =>
      live == null || live == credits
          ? this
          : MemberSummary(
            credits: live,
            name: name,
            picture: picture,
            lowCredits: lowCredits,
            expiringCredits: expiringCredits,
            expiresOn: expiresOn,
            expiringSoon: expiringSoon,
            pendingTransfers: pendingTransfers,
            transferOpen: transferOpen,
            creditsOnly: creditsOnly,
            paidOnly: paidOnly,
          );

  String get firstName => name.split(' ').first;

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
    name,
    picture,
    lowCredits,
    expiringCredits,
    expiresOn,
    expiringSoon,
    pendingTransfers,
    transferOpen,
    creditsOnly,
    paidOnly,
  ];
}

class SiteInfo extends Equatable {
  const SiteInfo({
    this.adsEnabled = false,
    this.membersEnabled = false,
    this.paidOnly = false,
    this.freeRecheckDays = 0,
    this.signedIn = false,
    this.member,
    this.support,
    this.chatEnabled = false,
    this.chatActive = false,
    this.zones = const {},
  });

  factory SiteInfo.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      return const SiteInfo();
    }
    final support = json['support'];
    final chat = json['chat'];
    final zones = json['zones'];
    final paidOnly = json['paidOnly'] == true;
    return SiteInfo(
      adsEnabled: json['adsEnabled'] == true,
      membersEnabled: json['membersEnabled'] == true,
      paidOnly: paidOnly,
      freeRecheckDays: switch (json['freeRecheckDays']) {
        final int days when paidOnly && days > 0 => days,
        _ => 0,
      },
      signedIn: json['signedIn'] == true,
      member:
          json['signedIn'] == true
              ? MemberSummary.fromJson(json['member'], paidOnly: paidOnly)
              : null,
      support:
          support is Map<String, Object?>
              ? SupportInfo.fromJson(support)
              : null,
      chatEnabled: chat is Map<String, Object?>,
      chatActive: chat is Map<String, Object?> && chat['active'] == true,
      zones: {
        if (zones is Map<String, Object?>)
          for (final MapEntry(:key, :value) in zones.entries)
            if (AdZone.fromCode(key) case final zone?)
              if (ZoneInfo.fromJson(value) case final info?)
                if (!info.isEmpty || zone == AdZone.right) zone: info,
      },
    );
  }

  final bool adsEnabled;
  final bool membersEnabled;
  final bool paidOnly;
  final int freeRecheckDays;
  final bool signedIn;
  final MemberSummary? member;
  final SupportInfo? support;
  final bool chatEnabled;
  final bool chatActive;
  final Map<AdZone, ZoneInfo> zones;

  @override
  List<Object?> get props => [
    adsEnabled,
    membersEnabled,
    paidOnly,
    freeRecheckDays,
    signedIn,
    member,
    support,
    chatEnabled,
    chatActive,
    zones,
  ];
}
