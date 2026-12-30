import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:morphie/l10n/l10n.dart';
import 'package:morphie/models/settings.dart';
import 'package:morphie/models/theme_settings.dart';
import 'package:morphie/providers/settings_provider.dart';
import 'package:morphie/screens/settings/app_settings_page.dart';
import 'package:morphie/theme/app_theme.dart';
import 'package:morphie/theme/morphie_theme.dart';
import 'package:morphie/utils/settings_search_catalog.dart';
import 'package:morphie/widgets/settings_group.dart';

const _title = 'Update extensions automatically';

Future<ProviderContainer> _pumpPage(
  WidgetTester tester, {
  required bool morphie,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(1200, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [initialSettingsProvider.overrideWithValue(const AppSettings())],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: morphie
            ? morphieTheme.build(Brightness.dark, accent: morphieAccent.blue)
            : AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const AppSettingsPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Finder get _switchFinder => find.byWidgetPredicate(
  (widget) => widget is SettingsSwitchItem && widget.title == _title,
);

void main() {
  test('the setting defaults to on and round-trips through JSON', () {
    expect(const AppSettings().autoUpdateExtensions, isTrue);
    expect(AppSettings.fromJson(const {}).autoUpdateExtensions, isTrue);
    final off = const AppSettings().copyWith(autoUpdateExtensions: false);
    expect(off.toJson()['autoUpdateExtensions'], isFalse);
    expect(AppSettings.fromJson(off.toJson()).autoUpdateExtensions, isFalse);
  });

  for (final morphie in [false, true]) {
    testWidgets('Radio is a startup choice only while visible ($morphie)', (
      tester,
    ) async {
      final container = await _pumpPage(tester, morphie: morphie);
      final settings = container.read(settingsProvider.notifier);
      final row = find.byWidgetPredicate(
        (w) => w is SettingsSegmentedRow && w.title == 'Startup tab',
      );
      final radio = find.descendant(of: row, matching: find.text('Radio'));
      // On for a new install.
      await tester.tap(radio.first);
      await tester.pumpAndSettle();
      expect(container.read(settingsProvider).startupTab, StartupTab.radio);

      settings.setShowRadioTab(false);
      await tester.pumpAndSettle();
      expect(radio, findsNothing);
      expect(tester.widget<SettingsSegmentedRow>(row).selected, 'home');
      settings.setShowRadioTab(true);
      await tester.pumpAndSettle();
      expect(tester.widget<SettingsSegmentedRow>(row).selected, 'radio');
    });

    testWidgets('App settings offer the switch below the repo one ($morphie)', (
      tester,
    ) async {
      final container = await _pumpPage(tester, morphie: morphie);
      expect(_switchFinder, findsOneWidget);
      final item = tester.widget<SettingsSwitchItem>(_switchFinder);
      expect(item.value, isTrue);
      // Material at every size has the one-line note.
      expect(
        item.subtitle,
        morphie
            ? 'Installs updates for enabled extensions in the background when '
                  'no download is running.'
            : 'In the background, while nothing is downloading',
      );
      expect(
        tester.getTopLeft(find.text(_title)).dy,
        greaterThan(tester.getTopLeft(find.text('Extension Repo')).dy),
      );

      await tester.tap(find.text(_title));
      await tester.pumpAndSettle();
      expect(container.read(settingsProvider).autoUpdateExtensions, isFalse);
      expect(tester.widget<SettingsSwitchItem>(_switchFinder).value, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the App choices line up with the switch rows '
        '($morphie)', (tester) async {
      final container = await _pumpPage(tester, morphie: morphie);
      final rowLeft = tester.getTopLeft(find.text('Extension Repo')).dx;
      for (final title in [
        'Startup tab',
        'Verification browser',
        'Update Channel',
      ]) {
        expect(tester.getTopLeft(find.text(title)).dx, rowLeft, reason: title);
      }

      // The Material button group draws each label twice.
      await tester.tap(find.text('Search').first);
      await tester.pumpAndSettle();
      expect(container.read(settingsProvider).startupTab, StartupTab.search);
      await tester.tap(find.text('Library').first);
      await tester.pumpAndSettle();
      expect(container.read(settingsProvider).startupTab, StartupTab.library);
      await tester.tap(find.text('Preview').first);
      await tester.pumpAndSettle();
      expect(container.read(settingsProvider).updateChannel, 'preview');
      await tester.tap(find.text('External').first);
      await tester.pumpAndSettle();
      expect(
        container.read(settingsProvider).extensionVerificationBrowserMode,
        'external_first',
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('settings search lists it with the App options', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(),
      ),
    );
    final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold)));
    final entry = SettingsSearchCatalog(
      l10n,
    ).app.where((entry) => entry.title == _title).single;
    expect(entry.matches(SettingsSearchQuery('auto update')), isTrue);
    expect(entry.matches(SettingsSearchQuery('extensions background')), isTrue);
  });
}
