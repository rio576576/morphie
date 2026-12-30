import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:morphie/l10n/l10n.dart';
import 'package:morphie/models/home_layout.dart';
import 'package:morphie/models/settings.dart';
import 'package:morphie/models/theme_settings.dart';
import 'package:morphie/providers/runtime_profile_provider.dart';
import 'package:morphie/providers/settings_provider.dart';
import 'package:morphie/providers/theme_provider.dart';
import 'package:morphie/screens/settings/appearance_settings_page.dart';
import 'package:morphie/screens/settings/places/settings_place.dart';
import 'package:morphie/theme/dynamic_color_wrapper.dart';
import 'package:morphie/theme/morphie_theme.dart';
import 'package:morphie/utils/android_tv.dart';
import 'package:morphie/utils/desktop_platform.dart';
import 'package:morphie/utils/settings_search_catalog.dart';
import 'package:morphie/widgets/animation_utils.dart' show slidePageRoute;
import 'package:morphie/widgets/app_slider.dart';
import 'package:morphie/widgets/app_switch.dart';
import 'package:morphie/widgets/desktop/desktop_navigation.dart'
    show DesktopSidebar;
import 'package:morphie/widgets/morphie_chrome.dart';
import 'package:morphie/widgets/settings_form.dart';
import 'package:morphie/widgets/settings_group.dart';

import 'support/app_icon_finder.dart';
import 'support/page_back.dart';
import 'support/settings_part_page.dart';
import 'support/tooltip_finder.dart';

