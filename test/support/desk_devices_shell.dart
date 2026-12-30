import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:morphie/l10n/l10n.dart';
import 'package:morphie/models/settings.dart';
import 'package:morphie/providers/download_history_provider.dart';
import 'package:morphie/providers/library_collections_provider.dart';
import 'package:morphie/providers/local_library_provider.dart';
import 'package:morphie/providers/music_player_provider.dart';
import 'package:morphie/providers/podcast_provider.dart';
import 'package:morphie/providers/settings_provider.dart';
import 'package:morphie/providers/system_volume_provider.dart';
import 'package:morphie/screens/settings/places/settings_place.dart';
import 'package:morphie/screens/settings/places/settings_place_route.dart';
import 'package:morphie/services/app_navigation_service.dart';
import 'package:morphie/services/link/desktop/link_desktop_backend.dart';
import 'package:morphie/services/link/desktop/link_desktop_host.dart';
import 'package:morphie/services/link/desktop/link_phone_playback.dart';
import 'package:morphie/services/link/desktop/link_player.dart';
import 'package:morphie/services/link/features/link_paired_songs.dart';
import 'package:morphie/services/link/link_protocol.dart';
import 'package:morphie/services/shell_navigation_service.dart';
import 'package:morphie/services/user_profile_store.dart';
import 'package:morphie/theme/app_theme.dart';
import 'package:morphie/theme/morphie_theme.dart';
import 'package:morphie/utils/adaptive_layout.dart';
import 'package:morphie/widgets/app_snack_bar.dart';
import 'package:morphie/widgets/desktop/desktop_commands.dart';
import 'package:morphie/widgets/desktop/desktop_navigation.dart';
import 'package:morphie/widgets/desktop/desktop_now_playing.dart';
import 'package:morphie/widgets/desktop/desktop_shortcuts.dart';
import 'package:morphie/widgets/desktop/keyboard_focus_ring.dart';
import 'package:morphie/widgets/link/link_pair_request_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixed_settings.dart';
import 'link_desktop_fakes.dart';

class _Collections extends LibraryCollectionsNotifier {
  @override
  LibraryCollectionsState build() => LibraryCollectionsState(isLoaded: true);
}

/// A phone as the server lists it.
LinkPairedDevice deskPhone(int number, String name, {bool connected = true}) =>
    LinkPairedDevice(
      deviceId: 'phone-$number',
      name: name,
      platform: 'android',
      pairedMs: 1000 + number,
      lastSeenMs: DateTime(2026, 12, 20, 9, number).millisecondsSinceEpoch,
      connected: connected,
    );

/// Settings > Devices in the shell of a computer, on a server in memory.
class DeskDevicesShell {
  DeskDevicesShell(this.tester);

  final WidgetTester tester;
  final backend = FakeLinkBackend();
  final player = FakeLinkPlayer()
    ..current = LinkPlayerSnapshot(
      queue: [playerItem('a'), playerItem('b')],
      index: 0,
      positionMs: 12000,
      playing: true,
      updatedMs: 0,
    );
  // ignore: close_sinks
  final songs = StreamController<LinkPairedSongs>.broadcast();
  final navigator = GlobalKey<NavigatorState>();

