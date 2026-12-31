import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/listening_report.dart';

/// The page and exported report paint the same zero-filled time series.
class ListeningTrendPainter extends CustomPainter {
  ListeningTrendPainter(this.buckets, this.scheme);
  final List<ListeningBucket> buckets;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty || size.width < 70 || size.height < 60) return;
    final area = Rect.fromLTRB(42, 14, size.width - 10, size.height - 32);
    final maxMinutes = buckets.fold<double>(
      0,
      (value, b) => math.max(value, b.listenedMs / 60000),
    );
    final ceiling = math.max(1, (maxMinutes / 5).ceil() * 5).toDouble();
    final grid = Paint()
      ..color = scheme.outlineVariant.withValues(alpha: .6)
      ..strokeWidth = 1;
    void label(String value, Offset at, {bool centered = false}) {
      final text = TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(
        canvas,
        at - Offset(centered ? text.width / 2 : text.width, 0),
      );
      text.dispose();
    }

    for (var i = 0; i <= 2; i++) {
      final y = area.bottom - area.height * i / 2;
      canvas.drawLine(Offset(area.left, y), Offset(area.right, y), grid);
      label(
        (ceiling * i / 2).toStringAsFixed(ceiling < 2 ? 1 : 0),
        Offset(area.left - 8, y - 6),
      );
    }
    final slot = area.width / buckets.length;
    final width = (slot * .6).clamp(2.0, 28.0);
    final step = (buckets.length / 8).ceil();
    for (var i = 0; i < buckets.length; i++) {
      final x = area.left + slot * (i + .5);
      final height =
          area.height * (buckets[i].listenedMs / 60000 / ceiling).clamp(0, 1);
      if (height > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x - width / 2, area.bottom - height, width, height),
            const Radius.circular(4),
          ),
          Paint()..color = scheme.primary,
        );
      }
      if (i % step == 0 || i == buckets.length - 1) {
        // Avoid two near-overlapping final labels.
        if (i == buckets.length - 1 && i % step != 0 && i % step < step * .5)
          continue;
        label(buckets[i].label, Offset(x, area.bottom + 12), centered: true);
      }
    }
  }

  @override
  bool shouldRepaint(covariant ListeningTrendPainter old) =>
      old.buckets != buckets || old.scheme != scheme;
}

