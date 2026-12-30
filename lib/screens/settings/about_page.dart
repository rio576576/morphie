import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:morphie/services/headphones/autoeq_directory.dart';
import 'package:morphie/constants/app_info.dart';
import 'package:morphie/controllers/clickable_metadata.dart' show pushPage;
import 'package:morphie/l10n/l10n.dart';
import 'package:morphie/screens/settings/donate_page.dart';
import 'package:morphie/screens/settings/log_screen.dart';
import 'package:morphie/theme/app_tokens.dart';
import 'package:morphie/theme/morphie_icons.dart';
import 'package:morphie/theme/morphie_theme.dart';
import 'package:morphie/utils/adaptive_layout.dart';
import 'package:morphie/widgets/settings_form.dart';
import 'package:morphie/widgets/settings_group.dart';
import 'package:morphie/widgets/settings_page_frame.dart';
import 'package:morphie/widgets/settings_part_scope.dart';
import 'package:morphie/widgets/app_icon.dart';
import 'package:morphie/widgets/app_snack_bar.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // The picture over the part is the mark and the version, and the two
    // pages that have no place of their own start here.
    final part = SettingsPartScope.maybeOf(context) != null;

    return PopScope(
      canPop: true,
      child: SettingsPageFrame(
        title: context.l10n.aboutTitle,
        slivers: [
          if (part)
            SliverToBoxAdapter(
              child: SettingsGroup(
                connected: true,
                children: [
                  SettingsItem(
                    icon: Icons.favorite_border,
                    title: context.l10n.settingsDonate,
                    subtitle: context.l10n.settingsDonateSubtitle,
                    onTap: () =>
                        pushPage<void>(context, (_) => const DonatePage()),
                  ),
                  SettingsItem(
                    icon: Icons.article_outlined,
                    title: context.l10n.logTitle,
                    subtitle: context.l10n.settingsLogsSubtitle,
                    onTap: () =>
                        pushPage<void>(context, (_) => const LogScreen()),
                  ),
                ],
              ),
            )
          else
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16 + wideListInset(context),
                  16,
                  16 + wideListInset(context),
                  8,
                ),
                child: _AppHeaderCard(),
              ),
            ),

          ...settingsSectionSlivers(
            title: context.l10n.aboutSpecialThanks,
            connected: true,
            children: [
              _AboutSettingsItem(
                icon: Icons.swap_horiz_rounded,
                title: 'UniTune',
                subtitle: context.l10n.aboutUnituneDesc,
                onTap: () => _launchUrl(
                  context,
                  'https://github.com/FlazeIGuess/unitune-api',
                ),
                showDivider: true,
              ),
              _AboutSettingsItem(
                icon: Icons.library_music_outlined,
                title: 'MusicBrainz',
                subtitle: context.l10n.aboutMusicBrainzDesc,
                onTap: () => _launchUrl(context, 'https://musicbrainz.org'),
                showDivider: true,
              ),
              _AboutSettingsItem(
                icon: Icons.radio_outlined,
                title: 'Radio Browser',
                subtitle: context.l10n.aboutRadioBrowserDesc,
                onTap: () =>
                    _launchUrl(context, 'https://www.radio-browser.info/'),
                showDivider: true,
              ),
              _AboutSettingsItem(
                icon: Icons.hub_outlined,
                title: 'Squigly',
                subtitle: context.l10n.aboutSquiglyDesc,
                onTap: () => _launchUrl(context, 'https://squigly.link'),
                showDivider: true,
              ),
              _AboutSettingsItem(
                icon: Icons.headphones_outlined,
                title: 'AutoEq',
                subtitle: context.l10n.aboutAutoEqDesc,
                onTap: () => _launchUrl(context, AutoEqDirectory.siteUrl),
                showDivider: true,
              ),
              _AboutSettingsItem(
                icon: Icons.lyrics_outlined,
                title: 'Zarz-LRC',
                subtitle: context.l10n.lyricsProviderZarzLrcDesc,
                onTap: () => _launchUrl(
                  context,
                  'https://api.zarz.moe/apple-music/docs',
                ),
                showDivider: true,
              ),
              _AboutSettingsItem(
                icon: Icons.lyrics_outlined,
                title: 'Paxsenix',
                subtitle: context.l10n.lyricsProviderPaxsenixDesc,
                onTap: () => _launchUrl(context, 'https://lyrics.paxsenix.org'),
                showDivider: false,
              ),
            ],
          ),

          ...settingsSectionSlivers(
            title: context.l10n.aboutLinks,
            connected: true,
            children: [
              _AboutSettingsItem(
                icon: Icons.phone_android,
                title: context.l10n.aboutMobileSource,
                subtitle: 'github.com/${AppInfo.githubRepo}',
                onTap: () => _launchUrl(context, AppInfo.githubUrl),
                showDivider: true,
              ),
              _AboutSettingsItem(
                icon: Icons.lyrics_outlined,
                title: context.l10n.aboutLyricsWebsite,
                subtitle: 'lyrics.zarz.moe',
                onTap: () => _launchUrl(context, 'https://lyrics.zarz.moe'),
                showDivider: true,
              ),
              _AboutSettingsItem(
                icon: Icons.monitor_heart_outlined,
                title: context.l10n.aboutServiceStatus,
                subtitle: 'status.zarz.moe',
                onTap: () => _launchUrl(context, 'https://status.zarz.moe'),
                showDivider: true,
              ),
              _AboutSettingsItem(
                icon: Icons.bug_report_outlined,
                title: context.l10n.aboutReportIssue,
                subtitle: context.l10n.aboutReportIssueSubtitle,
                onTap: () =>
                    _launchUrl(context, '${AppInfo.githubUrl}/issues/new'),
                showDivider: true,
              ),
              _AboutSettingsItem(
                icon: Icons.lightbulb_outline,
                title: context.l10n.aboutFeatureRequest,
                subtitle: context.l10n.aboutFeatureRequestSubtitle,
                onTap: () => _launchUrl(
                  context,
                  '${AppInfo.githubUrl}/issues/new'
                  '?template=feature_request.yml',
                ),
                showDivider: false,
              ),
            ],
          ),

          ...settingsSectionSlivers(
            title: context.l10n.aboutApp,
            connected: true,
            children: [
              _AboutSettingsItem(
                icon: Icons.info_outline,
                title: context.l10n.aboutVersion,
                subtitle:
                    'v${AppInfo.displayVersion} (build ${AppInfo.buildNumber})',
                showDivider: true,
              ),
              _AboutSettingsItem(
                icon: Icons.policy_outlined,
                title: MaterialLocalizations.of(context).licensesPageTitle,
                subtitle: AppInfo.license,
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: AppInfo.appName,
                  applicationVersion: AppInfo.displayVersion,
                  applicationLegalese: AppInfo.copyright,
                ),
                showDivider: false,
              ),
            ],
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  AppInfo.shortGitCommit.isEmpty
                      ? AppInfo.copyright
                      : '${AppInfo.copyright} · ${AppInfo.shortGitCommit}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 16)),
        ],
      ),
    );
  }
}

