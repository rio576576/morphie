import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart'
    show GlassAccessibilityScope, LiquidGlassWidgets;
import 'package:morphie/controllers/morphie_glass_warmup.dart';
import 'package:morphie/providers/runtime_profile_provider.dart';
import 'package:morphie/providers/theme_provider.dart';
import 'package:morphie/theme/morphie_theme.dart';

/// Whether any morphie glass here is a lens. The bar of a phone at the frosted
/// level is one too, and a flat one becomes it with Full Liquid Glass.
final morphieDrawsLensProvider = Provider<bool>(
  (ref) => switch (ref.watch(morphieGlassLevelProvider)) {
    morphieGlassLevel.liquid => true,
    morphieGlassLevel.frosted => usesmorphiePhoneGlassSettings,
    morphieGlassLevel.flat =>
      usesmorphiePhoneGlassSettings &&
          ref.watch(themeProvider.select((s) => s.morphieFullLiquidGlass)),
  },
);

/// Starts the one-time preparation when the full glass theme is enabled,
/// including switching to morphie or enabling blur after the app has started.
class morphieGlassPreparation extends ConsumerWidget {
  const morphieGlassPreparation({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contrastBlocked = ref.watch(
      morphieGlassContrastBlockedProvider(MediaQuery.highContrastOf(context)),
    );
    if (!morphieGlassWarmup.isReady &&
        context.ismorphie &&
        ref.watch(morphieDrawsLensProvider) &&
        morphieTheme.glassClarityOf(context) > 0.2 &&
        !contrastBlocked) {
      final view = View.maybeOf(context);
      if (view != null) unawaited(morphieGlassWarmup.prepare(view));
    }
    // The glass package follows the app's theme rather than the system's,
    // and the app's own rule for when contrast turns glass off.
    return LiquidGlassWidgets.wrap(
      brightnessResolver: Theme.maybeBrightnessOf,
      child: GlassAccessibilityScope(
        reduceMotion: morphieTheme.glassReduceMotionOf(context),
        reduceTransparency: contrastBlocked,
        child: child,
      ),
    );
  }
}
