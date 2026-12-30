import 'package:audio_service/audio_service.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:morphie/l10n/l10n.dart';
import 'package:morphie/widgets/morphie_playback_button.dart';
import 'package:morphie/widgets/player_collection_actions.dart';

class morphiePlayerFavoriteButton extends ConsumerStatefulWidget {
  const morphiePlayerFavoriteButton({
    super.key,
    required this.mediaItem,
    this.compact = false,
    this.color,
    this.iconSize,
    this.padding = const EdgeInsets.all(8),
  });

  final MediaItem mediaItem;
  final bool compact;
  final Color? color;
  final double? iconSize;
  final EdgeInsetsGeometry padding;

  @override
  ConsumerState<morphiePlayerFavoriteButton> createState() =>
      _morphiePlayerFavoriteButtonState();
}

class _morphiePlayerFavoriteButtonState
    extends ConsumerState<morphiePlayerFavoriteButton> {
  bool _saving = false;

  Future<void> _toggle() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await togglePlayerItemLoved(context, ref, widget.mediaItem);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PlayerItemLoved(
    item: widget.mediaItem,
    builder: (context, loved) => Semantics(
      toggled: loved,
      child: morphiePlaybackButton(
        icon: loved ? CupertinoIcons.star_fill : CupertinoIcons.star,
        tooltip: loved
            ? context.l10n.trackOptionRemoveFromLoved
            : context.l10n.trackOptionAddToLoved,
        color: widget.color ?? Theme.of(context).colorScheme.onSurface,
        iconSize: widget.iconSize ?? (widget.compact ? 28 : 24),
        padding: widget.padding,
        onPressed: _saving ? null : _toggle,
      ),
    ),
  );
}
