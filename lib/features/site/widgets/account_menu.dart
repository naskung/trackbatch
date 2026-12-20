import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/app_formats.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/site/domain/site_info.dart';

enum AccountMenuAction { account, topUp, transfer, signOut }

class AccountMenu extends StatelessWidget {
  const AccountMenu({
    super.key,
    required this.member,
    required this.formats,
    required this.compact,
    required this.onSelected,
  });

  final MemberSummary member;
  final AppFormats formats;
  final bool compact;
  final ValueChanged<AccountMenuAction> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final credits = formats.number(member.credits);
    final warnings = member.warnings;
    return PopupMenuButton<AccountMenuAction>(
      tooltip: l10n.accountMenuTooltip,
      onSelected: onSelected,
      borderRadius: BorderRadius.circular(999),
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shadowColor: const Color(0x330F172A),
      constraints: const BoxConstraints(minWidth: 280, maxWidth: 320),
      menuPadding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.small),
        side: const BorderSide(color: AppColors.border),
      ),
      itemBuilder:
          (context) => [
            _SummaryEntry(
              child: _Summary(
                member: member,
                credits: credits,
                warning: warnings.isEmpty ? null : warnings.first,
                formats: formats,
              ),
            ),
            const PopupMenuDivider(height: 1),
            _item(AccountMenuAction.account, l10n.navAccount),
            _item(AccountMenuAction.topUp, l10n.accountMenuTopUp),
            if (member.transferOpen)
              _item(AccountMenuAction.transfer, l10n.accountMenuTransfer),
            const PopupMenuDivider(height: 1),
            _item(
              AccountMenuAction.signOut,
              l10n.accountMenuSignOut,
              color: AppColors.muted,
            ),
          ],
      child: _MenuButton(
        label: l10n.navAccount,
        badge: credits,
        badgeLabel: '${l10n.accountMenuBalance}: $credits',
        warn: warnings.isNotEmpty,
        compact: compact,
      ),
    );
  }

  PopupMenuItem<AccountMenuAction> _item(
    AccountMenuAction action,
    String label, {
    Color color = AppColors.ink,
  }) {
    return PopupMenuItem<AccountMenuAction>(
      value: action,
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 15.2,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({
    required this.label,
    required this.badge,
    required this.badgeLabel,
    required this.warn,
    required this.compact,
  });

  final String label;
  final String badge;
  final String badgeLabel;
  final bool warn;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: compact ? 36 : 40),
      padding: EdgeInsets.fromLTRB(
        compact ? 10 : 12,
        compact ? 5 : 7,
        compact ? 4 : 6,
        compact ? 5 : 7,
      ),
      decoration: const ShapeDecoration(
        color: AppColors.surface,
        shape: StadiumBorder(side: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.person, size: 20, color: AppColors.ink),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: compact ? 15.2 : 16,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Semantics(
            label: badgeLabel,
            excludeSemantics: true,
            child: Container(
              constraints: const BoxConstraints(minWidth: 26),
              height: 22,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: ShapeDecoration(
                color: warn ? AppColors.attentionSoft : AppColors.brandSoft,
                shape: StadiumBorder(
                  side:
                      warn
                          ? const BorderSide(color: Color(0xFFFED7AA))
                          : BorderSide.none,
                ),
              ),
              child: Text(
                badge,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: warn ? AppColors.attention : AppColors.brandDark,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          const Icon(Icons.arrow_drop_down, color: AppColors.ink),
        ],
      ),
    );
  }
}

class _SummaryEntry extends PopupMenuEntry<AccountMenuAction> {
  const _SummaryEntry({required this.child});

  final Widget child;

  @override
  double get height => 96;

  @override
  bool represents(AccountMenuAction? value) => false;

  @override
  State<_SummaryEntry> createState() => _SummaryEntryState();
}

class _SummaryEntryState extends State<_SummaryEntry> {
  @override
  Widget build(BuildContext context) => widget.child;
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.member,
    required this.credits,
    required this.warning,
    required this.formats,
  });

  final MemberSummary member;
  final String credits;
  final CreditWarning? warning;
  final AppFormats formats;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final warningText = switch (warning) {
      CreditWarning.empty =>
        member.paidOnly
            ? l10n.accountWarnEmptyPaid
            : member.creditsOnly
            ? l10n.accountWarnEmptyCredits
            : l10n.accountWarnEmpty,
      CreditWarning.low => l10n.accountWarnLow(credits),
      CreditWarning.expiring => l10n.accountWarnExpiring(
        formats.number(member.expiringCredits),
        formats.date(member.expiresOn!),
      ),
      null => null,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        14,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.accountMenuBalance,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
          Text(
            l10n.accountMenuCredits(credits),
            style: const TextStyle(
              fontSize: 27,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: AppColors.brand,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          if (member.credits > 0)
            Text(
              member.paidOnly
                  ? l10n.accountMenuCheckablePaid(credits)
                  : l10n.accountMenuCheckable(credits),
              style: const TextStyle(fontSize: 14.5, color: AppColors.muted),
            ),
          if (warningText != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.attentionSoft,
                borderRadius: BorderRadius.circular(AppRadius.small),
                border: Border.all(color: const Color(0xFFFED7AA)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: AppColors.attention,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      warningText,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.attention,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (member.pendingTransfers > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                const Icon(
                  Icons.schedule,
                  size: 18,
                  color: AppColors.brandDark,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.accountMenuPending(
                      formats.number(member.pendingTransfers),
                    ),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.brandDark,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
