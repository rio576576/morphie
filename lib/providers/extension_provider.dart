import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:morphie/models/extension.dart';
import 'package:morphie/models/settings.dart';
import 'package:morphie/services/platform_bridge.dart';
import 'package:morphie/services/extension_storage_service.dart';
import 'package:morphie/utils/file_access.dart';
import 'package:morphie/utils/logger.dart';
import 'package:morphie/providers/settings_provider.dart';

export 'package:morphie/models/extension.dart';

part 'extension_provider_priority.dart';

final _log = AppLogger('ExtensionProvider');

const _metadataProviderPriorityKey = 'metadata_provider_priority';
const _providerPriorityKey = 'provider_priority';

final extensionSettingsProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, extensionId) {
      return PlatformBridge.getExtensionSettings(extensionId);
    });

class ExtensionNotifier extends Notifier<ExtensionState> {
  static const _extensionHealthDefaultCacheTtl = Duration(minutes: 10);
  static const _extensionHealthMinimumCacheTtl = Duration(minutes: 1);
  static const _extensionHealthUnknownCacheTtl = Duration(minutes: 2);
  AppLifecycleListener? _appLifecycleListener;
  bool _cleanupInFlight = false;
  Completer<void>? _initializationCompleter;
  Future<void>? _ensureInitializationFuture;
  Future<void> _downloadDirectorySync = Future<void>.value();
  final Map<String, DateTime> _healthExpiresAt = {};
  final Map<String, Future<ExtensionHealthStatus?>> _healthInFlight = {};
  final Map<String, int> _healthRequestSerial = {};

  @override
  ExtensionState build() {
    ref.listen<AppSettings>(settingsProvider, (previous, next) {
      if (state.isInitialized &&
          (previous?.downloadDirectory != next.downloadDirectory ||
              previous?.downloadDirectoryBookmark !=
                  next.downloadDirectoryBookmark ||
              previous?.storageMode != next.storageMode)) {
        unawaited(_syncDownloadDirectory(next));
      }
    });
    _appLifecycleListener ??= AppLifecycleListener(
      onDetach: _scheduleLifecycleCleanup,
    );
    ref.onDispose(() {
      _appLifecycleListener?.dispose();
      _appLifecycleListener = null;
      _healthExpiresAt.clear();
      _healthInFlight.clear();
      _healthRequestSerial.clear();
    });
    return const ExtensionState();
  }

  Future<void> _syncDownloadDirectory(AppSettings settings) {
    _downloadDirectorySync = _downloadDirectorySync
        .then((_) async {
          if (!PlatformBridge.supportsCoreBackend) return;
          final candidate = settings.downloadDirectory.trim();
          final path =
              settings.storageMode == 'app' &&
                  settings.downloadDirectoryBookmark.isEmpty &&
                  isAbsoluteLocalPath(candidate) &&
                  await Directory(candidate).exists()
              ? candidate
              : '';
          try {
            await PlatformBridge.setDownloadDirectory(path);
          } catch (_) {
            // An invalid new selection must not leave the old permanent grant.
            await PlatformBridge.setDownloadDirectory('');
            rethrow;
          }
        })
        .catchError((Object error) {
          _log.w('Failed to sync output directory access: $error');
        });
    return _downloadDirectorySync;
  }

  void _scheduleLifecycleCleanup() {
    if (_cleanupInFlight) return;
    _cleanupInFlight = true;
    unawaited(_cleanupExtensions(reason: 'lifecycle detach'));
  }

  Future<void> _cleanupExtensions({required String reason}) async {
    try {
      // Android may detach/recreate its Activity while the cached engine and
      // browser verification remain alive. Keep the process-owned backend.
      await PlatformBridge.releaseNativeMemory();
      _log.d('Released idle extension resources ($reason)');
    } catch (e) {
      _log.w('Extension cleanup failed ($reason): $e');
    } finally {
      _cleanupInFlight = false;
    }
  }

  /// Startup and install/update actions share initialization, including the
  /// private storage preparation that happens before the native call.
  Future<void> ensureInitialized() {
    if (state.isInitialized) return Future<void>.value();
    return _ensureInitializationFuture ??= _initializeFromStorage()
        .whenComplete(() {
          _ensureInitializationFuture = null;
        });
  }

