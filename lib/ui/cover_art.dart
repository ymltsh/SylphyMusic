import 'dart:io';

import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import '../core/models.dart';
import '../plugins/plugin_ui_tree.dart';
import 'plugin_resource_image.dart';

class CoverArt extends StatefulWidget {
  const CoverArt({
    super.key,
    required this.app,
    required this.track,
    this.size = 48,
    this.borderRadius = 10,
    this.artist = false,
  });
  final SylphyApp app;
  final Track track;
  final double size;
  final double borderRadius;
  final bool artist;
  @override
  State<CoverArt> createState() => _CoverArtState();
}

class _CoverArtState extends State<CoverArt> {
  late Future<File?> cover = widget.app.artwork.load(
    widget.track,
    artist: widget.artist,
  );
  @override
  void initState() {
    super.initState();
    widget.app.artwork.retain(widget.track, artist: widget.artist);
    widget.app.assets.addListener(_assetChanged);
  }

  void _assetChanged() {
    final change = widget.app.assets.lastChange;
    if (change != null &&
        (change.sourceId != widget.track.ref.sourceId ||
            change.key !=
                widget.app.artwork.key(widget.track, artist: widget.artist))) {
      return;
    }
    if (mounted) {
      setState(() {
        cover = widget.app.artwork.load(widget.track, artist: widget.artist);
      });
    }
  }

  @override
  void dispose() {
    widget.app.assets.removeListener(_assetChanged);
    widget.app.artwork.release(widget.track, artist: widget.artist);
    super.dispose();
  }

  @override
  void didUpdateWidget(CoverArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track.ref != widget.track.ref ||
        oldWidget.artist != widget.artist ||
        oldWidget.track.artworkVersion != widget.track.artworkVersion) {
      widget.app.artwork.release(oldWidget.track, artist: oldWidget.artist);
      widget.app.artwork.retain(widget.track, artist: widget.artist);
      cover = widget.app.artwork.load(widget.track, artist: widget.artist);
    }
  }

  @override
  Widget build(BuildContext context) {
    final artwork=widget.app.playbackTarget.displayArtwork(widget.track);
    if(artwork!=null&&!widget.artist){
      final side=widget.size.clamp(16.0,640.0).toDouble();
      return ClipRRect(borderRadius:BorderRadius.circular(widget.borderRadius),child:SizedBox.square(dimension:widget.size,
        child:FittedBox(fit:BoxFit.cover,child:PluginResourceImage(service:widget.app.plugins,pluginId:artwork.pluginId,session:artwork.session,
          node:PluginUiNode.parse({'type':'image','resource':artwork.resource,'width':side,'height':side,'fit':'cover'})))));
    }
    return ClipRRect(
    borderRadius: BorderRadius.circular(widget.borderRadius),
    child: SizedBox.square(
      dimension: widget.size,
      child: FutureBuilder<File?>(
        future: cover,
        builder: (context, snapshot) {
          final fallback = ColoredBox(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: Icon(
              widget.artist ? Icons.person_rounded : Icons.music_note_rounded,
              size: (widget.size * .32).clamp(20, 80),
              color: Theme.of(context).colorScheme.onSecondaryContainer,
            ),
          );
          return snapshot.data == null
              ? fallback
              : Image.file(
                  snapshot.data!,
                  // Retain the decoded image during a refresh of this
                  // track only; a different identity must not show it.
                  key: ValueKey(widget.track.ref),
                  gaplessPlayback: true,
                  fit: BoxFit.cover,
                  cacheWidth:
                      (widget.size * MediaQuery.devicePixelRatioOf(context))
                          .round()
                          .clamp(1, 1000),
                  errorBuilder: (_, _, _) {
                    widget.app.diagnostics.record('artwork', 'image_display_failed');
                    return fallback;
                  },
                );
        },
      ),
    ),
  );
  }
}
