import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:morphie/l10n/app_localizations.dart';
import 'package:morphie/models/track.dart';
import 'package:morphie/providers/download_queue_provider.dart';
import 'package:morphie/screens/album_screen.dart';
import 'package:morphie/screens/playlist_screen.dart';
import 'package:morphie/services/platform_bridge.dart';
import 'package:morphie/theme/morphie_theme.dart';
import 'package:morphie/widgets/cover_viewer.dart';
import 'package:morphie/widgets/download_from/download_from_sheet.dart';
import 'package:morphie/widgets/download_service_picker.dart';
import 'package:morphie/widgets/track_card.dart';

import 'support/pump_frames.dart';

const _channel = MethodChannel('com.zarz.morphie/backend');

class _Queue extends DownloadQueueNotifier {
  final playlists = <String?>[];

  @override
  DownloadQueueState build() => const DownloadQueueState();

  @override
  void addMultipleToQueue(
    List<Track> tracks,
    String service, {
    String? qualityOverride,
    String? playlistName,
    List<int?>? playlistPositions,
  }) => playlists.add(playlistName);
}

Future<void> _pumpPlaylist(
  WidgetTester tester, {
  required String playlistId,
  required bool morphie,
  required Future<Object?> Function() metadata,
  String? coverUrl,
  Widget? home,
  _Queue? queue,
}) async {
  SharedPreferences.setMockInitialValues({});
  await tester.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        _channel,
        (call) async =>
            call.method == 'getProviderMetadata' ? metadata() : null,
      );
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null),
  );
  // Drops the cache load a previous case left waiting.
  await PlatformBridge.clearTrackCache();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (queue != null) ...[
          downloadQueueProvider.overrideWith(() => queue),
          downloadHistoryBatchExistsProvider.overrideWith(
            (ref, request) async => const {},
          ),
        ],
      ],
      child: MaterialApp(
        theme: morphie ? morphieTheme.build(Brightness.light) : ThemeData(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home:
            home ??
            PlaylistScreen(
              // The bridge shares a request in flight by id across cases.
              playlistId: playlistId,
              playlistName: 'Example Playlist',
              coverUrl: coverUrl,
              metadataProviderId: 'example-provider',
              tracks: const [],
            ),
      ),
    ),
  );
}

void main() {
  testWidgets('a cover that has not loaded shows a music note', (tester) async {
    await _pumpPlaylist(
      tester,
      playlistId: 'covers',
      morphie: true,
      metadata: () async => null,
      home: const PlaylistScreen(
        playlistId: 'covers',
        playlistName: 'Example Playlist',
        tracks: [
          Track(
            id: 'one',
            name: 'Song One',
            artistName: 'Example Artist',
            albumName: 'Example Album',
            coverUrl: 'https://covers.example.com/one.jpg',
            duration: 180,
          ),
        ],
      ),
    );
    await pumpFrames(tester);
    expect(find.text('Song One'), findsOneWidget);
    expect(find.byType(TrackCoverPlaceholder), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  for (final morphie in [false, true]) {
    testWidgets('no song count while the playlist loads (morphie: $morphie)', (
      tester,
    ) async {
      final pending = Completer<Object?>();
      await _pumpPlaylist(
        tester,
        playlistId: 'loading-$morphie',
        morphie: morphie,
        metadata: () => pending.future,
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('0 songs'), findsNothing);
      pending.complete(null);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('no song count after the playlist failed (morphie: $morphie)', (
      tester,
    ) async {
      await _pumpPlaylist(
        tester,
        playlistId: 'failed-$morphie',
        morphie: morphie,
        metadata: () async =>
            throw PlatformException(code: 'failed', message: 'offline'),
      );
      // The bridge reads its lookup cache on real time first.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('0 songs'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('a playlist without songs offers Retry (morphie: $morphie)', (
      tester,
    ) async {
      await _pumpPlaylist(
        tester,
        playlistId: 'empty-$morphie',
        morphie: morphie,
        metadata: () async => jsonEncode({
          'playlist_info': {'name': 'Example Playlist'},
          'track_list': <Object>[],
        }),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('No songs found'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('0 songs'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('an album without songs says so (morphie: $morphie)', (
      tester,
    ) async {
      await _pumpPlaylist(
        tester,
        playlistId: '',
        morphie: morphie,
        home: AlbumScreen(
          albumId: 'empty-album-$morphie',
          albumName: 'Example Album',
          extensionId: 'example-provider',
        ),
        metadata: () async => jsonEncode({
          'album_info': {'name': 'Example Album'},
          'track_list': <Object>[],
        }),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('No songs found'), findsOneWidget);
      expect(find.text("Couldn't load this album"), findsNothing);
      expect(find.text('Retry'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('selected songs download into the playlist '
        '(morphie: $morphie)', (tester) async {
      final queue = _Queue();
      await _pumpPlaylist(
        tester,
        playlistId: 'selection-$morphie',
        morphie: morphie,
        queue: queue,
        metadata: () async => jsonEncode({
          'playlist_info': {'name': 'Renamed Playlist'},
          'track_list': [
            for (final id in ['one', 'two'])
              {'id': id, 'name': 'Song $id', 'artists': 'Example Artist'},
          ],
        }),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.longPress(find.text('Song one'));
      await pumpFrames(tester);
      await tester.tap(find.textContaining('Download').last);
      await pumpFrames(tester);
      // As Download all: the source the playlist came from.
      if (morphie) {
        final picker = tester.widget<DownloadServicePicker>(
          find.byType(DownloadServicePicker),
        );
        expect(picker.recommendedService, 'example-provider');
        picker.onSelect('best', 'example');
      } else {
        final sheet = tester.widget<DownloadFromSheet>(
          find.byType(DownloadFromSheet),
        );
        expect(sheet.recommended, 'example-provider');
        sheet.onPicked('best', 'example');
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
      }
      expect(queue.playlists, ['Renamed Playlist']);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('the header cover opens the cover viewer (morphie: $morphie)', (
      tester,
    ) async {
      final pending = Completer<Object?>();
      await _pumpPlaylist(
        tester,
        playlistId: 'cover-$morphie',
        morphie: morphie,
        coverUrl: 'https://example.com/playlist-cover.jpg',
        metadata: () => pending.future,
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byType(CoverViewerTap).first);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CoverViewer), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      for (var frame = 0; frame < 60; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.byType(CoverViewer), findsNothing);
      pending.complete(null);
      await tester.pumpWidget(const SizedBox());
      // The header's colour read of the cover gives up after 5 seconds.
      await tester.pump(const Duration(seconds: 6));
    });
  }
}
