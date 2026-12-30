import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphie/theme/morphie_icons.dart';

void main() {
  test('morphie directional icons mirror in right-to-left layouts', () {
    for (final icon in [
      morphieIconFor(Icons.arrow_back),
      morphieIconFor(Icons.chevron_left),
      morphieArrowForward,
      CupertinoIcons.back,
      CupertinoIcons.forward,
      CupertinoIcons.right_chevron,
    ]) {
      expect(icon.matchTextDirection, isTrue, reason: '$icon');
    }
    // The mirrored glyphs are the same shapes as the SF-style names.
    expect(
      CupertinoIcons.back.codePoint,
      CupertinoIcons.chevron_back.codePoint,
    );
    expect(
      CupertinoIcons.forward.codePoint,
      CupertinoIcons.chevron_forward.codePoint,
    );
    expect(morphieArrowForward.codePoint, CupertinoIcons.arrow_right.codePoint);
  });
}
