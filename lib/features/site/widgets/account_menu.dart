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
    final textStyle = TextStyle(
      fontFamily: AppTheme.fontFamily,
      fontSize: compact ? 15.2 : 16,
      height: 1.2,
      fontWeight: FontWeight.w600,
      color: Colors.white,
    );
    return Container(
      constraints: BoxConstraints(minHeight: compact ? 36 : 40),
      padding: EdgeInsets.fromLTRB(compact ? 3 : 4, 3, compact ? 8 : 11, 3),
      decoration: const ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_MemberColors.navyLight, AppColors.ink],
        ),
        shape: StadiumBorder(side: BorderSide(color: _MemberColors.navyEdge)),
        shadows: [
          BoxShadow(
            color: Color(0x2E0F172A),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
          BoxShadow(
            color: Color(0x240F172A),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Avatar(size: compact ? 28 : 30, warn: warn),
          SizedBox(width: compact ? 6 : 9),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: textStyle,
              ),
            ),
          ),
          SizedBox(width: compact ? 8 : 9),
          if (!compact) ...[
            Container(width: 1, height: 20, color: const Color(0x2EFFFFFF)),
            const SizedBox(width: 10),
          ],
          Semantics(
            label: badgeLabel,
            excludeSemantics: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Coin(size: compact ? 13 : 15),
                SizedBox(width: compact ? 4 : 6),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    badge,
                    style: textStyle.copyWith(
                      fontWeight: FontWeight.w700,
                      color: _MemberColors.gold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: compact ? 2 : 6),
          CustomPaint(
            size: Size.square(compact ? 14 : 16),
            painter: const _ArrowPainter(),
          ),
        ],
      ),
    );
  }
}

abstract final class _MemberColors {
  static const navyLight = Color(0xFF24335A);
  static const navyEdge = Color(0xFF0B1222);
  static const gold = Color(0xFFF3D998);
  static const warnDot = Color(0xFFFB923C);
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.size, required this.warn});

  final double size;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0x1FFFFFFF),
            border: Border.all(color: const Color(0x2EFFFFFF)),
          ),
          child: const CustomPaint(
            size: Size.square(18),
            painter: _PersonPainter(),
          ),
        ),
        if (warn)
          Positioned(
            top: -1,
            right: -1,
            child: Container(
              key: const Key('account-warn-dot'),
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _MemberColors.warnDot,
                border: Border.all(color: const Color(0xFF1B2745), width: 2),
              ),
            ),
          ),
      ],
    );
  }
}

class _Coin extends StatelessWidget {
  const _Coin({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFD9B469),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFBEEC6), Color(0xFFDCB566)],
          ),
          border: Border.all(color: const Color(0x667A5414)),
        ),
      ),
    );
  }
}

class _PersonPainter extends CustomPainter {
  const _PersonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final paint =
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
    final shoulders =
        Path()
          ..moveTo(4.75, 20)
          ..cubicTo(5.35, 16.7, 8.15, 14.75, 12, 14.75)
          ..cubicTo(15.85, 14.75, 18.65, 16.7, 19.25, 20);
    canvas
      ..drawCircle(const Offset(12, 7.75), 3.75, paint)
      ..drawPath(shoulders, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    canvas.drawPath(
      Path()
        ..moveTo(6.5, 9.5)
        ..lineTo(12, 15)
        ..lineTo(17.5, 9.5),
      Paint()
        ..color = const Color(0xA6FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