  Future<void> _initializeFromStorage() async {
    final pending = _initializationCompleter?.future;
    if (pending != null) {
      await pending;
    } else {
      try {
        final storageFuture = ExtensionStorageService.prepare();
        try {
          await ref.read(settingsProvider.notifier).ensureLoaded();
        } catch (_) {
          storageFuture.ignore();
          rethrow;
        }
        final storage = await storageFuture;
        await initialize(
          storage.extensionsDir,
          storage.dataDir,
          masterKey: storage.masterKey,
        );
      } catch (error) {
        state = state.copyWith(isLoading: false, error: error.toString());
        rethrow;
      }
    }
    if (!state.isInitialized) {
      throw StateError(state.error ?? 'Extension system initialization failed');
    }
  }

  Future<void> initialize(
    String extensionsDir,
    String dataDir, {
    required String masterKey,
  }) async {
    if (state.isInitialized) return;
    if (_initializationCompleter != null) {
      await _initializationCompleter!.future;
      return;
    }

    final completer = Completer<void>();
    _initializationCompleter = completer;

    state = state.copyWith(isLoading: true, error: null);

    if (!PlatformBridge.supportsExtensionSystem) {
      state = state.copyWith(
        isInitialized: true,
        isLoading: false,
        extensions: const [],
        error: null,
      );
      _log.i('Extension system disabled on this platform');
      completer.complete();
      _initializationCompleter = null;
      return;
    }

    try {
      final settings = ref.read(settingsProvider.notifier);
      await settings.ensureLoaded();
      final snapshot = ref.read(settingsProvider);
      final outputDirectory = snapshot.downloadDirectory.trim();
      final allowedDirectories = <String>[];
      // External scopes are acquired by the file/download operation. Missing
      // output folders are resolved by the queue and must not prevent startup.
      if (snapshot.storageMode == 'app' &&
          snapshot.downloadDirectoryBookmark.isEmpty &&
          isAbsoluteLocalPath(outputDirectory)) {
        final directory = Directory(outputDirectory);
        if (await directory.exists()) {
          allowedDirectories.add(directory.path);
        }
      }
      if (Platform.isAndroid) {
        try {
          await PlatformBridge.prepareRuntimeState(dataDir);
        } catch (e) {
          _log.w('Runtime state restore unavailable: $e');
        }
      }
      await PlatformBridge.initExtensionSystem(
        extensionsDir,
        dataDir,
        masterKey: masterKey,
        lyricsProviders: snapshot.lyricsProviders,
        lyricsFetchOptions: snapshot.lyricsFetchOptions,
        allowedDirectories: allowedDirectories,
      );
      state = state.copyWith(
        isInitialized: true,
        isLoading: false,
        extensions: const [],
        error: null,
      );
      await _syncDownloadDirectory(ref.read(settingsProvider));
      _log.i('Backend initialized (extensions disabled)');
    } catch (e) {
      _log.e('Failed to initialize extension system: $e');
      state = state.copyWith(isLoading: false, error: e.toString());
    } finally {
      if (!completer.isCompleted) {
        completer.complete();
      }
      if (identical(_initializationCompleter, completer)) {
        _initializationCompleter = null;
      }
    }
  }

  Future<void> waitForInitialization({
    Duration timeout = const Duration(seconds: 30),
  }) async {
    if (state.isInitialized || !PlatformBridge.supportsExtensionSystem) {
      return;
    }

    final future = _initializationCompleter?.future;
    if (future == null) {
      return;
    }

    try {
      await future.timeout(timeout);
    } on TimeoutException {
      _log.w('Timed out waiting for extension initialization after $timeout');
    }
  }

  Future<bool> loadExtensions(String dirPath) async {
    state = state.copyWith(isLoading: false, extensions: const [], error: null);
    return true;
  }

  Future<void> refreshExtensions() async {
    state = state.copyWith(extensions: const [], error: null);
  }

  void _scheduleExtensionHealthRefresh(
    List<Extension> extensions, {
    bool force = false,
  }) {
    for (final ext in extensions) {
      if (!ext.enabled || !ext.hasServiceHealth) continue;
      unawaited(checkExtensionHealth(ext.id, force: force));
    }
  }

  void refreshEnabledExtensionHealth({bool force = false}) {
    _scheduleExtensionHealthRefresh(state.extensions, force: force);
  }

  Duration _extensionHealthCacheTtlFor(Extension extension) {
    var ttl = _extensionHealthDefaultCacheTtl;
    for (final check in extension.serviceHealth) {
      final seconds = check.cacheTtlSeconds;
      if (seconds == null || seconds <= 0) continue;

      var checkTtl = Duration(seconds: seconds);
      if (checkTtl < _extensionHealthMinimumCacheTtl) {
        checkTtl = _extensionHealthMinimumCacheTtl;
      }
      if (checkTtl < ttl) {
        ttl = checkTtl;
      }
    }
    return ttl;
  }

