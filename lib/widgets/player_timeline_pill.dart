import 'package:material_ui/material_ui.dart';
import 'package:morphie/theme/morphie_theme.dart';

/// The line the times and the pills between them stand on under the morphie
/// player's timeline: the height of the audio format plate at the default
/// text size.
const double morphieTimelineLineHeight = 23;

/// How far that line is drawn up into the timeline's touch band, so it sits
/// close under the track.
const double morphieTimelineLineLift = 12;

/// A line of text on the morphie timeline line, such as a time. It is drawn
/// down by the plate's own padding, so both texts share a line, and keeps
/// its height: a row of times alone is as tall as it was.
class morphieTimelineText extends StatelessWidget {
  const morphieTimelineText({super.key, required this.child});

  /// The audio format plate's padding above its text.
  static const double inset = 3;

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Transform.translate(offset: const Offset(0, inset), child: child);
}

/// Centers [child] on the morphie timeline line.
class morphieTimelineLine extends StatelessWidget {
  const morphieTimelineLine({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: morphieTimelineLineHeight),
    child: Center(widthFactor: 1, heightFactor: 1, child: child),
  );
}

/// The touch target of a pill under the player's timeline. Material centers
/// the pill in it. morphie sets the pill at its top, on the timeline line:
/// the target then reaches down from the pill and never up over the track.
class PlayerTimelinePillBox extends StatelessWidget {
  const PlayerTimelinePillBox({super.key, required this.child});

  final Widget child;

  /// The height it keeps clear for a finger.
  static double heightOf(BuildContext context) => context.ismorphie ? 44 : 48;

  @override
  Widget build(BuildContext context) {
    final morphie = context.ismorphie;
    final target = heightOf(context);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: target, minWidth: target),
      child: morphie
          ? Align(
              alignment: Alignment.topCenter,
              widthFactor: 1,
              child: morphieTimelineLine(child: child),
            )
          : Center(widthFactor: 1, child: child),
    );
  }
}
