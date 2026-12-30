import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morphie/l10n/l10n.dart';
import 'package:morphie/screens/home_tab.dart';
import 'package:morphie/services/platform_bridge.dart';
import 'package:morphie/theme/morphie_theme.dart';
import 'package:morphie/widgets/album_detail_header.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/pump_frames.dart';

void main() {
  testWidgets('a playlist that times out says so and keeps its back button', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(411, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const channel = MethodChannel('com.zarz.morphie/backend');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getProviderMetadata') {
        throw PlatformException(
          code: 'ERROR',
          message: 'context deadline exceeded',
        );
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await PlatformBridge.clearTrackCache();

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('id'),
          theme: morphieTheme.build(Brightness.dark),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ExtensionPlaylistScreen(
            extensionId: 'example-metadata',
            playlistId: 'example-playlist',
            playlistName: 'Example Playlist',
          ),
        ),
      ),
    );
    await pumpFrames(tester);

    final l10n = lookupAppLocalizations(const Locale('id'));
    expect(
      find.text(l10n.snackbarError(l10n.networkErrorTimeout)),
      findsOneWidget,
    );
    // Where the loaded page has it.
    expect(tester.getCenter(find.byType(HeaderCircleButton)).dx, 36);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
