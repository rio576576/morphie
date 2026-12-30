import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:morphie/providers/settings_provider.dart';
import 'package:morphie/theme/material_motion.dart';
import 'package:morphie/utils/android_tv.dart';
import 'package:morphie/utils/desktop_platform.dart';

/// True on low-end hardware (arm32-only, low-RAM or an Android phone on the
/// low motion tier), resolved at startup in main.dart via a ProviderScope
/// override. UI uses it to skip expensive effects like the shell's backdrop
/// blur.
final lowEndDeviceProvider = Provider<bool>((ref) => false);

/// Hardware ceiling for Material decorations. A preference for glass or a
/// particular animation speed must not change the hardware profile.
final materialMotionTierProvider = Provider<MaterialMotionTier>(
  (ref) => ref.watch(lowEndDeviceProvider)
      ? MaterialMotionTier.low
      : MaterialMotionTier.flagship,
);

/// Raw device capability decided by the startup runtime profile (overridden
/// in main.dart). Much memory and a chip that is not slow enable blur.
final deviceSupportsBackdropBlurProvider = Provider<bool>((ref) => false);

/// Startup capability for the app-wide liquid material and continuously
/// filtered artwork and lyrics. The phone bar can choose its own glass level.
final deviceSupportsLiquidGlassProvider = Provider<bool>((ref) => true);

/// Whether backdrop blur effects should render: the device default, or the
/// user's manual override from appearance settings.
final backdropBlurEnabledProvider = Provider<bool>((ref) {
  return ref.watch(deviceSupportsBackdropBlurProvider) ||
      ref.watch(settingsProvider.select((s) => s.forceBackdropBlur));
});

/// Flutter also reports Android's medium contrast as high contrast. Respect
/// that request unless the user explicitly forces glass; this only controls
/// decorative surfaces, never the inherited text or reduced-motion settings.
final morphieGlassContrastBlockedProvider = Provider.family<bool, bool>(
  (ref, highContrast) =>
      highContrast &&
      !ref.watch(settingsProvider.select((s) => s.forceBackdropBlur)),
);

/// How much of morphie's glass the device renders.
enum morphieGlassLevel {
  /// Opaque surfaces; no backdrop sampling.
  flat,

  /// Translucent surfaces over one backdrop blur; no shader passes.
  frosted,

  /// Impeller backdrop refraction, with a blur fallback on other renderers.
  liquid,
}

final morphieGlassLevelProvider = Provider<morphieGlassLevel>((ref) {
  final lowEnd = ref.watch(lowEndDeviceProvider);
  if (!lowEnd && ref.watch(deviceSupportsLiquidGlassProvider)) {
    return morphieGlassLevel.liquid;
  }
  // The user's "always use blur effects" override restores the full material.
  if (ref.watch(backdropBlurEnabledProvider)) return morphieGlassLevel.liquid;
  return lowEnd ? morphieGlassLevel.flat : morphieGlassLevel.frosted;
});

bool get usesmorphiePhoneGlassSettings =>
    !isDesktopPlatform &&
    !isAndroidTv &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// Backdrop blur for morphie surfaces (frosted or liquid).
final morphieBlurEnabledProvider = Provider<bool>(
  (ref) => ref.watch(morphieGlassLevelProvider) != morphieGlassLevel.flat,
);

/// Higher-quality glass and continuously filtered artwork / lyric effects.
final morphieLiquidGlassProvider = Provider<bool>(
  (ref) => ref.watch(morphieGlassLevelProvider) == morphieGlassLevel.liquid,
);
