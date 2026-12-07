import 'package:flutter/material.dart';
import 'package:trackbatch/core/carriers/carrier.dart';
import 'package:trackbatch/core/l10n/carrier_names.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/features/tracking/bloc/service_info_cubit.dart';
import 'package:trackbatch/shared/widgets/composites/error_box.dart';

class ServiceBanner extends StatelessWidget {
  const ServiceBanner({
    super.key,
    required this.state,
    required this.unavailableCarriers,
    required this.onRetry,
  });

  final ServiceInfoState state;
  final Set<Carrier> unavailableCarriers;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final info = state.info;
    if (state.status == ServiceInfoStatus.failed) {
      return ErrorBox(
        tone: ErrorBoxTone.warning,
        message: l10n.serviceInfoFailed,
        actionLabel: l10n.retryButton,
        onAction: onRetry,
      );
    }
    if (info == null) {
      return const SizedBox.shrink();
    }
    if (!info.trackingConfigured) {
      return ErrorBox(
        tone: ErrorBoxTone.info,
        message: l10n.trackingNotConfiguredBanner,
      );
    }
    if (unavailableCarriers.isNotEmpty) {
      return ErrorBox(
        tone: ErrorBoxTone.info,
        message: l10n.trackingPartiallyConfigured(
          unavailableCarriers.map(l10n.carrierName).join(', '),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}
