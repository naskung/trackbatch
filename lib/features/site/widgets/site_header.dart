import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/app_formats.dart';
import 'package:trackbatch/core/l10n/app_language.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/site/domain/site_info.dart';
import 'package:trackbatch/features/site/widgets/account_menu.dart';
import 'package:trackbatch/features/site/widgets/site_layout.dart';
import 'package:trackbatch/shared/widgets/composites/language_menu.dart';

class SiteHeader extends StatelessWidget {
  const SiteHeader({
    super.key,
    required this.language,
    required this.onLanguageSelected,
    required this.onOpenPage,
    this.accountLabel,
    this.member,
    this.onAccountAction,
  });

  final AppLanguage language;
  final ValueChanged<AppLanguage> onLanguageSelected;
  final ValueChanged<SitePage> onOpenPage;
  final String? accountLabel;
  final MemberSummary? member;
  final ValueChanged<AccountMenuAction>? onAccountAction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;
    final side = SiteLayout.sideOf(width);
    final compact = width <= SiteLayout.compactWidth;
    final member = this.member;
    final onAccountAction = this.onAccountAction;
    final hasMember = member != null && onAccountAction != null;
    final tight = hasMember || width <= SiteLayout.tightHeaderWidth;
    final gap = tight ? 12.0 : 20.0;
    final twoRows =
        width <=
        SiteLayout.twoRowHeaderWidth(
          account: accountLabel != null,
          member: hasMember,
        );
    final links = [
      for (final (page, label) in [
        (SitePage.home, l10n.navHome),
        (SitePage.nearby, l10n.navNearby),
        (SitePage.guide, l10n.navGuide),
        (SitePage.articles, l10n.navArticles),
        (SitePage.privacy, l10n.navPrivacy),
      ])
        _NavLink(
          label: label,
          compact: compact,
          tight: tight,
          onTap: () => onOpenPage(page),
        ),
    ];
    final brand = _Brand(
      label: l10n.appTitle,
      onTap: () => onOpenPage(SitePage.home),
    );
    final Widget? account = switch (accountLabel) {
      _ when member != null && onAccountAction != null => AccountMenu(
        member: member,
        formats: AppFormats(language),
        compact: compact,
        nameInFull: SiteLayout.memberNameInFull(width),
        maxNameWidth: SiteLayout.memberNameWidth(width),
        onSelected: onAccountAction,
      ),
      final label? => _AccountButton(
        label: label,
        compact: compact,
        onTap: () => onOpenPage(SitePage.account),
      ),
      null => null,
    };
    final languageMenu = LanguageMenu<AppLanguage>(
      current: language,
      tooltip: l10n.languageLabel,
      options: [
        for (final option in AppLanguage.values)
          LanguageOption(value: option, label: option.nativeName),
      ],
      onSelected: onLanguageSelected,
    );

    final Widget content;
    if (twoRows) {
      final linkRow = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final (index, link) in links.indexed) ...[
              if (index > 0) SizedBox(width: tight ? 2 : 4),
              link,
            ],
          ],
        ),
      );
      content = Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: brand),
                ),
                const SizedBox(width: 10),
                if (account != null)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: math.max(
                        0,
                        width -
                            side * 2 -
                            10 -
                            SiteLayout.brandMinWidth(
                              width,
                              longLabels: language == AppLanguage.en,
                            ),
                      ),
                    ),
                    child: account,
                  )
                else
                  languageMenu,
              ],
            ),
            const SizedBox(height: 10),
            if (account == null)
              linkRow
            else
              Row(
                children: [
                  Expanded(child: linkRow),
                  const SizedBox(width: 10),
                  languageMenu,
                ],
              ),
          ],
        ),
      );
    } else {
      content = SizedBox(
        height: 64,
        child: Row(
          children: [
            brand,
            SizedBox(width: tight ? gap : 28),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (index, link) in links.indexed) ...[
                      if (index > 0) SizedBox(width: tight ? 2 : 4),
                      link,
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            languageMenu,
            if (account != null) ...[const SizedBox(width: 12), account],
            if (SiteLayout.headerHasCta(
              width,
              member: hasMember,
              longLabels: language == AppLanguage.en,
            )) ...[
              SizedBox(width: gap),
              FilledButton(
                style: SiteLayout.pillButton(),
                onPressed: () => onOpenPage(SitePage.track),
                child: Text(l10n.navStart),
              ),
            ],
          ],
        ),
      );
    }
    return Material(
      color: const Color(0xEBFFFFFF),
      shape: const Border(bottom: BorderSide(color: AppColors.border)),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: content,
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const BrandMark(),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17.6,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.brand,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const CustomPaint(size: Size.square(22), painter: _BoxPainter()),
    );
  }
}

class _BoxPainter extends CustomPainter {
  const _BoxPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.scale(scale);
    final paint =
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeJoin = StrokeJoin.round;
    final outline =
        Path()
          ..moveTo(3, 7.5)
          ..lineTo(12, 3)
          ..lineTo(21, 7.5)
          ..lineTo(21, 16.5)
          ..lineTo(12, 21)
          ..lineTo(3, 16.5)
          ..close();
    final inner =
        Path()
          ..moveTo(3, 7.5)
          ..lineTo(12, 12)
          ..lineTo(21, 7.5)
          ..moveTo(12, 12)
          ..lineTo(12, 21);
    canvas
      ..drawPath(outline, paint)
      ..drawPath(inner, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NavLink extends StatelessWidget {
  const _NavLink({
    required this.label,
    required this.compact,
    required this.tight,
    required this.onTap,
  });

  final String label;
  final bool compact;
  final bool tight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        hoverColor: AppColors.background,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: tight ? 9 : 12,
            vertical: 8,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: compact ? 15.2 : 16,
              fontWeight: FontWeight.w500,
              color: AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountButton extends StatelessWidget {
  const _AccountButton({
    required this.label,
    required this.compact,
    required this.onTap,
  });

  final String label;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Color tint(Set<WidgetState> states, Color rest) =>
        states.contains(WidgetState.hovered) ? AppColors.brand : rest;
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.person, size: 20),
      label: Text(label, maxLines: 1, softWrap: false),
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.surface,
        minimumSize: Size(0, compact ? 36 : 40),
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: EdgeInsets.fromLTRB(
          compact ? 10 : 12,
          compact ? 6 : 8,
          compact ? 12 : 16,
          compact ? 6 : 8,
        ),
        shape: SiteLayout.pill,
        textStyle: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: compact ? 15.2 : 16,
          fontWeight: FontWeight.w600,
        ),
      ).copyWith(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => tint(states, AppColors.ink),
        ),
        side: WidgetStateProperty.resolveWith(
          (states) => BorderSide(color: tint(states, AppColors.border)),
        ),
      ),
    );
  }
}
