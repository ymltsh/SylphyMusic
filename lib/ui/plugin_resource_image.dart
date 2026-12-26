import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../plugins/plugin_service.dart';
import '../plugins/plugin_ui_tree.dart';
import 'plugin_surface_visibility.dart';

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

/// A lease exists only while a consumer is mounted. The key includes the
/// plugin session and decode size; dynamic guest handles are never shared.
class _BitmapEntry {
  _BitmapEntry(this.key);
  final Object key;
  int references = 0;
  ui.Image? image;
  int bytes = 0;
  late Future<void> ready;
}

class _PluginBitmapPool {
  static const _memoryBudget = 64 * 1024 * 1024;
  static int _activeDecodes = 0, _liveBytes = 0, _reservedBytes = 0;
  static final _waiting = Queue<Completer<void>>();
  static final _entries = <Object, _BitmapEntry>{};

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

  static _BitmapEntry acquire(PluginResourceImage request) {
    final key = request.assetPath == null
        ? Object()
        : (request.service, request.pluginId, request.session,
            request.assetPath, request.decodeSide);
    final existing = _entries[key];
    if (existing != null) {
      existing.references++;
      return existing;
    }
    final entry = _BitmapEntry(key)..references = 1;
    _entries[key] = entry;
    entry.ready = _decode(entry, request);
    return entry;
  }

  static void release(_BitmapEntry entry) {
    if (--entry.references != 0) return;
    if (identical(_entries[entry.key], entry)) _entries.remove(entry.key);
    entry.image?.dispose();
    entry.image = null;
    _liveBytes -= entry.bytes;
    entry.bytes = 0;
  }

  static bool _supported(Uint8List bytes) {
    final png = bytes.length >= 8 && bytes[0] == 137 && bytes[1] == 80 &&
        bytes[2] == 78 && bytes[3] == 71 && bytes[4] == 13 &&
        bytes[5] == 10 && bytes[6] == 26 && bytes[7] == 10;
    final jpeg = bytes.length >= 3 && bytes[0] == 255 && bytes[1] == 216 && bytes[2] == 255;
    final webp = bytes.length >= 12 && String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP';
    return png || jpeg || webp;
  }

  static Future<void> _decode(_BitmapEntry entry, PluginResourceImage request) async {
    bool current() => entry.references > 0 &&
        identical(_entries[entry.key], entry) &&
        identical(request.service.uiSession(request.pluginId), request.session);
    await _acquire();
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    ui.Image? decoded;
    var reserved = 0;
    try {
      if (!current()) return;
      final path = request.assetPath;
      final bytes = path == null
          ? await request.service.uiImage(request.pluginId, request.session, request.resource)
          : await request.service.uiPackageAsset(request.pluginId, request.session, path);
      if (!current() || bytes == null || !_supported(bytes)) return;
      buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      if (!current()) return;
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      final maxSide = path == null ? 4096 : 8192;
      final maxPixels = path == null ? 4 * 1024 * 1024 : 16 * 1024 * 1024;
      if (!current() || descriptor.width > maxSide ||
          descriptor.height > maxSide || descriptor.width * descriptor.height > maxPixels) return;
      final side = request.decodeSide.clamp(1, 2048).toInt();
      final scale = (side / (descriptor.width > descriptor.height
          ? descriptor.width : descriptor.height)).clamp(0.0, 1.0);
      final width = (descriptor.width * scale).round().clamp(1, side).toInt();
      final height = (descriptor.height * scale).round().clamp(1, side).toInt();
      final cost = width * height * 4;
      if (_liveBytes + _reservedBytes + cost > _memoryBudget) return;
      reserved = cost;
      _reservedBytes += reserved;
      codec = await descriptor.instantiateCodec(targetWidth: width, targetHeight: height);
      if (!current()) return;
      final image = (await codec.getNextFrame()).image;
      decoded = image;
      if (!current()) return;
      final actual = image.width * image.height * 4;
      if (_liveBytes + _reservedBytes - reserved + actual > _memoryBudget) return;
      entry.image = image;
      entry.bytes = actual;
      _liveBytes += actual;
      decoded = null;
    } catch (_) {
      // An unavailable or malformed image stays a placeholder.
    } finally {
      decoded?.dispose(); codec?.dispose(); descriptor?.dispose(); buffer?.dispose();
      _reservedBytes -= reserved;
      _releaseSlot();
    }
  }
}

class _PluginResourceImageState extends State<PluginResourceImage> {
  _BitmapEntry? _entry;

  void _attach() {
    final entry = _PluginBitmapPool.acquire(widget);
    _entry = entry;
    unawaited(entry.ready.then((_) {
      if (mounted && identical(_entry, entry)) setState(() {});
    }));
  }

  void _detach() {
    final entry = _entry;
    _entry = null;
    if (entry != null) _PluginBitmapPool.release(entry);
  }

  @override
  void initState() {
    super.initState();
    widget.service.addListener(_sessionChanged);
  }

  bool _visible=true;
  void _sync(){
    final active=_visible && identical(widget.service.uiSession(widget.pluginId),widget.session);
    if(active && _entry==null)_attach();
    if(!active && _entry!=null)_detach();
  }
  void _sessionChanged(){
    if(!mounted)return;
    final before=_entry;
    _sync();
    if(!identical(before,_entry))setState((){});
  }
  @override
  void didChangeDependencies(){
    super.didChangeDependencies();
    _visible=pluginSurfaceVisible(context);
    _sync();
  }

  @override
  void didUpdateWidget(covariant PluginResourceImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if(!identical(oldWidget.service,widget.service)){
      oldWidget.service.removeListener(_sessionChanged);
      widget.service.addListener(_sessionChanged);
    }
    if (oldWidget.resource != widget.resource ||
        oldWidget.assetPath != widget.assetPath ||
        oldWidget.decodeSide != widget.decodeSide ||
        !identical(oldWidget.session, widget.session) ||
        oldWidget.pluginId != widget.pluginId ||
        !identical(oldWidget.service, widget.service)) {
      _detach();
    }
    _sync();
  }

  @override
  void dispose() {
    widget.service.removeListener(_sessionChanged);
    _detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = identical(widget.service.uiSession(widget.pluginId), widget.session);
    final image = current ? _entry?.image : null;
    return SizedBox(width: widget.width, height: widget.height,
        child: Semantics(label: widget.node?.props['label'] as String?, image: true,
          child: image == null
            // Decorative transparent layers must never paint a generic icon
            // into the composition, even while decoding or on failure.
            ? (widget.assetPath != null
                ? const SizedBox.expand()
                : const Icon(Icons.image_outlined))
            : RawImage(image: image, fit: widget.fit)));
  }
}