class ListeningReportImage {
  static Future<Uint8List> render(
    ListeningReport report, {
    required ColorScheme scheme,
    required int width,
    required Map<String, Uint8List> covers,
    required String preferredName,
  }) async {
    const layoutWidth = 720.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(width / layoutWidth);
    final images = <ui.Image>[];
    double y = 44;
    const margin = 40.0;
    const contentWidth = layoutWidth - margin * 2;
    canvas.drawPaint(Paint()..color = scheme.surface);
    double text(
      String value,
      double x,
      double top,
      double size, {
      Color? color,
      FontWeight weight = FontWeight.normal,
      double maxWidth = contentWidth,
      int? lines,
    }) {
      final painter = TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(
            color: color ?? scheme.onSurface,
            fontSize: size,
            fontWeight: weight,
            height: 1.35,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: lines,
        ellipsis: lines == null ? null : '…',
      )..layout(maxWidth: maxWidth);
      painter.paint(canvas, Offset(x, top));
      final h = painter.height;
      painter.dispose();
      return h;
    }

    final reportTitle = switch (report.range.period) {
      ListeningPeriod.day => '听歌日报',
      ListeningPeriod.week => '听歌周报',
      ListeningPeriod.month => '月度听歌报告',
      ListeningPeriod.year => '年度听歌报告',
    };
    final period = switch (report.range.period) {
      ListeningPeriod.day => '这一天',
      ListeningPeriod.week => '这一周',
      ListeningPeriod.month => '这个月',
      ListeningPeriod.year => '这一年',
    };
    try {
      final name = preferredName.trim();
      final nameText = name.isEmpty ? '\u00A0' * 8 : name;
      final summary = TextPainter(
        text: TextSpan(
          style: TextStyle(
            fontSize: 32,
            height: 1.35,
            color: scheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
          children: [
            TextSpan(
              text: nameText,
              style: TextStyle(color: scheme.primary),
            ),
            TextSpan(text: '的$reportTitle'),
          ],
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: contentWidth);
      try {
        summary.paint(canvas, Offset(margin, y));
        if (name.isEmpty) {
          for (final box in summary.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: nameText.length),
          )) {
            canvas.drawLine(
              Offset(margin + box.left, y + box.bottom - 3),
              Offset(margin + box.right, y + box.bottom - 3),
              Paint()
                ..color = scheme.primary
                ..strokeWidth = 2,
            );
          }
        }
        y += summary.height + 8;
      } finally {
        summary.dispose();
      }
      y +=
          text(
            report.range.title,
            margin,
            y,
            18,
            color: scheme.onSurfaceVariant,
          ) +
          28;
      y +=
          text(
            '$period，我听过 ${report.trackCount} 首歌曲',
            margin,
            y,
            24,
            weight: FontWeight.w600,
          ) +
          18;
      y += text('音乐陪伴了我', margin, y, 16, color: scheme.onSurfaceVariant) + 6;
      y +=
          text(
            listeningDuration(report.listenedMs),
            margin,
            y,
            32,
            color: scheme.primary,
            weight: FontWeight.w700,
          ) +
          8;
      y += text('累计播放 ${report.plays} 次', margin, y, 18) + 22;
      text('我的听歌足迹 · 分钟', margin, y, 15, color: scheme.onSurfaceVariant);
      y += 24;
      canvas.save();
      canvas.translate(margin, y);
      ListeningTrendPainter(
        report.buckets,
        scheme,
      ).paint(canvas, const Size(contentWidth, 200));
      canvas.restore();
      y += 224;
      if (report.tracks.isNotEmpty) {
        y += text('我最常听的歌曲', margin, y, 24, weight: FontWeight.w600) + 18;
        for (var i = 0; i < report.tracks.length; i++) {
          final rank = report.tracks[i];
          text(
            '${i + 1}',
            margin,
            y + 17,
            20,
            color: scheme.primary,
            maxWidth: 30,
          );
          final rect = Rect.fromLTWH(margin + 36, y, 66, 66);
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(12)),
            Paint()..color = scheme.surfaceContainerHighest,
          );
          final bytes = covers[rank.track?.ref.key];
          if (bytes != null) {
            try {
              final codec = await ui.instantiateImageCodec(
                bytes,
                targetWidth: 160,
              );
              late ui.Image img;
              try {
                img = (await codec.getNextFrame()).image;
              } finally {
                codec.dispose();
              }
              images.add(img);
              canvas.save();
              canvas.clipRRect(
                RRect.fromRectAndRadius(rect, const Radius.circular(12)),
              );
              paintImage(
                canvas: canvas,
                rect: rect,
                image: img,
                fit: BoxFit.cover,
              );
              canvas.restore();
            } catch (_) {
              /* Missing artwork keeps the neutral cover. */
            }
          }
          text(
            rank.title,
            margin + 118,
            y,
            21,
            weight: FontWeight.w600,
            maxWidth: contentWidth - 118,
            lines: 1,
          );
          text(
            '${rank.artist} · ${rank.plays} 次',
            margin + 118,
            y + 30,
            16,
            color: scheme.onSurfaceVariant,
            maxWidth: contentWidth - 118,
            lines: 1,
          );
          text(
            listeningDuration(rank.listenedMs),
            margin + 118,
            y + 53,
            14,
            color: scheme.onSurfaceVariant,
            maxWidth: contentWidth - 118,
            lines: 1,
          );
          y += 96;
        }
      }
      if (report.artists.isNotEmpty) {
        y += 4;
        y += text('我最常听的歌手', margin, y, 24, weight: FontWeight.w600) + 16;
        for (var i = 0; i < report.artists.length; i++) {
          final rank = report.artists[i];
          text(
            '${i + 1}  ${rank.title}',
            margin,
            y,
            20,
            maxWidth: contentWidth,
            lines: 1,
          );
          text(
            '${rank.plays} 次 · ${listeningDuration(rank.listenedMs)}',
            margin + 30,
            y + 29,
            15,
            color: scheme.onSurfaceVariant,
          );
          y += 62;
        }
      }
      if (report.tracks.isEmpty) y += text('还没有留下听歌足迹', margin, y, 22) + 24;
      y += 14;
      final logoData = await rootBundle.load('assets/about.png');
      final codec = await ui.instantiateImageCodec(
        logoData.buffer.asUint8List(),
        targetWidth: 80,
      );
      late ui.Image logo;
      try {
        logo = (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
      images.add(logo);
      paintImage(
        canvas: canvas,
        rect: Rect.fromLTWH(margin, y, 36, 36),
        image: logo,
        fit: BoxFit.contain,
      );
      text(
        '风灵音乐 · Sylphy Music',
        margin + 48,
        y + 5,
        18,
        maxWidth: contentWidth - 48,
        weight: FontWeight.w600,
      );
      final picture = recorder.endRecording();
      try {
        // Use measured content height so captions and large totals never crop.
        final img = await picture.toImage(
          width,
          ((y + 72) * width / layoutWidth).ceil(),
        );
        try {
          final data = await img.toByteData(format: ui.ImageByteFormat.png);
          if (data == null) throw StateError('无法生成报告图片');
          return data.buffer.asUint8List(
            data.offsetInBytes,
            data.lengthInBytes,
          );
        } finally {
          img.dispose();
        }
      } finally {
        picture.dispose();
      }
    } finally {
      if (recorder.isRecording) recorder.endRecording().dispose();
      for (final img in images) {
        img.dispose();
      }
    }
  }
}
