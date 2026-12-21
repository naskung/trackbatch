import 'package:equatable/equatable.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/features/site/domain/site_info.dart';

int _int(Map<String, Object?> json, String key) =>
    (json[key] as num?)?.toInt() ?? 0;

enum MeteredSource { free, credits }

class AccountInfo extends Equatable {
  const AccountInfo({
    required this.signedIn,
    required this.credits,
    this.freeRechecks = 0,
  });

  factory AccountInfo.fromJson(Map<String, Object?> json) => AccountInfo(
    signedIn: json['signedIn'] == true,
    credits: _int(json, 'credits'),
    freeRechecks: _int(json, 'freeRechecks'),
  );

  final bool signedIn;
  final int credits;
  final int freeRechecks;

  @override
  List<Object?> get props => [signedIn, credits, freeRechecks];
}

class MeteredQuota extends Equatable {
  const MeteredQuota({
    required this.monthlyLimit,
    required this.usedThisMonth,
    required this.todayLimit,
    required this.usedToday,
    required this.clientLimit,
    required this.clientUsedToday,
    required this.available,
    this.source = MeteredSource.free,
  });

  factory MeteredQuota.fromJson(Map<String, Object?> json) => MeteredQuota(
    monthlyLimit: _int(json, 'monthlyLimit'),
    usedThisMonth: _int(json, 'usedThisMonth'),
    todayLimit: _int(json, 'todayLimit'),
    usedToday: _int(json, 'usedToday'),
    clientLimit: _int(json, 'clientLimit'),
    clientUsedToday: _int(json, 'clientUsedToday'),
    available: _int(json, 'available'),
    source:
        json['source'] == 'credits'
            ? MeteredSource.credits
            : MeteredSource.free,
  );

  final int monthlyLimit;
  final int usedThisMonth;
  final int todayLimit;
  final int usedToday;
  final int clientLimit;
  final int clientUsedToday;
  final int available;
  final MeteredSource source;

  @override
  List<Object?> get props => [
    monthlyLimit,
    usedThisMonth,
    todayLimit,
    usedToday,
    clientLimit,
    clientUsedToday,
    available,
    source,
  ];
}

class QuotaInfo extends Equatable {
  const QuotaInfo({
    required this.dailyLimit,
    required this.usedToday,
    required this.clientLimit,
    required this.clientUsedToday,
    this.metered,
    this.account,
  });

  factory QuotaInfo.fromJson(Map<String, Object?> json, {Object? account}) {
    final metered = json['metered'];
    return QuotaInfo(
      dailyLimit: _int(json, 'dailyLimit'),
      usedToday: _int(json, 'usedToday'),
      clientLimit: _int(json, 'clientLimit'),
      clientUsedToday: _int(json, 'clientUsedToday'),
      metered:
          metered is Map<String, Object?>
              ? MeteredQuota.fromJson(metered)
              : null,
      account:
          account is Map<String, Object?>
              ? AccountInfo.fromJson(account)
              : null,
    );
  }

  final int dailyLimit;
  final int usedToday;
  final int clientLimit;
  final int clientUsedToday;
  final MeteredQuota? metered;
  final AccountInfo? account;

  int get meteredAvailable => metered?.available ?? 0;

  bool get usingCredits => metered?.source == MeteredSource.credits;

  bool get noFreeMetered => metered != null && metered!.monthlyLimit == 0;

  bool get freeMeteredOff => noFreeMetered && !usingCredits;

  @override
  List<Object?> get props => [
    dailyLimit,
    usedToday,
    clientLimit,
    clientUsedToday,
    metered,
    account,
  ];
}

enum CheckOption { checkAll, inSite, inSiteUsedUp, carrierSiteOnly }

class ServiceInfo extends Equatable {
  const ServiceInfo({
    required this.trackingConfigured,
    required this.maxItemsPerRequest,
    required this.availableCarriers,
    this.meteredCarriers = const {},
    this.quota,
    this.site = const SiteInfo(),
  });

  factory ServiceInfo.fromJson(Map<String, Object?> json) {
    final available = <Carrier>{};
    final metered = <Carrier>{};
    for (final item in (json['carriers'] as List<Object?>? ?? const [])) {
      if (item is Map<String, Object?> && item['trackingAvailable'] == true) {
        final carrier = Carrier.fromCode(item['code'] as String?);
        if (carrier != null) {
          available.add(carrier);
          if (item['metered'] == true) {
            metered.add(carrier);
          }
        }
      }
    }
    final quota = json['quota'];
    return ServiceInfo(
      trackingConfigured: json['trackingConfigured'] == true,
      maxItemsPerRequest: (json['maxItemsPerRequest'] as num?)?.toInt() ?? 50,
      availableCarriers: available,
      meteredCarriers: metered,
      quota:
          quota is Map<String, Object?>
              ? QuotaInfo.fromJson(quota, account: json['account'])
              : null,
      site: SiteInfo.fromJson(json['site']),
    );
  }

  final bool trackingConfigured;
  final int maxItemsPerRequest;
  final Set<Carrier> availableCarriers;
  final Set<Carrier> meteredCarriers;
  final QuotaInfo? quota;
  final SiteInfo site;

  bool canTrack(Carrier carrier) =>
      trackingConfigured && availableCarriers.contains(carrier);

  bool isMetered(Carrier carrier) => meteredCarriers.contains(carrier);

  bool canCheckFree(Carrier carrier) =>
      canTrack(carrier) && !isMetered(carrier);

  bool canCheckMetered(Carrier carrier) =>
      canTrack(carrier) && isMetered(carrier);

  CheckOption optionFor(Carrier carrier, {required int meteredAvailable}) {
    if (!canTrack(carrier)) {
      return CheckOption.carrierSiteOnly;
    }
    if (!isMetered(carrier)) {
      return CheckOption.checkAll;
    }
    return meteredAvailable > 0 ? CheckOption.inSite : CheckOption.inSiteUsedUp;
  }

  @override
  List<Object?> get props => [
    trackingConfigured,
    maxItemsPerRequest,
    availableCarriers,
    meteredCarriers,
    quota,
    site,
  ];
}
