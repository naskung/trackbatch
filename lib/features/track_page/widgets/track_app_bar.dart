import 'package:flutter/material.dart';
import 'package:trackbatch/core/l10n/app_language.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/shared/widgets/composites/language_menu.dart';

enum SitePage { home, guide, privacy }

class TrackAppBar extends StatelessWidget implements PreferredSizeWidget {
  const TrackAppBar({
    super.key,
    required this.language,
    required this.onLanguageSelected,
    required this.onOpenPage,
  });

  final AppLanguage language;
  final ValueChanged<AppLanguage> onLanguageSelected;
  final ValueChanged<SitePage> onOpenPage;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final desktop = AppBreakpoints.isDesktop(context);
    final pages = [
      (SitePage.home, l10n.navHome),
      (SitePage.guide, l10n.navGuide),
      (SitePage.privacy, l10n.navPrivacy),
    ];
    return AppBar(
      toolbarHeight: 64,
      titleSpacing: AppSpacing.lg,
      shape: const Border(bottom: BorderSide(color: AppColors.border)),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.brand,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(child: Text(l10n.appTitle, overflow: TextOverflow.ellipsis)),
        ],
      ),
      actions: [
        if (desktop)
          for (final (page, label) in pages)
            TextButton(onPressed: () => onOpenPage(page), child: Text(label))
        else
          PopupMenuButton<SitePage>(
            tooltip: l10n.menuTooltip,
            icon: const Icon(Icons.menu),
            onSelected: onOpenPage,
            itemBuilder:
                (context) => [
                  for (final (page, label) in pages)
                    PopupMenuItem(value: page, child: Text(label)),
                ],
          ),
        LanguageMenu<AppLanguage>(
          current: language,
          tooltip: l10n.languageLabel,
          options: [
            for (final option in AppLanguage.values)
              LanguageOption(value: option, label: option.nativeName),
          ],
          onSelected: onLanguageSelected,
        ),
        const SizedBox(width: AppSpacing.sm),
      ],
    );
  }
}
