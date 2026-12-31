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
    this.nameInFull = true,
    this.maxNameWidth = 168,
  });

  final MemberSummary member;
  final AppFormats formats;
  final bool compact;
  final bool nameInFull;
  final double maxNameWidth;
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
        name: nameInFull ? member.name : member.firstName,
        maxNameWidth: maxNameWidth,
        picture: member.picture,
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
    required this.name,
    required this.maxNameWidth,
    required this.picture,
    required this.badge,
    required this.badgeLabel,
    required this.warn,
    required this.compact,
  });

  final String label;
  final String name;
  final double maxNameWidth;
  final String? picture;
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
      color: AppColors.ink,
    );
    return Container(
      constraints: BoxConstraints(minHeight: compact ? 36 : 44),
      padding:
          compact
              ? const EdgeInsets.fromLTRB(3, 3, 5, 3)
              : const EdgeInsets.fromLTRB(5, 5, 12, 5),
      decoration: const ShapeDecoration(
        color: AppColors.surface,
        shape: StadiumBorder(side: BorderSide(color: AppColors.border)),
        shadows: [
          BoxShadow(
            color: Color(0x0D0F172A),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
          BoxShadow(
            color: Color(0x0D0F172A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Avatar(size: compact ? 28 : 32, warn: warn, picture: picture),
          SizedBox(width: compact ? 7 : 9),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxNameWidth),
                child: Text(
                  name.isEmpty ? label : name,
                  semanticsLabel: name.isEmpty ? null : '$label: $name',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle,
                ),
              ),
            ),
          ),
          SizedBox(width: compact ? 7 : 9),
          Semantics(
            label: badgeLabel,
            excludeSemantics: true,
            child: Container(
              height: compact ? 24 : 26,
              padding: EdgeInsets.only(
                left: compact ? 7 : 8,
                right: compact ? 8 : 10,
              ),
              decoration: const ShapeDecoration(
                color: AppColors.brandSoft,
                shape: StadiumBorder(),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomPaint(
                    size: Size.square(compact ? 13 : 15),
                    painter: const _CoinsPainter(),
                  ),
                  SizedBox(width: compact ? 4 : 5),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      badge,
                      style: textStyle.copyWith(
                        fontSize: 14.4,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandDark,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 7),
            const CustomPaint(size: Size.square(16), painter: _ArrowPainter()),
          ],
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.size,
    required this.warn,
    required this.picture,
  });

  final double size;
  final bool warn;
  final String? picture;

  @override
  Widget build(BuildContext context) {
    final picture = this.picture;
    final icon = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.brand,
      ),
      child: const CustomPaint(
        size: Size.square(18),
        painter: _PersonPainter(),
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (picture == null)
          icon
        else
          DecoratedBox(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              boxShadow: [BoxShadow(color: AppColors.border, spreadRadius: 1)],
            ),
            child: ClipOval(
              child: Image.network(
                Uri.base.resolve(picture).toString(),
                width: size,
                height: size,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stack) => icon,
              ),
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
                color: const Color(0xFFF97316),
                border: Border.all(color: AppColors.surface, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}

class _CoinsPainter extends CustomPainter {
  const _CoinsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final paint =
        Paint()
          ..color = AppColors.brandDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round;
    final back =
        Path()
          ..moveTo(18.09, 10.37)
          ..arcToPoint(
            const Offset(10.34, 18),
            radius: const Radius.circular(6),
            largeArc: true,
          );
    canvas
      ..drawCircle(const Offset(8.5, 8.5), 6, paint)
      ..drawPath(back, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
        ..color = AppColors.muted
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
          if (member.name.isNotEmpty) ...[
            Text(
              member.name,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: AppSpacing.sm),
          ],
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
