import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../plugins/plugin_service.dart';
import '../plugins/plugin_ui_tree.dart';

/// Shared bitmap decoder for sealed session resources and approved package
/// assets. A queued request checks its generation before reading/decoding.
class PluginResourceImage extends StatefulWidget {
  const PluginResourceImage({super.key, required this.service,
    required this.pluginId, required this.session, required PluginUiNode node})
      : node = node, assetPath = null, assetWidth = null, assetHeight = null,
        assetFit = null, decodeSide = 512;
  const PluginResourceImage.asset({super.key, required this.service,
    required this.pluginId, required this.session, required String assetPath,
    required double width, required double height, required BoxFit fit,
    required this.decodeSide})
      : node = null, assetPath = assetPath, assetWidth = width,
        assetHeight = height, assetFit = fit;

  final PluginService service;
  final String pluginId;
  final Object session;
  final PluginUiNode? node;
  final String? assetPath;
  final double? assetWidth, assetHeight;
  final BoxFit? assetFit;
  final int decodeSide;
  String get resource => assetPath ?? node!.props['resource'] as String;
  double get width => assetWidth ?? node!.props['width'] as double;
  double get height => assetHeight ?? node!.props['height'] as double;
  BoxFit get fit => assetFit ??
      (node!.props['fit'] == 'cover' ? BoxFit.cover : BoxFit.contain);

  @override
  State<PluginResourceImage> createState() => _PluginResourceImageState();
}

class _PluginResourceImageState extends State<PluginResourceImage> {
  static const _memoryBudget = 64 * 1024 * 1024;
  static int _activeDecodes = 0, _liveBytes = 0, _reservedBytes = 0;
  static final _waiting = Queue<Completer<void>>();
  static Future<void> _acquire() async {
    if (_activeDecodes < 4) {
      _activeDecodes++;
      return;
    }
    final waiter = Completer<void>();
    _waiting.add(waiter);
    await waiter.future;
  }
  static void _releaseSlot() {
    if (_waiting.isNotEmpty) {
      _waiting.removeFirst().complete();
    } else {
      _activeDecodes--;
    }
  }

  ui.Image? _image;
  int _imageBytes = 0;
  int _generation = 0;
  bool _decoding = false, _pending = false;

  void _release() {
    if (_image == null) return;
    _image!.dispose();
    _image = null;
    _liveBytes -= _imageBytes;
    _imageBytes = 0;
  }
  @override
  void initState() { super.initState(); unawaited(_load()); }
  @override
  void didUpdateWidget(covariant PluginResourceImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resource != widget.resource ||
        oldWidget.assetPath != widget.assetPath ||
        oldWidget.decodeSide != widget.decodeSide ||
        !identical(oldWidget.session, widget.session) ||
        oldWidget.pluginId != widget.pluginId ||
        !identical(oldWidget.service, widget.service)) {
      _generation++;
      _release();
      unawaited(_load());
    }
  }
  bool _current(int generation) => mounted && generation == _generation &&
      identical(widget.service.uiSession(widget.pluginId), widget.session);
  bool _supported(Uint8List bytes) {
    final png = bytes.length >= 8 && bytes[0] == 137 && bytes[1] == 80 &&
        bytes[2] == 78 && bytes[3] == 71 && bytes[4] == 13 &&
        bytes[5] == 10 && bytes[6] == 26 && bytes[7] == 10;
    final jpeg = bytes.length >= 3 && bytes[0] == 255 && bytes[1] == 216 && bytes[2] == 255;
    final webp = bytes.length >= 12 && String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP';
    return png || jpeg || webp;
  }

  Future<void> _load() async {
    if (_decoding) { _pending = true; return; }
    _decoding = true;
    final generation = ++_generation;
    await _acquire();
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    ui.Image? decoded;
    var reserved = 0;
    try {
      if (!_current(generation)) return;
      final path = widget.assetPath;
      final bytes = path == null
          ? await widget.service.uiImage(widget.pluginId, widget.session, widget.resource)
          : await widget.service.uiPackageAsset(widget.pluginId, widget.session, path);
      if (!_current(generation) || bytes == null || !_supported(bytes)) return;
      buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      if (!_current(generation)) return;
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      final maxSide = path == null ? 4096 : 8192;
      final maxPixels = path == null ? 4 * 1024 * 1024 : 16 * 1024 * 1024;
      if (!_current(generation) || descriptor.width > maxSide ||
          descriptor.height > maxSide || descriptor.width * descriptor.height > maxPixels) return;
      final side = widget.decodeSide.clamp(1, 2048).toInt();
      final scale = (side / (descriptor.width > descriptor.height
          ? descriptor.width : descriptor.height)).clamp(0.0, 1.0);
      final width = (descriptor.width * scale).round().clamp(1, side).toInt();
      final height = (descriptor.height * scale).round().clamp(1, side).toInt();
      final cost = width * height * 4;
      if (_liveBytes + _reservedBytes + cost > _memoryBudget) return;
      reserved = cost;
      _reservedBytes += reserved;
      codec = await descriptor.instantiateCodec(targetWidth: width, targetHeight: height);
      if (!_current(generation)) return;
      final image = (await codec.getNextFrame()).image;
      decoded = image;
      if (!_current(generation)) return;
      final actual = image.width * image.height * 4;
      if (_liveBytes + _reservedBytes - reserved + actual > _memoryBudget) return;
      setState(() {
        _release();
        _image = image;
        decoded = null;
        _imageBytes = actual;
        _liveBytes += actual;
      });
    } catch (_) {
      // An unavailable or malformed image stays a placeholder.
    } finally {
      decoded?.dispose(); codec?.dispose(); descriptor?.dispose(); buffer?.dispose();
      _reservedBytes -= reserved;
      _releaseSlot();
      _decoding = false;
      if (mounted && _pending) { _pending = false; unawaited(_load()); }
    }
  }

  @override
  void dispose() { _generation++; _release(); super.dispose(); }
  @override
  Widget build(BuildContext context) => SizedBox(width: widget.width, height: widget.height,
      child: Semantics(label: widget.node?.props['label'] as String?, image: true,
        child: _image == null ? const Icon(Icons.image_outlined)
          : RawImage(image: _image, fit: widget.fit)));
}
