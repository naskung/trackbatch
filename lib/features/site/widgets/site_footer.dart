import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:trackbatch/core/app_version.dart';
import 'package:trackbatch/core/l10n/l10n.dart';
import 'package:trackbatch/core/theme/app_theme.dart';
import 'package:trackbatch/features/presence/data/presence_reporter.dart';
import 'package:trackbatch/features/site/domain/site_info.dart';
import 'package:trackbatch/features/site/widgets/site_layout.dart';

extension SupportTexts on AppLocalizations {
  String supportDays(SupportDays? days) => switch (days) {
    SupportDays.monSat || null => supportDaysMonSat,
    SupportDays.monFri => supportDaysMonFri,
    SupportDays.everyday => supportDaysEveryday,
  };
}

class SiteFooter extends StatelessWidget {
  const SiteFooter({
    super.key,
    required this.onOpenPage,
    required this.onCall,
    this.support,
    this.stats,
    this.paidOnly = false,
    this.version = appVersion,
  });

  final ValueChanged<SitePage> onOpenPage;
  final ValueChanged<Uri> onCall;
  final SupportInfo? support;
  final ValueListenable<PresenceStats?>? stats;
  final bool paidOnly;
  final String version;

  static const _text = TextStyle(
    fontSize: 16,
    height: 1.65,
    color: AppColors.muted,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final side = SiteLayout.sideOf(MediaQuery.sizeOf(context).width);
    final support = this.support;
    final stats = this.stats;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: EdgeInsets.symmetric(horizontal: side, vertical: 32),
      child: DefaultTextStyle.merge(
        style: _text,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 24,
          runSpacing: 24,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.appTitle,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(paidOnly ? l10n.footerFreePaid : l10n.footerFree),
                if (support != null) ...[
                  const SizedBox(height: 4),
                  _SupportLine(support: support, onCall: onCall),
                ],
                if (stats != null)
                  ValueListenableBuilder<PresenceStats?>(
                    valueListenable: stats,
                    builder:
                        (context, value, _) =>
                            value == null
                                ? const SizedBox.shrink()
                                : Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Wrap(
                                    spacing: 16,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: const BoxDecoration(
                                              color: Color(0xFF16A34A),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            l10n.footerOnline(value.online),
                                            style: const TextStyle(
                                              fontSize: 14.7,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        l10n.footerVisitors(value.visitors),
                                        style: const TextStyle(fontSize: 14.7),
                                      ),
                                    ],
                                  ),
                                ),
                  ),
                const SizedBox(height: 8),
                Text(
                  l10n.footerVersion(version),
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
            Wrap(
              spacing: 18,
              runSpacing: 8,
              children: [
                for (final (page, label) in [
                  (SitePage.track, l10n.navStart),
                  (SitePage.nearby, l10n.navNearby),
                  (SitePage.guide, l10n.navGuide),
                  (SitePage.articles, l10n.navArticles),
                  (SitePage.privacy, l10n.navPrivacy),
                  (SitePage.terms, l10n.navTerms),
                  (SitePage.cookies, l10n.footerCookies),
                ])
                  _FooterLink(label: label, onTap: () => onOpenPage(page)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SupportLine extends StatelessWidget {
  const _SupportLine({required this.support, required this.onCall});

  final SupportInfo support;
  final ValueChanged<Uri> onCall;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tel = support.tel;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(l10n.footerSupport),
        if (support.phone.isNotEmpty) ...[
          const Text(' '),
          Semantics(
            link: tel != null,
            child: InkWell(
              onTap: tel == null ? null : () => onCall(tel),
              child: Text(
                support.phone,
                style: const TextStyle(
                  color: AppColors.brand,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
        if (support.hours.isNotEmpty)
          Text(
            ' · ${l10n.footerSupportHours(support.hours, l10n.supportDays(support.days))}',
          ),
      ],
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      child: InkWell(onTap: onTap, child: Text(label, style: SiteFooter._text)),
    );
  }
}