/// Opens [url]; a link nothing can open says so instead of doing nothing.
Future<void> _launchUrl(BuildContext context, String url) async {
  var opened = false;
  try {
    opened = await launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView);
  } on Object {
    // Reported below.
  }
  if (!opened && context.mounted) {
    showAppSnackBar(
      context,
      content: Text(context.l10n.announcementUnableToOpenLink),
    );
  }
}

class _AppHeaderCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Material sits on the settings group tier beside the groups below.
    final cardColor = !context.ismorphie
        ? settingsGroupColor(context)
        : isDark
        ? Color.alphaBlend(
            Colors.white.withValues(alpha: 0.08),
            colorScheme.surface,
          )
        : colorScheme.surfaceContainerHighest;

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth;
        final shortestSide = MediaQuery.sizeOf(context).shortestSide;
        final textScale = MediaQuery.textScalerOf(
          context,
        ).scale(1.0).clamp(1.0, 1.4);
        // A computer shows the mark and name on the page, without a card.
        final plain = morphieSettingsTheme.desktopList(context);
        final logoSize = plain ? 64.0 : (shortestSide * 0.22).clamp(72.0, 88.0);
        final contentPadding = plain
            ? 8.0
            : (cardWidth * 0.06).clamp(16.0, 24.0);
        final titleGap = plain
            ? 10.0
            : (16 * (1 + ((textScale - 1) * 0.2))).clamp(12.0, 20.0);

        return Container(
          decoration: BoxDecoration(
            color: plain ? null : cardColor,
            borderRadius: BorderRadius.circular(20),
          ),
          padding: EdgeInsets.all(contentPadding),
          child: Column(
            children: [
              Container(
                width: logoSize,
                height: logoSize,
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                // The asset is the bare mark, so inset it within the disc.
                padding: EdgeInsets.all(logoSize * 0.24),
                child: Image.asset(
                  'assets/images/logo-transparent.png',
                  cacheWidth:
                      (logoSize * MediaQuery.devicePixelRatioOf(context))
                          .ceil()
                          .clamp(64, 512),
                  color: colorScheme.onPrimary,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: logoSize,
                      height: logoSize,
                      cacheWidth:
                          (logoSize * MediaQuery.devicePixelRatioOf(context))
                              .ceil()
                              .clamp(64, 512),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              SizedBox(height: titleGap),
              Text(
                AppInfo.appName,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'v${AppInfo.displayVersion}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSecondaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(height: titleGap),
              Text(
                context.l10n.aboutAppDescription,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AboutSettingsItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool showDivider;

  const _AboutSettingsItem({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (morphieSettingsForm.of(context)) {
      return SettingsSearchTarget(
        label: title,
        child: SettingsFormLinkRow(
          leading: AppIcon(
            context.adaptiveIcon(icon),
            color: colorScheme.primary,
            size: 18,
          ),
          title: title,
          subtitle: subtitle,
          onTap: onTap,
        ),
      );
    }

    final desktop = morphieSettingsTheme.desktopList(context);
    final edge = desktop ? context.tokens.rowPaddingH : 20.0;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ConnectedRowPress(
          enabled: onTap != null,
          child: InkWell(
            onTap: onTap,
            splashColor: colorScheme.primary.withValues(alpha: 0.12),
            highlightColor: colorScheme.primary.withValues(alpha: 0.08),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: edge,
                vertical: desktop ? context.tokens.rowPaddingV : 12,
              ),
              child: Row(
                children: [
                  if (!desktop) ...[
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: AppIcon(
                        context.adaptiveIcon(icon),
                        color: context.ismorphie
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (onTap != null)
                    AppIcon(
                      Icons.chevron_right,
                      size: desktop ? context.tokens.rowChevronSize : null,
                      color: colorScheme.onSurfaceVariant,
                    ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider && !settingsRowHidesDivider(context))
          Divider(
            height: 1,
            thickness: 1,
            // 20 + 40 + 16 = 76
            indent: desktop ? edge : 76,
            endIndent: edge,
            color: colorScheme.outlineVariant.withValues(alpha: 0.3),
          ),
      ],
    );
    return SettingsSearchTarget(label: title, child: content);
  }
}
