import 'dart:io' show Platform;

/// Set with `--dart-define=morphie_MOBILE=true` on Android and iOS release
/// builds so Dart AOT can tree-shake desktop-only dependencies and UI paths.
const bool kmorphieMobileBuild = bool.fromEnvironment('morphie_MOBILE');

bool? debugDesktopPlatformOverride;

// `flutter test` runs on a desktop host; tests see a mobile app unless they
// opt in through [debugDesktopPlatformOverride].
final bool _hostIsDesktop =
    !Platform.environment.containsKey('FLUTTER_TEST') &&
    (Platform.isMacOS || Platform.isWindows || Platform.isLinux);

/// True in Windows, Linux and macOS builds of the app.
bool get isDesktopPlatform => kmorphieMobileBuild
    ? false
    : (debugDesktopPlatformOverride ?? _hostIsDesktop);
