import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morphie/theme/app_motion.dart';
import 'package:morphie/theme/app_tokens.dart';
import 'package:morphie/theme/cover_palette.dart';
import 'package:morphie/theme/morphie_theme.dart';
import 'package:morphie/theme/player_artwork_theme.dart';
import 'package:morphie/utils/adaptive_layout.dart';
import 'package:morphie/utils/image_cache_utils.dart';
import 'package:morphie/widgets/album_detail_header.dart';
import 'package:morphie/widgets/app_icon.dart';
import 'package:morphie/widgets/app_icon_button.dart';
import 'package:morphie/widgets/bar_back_button.dart';
import 'package:morphie/widgets/desktop/context_menu.dart';
import 'package:morphie/widgets/desktop/desktop_top_row.dart';
import 'package:morphie/widgets/desktop/track_table.dart';
import 'package:morphie/widgets/settings_group.dart'
    show materialRefreshedLayout;
import 'package:morphie/widgets/sliver_layout_info_builder.dart';
import 'package:morphie/widgets/top_bar_frost.dart';

/// Space below a desktop detail page, so its last rows clear the floating
/// player.
const double desktopDetailBottomInset = 90;

const double _toolbarHeight = 52;

/// The largest morphie header artwork, and its distance from the pane's edge,
/// the album list's own.
const double _morphieArtworkMaxSize = 270;

/// The details' width under which morphie's header actions leave the column
/// beside the artwork: the narrowest any window gives at the default size.
const double _morphieActionsRoom = 280;
const double _morphieInset = TrackTableLayout.albumListInset;

/// The height of the morphie toolbar's back button and capsule.
const double _morphieToolbarExtent = 36;

/// The header artwork side for a content column: about a third of it, from
/// 200 to 300 (270 in morphie).
double desktopDetailArtworkSize(double contentWidth, {bool morphie = false}) =>
    (contentWidth * 0.32).clamp(
      200.0,
      morphie ? _morphieArtworkMaxSize : desktopDetailArtworkMaxSize,
    );

/// The artist line under a desktop detail title, large and in the accent color.
///
/// Pass a [context] inside the header (a `Builder` around the subtitle), so
/// a Material header takes the accent of its artwork scheme.
TextStyle desktopDetailSubtitleStyle(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  final textTheme = Theme.of(context).textTheme;
  return context.ismorphie
      ? (textTheme.headlineSmall ?? const TextStyle()).copyWith(
          color: scheme.primary,
          fontSize: 26,
          fontWeight: FontWeight.w400,
          height: 1.2,
        )
      : (textTheme.titleLarge ?? const TextStyle()).copyWith(
          color: scheme.primary,
          fontWeight: FontWeight.w500,
        );
}

