import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import '../core/models.dart';
import 'cover_work_queue.dart';

// The live player used to blur a window-sized layer (sigma 48). On HiDPI
// desktops that allocated large intermediate render targets. Blur a bounded
// 256px cover *once* instead, then let Image scale it to the viewport.
const _previewSide = 256;
const _previewSigma = 12.0;
const _maxPreviewBytes = 512 * 1024;

// Only completed, encoded PNGs count toward this cache. In-flight work lives
// in its own queue; evicting a cached preview cannot trigger a duplicate blur.
final _blurredPreviews = <String, Uint8List>{};
final _blurQueue = CoverWorkQueue<Uint8List>();
var _cachedPreviewBytes = 0;

Future<Uint8List?> _blurredPreview(
  File file,
  CoverRequestIsCurrent isCurrent,
) async {
  try {
    final stat = await file.stat();
    if (!isCurrent() || stat.type != FileSystemEntityType.file) return null;
    final key =
        '${file.path}/${stat.modified.microsecondsSinceEpoch}/${stat.size}';
    final existing = _blurredPreviews.remove(key);
    if (existing != null) {
      _blurredPreviews[key] = existing;
      return existing;
    }
    return _blurQueue.schedule(key, isCurrent, () async {
      final result = await _createBlurredPreview(file);
      if (result == null || result.lengthInBytes > _maxPreviewBytes) {
        return result;
      }
      _blurredPreviews[key] = result;
      _cachedPreviewBytes += result.lengthInBytes;
      while (_cachedPreviewBytes > _maxPreviewBytes) {
        _cachedPreviewBytes -= _blurredPreviews
            .remove(_blurredPreviews.keys.first)!
            .lengthInBytes;
      }
      return result;
    });
  } catch (_) {
    // An invalid or disappearing cover must never break the playback page.
    return null;
  }
}

Future<Uint8List?> _createBlurredPreview(File file) async {
  try {
    final buffer = await ui.ImmutableBuffer.fromFilePath(file.path);
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      try {
        // Decode to the small target size, not to the cover's source size.
        final scale = math.min(
          1.0,
          _previewSide / math.max(descriptor.width, descriptor.height),
        );
        final codec = await descriptor.instantiateCodec(
          targetWidth: math.max(1, (descriptor.width * scale).round()),
          targetHeight: math.max(1, (descriptor.height * scale).round()),
        );
        try {
          final decoded = (await codec.getNextFrame()).image;
          try {
            // CoverArt uses BoxFit.cover inside a square; preserve its
            // centered crop before generating the blurred background.
            final side = math.min(decoded.width, decoded.height).toDouble();
            final source = ui.Rect.fromLTWH(
              (decoded.width - side) / 2,
              (decoded.height - side) / 2,
              side,
              side,
            );
            final target = ui.Rect.fromLTWH(
              0,
              0,
              _previewSide.toDouble(),
              _previewSide.toDouble(),
            );
            final recorder = ui.PictureRecorder();
            final canvas = ui.Canvas(recorder);
            // This is the only blur operation. Its layer is always 256x256,
            // irrespective of the device's logical size or pixel ratio.
            canvas.saveLayer(
              target,
              ui.Paint()
                ..imageFilter = ui.ImageFilter.blur(
                  sigmaX: _previewSigma,
                  sigmaY: _previewSigma,
                  tileMode: ui.TileMode.clamp,
                ),
            );
            canvas.drawImageRect(
              decoded,
              source,
              target,
              ui.Paint()..filterQuality = ui.FilterQuality.medium,
            );
            canvas.restore();
            final picture = recorder.endRecording();
            try {
              final blurred = await picture.toImage(_previewSide, _previewSide);
              try {
                final data = await blurred.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                if (data == null) return null;
                return Uint8List.fromList(
                  data.buffer.asUint8List(
                    data.offsetInBytes,
                    data.lengthInBytes,
                  ),
                );
              } finally {
                blurred.dispose();
              }
            } finally {
              picture.dispose();
            }
          } finally {
            decoded.dispose();
          }
        } finally {
          codec.dispose();
        }
      } finally {
        descriptor.dispose();
      }
    } finally {
      buffer.dispose();
    }
  } catch (_) {
    return null;
  }
}

/// Loads a thumbnail only when the artwork identity or asset revision changes.
/// Playback position notifications can rebuild the parent without decoding or
/// starting another blur operation.
class BlurredCoverBackdrop extends StatefulWidget {
  const BlurredCoverBackdrop({
    super.key,
    required this.app,
    required this.track,
    required this.opacity,
  });

  final SylphyApp app;
  final Track track;
  final double opacity;

  @override
  State<BlurredCoverBackdrop> createState() => _BlurredCoverBackdropState();
}

class _BlurredCoverBackdropState extends State<BlurredCoverBackdrop> {
  Future<Uint8List?>? _image;
  bool _visible = false;
  late Animation<double> _opacity;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _opacity = AlwaysStoppedAnimation<double>(widget.opacity);
    widget.app.artwork.retain(widget.track);
    widget.app.assets.addListener(_assetChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (_visible == visible) return;
    _visible = visible;
    _load();
  }

  void _load() {
    final app = widget.app;
    final track = widget.track;
    final request = ++_request;
    if (!_visible) return;
    bool isCurrent() => mounted && request == _request && _visible;
    _image = () async {
      final file = await app.artwork.load(track);
      return file == null || !isCurrent()
          ? null
          : _blurredPreview(file, isCurrent);
    }();
  }

  void _assetChanged() {
    final change = widget.app.assets.lastChange;
    if (change != null &&
        (change.sourceId != widget.track.ref.sourceId ||
            change.key != widget.app.artwork.key(widget.track))) {
      return;
    }
    if (mounted) setState(_load);
  }

  @override
  void didUpdateWidget(covariant BlurredCoverBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.opacity != widget.opacity) {
      _opacity = AlwaysStoppedAnimation<double>(widget.opacity);
    }
    if (!identical(oldWidget.app, widget.app) ||
        oldWidget.track.ref != widget.track.ref ||
        oldWidget.track.artworkVersion != widget.track.artworkVersion) {
      oldWidget.app.assets.removeListener(_assetChanged);
      oldWidget.app.artwork.release(oldWidget.track);
      widget.app.artwork.retain(widget.track);
      widget.app.assets.addListener(_assetChanged);
      _load();
    }
  }

  @override
  void dispose() {
    widget.app.assets.removeListener(_assetChanged);
    widget.app.artwork.release(widget.track);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: FutureBuilder<Uint8List?>(
      future: _image,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        final image = bytes == null
            ? const SizedBox.expand(key: ValueKey('empty-blur-cover'))
            : SizedBox.expand(
                key: ValueKey(bytes),
                child: Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.low,
                  opacity: _opacity,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => const SizedBox.expand(),
                ),
              );
        if (!_visible || MediaQuery.disableAnimationsOf(context)) return image;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          // Rapid switches can leave several outgoing fades in an
          // AnimatedSwitcher. Only keep the newest one in the widget tree.
          layoutBuilder: (current, previous) => Stack(
            fit: StackFit.expand,
            children: [
              if (previous.isNotEmpty) previous.last,
              if (current != null) current,
            ],
          ),
          child: image,
        );
      },
    ),
  );
}
