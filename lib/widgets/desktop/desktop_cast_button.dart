import 'package:material_ui/material_ui.dart';
import 'package:morphie/l10n/l10n.dart';
import 'package:morphie/services/cast_output.dart';
import 'package:morphie/theme/morphie_theme.dart';
import 'package:morphie/widgets/app_icon.dart';
import 'package:morphie/widgets/app_icon_button.dart';
import 'package:morphie/widgets/cast_device_picker.dart';

/// Opens the receivers of every kind on the network. The glyph shows an
/// active session, whose name the tooltip gives.
class DesktopCastButton extends StatelessWidget {
  const DesktopCastButton({super.key, this.output});

  /// The Cast session; [CastOutput.instance] when null.
  final CastOutput? output;

  @override
  Widget build(BuildContext context) {
    final output = this.output ?? CastOutput.instance;
    return ListenableBuilder(
      listenable: output,
      builder: (context, _) {
        final morphie = context.ismorphie;
        final colorScheme = Theme.of(context).colorScheme;
        return AppIconButton(
          key: const ValueKey('desktop-cast-button'),
          tooltip: output.connected
              ? output.deviceName ?? context.l10n.audioOutputCast
              : context.l10n.audioOutputCast,
          color: output.connected
              ? colorScheme.primary
              : morphie
              ? colorScheme.onSurface
              : null,
          icon: AppIcon(
            output.connected ? Icons.cast_connected : Icons.cast,
            size: morphie ? 18 : 24,
          ),
          onPressed: () => showCastDevicePicker(context, output: output),
        );
      },
    );
  }
}