  Future<void> open({
    Size size = const Size(1280, 800),
    double pixelRatio = 1,
    ThemeData? theme,
    bool morphie = false,
    bool enabled = true,
    bool still = false,
    bool playing = true,
    Uri? cover,
    double textScale = 1,
    double interfaceSize = 1,
    Locale? locale,
    bool rtl = false,
    String name = 'Studio PC',
    List<LinkPairedDevice> devices = const [],
    bool asPlace = true,
    // The player itself has no room for the largest text yet.
    bool island = true,
    Widget? page,
  }) async {
    SharedPreferences.setMockInitialValues({
      linkDesktopEnabledKey: enabled,
      linkDesktopNameKey: name,
    });
    backend.deviceList = [...devices];
    tester.view.devicePixelRatio = pixelRatio;
    tester.view.physicalSize = size * pixelRatio;
    addTearDown(tester.view.reset);
    addTearDown(songs.close);
    // Escape goes to the pages of Settings, as in the app.
    ShellNavigationService.syncState(
      currentTabIndex: 1,
      tabs: const [ShellTab.home],
    );
    ShellNavigationService.registerSettingsDetailNavigator(
      owner: this,
      navigator: () => navigator.currentState,
    );
    addTearDown(
      () => ShellNavigationService.unregisterSettingsDetailNavigator(this),
    );
    final item = MediaItem(
      id: 'a',
      title: 'Small Hours',
      artist: 'Mira Solen',
      artUri: cover,
      duration: const Duration(minutes: 3),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(
            () => FixedSettingsNotifier(const AppSettings()),
          ),
          currentMediaItemProvider.overrideWithBuild(
            (ref, notifier) => Stream.value(island ? item : null),
          ),
          playbackStateProvider.overrideWith(
            (ref) => Stream.value(
              PlaybackState(
                playing: playing,
                processingState: AudioProcessingState.ready,
              ),
            ),
          ),
          activeRemotePlaybackProvider.overrideWith(
            (ref) => ref.watch(linkFollowedPhonePlaybackProvider),
          ),
          systemVolumeProvider.overrideWith((ref) => Stream.value(.5)),
          desktopSidebarPlaylistsProvider.overrideWithValue(const []),
          desktopSidebarProfileProvider.overrideWithValue(
            const UserProfile(name: 'Ada Lovelace'),
          ),
          libraryCollectionsProvider.overrideWith(_Collections.new),
          localLibraryProvider.overrideWithBuild(
            (ref, notifier) => LocalLibraryState(),
          ),
          downloadHistoryProvider.overrideWithBuild(
            (ref, notifier) => DownloadHistoryState(),
          ),
          podcastsProvider.overrideWithBuild(
            (ref, notifier) => const PodcastsState(isLoaded: true),
          ),
          linkPairedSongsProvider.overrideWith((ref, id) => songs.stream),
          ...linkHostOverrides(backend: backend, player: player),
        ],
        child: Consumer(
          builder: (context, ref, child) {
            // As the app root does on a computer.
            ref.listen(linkPairRequestNoticesProvider, (_, _) {});
            return child!;
          },
          child: MaterialApp(
            navigatorKey: AppNavigationService.rootNavigatorKey,
            debugShowCheckedModeBanner: false,
            theme: morphie
                ? morphieTheme.build(Brightness.light)
                : theme ?? AppTheme.light(),
            locale: locale,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => AdaptiveUiScaler(
              userScale: interfaceSize,
              child: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    disableAnimations: still,
                    textScaler: TextScaler.linear(textScale),
                  ),
                  child: Directionality(
                    textDirection: rtl
                        ? TextDirection.rtl
                        : Directionality.of(context),
                    child: KeyboardFocusRing(
                      child: DesktopShortcuts(
                        child: AppScaffoldMessenger(child: child!),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            home: Scaffold(
              body: DesktopShellLayout(
                destinations: [
                  for (final tab in desktopDestinationTabs(
                    showStore: true,
                    showRadio: true,
                  ))
                    DesktopDestination(
                      tab: tab,
                      icon: Icons.circle_outlined,
                      selectedIcon: Icons.circle,
                      label: tab.name,
                    ),
                ],
                selected: ShellTab.settings,
                onSelected: (_) {},
                nowPlaying: const DesktopNowPlaying(),
                body: Navigator(
                  key: navigator,
                  onGenerateRoute: (_) => MaterialPageRoute<void>(
                    builder: (_) => page ?? const Scaffold(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await settle();
    if (devices.isNotEmpty) await connect(devices);
    if (!asPlace) return;
    unawaited(
      openSettingsPlace(navigator.currentContext!, SettingsPlace.devices),
    );
    await settle();
  }

  /// Leaves the page and lets what it started end.
  Future<void> leave() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
  }

  Future<void> settle([int turns = 60]) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump();
    }
    for (var i = 0; i < turns; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
  }

  Future<void> connect(List<LinkPairedDevice> devices) async {
    backend.connect([
      for (final device in devices)
        if (device.connected)
          LinkClientInfo(
            deviceId: device.deviceId,
            name: device.name,
            platform: device.platform,
          ),
    ]);
    await settle(20);
  }

  /// [id] says it plays, and the computer rests.
  Future<void> playOn(String id, {Uri? cover}) async {
    player.emit(
      LinkPlayerSnapshot(
        queue: player.current.queue,
        index: 0,
        positionMs: 12000,
        updatedMs: 0,
      ),
    );
    backend.message(id, {
      'type': LinkMessageTypes.playerState,
      'state': LinkPlayerState(
        playing: true,
        positionMs: 1000,
        durationMs: 200000,
        updatedMs: 0,
        track: const TrackRef(title: 'Small Hours', artist: 'Mira Solen'),
      ).toJson(),
    });
    await settle();
  }

  /// This computer and [id] play the same song at once, or stop doing so.
  Future<void> playTogether(String? id) async {
    final host = ProviderScope.containerOf(
      navigator.currentContext!,
    ).read(linkDesktopHostProvider.notifier);
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    host.state = host.state.copyWith(togetherPhone: id);
    await tester.pump();
  }

  LinkDesktopHostState get state => ProviderScope.containerOf(
    navigator.currentContext!,
  ).read(linkDesktopHostProvider);
}