void main() {
  test('full liquid glass defaults to off and round-trips', () {
    const enabled = ThemeSettings(morphieFullLiquidGlass: true);
    expect(ThemeSettings.fromJson({}).morphieFullLiquidGlass, isFalse);
    expect(ThemeSettings.fromJson(enabled.toJson()), enabled);
    expect(
      enabled.copyWith(morphieFullLiquidGlass: false),
      const ThemeSettings(),
    );
  });

  test(
    'old themes retain outlines and new themes serialize the preference',
    () {
      expect(ThemeSettings.fromJson({}).morphieGlassOutlines, isTrue);
      const settings = ThemeSettings(morphieGlassOutlines: false);
      expect(ThemeSettings.fromJson(settings.toJson()), settings);
      expect(
        settings.copyWith(morphieGlassClarity: 1).morphieGlassOutlines,
        isFalse,
      );
      expect(settings, isNot(const ThemeSettings()));
    },
  );
  test('glass clarity restores safely from old and invalid settings', () {
    expect(
      ThemeSettings.fromJson({}).morphieGlassClarity,
      kDefaultmorphieGlassClarity,
    );
    for (final (saved, expected) in [
      (0, 0.0),
      (1, 1.0),
      (-1, 0.0),
      (2, 1.0),
      (double.nan, kDefaultmorphieGlassClarity),
    ]) {
      final settings = ThemeSettings.fromJson({kmorphieGlassClarityKey: saved});
      expect(settings.morphieGlassClarity, expected);
      expect(ThemeSettings.fromJson(settings.toJson()), settings);
    }
  });
  test('custom accents keep text readable in both appearances', () {
    double contrast(Color first, Color second) {
      final a = first.computeLuminance();
      final b = second.computeLuminance();
      return a > b ? (a + 0.05) / (b + 0.05) : (b + 0.05) / (a + 0.05);
    }

    for (final brightness in Brightness.values) {
      // Grouped settings cells, where tinted action rows sit.
      final cell = brightness == Brightness.dark
          ? const Color(0xff1c1c1e)
          : Colors.white;
      for (final accent in morphieAccent.values) {
        final scheme = morphieTheme.build(
          brightness,
          accent: accent,
        ).colorScheme;
        expect(
          contrast(scheme.primary, scheme.surface),
          greaterThanOrEqualTo(4.5),
          reason: '$accent on $brightness',
        );
        expect(
          contrast(scheme.primary, cell),
          greaterThanOrEqualTo(4.5),
          reason: '$accent on a $brightness grouped cell',
        );
        expect(
          contrast(scheme.onPrimary, scheme.primary),
          greaterThanOrEqualTo(4.5),
          reason: 'Button text for $accent on $brightness',
        );
      }
    }
  });

  Future<void> openSettings(
    WidgetTester tester,
    SharedPreferences prefs, {
    bool lowEnd = false,
    Locale? locale,
    Size window = const Size(390, 1000),
    Widget home = const morphieSettingsTheme(child: AppearanceSettingsPage()),
  }) async {
    tester.view.physicalSize = window;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialThemeSettingsProvider.overrideWithValue(
            loadBootstrapThemeSettings(prefs),
          ),
          // Low-end Android without forced blur renders flat, opaque glass.
          if (lowEnd) lowEndDeviceProvider.overrideWithValue(true),
        ],
        child: DynamicColorWrapper(
          builder: (light, dark, mode) => MaterialApp(
            theme: light,
            darkTheme: dark,
            themeMode: mode,
            locale: locale,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: home,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openTextAndMotion(
    WidgetTester tester,
    SharedPreferences prefs,
  ) async {
    await tester.pumpWidget(const SizedBox());
    await openSettings(
      tester,
      prefs,
      home: const SettingsPartPage(SettingsPart.text),
    );
  }

  test('closing the desktop window quits by default and keeps the choice', () {
    expect(
      AppSettings.fromJson({}).desktopCloseBehavior,
      DesktopCloseBehavior.quit,
    );
    expect(
      AppSettings.fromJson({
        'desktopCloseBehavior': 'unknown',
      }).desktopCloseBehavior,
      DesktopCloseBehavior.quit,
    );
    for (final choice in DesktopCloseBehavior.values) {
      final settings = AppSettings().copyWith(desktopCloseBehavior: choice);
      expect(
        AppSettings.fromJson(settings.toJson()).desktopCloseBehavior,
        choice,
      );
    }
  });

  test(
    'old and unknown borderless title bar settings default to Now Playing',
    () {
      for (final json in [
        <String, dynamic>{},
        {'borderlessTitleBarAutoHide': 'future'},
      ]) {
        expect(
          AppSettings.fromJson(json).borderlessTitleBarAutoHide,
          BorderlessTitleBarAutoHide.nowPlaying,
        );
      }
      for (final choice in BorderlessTitleBarAutoHide.values) {
        final settings = AppSettings(borderlessTitleBarAutoHide: choice);
        expect(
          AppSettings.fromJson(
            settings.toJson(),
          ).copyWith(animationSpeed: 0.5).borderlessTitleBarAutoHide,
          choice,
        );
      }
    },
  );

  for (final morphie in [false, true]) {
    testWidgets('desktop Appearance finds and saves title bar auto-hide '
        '(morphie: $morphie)', (tester) async {
      debugDesktopPlatformOverride = true;
      addTearDown(() => debugDesktopPlatformOverride = null);
      SharedPreferences.setMockInitialValues({
        kThemeStyleKey: morphie ? 'morphie' : 'material',
      });
      final prefs = await SharedPreferences.getInstance();
      await openSettings(
        tester,
        prefs,
        locale: Locale(morphie ? 'id' : 'en'),
        window: const Size(800, 600),
        home: morphie
            ? const morphieSettingsTheme(
                child: morphieSettingsForm(child: AppearanceSettingsPage()),
              )
            : const AppearanceSettingsPage(
                section: AppearanceSettingsSection.layout,
              ),
      );
      final l10n = tester.element(find.byType(AppearanceSettingsPage)).l10n;
      expect(l10n.localeName, morphie ? 'id' : 'en');
      final entry = SettingsSearchCatalog(l10n).appearance.singleWhere(
        (entry) => entry.matches(SettingsSearchQuery('auto hide title bar')),
      );
      expect(entry.targetLabel, l10n.desktopTitleBarAutoHide);
      expect(
        appearanceSectionFor(l10n, entry.targetLabel),
        AppearanceSettingsSection.layout,
      );
      expect(find.textContaining(entry.title), findsOneWidget);
      await tester.tap(find.text(l10n.desktopTitleBarNowPlaying));
      await tester.pumpAndSettle();
      expect(find.text(l10n.desktopTitleBarNever), findsOneWidget);
      await tester.tap(find.text(l10n.desktopTitleBarAlways));
      await tester.pumpAndSettle();
      expect(find.text(l10n.desktopTitleBarAlways), findsOneWidget);
      expect(
        loadBootstrapSettings(prefs).borderlessTitleBarAutoHide,
        BorderlessTitleBarAutoHide.always,
      );
      final close = SettingsSearchCatalog(l10n).appearance.singleWhere(
        (entry) => entry.matches(SettingsSearchQuery('system tray')),
      );
      expect(close.title, l10n.desktopCloseBehavior);
      expect(
        appearanceSectionFor(l10n, close.targetLabel),
        AppearanceSettingsSection.layout,
      );
      await tester.ensureVisible(find.text(l10n.updateQuitApp));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.updateQuitApp));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.desktopCloseWhileActive));
      await tester.pumpAndSettle();
      expect(
        loadBootstrapSettings(prefs).desktopCloseBehavior,
        DesktopCloseBehavior.whileActive,
      );
      debugDesktopPlatformOverride = false;
      expect(
        SettingsSearchCatalog(
          l10n,
        ).appearance.any((entry) => entry.title == l10n.desktopCloseBehavior),
        isFalse,
      );
      expect(
        SettingsSearchCatalog(l10n).appearance.any(
          (entry) => entry.title == l10n.desktopTitleBarAutoHide,
        ),
        isFalse,
      );
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.desktop());
  }

  testWidgets('a morphie computer can go pure black in the dark', (
    tester,
  ) async {
    debugDesktopPlatformOverride = true;
    addTearDown(() => debugDesktopPlatformOverride = null);
    SharedPreferences.setMockInitialValues({
      kThemeStyleKey: 'morphie',
      kThemeModeKey: ThemeMode.dark.name,
    });
    final prefs = await SharedPreferences.getInstance();
    await openSettings(tester, prefs);
    final toggle = find.text('AMOLED Dark');
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    var context = tester.element(toggle);
    expect(
      morphieTheme.fromContext(context).colorScheme.surface,
      const Color(0xff232323),
    );
    expect(DesktopSidebar.panelColor(context, null), const Color(0xff282828));

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(prefs.getBool(kUseAmoledKey), isTrue);
    context = tester.element(toggle);
    expect(morphieTheme.pureBlackOf(context), isTrue);
    final local = morphieTheme.fromContext(context).colorScheme;
    expect(local.surface, Colors.black);
    expect(local.onSurface, Colors.white);
    expect(DesktopSidebar.panelColor(context, null), const Color(0xff1e1e20));
  });

  testWidgets('a morphie phone has no AMOLED switch: it is black already', (
    tester,
  ) async {
    debugDesktopPlatformOverride = false;
    addTearDown(() => debugDesktopPlatformOverride = null);
    SharedPreferences.setMockInitialValues({
      kThemeStyleKey: 'morphie',
      kThemeModeKey: ThemeMode.dark.name,
    });
    await openSettings(tester, await SharedPreferences.getInstance());
    expect(find.text('AMOLED Dark'), findsNothing);
  });

  testWidgets('full liquid glass can be saved on a low-end phone', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({kThemeStyleKey: 'morphie'});
    final prefs = await SharedPreferences.getInstance();
    await openSettings(tester, prefs, lowEnd: true);
    final toggle = find.byKey(const ValueKey('morphie-full-liquid-glass'));
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<SettingsSwitchItem>(toggle).value, isFalse);
    expect(
      tester
          .widget<AppSlider>(find.byKey(const ValueKey('morphie-glass-clarity')))
          .onChanged,
      isNotNull,
    );
    await tester.tap(find.text('Full Liquid Glass'));
    await tester.pumpAndSettle();
    expect(prefs.getBool(kmorphieFullLiquidGlassKey), isTrue);
    await tester.pumpWidget(const SizedBox());
    await openSettings(tester, prefs, lowEnd: true);
    expect(tester.widget<SettingsSwitchItem>(toggle).value, isTrue);
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Full Liquid Glass'));
    await tester.pumpAndSettle();
    expect(prefs.getBool(kmorphieFullLiquidGlassKey), isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  Future<NavigatorState> pushAppearance(
    WidgetTester tester, {
    required bool lowEnd,
    bool morphie = false,
  }) async {
    SharedPreferences.setMockInitialValues({
      if (morphie) kThemeStyleKey: 'morphie',
    });
    final prefs = await SharedPreferences.getInstance();
    await openSettings(
      tester,
      prefs,
      lowEnd: lowEnd,
      home: const Scaffold(body: Text('Settings')),
    );
    final navigator = Navigator.of(tester.element(find.text('Settings')));
    const page = AppearanceSettingsPage();
    navigator.push(
      slidePageRoute<void>(
        page: morphie ? const morphieSettingsTheme(child: page) : page,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    return navigator;
  }

  // The phone's caching of a sliding preview is morphie's, tested below.
  for (final lowEnd in [false, true]) {
    testWidgets('a TV keeps the Material preview (low end $lowEnd)', (
      tester,
    ) async {
      debugAndroidTvOverride = true;
      addTearDown(() => debugAndroidTvOverride = null);
      await pushAppearance(tester, lowEnd: lowEnd);
      final card = findAppIcon(Icons.play_circle_fill);
      expect(card, findsOneWidget);
      final preview = find.ancestor(
        of: card,
        matching: find.byType(SnapshotWidget),
      );
      expect(preview, findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('morphie').hitTestable(), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }

  testWidgets('the glass sample is cached only while Appearance slides', (
    tester,
  ) async {
    final navigator = await pushAppearance(tester, lowEnd: true, morphie: true);
    final preview = find.ancestor(
      of: find.byType(morphieMovingGlass),
      matching: find.byType(SnapshotWidget),
    );
    final picture = tester.widget<SnapshotWidget>(preview).controller;
    expect(picture.allowSnapshotting, isTrue);
    final slider = find.byKey(const ValueKey('morphie-glass-clarity'));
    expect(
      find.ancestor(of: slider, matching: find.byType(SnapshotWidget)),
      findsNothing,
    );
    await tester.pumpAndSettle();
    expect(picture.allowSnapshotting, isFalse);
    expect(tester.widget<AppSlider>(slider).onChanged, isNotNull);
    expect(
      tester
          .widget<morphieMovingGlass>(find.byType(morphieMovingGlass))
          .alwaysAdaptiveBlur,
      isTrue,
    );
    await tester.tap(find.text('Full Liquid Glass'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<morphieMovingGlass>(find.byType(morphieMovingGlass))
          .alwaysAdaptiveBlur,
      isFalse,
    );
    expect(picture.allowSnapshotting, isFalse);
    navigator.pop();
    await tester.pump();
    expect(picture.allowSnapshotting, isTrue);
    tester.binding.handleMemoryPressure();
    await tester.pump(const Duration(milliseconds: 16));
    expect(picture.allowSnapshotting, isFalse);
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('switching theme style updates the app in place', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        initialThemeSettingsProvider.overrideWithValue(
          loadBootstrapThemeSettings(prefs),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: DynamicColorWrapper(
          builder: (light, dark, mode) => MaterialApp(
            theme: light,
            home: const Scaffold(body: TextField(key: ValueKey('app-state'))),
          ),
        ),
      ),
    );
    final before = tester.state(find.byKey(const ValueKey('app-state')));

    await container.read(themeProvider.notifier).setStyle(AppThemeStyle.morphie);
    await tester.pumpAndSettle();
    expect(tester.state(find.byKey(const ValueKey('app-state'))), before);

    await container
        .read(themeProvider.notifier)
        .setStyle(AppThemeStyle.material);
    await tester.pumpAndSettle();
    expect(tester.state(find.byKey(const ValueKey('app-state'))), before);
  });

  testWidgets('the morphie style preview titles its page as a real page does', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({kThemeStyleKey: 'morphie'});
    final prefs = await SharedPreferences.getInstance();
    await openSettings(tester, prefs);
    TextStyle resolved(Finder text) {
      final widget = tester.widget<Text>(text);
      return DefaultTextStyle.of(
        tester.element(text),
      ).style.merge(widget.style);
    }

    // The page's own large title, and the preview's above its tab bar.
    final page = resolved(find.text('Appearance').first);
    final preview = resolved(find.text('Library').first);
    expect(preview.fontSize, page.fontSize);
    expect(preview.fontWeight, page.fontWeight);
    expect(preview.letterSpacing, page.letterSpacing);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets(
      'glass outlines toggle survives restart and local themes ($mode)',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          kThemeStyleKey: 'morphie',
          kThemeModeKey: mode.name,
        });
        final prefs = await SharedPreferences.getInstance();
        await openSettings(tester, prefs);
        final toggle = find.byKey(const ValueKey('morphie-glass-outlines'));
        await tester.ensureVisible(toggle);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Glass outlines'));
        await tester.pumpAndSettle();
        expect(prefs.getBool(kmorphieGlassOutlinesKey), isFalse);
        final context = tester.element(toggle);
        expect(morphieTheme.glassOutlinesOf(context), isFalse);
        final local = morphieTheme.fromContext(
          context,
          brightness: Brightness.dark,
        );
        expect(local.extension<morphieTheme>()!.glassOutlines, isFalse);
        expect(
          local.extension<morphieTheme>()!.glassClarity,
          kDefaultmorphieGlassClarity,
        );
        await tester.pumpWidget(const SizedBox());
        await openSettings(tester, prefs);
        expect(morphieTheme.glassOutlinesOf(tester.element(toggle)), isFalse);
        await tester.ensureVisible(toggle);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Glass outlines'));
        await tester.pumpAndSettle();
        expect(prefs.getBool(kmorphieGlassOutlinesKey), isTrue);
        final picker = find.byType(morphieSegmentedControl);
        await tester.scrollUntilVisible(
          picker,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        // The theme picker sits on an opaque group card.
        expect(
          find.descendant(of: picker, matching: find.byType(BackdropFilter)),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('glass clarity previews live and survives restart ($mode)', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        kThemeStyleKey: 'morphie',
        kThemeModeKey: mode.name,
      });
      final prefs = await SharedPreferences.getInstance();
      await openSettings(tester, prefs);
      final slider = find.byKey(const ValueKey('morphie-glass-clarity'));
      await tester.ensureVisible(slider);
      await tester.pumpAndSettle();
      await tester.drag(slider, const Offset(160, 0));
      await tester.pumpAndSettle();
      expect(tester.widget<AppSlider>(slider).value, 1);
      expect(prefs.getDouble(kmorphieGlassClarityKey), 1);
      final context = tester.element(slider);
      expect(morphieTheme.glassClarityOf(context), 1);
      expect(
        find.byKey(const ValueKey('morphie-glass-clear-performance')),
        findsOneWidget,
      );
      expect(
        morphieTheme.fromContext(
          context,
          brightness: Brightness.dark,
        ).extension<morphieTheme>()!.glassClarity,
        1,
      );
      await tester.pumpWidget(const SizedBox());
      await openSettings(tester, prefs);
      expect(tester.widget<AppSlider>(slider).value, 1);
      await tester.ensureVisible(slider);
      await tester.pumpAndSettle();
      await tester.drag(slider, const Offset(-320, 0));
      await tester.pumpAndSettle();
      expect(tester.widget<AppSlider>(slider).value, 0);
      expect(prefs.getDouble(kmorphieGlassClarityKey), 0);
      expect(
        find.byKey(const ValueKey('morphie-glass-clear-performance')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('glass clarity waits for blur outside the phone UI ($mode)', (
      tester,
    ) async {
      debugDesktopPlatformOverride = true;
      addTearDown(() => debugDesktopPlatformOverride = null);
      SharedPreferences.setMockInitialValues({
        kThemeStyleKey: 'morphie',
        kThemeModeKey: mode.name,
      });
      final prefs = await SharedPreferences.getInstance();
      await openSettings(tester, prefs, lowEnd: true);
      final slider = find.byKey(const ValueKey('morphie-glass-clarity'));
      final hint = find.byKey(
        const ValueKey('morphie-glass-clarity-unavailable'),
      );
      await tester.ensureVisible(slider);
      await tester.pumpAndSettle();
      expect(tester.widget<AppSlider>(slider).onChanged, isNull);
      expect(
        find.byKey(const ValueKey('morphie-glass-clear-performance')),
        findsNothing,
      );
      expect(
        tester.widget<Text>(hint).data,
        'Glass is opaque on this device. Turn on '
        '“Always use blur effects” to adjust clarity.',
      );
      await tester.drag(slider, const Offset(160, 0));
      await tester.pumpAndSettle();
      expect(
        tester.widget<AppSlider>(slider).value,
        kDefaultmorphieGlassClarity,
      );
      expect(prefs.getDouble(kmorphieGlassClarityKey), isNull);

      final forceBlur = find.text('Always use blur effects');
      await tester.scrollUntilVisible(
        forceBlur,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(forceBlur);
      await tester.pumpAndSettle();
      // The lazily built slider scrolled away; bring it back.
      await tester.scrollUntilVisible(
        slider,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(hint, findsNothing);
      expect(tester.widget<AppSlider>(slider).onChanged, isNotNull);
      await tester.drag(slider, const Offset(160, 0));
      await tester.pumpAndSettle();
      expect(prefs.getDouble(kmorphieGlassClarityKey), 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('glass clarity can override system contrast ($mode)', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(highContrast: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      SharedPreferences.setMockInitialValues({
        kThemeStyleKey: 'morphie',
        kThemeModeKey: mode.name,
      });
      final prefs = await SharedPreferences.getInstance();
      await openSettings(tester, prefs);
      final slider = find.byKey(const ValueKey('morphie-glass-clarity'));
      await tester.ensureVisible(slider);
      await tester.pumpAndSettle();
      expect(tester.widget<AppSlider>(slider).onChanged, isNull);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('morphie-glass-clarity-unavailable')),
            )
            .data,
        'Your system requests increased contrast, so glass stays opaque. '
        'Turn on “Always use blur effects” to use glass anyway; '
        'text contrast is preserved.',
      );
      final forceBlur = find.text('Always use blur effects');
      await tester.scrollUntilVisible(
        forceBlur,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(forceBlur);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        slider,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.widget<AppSlider>(slider).onChanged, isNotNull);
      expect(
        find.byKey(const ValueKey('morphie-glass-clarity-unavailable')),
        findsNothing,
      );
      expect(MediaQuery.highContrastOf(tester.element(slider)), isTrue);
      expect(find.byType(BackdropFilter), findsWidgets);
      await tester.drag(slider, const Offset(160, 0));
      await tester.pumpAndSettle();
      expect(prefs.getDouble(kmorphieGlassClarityKey), 1);

      await tester.pumpWidget(const SizedBox());
      await openSettings(tester, prefs);
      await tester.ensureVisible(slider);
      await tester.pumpAndSettle();
      expect(tester.widget<AppSlider>(slider).onChanged, isNotNull);
      expect(tester.widget<AppSlider>(slider).value, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('morphie accent updates live and survives restart ($mode)', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        kThemeStyleKey: 'morphie',
        kThemeModeKey: mode.name,
        kSeedColorKey: 0xff123456,
        kmorphieAccentKey: 'red',
        kmorphieAccentMovedToBlueKey: true,
      });
      final prefs = await SharedPreferences.getInstance();
      await openSettings(tester, prefs);
      final page = find.byType(AppearanceSettingsPage);
      final initial = Theme.of(tester.element(page));
      expect(
        initial.colorScheme.primary,
        morphieTheme.accentColor(morphieAccent.red, initial.brightness),
      );

      final blue = findByTooltip('Blue');
      await tester.ensureVisible(blue);
      await tester.tap(blue);
      await tester.pumpAndSettle();
      final theme = Theme.of(tester.element(page));
      expect(
        theme.colorScheme.primary,
        morphieTheme.accentColor(morphieAccent.blue, theme.brightness),
      );
      expect(prefs.getString(kmorphieAccentKey), 'blue');
      expect(prefs.getInt(kSeedColorKey), 0xff123456);
      final overlay = morphieTheme.fromContext(
        tester.element(page),
        brightness: Brightness.dark,
      );
      expect(overlay.extension<morphieTheme>()!.accent, morphieAccent.blue);
      expect(
        overlay.colorScheme.primary,
        morphieTheme.accentColor(morphieAccent.blue, Brightness.dark),
      );

      await tester.pumpWidget(const SizedBox());
      await openSettings(tester, prefs);
      expect(
        Theme.of(tester.element(page)).colorScheme.primary,
        theme.colorScheme.primary,
      );
      await tester.ensureVisible(findByTooltip('Red (default)'));
      await tester.tap(findByTooltip('Red (default)'));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(page)).colorScheme.primary,
        initial.colorScheme.primary,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'editing one Home section keeps the other switches and Appearance',
    (tester) async {
      SharedPreferences.setMockInitialValues({kThemeStyleKey: 'morphie'});
      final prefs = await SharedPreferences.getInstance();
      await openSettings(tester, prefs, lowEnd: true);
      final edit = find.byKey(const ValueKey('home-edit'));
      await tester.scrollUntilVisible(
        edit,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(edit);
      await tester.pumpAndSettle();

      final toggle = find.descendant(
        of: find.byKey(const ValueKey(HomeSection.topPicks)),
        matching: find.byType(AppSwitch),
      );
      expect(tester.widget<AppSwitch>(toggle).value, isTrue);
      final switches = find.byType(AppSwitch).evaluate().toSet();
      expect(switches.length, greaterThan(1));
      var switchBuilds = 0;
      var pageBuilds = 0;
      final previous = debugOnRebuildDirtyWidget;
      debugOnRebuildDirtyWidget = (element, builtOnce) {
        previous?.call(element, builtOnce);
        if (switches.contains(element)) switchBuilds++;
        if (element.widget is AppearanceSettingsPage) pageBuilds++;
      };
      try {
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        expect(tester.widget<AppSwitch>(toggle).value, isFalse);
        expect(switchBuilds, 1);
        await pageBack(tester);
        await tester.pumpAndSettle();
      } finally {
        debugOnRebuildDirtyWidget = previous;
      }
      expect(find.byType(AppearanceSettingsPage), findsOneWidget);
      expect(pageBuilds, 0);
    },
  );

  testWidgets('the morphie preview shows the tabs the morphie bar has', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({kThemeStyleKey: 'morphie'});
    final prefs = await SharedPreferences.getInstance();
    await openSettings(tester, prefs);
    final bar = find.byType(morphieTabBar);
    expect(bar, findsOneWidget);
    Finder inBar(String label) =>
        find.descendant(of: bar, matching: find.text(label));
    expect(inBar('Home'), findsWidgets);
    expect(inBar('Library'), findsWidgets);
    expect(inBar('Search'), findsWidgets);
    expect(inBar('Settings'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('morphie accent swatches share one row on a phone', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({kThemeStyleKey: 'morphie'});
    final prefs = await SharedPreferences.getInstance();
    await openSettings(tester, prefs);
    final first = findByTooltip('Red (default)');
    await tester.ensureVisible(first);
    await tester.pumpAndSettle();
    final swatches = find.descendant(
      of: find.ancestor(of: first, matching: find.byType(Row)).first,
      matching: find.byType(IconButton),
    );
    expect(swatches, findsNWidgets(morphieAccent.values.length));
    final top = tester.getTopLeft(first).dy;
    for (final swatch in swatches.evaluate()) {
      final box = swatch.renderObject! as RenderBox;
      expect(box.localToGlobal(Offset.zero).dy, top);
      expect(box.size.width, inInclusiveRange(36, 48));
      expect(box.size.height, box.size.width);
    }
    expect(tester.takeException(), isNull);
  });

  for (final style in AppThemeStyle.values) {
    testWidgets('Custom font and App Language line up with their '
        'neighbours ($style)', (tester) async {
      SharedPreferences.setMockInitialValues({kThemeStyleKey: style.name});
      final prefs = await SharedPreferences.getInstance();
      await openSettings(
        tester,
        prefs,
        home: style == AppThemeStyle.material
            ? const SettingsPartPage(SettingsPart.theme)
            : const morphieSettingsTheme(child: AppearanceSettingsPage()),
      );
      Future<double> left(String title) async {
        final text = find.text(title);
        await tester.scrollUntilVisible(
          text,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        return tester.getTopLeft(text).dx;
      }

      final styleRow = await left('Material');
      // A style is chosen in place: one check, and no arrow on the other.
      for (final name in ['Material', 'morphie']) {
        final row = find.ancestor(
          of: find.text(name),
          matching: find.byType(SettingsItem),
        );
        expect(
          find.descendant(of: row, matching: find.byType(SettingsChoiceMark)),
          findsOneWidget,
        );
        for (final arrow in [Icons.chevron_right, CupertinoIcons.forward]) {
          expect(
            find.descendant(of: row, matching: findAppIcon(arrow)),
            findsNothing,
          );
        }
      }
      if (style == AppThemeStyle.material) {
        // Type and motion are a part of their own.
        expect(await left('App Language'), styleRow);
        expect(find.text('Use system font'), findsNothing);
        await openTextAndMotion(tester, prefs);
      }
      final neighbour = await left('Use system font');
      expect(styleRow, neighbour);
      expect(await left('Custom font'), neighbour);
      if (style == AppThemeStyle.morphie) {
        expect(await left('App Language'), neighbour);
      }
      if (style == AppThemeStyle.morphie) {
        // Library view is a row title over the same control as the theme.
        expect(await left('Library view'), neighbour);
        final block = find.ancestor(
          of: find.text('Library view'),
          matching: find.byType(SettingsSearchTarget),
        );
        expect(
          find.descendant(
            of: block,
            matching: find.byType(morphieSegmentedControl),
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('List'));
        await tester.pumpAndSettle();
        expect(prefs.getString('app_settings'), contains('"list"'));
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final style in AppThemeStyle.values) {
    testWidgets(
      'system font persists and restores the default ($style)',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          kThemeStyleKey: style.name,
          kmorphieAccentKey: 'blue',
          kUseDynamicColorKey: false,
        });
        final prefs = await SharedPreferences.getInstance();
        // Material has the switch in its Text and motion part.
        Future<void> open() => style == AppThemeStyle.material
            ? openTextAndMotion(tester, prefs)
            : openSettings(tester, prefs);
        await open();
        final page = find.byType(AppearanceSettingsPage);
        final original = Theme.of(
          tester.element(page),
        ).textTheme.bodyLarge!.fontFamily;
        final setting = find.text('Use system font');
        await tester.scrollUntilVisible(
          setting,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(setting);
        await tester.pumpAndSettle();
        final theme = Theme.of(tester.element(page));
        final systemFamily = theme.textTheme.bodyLarge!.fontFamily;
        expect(systemFamily, isNot('Inter'));
        expect(systemFamily, isNot('Google Sans Flex'));
        expect(prefs.getBool(kUseSystemFontKey), isTrue);
        if (style == AppThemeStyle.morphie) {
          final overlay = morphieTheme.fromContext(
            tester.element(page),
            brightness: Brightness.dark,
          );
          expect(overlay.extension<morphieTheme>()!.useSystemFont, isTrue);
          expect(overlay.extension<morphieTheme>()!.accent, morphieAccent.blue);
          expect(overlay.textTheme.bodyLarge!.fontFamily, systemFamily);
        }
        await tester.pumpWidget(const SizedBox());
        await open();
        expect(
          Theme.of(tester.element(page)).textTheme.bodyLarge!.fontFamily,
          systemFamily,
        );
        await tester.scrollUntilVisible(
          setting,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(setting);
        await tester.pumpAndSettle();
        expect(prefs.getBool(kUseSystemFontKey), isFalse);
        expect(
          Theme.of(tester.element(page)).textTheme.bodyLarge!.fontFamily,
          original,
        );
        expect(tester.takeException(), isNull);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );
  }
}
