import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_motion.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/tracking/bloc/tracking_check_state.dart';
import 'package:trackbatch/features/tracking/domain/service_info.dart';
import 'package:trackbatch/shared/widgets/atoms/app_button.dart';
import 'package:trackbatch/shared/widgets/atoms/smooth_size.dart';
import 'package:trackbatch/shared/widgets/composites/error_box.dart';

class CheckActionsBar extends StatelessWidget {
  const CheckActionsBar({
    super.key,
    required this.checkCount,
    required this.meteredCount,
    required this.retryCount,
    this.waitingCount = 0,
    required this.trackingEnabled,
    required this.progress,
    required this.blocking,
    required this.quota,
    required this.exporting,
    required this.canExport,
    required this.onCheck,
    required this.onCheckMetered,
    required this.onRetry,
    required this.onExport,
    required this.onClear,
    this.onSignIn,
    this.onTopUp,
    this.paidOnly = false,
    this.freeRecheckDays = 0,
    this.recheckFree = false,
    this.progressKey,
  });

  final int checkCount;
  final int meteredCount;
  final int retryCount;
  final int waitingCount;
  final bool trackingEnabled;
  final CheckProgress? progress;
  final BlockingIssue? blocking;
  final QuotaInfo? quota;
  final bool exporting;
  final bool canExport;
  final VoidCallback onCheck;
  final VoidCallback onCheckMetered;
  final VoidCallback onRetry;
  final VoidCallback onExport;
  final VoidCallback onClear;
  final VoidCallback? onSignIn;
  final VoidCallback? onTopUp;
  final bool paidOnly;
  final int freeRecheckDays;
  final bool recheckFree;
  final Key? progressKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final progress = this.progress;
    final running = progress?.running ?? false;
    final blocking = this.blocking;
    final quota = this.quota;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: SmoothSize(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (checkCount > 0 || meteredCount == 0)
                    AppButton(
                      label: l10n.checkAllButton(checkCount),
                      icon: Icons.local_shipping_outlined,
                      busy: running,
                      onPressed:
                          trackingEnabled && checkCount > 0 ? onCheck : null,
                    ),
                  if (retryCount > 0 && !running)
                    AppButton(
                      label: l10n.retryFailedButton(retryCount),
                      icon: Icons.refresh,
                      variant: AppButtonVariant.secondary,
                      onPressed: trackingEnabled ? onRetry : null,
                    ),
                  AppButton(
                    label: l10n.downloadExcelButton,
                    icon: Icons.download_outlined,
                    variant: AppButtonVariant.secondary,
                    busy: exporting,
                    onPressed: canExport ? onExport : null,
                  ),
                  AppButton(
                    label: l10n.clearAllButton,
                    icon: Icons.delete_sweep_outlined,
                    variant: AppButtonVariant.danger,
                    onPressed: running ? null : onClear,
                  ),
                ],
              ),
              if (progress != null) ...[
                const SizedBox(height: AppSpacing.md),
                Semantics(
                  key: progressKey,
                  liveRegion: true,
                  child: Text(
                    running
                        ? l10n.checkingProgress(progress.done, progress.total)
                        : l10n.checkFinished(progress.done, progress.total),
                    style: textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progress.fraction),
                    duration:
                        AppMotion.still(context) || progress.fraction == 0
                            ? Duration.zero
                            : const Duration(milliseconds: 500),
                    curve: AppMotion.settle,
                    builder:
                        (context, value, _) => LinearProgressIndicator(
                          value: value,
                          minHeight: 6,
                          backgroundColor: AppColors.neutralSoft,
                        ),
                  ),
                ),
              ],
              if (waitingCount > 0 && !running) ...[
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 3),
                      child: SizedBox.square(
                        dimension: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.waitingNotice(waitingCount),
                        style: textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ],
              if (trackingEnabled &&
                  checkCount == 0 &&
                  meteredCount == 0 &&
                  waitingCount == 0 &&
                  !running) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(l10n.nothingToCheck, style: textTheme.bodySmall),
              ],
              if (quota != null && quota.clientLimit > 0 && !paidOnly) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.quotaInfo(quota.clientUsedToday, quota.clientLimit),
                  style: textTheme.bodySmall,
                ),
              ],
              if (trackingEnabled && meteredCount > 0) ...[
                const SizedBox(height: AppSpacing.md),
                _MeteredSection(
                  count: meteredCount,
                  quota: quota,
                  running: running,
                  onCheck: onCheckMetered,
                  onSignIn: onSignIn,
                  onTopUp: onTopUp,
                  paidOnly: paidOnly,
                  freeRecheckDays: freeRecheckDays,
                  recheckFree: recheckFree,
                ),
              ],
              if (blocking != null) ...[
                const SizedBox(height: AppSpacing.md),
                ErrorBox(
                  message: switch (blocking) {
                    BlockingIssue.quotaExceeded => l10n.blockingQuotaExceeded,
                    BlockingIssue.creditsRequired =>
                      l10n.blockingCreditsRequired,
                    BlockingIssue.rateLimited => l10n.blockingRateLimited,
                    BlockingIssue.serviceUnavailable =>
                      l10n.blockingServiceUnavailable,
                    BlockingIssue.network => l10n.blockingNetwork,
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MeteredSection extends StatelessWidget {
  const _MeteredSection({
    required this.count,
    required this.quota,
    required this.running,
    required this.onCheck,
    this.onSignIn,
    this.onTopUp,
    this.paidOnly = false,
    this.freeRecheckDays = 0,
    this.recheckFree = false,
  });

  final int count;
  final QuotaInfo? quota;
  final bool running;
  final VoidCallback onCheck;
  final VoidCallback? onSignIn;
  final VoidCallback? onTopUp;
  final bool paidOnly;
  final int freeRecheckDays;
  final bool recheckFree;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final quota = this.quota;
    final available = quota?.meteredAvailable ?? 0;
    final toCheck = recheckFree || available >= count ? count : available;
    final checkLabel =
        quota != null && quota.usingCredits
            ? l10n.checkMeteredCreditsButton(
              toCheck,
              toCheck < available ? toCheck : available,
            )
            : recheckFree && available == 0
            ? l10n.checkMeteredFreeButton
            : l10n.checkMeteredButton(toCheck);
    final account = quota?.account;
    final status =
        quota != null && quota.usingCredits
            ? l10n.meteredCreditsLeft(available)
            : available > 0
            ? l10n.meteredAvailableToday(available)
            : recheckFree
            ? l10n.meteredRecheckOnly(freeRecheckDays)
            : quota != null && quota.freeMeteredOff
            ? (paidOnly ? l10n.meteredCreditsOnlyPaid : l10n.meteredCreditsOnly)
            : l10n.meteredUsedUp;
    final accountAction =
        account == null
            ? null
            : account.signedIn
            ? (label: l10n.meteredTopUpButton, onPressed: onTopUp)
            : (label: l10n.meteredSignInButton, onPressed: onSignIn);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.neutralSoft,
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            paidOnly
                ? l10n.meteredSectionTitlePaid(count)
                : l10n.meteredSectionTitle(count),
            style: textTheme.titleSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            paidOnly
                ? l10n.meteredSectionBodyPaid(freeRecheckDays)
                : quota != null && quota.noFreeMetered
                ? l10n.meteredSectionBodyCredits
                : l10n.meteredSectionBody,
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (toCheck > 0)
                AppButton(
                  label: checkLabel,
                  icon: Icons.travel_explore,
                  onPressed: running ? null : onCheck,
                ),
              Text(status, style: textTheme.bodySmall),
            ],
          ),
          if (accountAction != null && accountAction.onPressed != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AppButton(
                  label: accountAction.label,
                  icon: Icons.open_in_new,
                  variant: AppButtonVariant.text,
                  onPressed: accountAction.onPressed,
                ),
                Text(l10n.meteredAccountNewTab, style: textTheme.bodySmall),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
