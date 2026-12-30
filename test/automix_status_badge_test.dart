import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphie/l10n/app_localizations.dart';
import 'package:morphie/services/automix_status.dart';
import 'package:morphie/theme/morphie_theme.dart';
import 'package:morphie/widgets/automix_status_badge.dart';

void main() {
  testWidgets(
    'badge follows actual transition state and disappears after cancellation',
    (tester) async {
      addTearDown(() => autoMixStatus.value = AutoMixStatus.idle);
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: 65,
              child: AutoMixStatusBadge(
                idle: SizedBox(height: 44, child: Text('FLAC')),
              ),
            ),
          ),
        ),
      );
      expect(find.text('Mixing'), findsNothing);
      expect(find.text('FLAC'), findsOneWidget);
      final size = tester.getSize(find.byType(AutoMixStatusBadge));
      autoMixStatus.value = AutoMixStatus.mixing;
      await tester.pump();
      expect(find.text('Mixing'), findsOneWidget);
      expect(find.text('FLAC'), findsNothing);
      autoMixStatus.value = AutoMixStatus.crossfading;
      await tester.pump();
      expect(find.text('Crossfade'), findsOneWidget);
      expect(find.text('FLAC'), findsNothing);
      expect(tester.getSize(find.byType(AutoMixStatusBadge)), size);
      autoMixStatus.value = AutoMixStatus.idle;
      await tester.pump();
      expect(find.text('Crossfade'), findsNothing);
      expect(find.text('FLAC'), findsOneWidget);
    },
  );

  for (final morphie in [false, true]) {
    testWidgets('a status fades in on its spot (morphie: $morphie)', (
      tester,
    ) async {
      addTearDown(() => autoMixStatus.value = AutoMixStatus.idle);
      await tester.pumpWidget(
        MaterialApp(
          theme: morphie ? morphieTheme.build(Brightness.light) : null,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: Center(child: AutoMixStatusBadge())),
        ),
      );
      Finder faded() => find.ancestor(
        of: find.text('Mixing'),
        matching: find.byType(Opacity),
      );
      autoMixStatus.value = AutoMixStatus.mixing;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      if (morphie) {
        expect(faded(), findsNothing);
      } else {
        expect(tester.widget<Opacity>(faded()).opacity, inExclusiveRange(0, 1));
      }
      await tester.pumpAndSettle();
      if (!morphie) expect(tester.widget<Opacity>(faded()).opacity, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
