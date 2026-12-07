import 'package:equatable/equatable.dart';
import 'package:trackbatch/core/carriers/carrier.dart';

class QuotaInfo extends Equatable {
  const QuotaInfo({
    required this.dailyLimit,
    required this.usedToday,
    required this.clientLimit,
    required this.clientUsedToday,
  });

  factory QuotaInfo.fromJson(Map<String, Object?> json) => QuotaInfo(
    dailyLimit: (json['dailyLimit'] as num?)?.toInt() ?? 0,
    usedToday: (json['usedToday'] as num?)?.toInt() ?? 0,
    clientLimit: (json['clientLimit'] as num?)?.toInt() ?? 0,
    clientUsedToday: (json['clientUsedToday'] as num?)?.toInt() ?? 0,
  );

  final int dailyLimit;
  final int usedToday;
  final int clientLimit;
  final int clientUsedToday;

  @override
  List<Object?> get props => [
    dailyLimit,
    usedToday,
    clientLimit,
    clientUsedToday,
  ];
}

class ServiceInfo extends Equatable {
  const ServiceInfo({
    required this.trackingConfigured,
    required this.maxItemsPerRequest,
    required this.availableCarriers,
    this.quota,
  });

  factory ServiceInfo.fromJson(Map<String, Object?> json) {
    final available = <Carrier>{};
    for (final item in (json['carriers'] as List<Object?>? ?? const [])) {
      if (item is Map<String, Object?> && item['trackingAvailable'] == true) {
        final carrier = Carrier.fromCode(item['code'] as String?);
        if (carrier != null) {
          available.add(carrier);
        }
      }
    }
    final quota = json['quota'];
    return ServiceInfo(
      trackingConfigured: json['trackingConfigured'] == true,
      maxItemsPerRequest: (json['maxItemsPerRequest'] as num?)?.toInt() ?? 50,
      availableCarriers: available,
      quota: quota is Map<String, Object?> ? QuotaInfo.fromJson(quota) : null,
    );
  }

  final bool trackingConfigured;
  final int maxItemsPerRequest;
  final Set<Carrier> availableCarriers;
  final QuotaInfo? quota;

  bool canTrack(Carrier carrier) =>
      trackingConfigured && availableCarriers.contains(carrier);

  @override
  List<Object?> get props => [
    trackingConfigured,
    maxItemsPerRequest,
    availableCarriers,
    quota,
  ];
}
