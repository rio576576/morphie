import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:morphie/controllers/clickable_metadata.dart';
import 'package:morphie/l10n/l10n.dart';
import 'package:morphie/theme/morphie_theme.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final morphie in [false, true]) {
    testWidgets('artist picker offers each featured credit ($morphie)', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: morphie ? morphieTheme.build(Brightness.dark) : ThemeData(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => navigateToArtistCredits(
                    context,
                    artistNames: 'First Artist featured Second Artist',
                  ),
                  child: const Text('Artists'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Artists'));
      await tester.pumpAndSettle();
      expect(find.text('First Artist'), findsOneWidget);
      expect(find.text('Second Artist'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
