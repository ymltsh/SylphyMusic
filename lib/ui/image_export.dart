import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

/// Shared by music letters and listening reports. Rendering stays feature-specific.
class ImageExport {
  static Future<String> save(
    Uint8List bytes, {
    required String kind,
    required String period,
  }) async {
    final date = period.replaceAll(RegExp(r'[^0-9-]'), '');
    final name =
        'SylphyMusic-$kind-$date-${DateTime.now().microsecondsSinceEpoch}.png';
    if (Platform.isAndroid) {
      return await const MethodChannel('music.sylphy/letter_images')
              .invokeMethod<String>('save', {'name': name, 'bytes': bytes}) ??
          (throw StateError('图片保存未完成'));
    }
    if (Platform.isWindows) {
      final path = await const MethodChannel('music.sylphy/desktop')
          .invokeMethod<String>('picturesPath');
      if (path == null || path.isEmpty) throw StateError('无法找到 Pictures 目录');
      final dir = await Directory(p.join(path, 'SylphyMusic'))
          .create(recursive: true);
      final file = File(p.join(dir.path, name));
      try {
        await file.writeAsBytes(bytes, flush: true);
      } catch (_) {
        if (await file.exists()) await file.delete();
        rethrow;
      }
      return file.path;
    }
    throw UnsupportedError('当前平台暂不支持保存图片');
  }

  static Future<void> share(
    Uint8List bytes, {
    required String name,
    required String title,
    Rect? origin,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'image/png')],
        fileNameOverrides: [name],
        title: title,
        sharePositionOrigin: origin,
      ),
    );
  }
}