/// The desktop header of album, playlist, folder and artist pages.
///
/// The artwork sits on the left edge of the list below, with the title,
/// [subtitle] and [meta] beside it (centered in Material, from the top in
/// morphie) and [actions] along its bottom edge. The page background stays
/// plain. morphie floats a glass back button and a capsule of
/// [appBarActions] over the pane; Material keeps a toolbar that shows the
/// title once the header scrolls away. [moreMenu] adds a "More" button that
/// opens those groups as a menu.
///
/// In Material, the artwork and details take the scheme of [paletteSource]
/// (a cover URL or local path) through [PlayerArtworkTheme] and
/// [HeaderPalette]; the toolbar and the page below keep the app scheme.
///
/// Without [artwork] the details and [actions] stack at the list's inset,
/// as a page of files rather than an album.
///
/// A morphie header with artwork sets [description] just over [actions];
/// the header grows past the artwork when the two need more room.
///
/// [toolbarSearch] is a compact field set before the toolbar's buttons.
List<Widget> desktopDetailHeaderSlivers(
  BuildContext context, {
  required String title,
  Widget? titlePlaceholder,
  required Widget Function(BuildContext context, double size)? artwork,
  String? paletteSource,
  bool circularArtwork = false,
  Widget? subtitle,
  Widget? meta,
  Widget? description,
  Widget? actions,
  List<Widget>? appBarActions,
  List<List<ContextMenuAction>> Function()? moreMenu,
  String? appBarTitle,
  Widget? leading,
  Color? backgroundColor,
  double? compactArtworkSize,
  Widget? toolbarSearch,
}) {
  final theme = Theme.of(context);
  final morphie = context.ismorphie;
  final refreshed = materialRefreshedLayout(context);
  // A morphie info page's smaller header: the cover at this side, a smaller
  // title, and the details from the cover's top.
  final compact = morphie ? compactArtworkSize : null;
  // Lines the artwork up with the description and track table below.
  final inset = wideListInset(context) + (morphie ? _morphieInset : 20);
  final more = moreMenu == null ? null : HeaderMoreButton(groups: moreMenu);
  final trailing = [...?appBarActions, ?more];

  Widget details(BuildContext context, BoxConstraints constraints) {
    final fromWidth = desktopDetailArtworkSize(
      constraints.maxWidth,
      morphie: morphie,
    );
    // A short Material window keeps rows in view under a smaller cover.
    final side =
        compact ??
        (morphie
            ? fromWidth
            : math.min(
                fromWidth,
                math.max(120.0, MediaQuery.sizeOf(context).height * 0.4),
              ));
    final gap = compact != null ? 20.0 : (morphie ? 32.0 : 28.0);
    final textWidth = (constraints.maxWidth - side - gap).clamp(
      0.0,
      double.infinity,
    );
    // Too narrow beside the artwork, morphie's actions go under it instead.
    final actionsBelow =
        morphie && actions != null && textWidth < _morphieActionsRoom;
    final besideActions = actionsBelow ? null : actions;
    final radius = circularArtwork
        ? side / 2
        : (compact != null ? 6.0 : (morphie ? 8.0 : 20.0));
    // morphie uses continuous corners on rectangular covers.
    final continuous = morphie && !circularArtwork;
    final corners = BorderRadius.circular(radius);
    final shadows = [
      morphie
          ? BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: compact != null ? 12 : 24,
              offset: Offset(0, compact != null ? 4 : 8),
            )
          : BoxShadow(
              color: Theme.of(
                context,
              ).colorScheme.shadow.withValues(alpha: 0.18),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
    ];
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        titlePlaceholder ??
            Text(
              title,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              // Measured: the title and artist are 26pt with capitals 18.5pt
              // tall, one line apart, the details' baseline 22 under the artist.
              style: morphie
                  ? Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: compact != null ? 22 : 26,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    )
                  // The text theme keeps the app's on-surface color, so the
                  // title reads the header scheme directly.
                  : Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
            ),
        if (subtitle != null) ...[
          SizedBox(height: compact != null ? 2 : (morphie ? 0 : 2)),
          subtitle,
        ],
        if (meta != null) ...[
          SizedBox(height: compact != null ? 4 : (morphie ? 2 : 8)),
          meta,
        ],
      ],
    );
    if (artwork == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          text,
          if (actions != null) ...[const SizedBox(height: 18), actions],
        ],
      );
    }
    // morphie sets the details from the artwork's top, Material centers them.
    final textAlignment = morphie
        ? AlignmentDirectional.topStart
        : AlignmentDirectional.centerStart;
    final cover = Container(
      width: side,
      height: side,
      decoration: continuous
          ? ShapeDecoration(
              shape: RoundedSuperellipseBorder(borderRadius: corners),
              shadows: shadows,
            )
          : BoxDecoration(borderRadius: corners, boxShadow: shadows),
      child: continuous
          ? ClipRSuperellipse(
              borderRadius: corners,
              child: artwork(context, side),
            )
          : ClipRRect(borderRadius: corners, child: artwork(context, side)),
    );
    Widget withActions(Widget header) => !actionsBelow
        ? header
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [header, const SizedBox(height: 18), actions],
          );
    // The notes end 22 pt over the actions, as measured; the details keep
    // at least 12 pt above them.
    if (description != null && morphie && compact == null) {
      return withActions(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            cover,
            SizedBox(width: gap),
            Expanded(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: side),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 39.5, bottom: 12),
                      child: text,
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        description,
                        if (besideActions != null) ...[
                          const SizedBox(height: 22),
                          besideActions,
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }
    return withActions(
      SizedBox(
        height: side,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            cover,
            SizedBox(width: gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: compact != null ? 2 : (morphie ? 39.5 : 0),
                      ),
                      child: Align(
                        alignment: textAlignment,
                        // Large text scales down instead of overflowing the
                        // artwork's height.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: textAlignment,
                          child: SizedBox(width: textWidth, child: text),
                        ),
                      ),
                    ),
                  ),
                  if (besideActions != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: besideActions,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  final back =
      leading ??
      (Navigator.canPop(context)
          ? (morphie
                ? HeaderCircleButton(
                    icon: CupertinoIcons.back,
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                    buttonSize: _morphieToolbarExtent,
                    iconSize: 18,
                    onPressed: () => Navigator.maybePop(context),
                  )
                : refreshed
                ? const BarBackButton()
                : AppIconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                    icon: const AppIcon(Icons.arrow_back),
                    onPressed: () => Navigator.maybePop(context),
                  ))
          : null);
  // The bar's title fades on the fast effects spring of the style.
  final titleFade = AppMotion.effectsFast(
    context,
    AppMotionSpec(context.tokens.motionFast, Curves.linear),
  );
  // The field keeps its own fill, out of the buttons' circles.
  List<Widget>? withSearch(List<Widget>? buttons, Widget? field) =>
      field == null
      ? buttons
      : [
          field,
          if (buttons != null && buttons.isNotEmpty) ...[
            const SizedBox(width: 8),
            ...buttons,
          ],
        ];

  final toolbarEnd = refreshed
      ? detailHeaderEdgeInset(context)
      : morphie
      ? 8.0
      : 16.0;
  return [
    DesktopTopRow(
      trailing: toolbarEnd,
      child: SliverLayoutInfoBuilder(
        select: (constraints) =>
            appBarTitle != null || (!morphie && constraints.scrollOffset > 200),
        builder: (context, showTitle) {
          // A refreshed bar is a phone's: a 56 dp row, the back button's
          // circle at the edge inset, actions in the same circle, the word
          // after the button.
          if (refreshed) {
            return SliverAppBar(
              pinned: true,
              automaticallyImplyLeading: false,
              // Material frosts the page that passes under its bar.
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              flexibleSpace: FrostedBarSpace(
                color: backgroundColor ?? theme.colorScheme.surface,
                child: const SizedBox.expand(),
              ),
              centerTitle: false,
              titleSpacing: back == null ? inset : 0,
              title: AnimatedOpacity(
                opacity: showTitle ? 1 : 0,
                duration: titleFade.duration,
                curve: titleFade.curve,
                child: Text(
                  appBarTitle ?? title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              leadingWidth: back == null
                  ? null
                  : BarBackButton.slotWidth(context),
              leading: back == null || back is BarBackButton
                  ? back
                  : Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: detailHeaderEdgeInset(context),
                      ),
                      child: barLeadingCircle(
                        AppIconButtonTone(
                          style: barControlStyle(theme.colorScheme),
                          child: back,
                        ),
                      ),
                    ),
              actionsPadding: EdgeInsetsDirectional.only(end: toolbarEnd),
              actions: withSearch(
                barActions(context, trailing.isEmpty ? null : trailing),
                toolbarSearch,
              ),
            );
          }
          return SliverAppBar(
            pinned: true,
            automaticallyImplyLeading: false,
            toolbarHeight: _toolbarHeight,
            // morphie controls float over the pane.
            backgroundColor: morphie
                ? Colors.transparent
                : backgroundColor ?? theme.colorScheme.surface,
            surfaceTintColor: Colors.transparent,
            scrolledUnderElevation: morphie ? 0 : null,
            flexibleSpace: morphie
                ? desktopRowFrost(context, color: backgroundColor)
                : null,
            titleSpacing: 0,
            title: AnimatedOpacity(
              opacity: showTitle ? 1 : 0,
              duration: titleFade.duration,
              curve: titleFade.curve,
              child: Text(
                appBarTitle ?? title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            leadingWidth: _toolbarHeight + 12,
            leading: back == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: EdgeInsetsDirectional.only(start: morphie ? 8 : 16),
                    child: Align(
                      alignment: morphie
                          ? AlignmentDirectional.centerStart
                          : Alignment.center,
                      child: back,
                    ),
                  ),
            actionsPadding: EdgeInsetsDirectional.only(end: toolbarEnd),
            actions: withSearch(
              trailing.isEmpty
                  ? null
                  : morphie
                  ? [
                      morphieActionCapsule(
                        extent: _morphieToolbarExtent,
                        children: trailing,
                      ),
                    ]
                  : trailing,
              // morphie sets the field on glass of its own, as the list passes
              // under the bar.
              toolbarSearch == null || !morphie
                  ? toolbarSearch
                  : morphieActionCapsule(
                      extent: _morphieToolbarExtent,
                      inset: 0,
                      children: [toolbarSearch],
                    ),
            ),
          );
        },
      ),
    ),
    SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          inset,
          morphie ? 0 : 4,
          inset,
          compact != null ? 24 : 28,
        ),
        child: morphie
            ? LayoutBuilder(builder: details)
            // Kept without a source too, so artwork that arrives later
            // moves the scheme instead of rebuilding the header.
            : PlayerArtworkTheme(
                artUri: paletteSource,
                child: Builder(
                  builder: (context) => HeaderPalette(
                    scheme: Theme.of(context).colorScheme,
                    child: LayoutBuilder(builder: details),
                  ),
                ),
              ),
      ),
    ),
  ];
}