  Duration _extensionHealthCacheTtlForStatus(
    Extension extension,
    String status,
  ) {
    final ttl = _extensionHealthCacheTtlFor(extension);
    if (status == 'unknown' && ttl > _extensionHealthUnknownCacheTtl) {
      return _extensionHealthUnknownCacheTtl;
    }
    return ttl;
  }

  Future<ExtensionHealthStatus?> checkExtensionHealth(
    String extensionId, {
    bool force = false,
  }) async {
    final ext = state.extensions
        .where((extension) => extension.id == extensionId)
        .firstOrNull;
    if (ext == null || !ext.hasServiceHealth) {
      return null;
    }

    final expiresAt = _healthExpiresAt[extensionId];
    final cached = state.healthStatuses[extensionId];
    if (!force &&
        cached != null &&
        expiresAt != null &&
        DateTime.now().isBefore(expiresAt)) {
      return cached;
    }

    final inFlight = _healthInFlight[extensionId];
    if (!force && inFlight != null) {
      return inFlight;
    }

    final requestSerial = (_healthRequestSerial[extensionId] ?? 0) + 1;
    _healthRequestSerial[extensionId] = requestSerial;

    final future = () async {
      try {
        final result = await PlatformBridge.checkExtensionHealth(extensionId);
        final status = ExtensionHealthStatus.fromJson(result);
        if (_healthRequestSerial[extensionId] == requestSerial) {
          final updated = Map<String, ExtensionHealthStatus>.of(
            state.healthStatuses,
          )..[extensionId] = status;
          _healthExpiresAt[extensionId] = DateTime.now().add(
            _extensionHealthCacheTtlForStatus(ext, status.status),
          );
          state = state.copyWith(healthStatuses: updated);
        }
        return status;
      } catch (e) {
        _log.w('Failed to check extension health for $extensionId: $e');
        final status = ExtensionHealthStatus(
          status: 'unknown',
          checkedAt: DateTime.now(),
          checks: const [],
        );
        if (_healthRequestSerial[extensionId] == requestSerial) {
          final updated = Map<String, ExtensionHealthStatus>.of(
            state.healthStatuses,
          )..[extensionId] = status;
          _healthExpiresAt[extensionId] = DateTime.now().add(
            _extensionHealthUnknownCacheTtl,
          );
          state = state.copyWith(healthStatuses: updated);
        }
        return status;
      } finally {
        if (_healthRequestSerial[extensionId] == requestSerial) {
          _healthInFlight.remove(extensionId);
        }
      }
    }();

    _healthInFlight[extensionId] = future;
    return future;
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  Future<bool> installExtension(String filePath) async {
    state = state.copyWith(isLoading: false, error: 'Extensions are disabled');
    return false;
  }

  Future<ExtensionInstallBatchResult> installExtensions(
    List<String> filePaths,
  ) async {
    return ExtensionInstallBatchResult(
      attempted: filePaths.length,
      installed: 0,
      failures: {
        for (final path in filePaths) path: 'Extensions are disabled',
      },
    );
  }

  Future<Map<String, dynamic>> checkExtensionUpgrade(String filePath) async {
    return {'error': 'Extensions are disabled'};
  }

  Future<bool> upgradeExtension(String filePath, {bool quiet = false}) async {
    if (!quiet) {
      state = state.copyWith(
        isLoading: false,
        error: 'Extensions are disabled',
      );
    }
    return false;
  }

  Future<bool> removeExtension(String extensionId) async => false;

  Future<void> setExtensionEnabled(String extensionId, bool enabled) async {}

  /// Extensions are removed; returns an empty backup section for compatibility.
  Future<Map<String, dynamic>> exportBackup({
    required bool includeSecrets,
  }) async {
    return const {
      'registry_urls': <String>[],
      'registry_url': '',
      'items': <Map<String, dynamic>>[],
    };
  }

  /// Extensions are removed; backup restore performs no extension installation.
  Future<ExtensionRestoreResult> restoreFromBackup(
    Map<String, dynamic> data,
  ) async {
    return const ExtensionRestoreResult();
  }
}

final extensionProvider = NotifierProvider<ExtensionNotifier, ExtensionState>(
  ExtensionNotifier.new,
);
