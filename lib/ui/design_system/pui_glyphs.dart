// Generated from PUI Demo's icons_iconsax.txt (blob 865b2c2a7d3782fbd33eb30e1550d3f40a1c9487).
// Source: https://github.com/sakurakingfifth-debug/pui-demo
// Copyright (c) 2026 sakurakingfifth-debug, MIT license.
// See docs/licenses/PUI-Demo-MIT.txt. Geometry and alpha retained.

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

String? puiIconName(IconData icon) => _roles[icon];

/// History has a dedicated clock-and-return-arrow glyph, rather than a watch.
String? puiHistoryName(IconData icon) =>
    icon == Icons.history || icon == Icons.history_rounded
        ? 'Sylphy History'
        : null;

// Direct PUI roles take priority over the Cupertino compatibility map.
// This keeps independent semantics such as plugins and diagnostics distinct.
final _directRoles = <IconData, String>{
  Icons.extension_outlined: 'Box 2',
  Icons.bug_report_outlined: 'Activity',
  Icons.apps_outlined: 'Category 2',
  Icons.apps_rounded: 'Category 2',
  Icons.auto_awesome_outlined: 'Magic Star',
  Icons.hub_outlined: 'Hierarchy',
  Icons.alt_route_outlined: 'Hierarchy',
  Icons.api_outlined: 'Code Circle',
  Icons.dashboard_customize_outlined: 'Element Plus',
  Icons.font_download_outlined: 'Text',
  Icons.picture_in_picture_alt_outlined: 'Monitor Mobbile',
  Icons.markunread_mailbox_outlined: 'Direct Inbox',
  Icons.swap_horiz_rounded: 'Arrow Swap Horizontal',
  Icons.storage_outlined: 'Driver 2',
  Icons.dns_outlined: 'Driver',
  Icons.translate_rounded: 'Translate',
  Icons.format_quote_rounded: 'Quote Down',
  Icons.key_outlined: 'Key',
  Icons.format_color_text: 'Color Swatch',
  Icons.blur_on_rounded: 'Blur',
  Icons.width_normal_rounded: 'Slider Horizontal',
  Icons.desktop_windows_outlined: 'Monitor',
  Icons.graphic_eq_rounded: 'Music Dashboard',
  Icons.equalizer_rounded: 'Music Dashboard',
  Icons.dock_outlined: 'Element 3',
  Icons.visibility_off: 'Eye Slash',
  Icons.visibility: 'Scan',
  Icons.visibility_outlined: 'Scan',
  Icons.preview_outlined: 'Scan',
  Icons.select_all_rounded: 'Scan',
  Icons.lock_open: 'Unlock',
  Icons.undo: 'Undo',
  Icons.undo_rounded: 'Undo',
  Icons.redo: 'Redo',
  Icons.open_in_full: 'Maximize 2',
  Icons.fullscreen_rounded: 'Maximize 2',
  Icons.fullscreen_exit_rounded: 'Maximize 4',
  Icons.grid_4x4: 'Grid 1',
  Icons.file_open_outlined: 'Document',
  Icons.storefront_outlined: 'Shop',
  Icons.cloud_sync_rounded: 'Cloud Connection',
  Icons.cloud_sync_outlined: 'Cloud Connection',
  Icons.format_bold_rounded: 'Text Bold',
  Icons.unfold_more: 'Arrow Swap',
  Icons.unfold_less_rounded: 'Arrow Swap',
  Icons.play_circle_fill_rounded: 'Play Circle',
};

String? puiDirectIconName(IconData icon) => _directRoles[icon];

final _roles = <IconData, String>{
  CupertinoIcons.house: 'Home 2',
  CupertinoIcons.music_albums: 'Music Library 2',
  CupertinoIcons.music_note_list: 'Music Playlist',
  CupertinoIcons.person: 'Profile',
  CupertinoIcons.search: 'Search Normal',
  CupertinoIcons.gear_alt: 'Setting 2',
  CupertinoIcons.heart: 'Heart',
  CupertinoIcons.heart_fill: 'Heart Tick',
  CupertinoIcons.clock: 'Clock',
  CupertinoIcons.arrow_down_circle: 'Document Download',
  CupertinoIcons.play_fill: 'Play',
  CupertinoIcons.pause_fill: 'Pause',
  CupertinoIcons.backward_end_fill: 'Previous',
  CupertinoIcons.forward_end_fill: 'Next',
  CupertinoIcons.play_circle_fill: 'Play Circle',
  CupertinoIcons.shuffle: 'Shuffle',
  CupertinoIcons.repeat: 'Repeat',
  CupertinoIcons.repeat_1: 'Repeate One',
  CupertinoIcons.ellipsis: 'More',
  CupertinoIcons.ellipsis_vertical: 'More 2',
  CupertinoIcons.chevron_right: 'Sylphy Chevron Right',
  CupertinoIcons.chevron_left: 'Sylphy Chevron Left',
  CupertinoIcons.chevron_down: 'Arrow Down 1',
  CupertinoIcons.chevron_up: 'Arrow Up 1',
  CupertinoIcons.back: 'Arrow Left',
  CupertinoIcons.arrow_right: 'Arrow Right',
  CupertinoIcons.arrow_up: 'Arrow Up',
  CupertinoIcons.arrow_down: 'Arrow Down',
  CupertinoIcons.xmark: 'Close Circle',
  CupertinoIcons.check_mark: 'Check',
  CupertinoIcons.check_mark_circled: 'Tick Circle',
  CupertinoIcons.plus: 'Add',
  CupertinoIcons.minus: 'Minus',
  CupertinoIcons.trash: 'Trash',
  CupertinoIcons.pencil: 'Edit',
  CupertinoIcons.folder: 'Folder',
  CupertinoIcons.music_note: 'Musicnote',
  CupertinoIcons.music_note_2: 'Music Square',
  CupertinoIcons.headphones: 'Headphone',
  CupertinoIcons.cloud: 'Cloud',
  CupertinoIcons.cloud_download: 'Document Cloud',
  CupertinoIcons.arrow_clockwise: 'Refresh',
  CupertinoIcons.square_grid_2x2: 'Category',
  CupertinoIcons.list_bullet: 'Menu Board',
  CupertinoIcons.line_horizontal_3_decrease: 'Sort',
  CupertinoIcons.location: 'Location',
  CupertinoIcons.info: 'Info Circle',
  CupertinoIcons.share: 'Share',
  CupertinoIcons.link: 'Link',
  CupertinoIcons.lock: 'Lock',
  CupertinoIcons.photo: 'Gallery',
  CupertinoIcons.speaker_2: 'Volume High',
  CupertinoIcons.speaker_slash: 'Volume Slash',
  CupertinoIcons.bell: 'Notification',
  CupertinoIcons.slider_horizontal_3: 'Music Filter',
  CupertinoIcons.paintbrush: 'Colorfilter',
  CupertinoIcons.sun_max: 'Sun',
  CupertinoIcons.moon: 'Moon',
  CupertinoIcons.timer: 'Timer',
  CupertinoIcons.doc: 'Document Text',
  CupertinoIcons.text_bubble: 'Message Text',
  CupertinoIcons.device_phone_portrait: 'Mobile',
  CupertinoIcons.desktopcomputer: 'Monitor',
  CupertinoIcons.square_stack: 'Layer',
  CupertinoIcons.square_arrow_up: 'Export',
  CupertinoIcons.question_circle: 'Message Question',
  CupertinoIcons.exclamationmark_triangle: 'Warning 2',
  CupertinoIcons.envelope: 'Sms',
  CupertinoIcons.chart_bar: 'Chart',
  CupertinoIcons.tray_full: 'Driver',
  CupertinoIcons.nosign: 'Forbidden',
  CupertinoIcons.line_horizontal_3: 'Menu',
  CupertinoIcons.waveform: 'Sound',
  CupertinoIcons.wind: 'Wind',
  CupertinoIcons.rectangle_stack: 'Gallery',
  CupertinoIcons.arrow_up_arrow_down: 'Arrow Swap',
  CupertinoIcons.arrowtriangle_down_fill: 'Arrow Down 1',
  CupertinoIcons.doc_on_doc: 'Copy',
  CupertinoIcons.square_arrow_down: 'Document Download',
  CupertinoIcons.folder_badge_plus: 'Folder Add',
  CupertinoIcons.square_pencil: 'Edit 2',
  CupertinoIcons.hand_thumbsup: 'Like 1',
  CupertinoIcons.exclamationmark_circle: 'Info Circle',
  CupertinoIcons.checkmark_seal: 'Verify',
};

final _builders = <String, List<(double, Path)> Function()>{
  'Box 2': _extraGlyph0,
  'Activity': _extraGlyph1,
  'Category 2': _extraGlyph2,
  'Magic Star': _extraGlyph3,
  'Hierarchy': _extraGlyph4,
  'Code Circle': _extraGlyph5,
  'Element Plus': _extraGlyph6,
  'Text': _extraGlyph7,
  'Monitor Mobbile': _extraGlyph8,
  'Direct Inbox': _extraGlyph9,
  'Arrow Swap Horizontal': _extraGlyph10,
  'Driver 2': _extraGlyph11,
  'Translate': _extraGlyph12,
  'Quote Down': _extraGlyph13,
  'Key': _extraGlyph14,
  'Color Swatch': _extraGlyph15,
  'Blur': _extraGlyph16,
  'Slider Horizontal': _extraGlyph17,
  'Music Dashboard': _extraGlyph18,
  'Element 3': _extraGlyph19,
  'Eye Slash': _extraGlyph20,
  'Scan': _extraGlyph21,
  'Unlock': _extraGlyph22,
  'Undo': _extraGlyph23,
  'Redo': _extraGlyph24,
  'Maximize 2': _extraGlyph25,
  'Maximize 4': _extraGlyph26,
  'Grid 1': _extraGlyph27,
  'Document': _extraGlyph28,
  'Shop': _extraGlyph29,
  'Cloud Connection': _extraGlyph30,
  'Text Bold': _extraGlyph31,
  'Sylphy History': _historyGlyph,
  'Home 2': _glyph0,
  'Music Library 2': _glyph1,
  'Music Playlist': _glyph2,
  'Profile': _glyph3,
  'Search Normal': _glyph4,
  'Setting 2': _glyph5,
  'Heart': _glyph6,
  'Heart Tick': _glyph7,
  'Clock': _glyph8,
  'Document Download': _glyph9,
  'Play': _glyph10,
  'Pause': _glyph11,
  'Previous': _glyph12,
  'Next': _glyph13,
  'Play Circle': _glyph14,
  'Shuffle': _glyph15,
  'Repeat': _glyph16,
  'Repeate One': _glyph17,
  'More': _glyph18,
  'More 2': _glyph19,
  'Arrow Right 3': _glyph20,
  'Arrow Left 3': _glyph21,
  'Arrow Down 1': _glyph22,
  'Arrow Up 1': _glyph23,
  'Arrow Left': _glyph24,
  'Arrow Right': _glyph25,
  'Arrow Up': _glyph26,
  'Arrow Down': _glyph27,
  'Close Circle': _glyph28,
  'Check': _glyph29,
  'Tick Circle': _glyph30,
  'Add': _glyph31,
  'Minus': _glyph32,
  'Trash': _glyph33,
  'Edit': _glyph34,
  'Folder': _glyph35,
  'Musicnote': _glyph36,
  'Music Square': _glyph37,
  'Headphone': _glyph38,
  'Cloud': _glyph39,
  'Document Cloud': _glyph40,
  'Refresh': _glyph41,
  'Category': _glyph42,
  'Menu Board': _glyph43,
  'Sort': _glyph44,
  'Location': _glyph45,
  'Info Circle': _glyph46,
  'Share': _glyph47,
  'Link': _glyph48,
  'Lock': _glyph49,
  'Gallery': _glyph50,
  'Volume High': _glyph51,
  'Volume Slash': _glyph52,
  'Notification': _glyph53,
  'Music Filter': _glyph54,
  'Colorfilter': _glyph55,
  'Sun': _glyph56,
  'Moon': _glyph57,
  'Timer': _glyph58,
  'Document Text': _glyph59,
  'Message Text': _glyph60,
  'Mobile': _glyph61,
  'Monitor': _glyph62,
  'Layer': _glyph63,
  'Export': _glyph64,
  'Message Question': _glyph65,
  'Warning 2': _glyph66,
  'Sms': _glyph67,
  'Chart': _glyph68,
  'Driver': _glyph69,
  'Forbidden': _glyph70,
  'Menu': _glyph71,
  'Sound': _glyph72,
  'Wind': _glyph73,
  'Arrow Swap': _glyph74,
  'Copy': _glyph75,
  'Folder Add': _glyph76,
  'Edit 2': _glyph77,
  'Like 1': _glyph78,
  'Verify': _glyph79,
};

// Only materialize the paths that are actually displayed.
final _cache = <String, List<(double, Path)>>{};

class PuiGlyphPainter extends CustomPainter {
  const PuiGlyphPainter(this.name, this.color, {this.mirror = false});

  final String name;
  final Color color;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 24;
    canvas.save();
    canvas.translate((size.width - 24 * scale) / 2, (size.height - 24 * scale) / 2);
    canvas.scale(scale);
    if (mirror) {
      canvas.translate(24, 0);
      canvas.scale(-1, 1);
    }
    final paint = Paint()..isAntiAlias = true;
    // Navigation indicators use a simple open, rounded chevron instead of
    // the source pack's filled triangular arrow. Other PUI artwork is unchanged.
    if (name == 'Sylphy Chevron Right' || name == 'Sylphy Chevron Left') {
      if (name == 'Sylphy Chevron Left') {
        canvas.translate(24, 0);
        canvas.scale(-1, 1);
      }
      canvas.drawPath(
        Path()..moveTo(9, 6)..lineTo(15, 12)..lineTo(9, 18),
        paint
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.restore();
      return;
    }
    final parts = _cache.putIfAbsent(name, _builders[name]!);
    for (final (alpha, path) in parts) {
      paint.color = color.withValues(alpha: color.a * alpha);
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PuiGlyphPainter oldDelegate) =>
      oldDelegate.name != name || oldDelegate.color != color ||
      oldDelegate.mirror != mirror;
}

List<(double, Path)> _glyph0() => [
  (0.4, Path()
    ..moveTo(20.0402, 6.81994)
    ..lineTo(14.2802, 2.78994)
    ..cubicTo(12.7102, 1.68994, 10.3002, 1.74994, 8.79023, 2.91994)
    ..lineTo(3.78023, 6.82994)
    ..cubicTo(2.78023, 7.60994, 1.99023, 9.20994, 1.99023, 10.4699)
    ..lineTo(1.99023, 17.3699)
    ..cubicTo(1.99023, 19.9199, 4.06023, 21.9999, 6.61023, 21.9999)
    ..lineTo(17.3902, 21.9999)
    ..cubicTo(19.9402, 21.9999, 22.0102, 19.9299, 22.0102, 17.3799)
    ..lineTo(22.0102, 10.5999)
    ..cubicTo(22.0102, 9.24994, 21.1402, 7.58994, 20.0402, 6.81994)
    ..close()),
  (1, Path()
    ..moveTo(12, 18.75)
    ..cubicTo(11.59, 18.75, 11.25, 18.41, 11.25, 18)
    ..lineTo(11.25, 15)
    ..cubicTo(11.25, 14.59, 11.59, 14.25, 12, 14.25)
    ..cubicTo(12.41, 14.25, 12.75, 14.59, 12.75, 15)
    ..lineTo(12.75, 18)
    ..cubicTo(12.75, 18.41, 12.41, 18.75, 12, 18.75)
    ..close()),
];

List<(double, Path)> _glyph1() => [
  (1, Path()
    ..moveTo(19, 7)
    ..lineTo(19, 8.13)
    ..cubicTo(18.68, 8.04, 18.35, 8, 18, 8)
    ..lineTo(6, 8)
    ..cubicTo(5.65, 8, 5.32, 8.04, 5, 8.13)
    ..lineTo(5, 7)
    ..cubicTo(5, 5.9, 5.9, 5, 7, 5)
    ..lineTo(17, 5)
    ..cubicTo(18.1, 5, 19, 5.9, 19, 7)
    ..close()),
  (0.4, Path()
    ..moveTo(16, 3.51001)
    ..lineTo(16, 5)
    ..lineTo(8, 5)
    ..lineTo(8, 3.51001)
    ..cubicTo(8, 2.68001, 8.68001, 2, 9.51001, 2)
    ..lineTo(14.49, 2)
    ..cubicTo(15.32, 2, 16, 2.68001, 16, 3.51001)
    ..close()),
  (0.4, Path()
    ..moveTo(22, 12)
    ..lineTo(22, 18)
    ..cubicTo(22, 20.2, 20.2, 22, 18, 22)
    ..lineTo(6, 22)
    ..cubicTo(3.8, 22, 2, 20.2, 2, 18)
    ..lineTo(2, 12)
    ..cubicTo(2, 10.15, 3.28, 8.58, 5, 8.13)
    ..cubicTo(5.32, 8.04, 5.65, 8, 6, 8)
    ..lineTo(18, 8)
    ..cubicTo(18.35, 8, 18.68, 8.04, 19, 8.13)
    ..cubicTo(20.72, 8.58, 22, 10.15, 22, 12)
    ..close()),
  (1, Path()
    ..moveTo(15.35, 10.5098)
    ..cubicTo(15.05, 10.2798, 14.51, 10.0598, 13.66, 10.2898)
    ..lineTo(11.01, 11.0198)
    ..cubicTo(10.18, 11.2398, 9.65002, 11.9398, 9.65002, 12.7998)
    ..lineTo(9.65002, 14.3498)
    ..lineTo(9.65002, 16.1498)
    ..cubicTo(9.47002, 16.0998, 9.27001, 16.0598, 9.07001, 16.0598)
    ..cubicTo(7.93001, 16.0598, 7, 16.9898, 7, 18.1298)
    ..cubicTo(7, 19.2698, 7.93001, 20.1998, 9.07001, 20.1998)
    ..cubicTo(10.21, 20.1998, 11.13, 19.2798, 11.14, 18.1498)
    ..cubicTo(11.14, 18.1398, 11.15, 18.1298, 11.15, 18.1198)
    ..lineTo(11.15, 14.9098)
    ..lineTo(14.5, 13.9998)
    ..lineTo(14.5, 15.2598)
    ..cubicTo(14.32, 15.2098, 14.13, 15.1698, 13.93, 15.1698)
    ..cubicTo(12.79, 15.1698, 11.86, 16.0998, 11.86, 17.2398)
    ..cubicTo(11.86, 18.3798, 12.79, 19.3098, 13.93, 19.3098)
    ..cubicTo(15.07, 19.3098, 16, 18.3798, 16, 17.2398)
    ..lineTo(16, 13.0198)
    ..lineTo(16, 12.0698)
    ..cubicTo(16, 11.1998, 15.64, 10.7398, 15.35, 10.5098)
    ..close()
    ..moveTo(9.07001, 18.7098)
    ..cubicTo(8.75001, 18.7098, 8.5, 18.4498, 8.5, 18.1398)
    ..cubicTo(8.5, 17.8298, 8.76001, 17.5698, 9.07001, 17.5698)
    ..cubicTo(9.38001, 17.5698, 9.64001, 17.8298, 9.64001, 18.1398)
    ..cubicTo(9.64001, 18.4498, 9.39001, 18.7098, 9.07001, 18.7098)
    ..close()
    ..moveTo(13.93, 17.8198)
    ..cubicTo(13.61, 17.8198, 13.36, 17.5598, 13.36, 17.2498)
    ..cubicTo(13.36, 16.9398, 13.62, 16.6798, 13.93, 16.6798)
    ..cubicTo(14.24, 16.6798, 14.5, 16.9398, 14.5, 17.2498)
    ..cubicTo(14.5, 17.5598, 14.24, 17.8198, 13.93, 17.8198)
    ..close()),
];

// Distinguish playlists from the stacked albums used by the library.
List<(double, Path)> _glyph2() => [
  (.55, Path()
    ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(2, 4, 18, 2.8), const Radius.circular(1.4)))
    ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(2, 10, 12, 2.8), const Radius.circular(1.4)))
    ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(2, 16, 8, 2.8), const Radius.circular(1.4)))),
  (1, Path()
    ..addOval(const Rect.fromLTWH(11, 17, 6.6, 4.8))
    ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(15.2, 9, 2.4, 10.4), const Radius.circular(1.2)))
    ..moveTo(17, 8.8)
    ..lineTo(22, 7.5)
    ..lineTo(22, 11.1)
    ..lineTo(17, 12.4)
    ..close()),
];

List<(double, Path)> _glyph3() => [
  (0.4, Path()
    ..moveTo(12, 2)
    ..cubicTo(9.38, 2, 7.25, 4.13, 7.25, 6.75)
    ..cubicTo(7.25, 9.32, 9.26, 11.4, 11.88, 11.49)
    ..cubicTo(11.96, 11.48, 12.04, 11.48, 12.1, 11.49)
    ..cubicTo(12.12, 11.49, 12.13, 11.49, 12.15, 11.49)
    ..cubicTo(12.16, 11.49, 12.16, 11.49, 12.17, 11.49)
    ..cubicTo(14.73, 11.4, 16.74, 9.32, 16.75, 6.75)
    ..cubicTo(16.75, 4.13, 14.62, 2, 12, 2)
    ..close()),
  (1, Path()
    ..moveTo(17.0809, 14.1499)
    ..cubicTo(14.2909, 12.2899, 9.74094, 12.2899, 6.93094, 14.1499)
    ..cubicTo(5.66094, 14.9999, 4.96094, 16.1499, 4.96094, 17.3799)
    ..cubicTo(4.96094, 18.6099, 5.66094, 19.7499, 6.92094, 20.5899)
    ..cubicTo(8.32094, 21.5299, 10.1609, 21.9999, 12.0009, 21.9999)
    ..cubicTo(13.8409, 21.9999, 15.6809, 21.5299, 17.0809, 20.5899)
    ..cubicTo(18.3409, 19.7399, 19.0409, 18.5999, 19.0409, 17.3599)
    ..cubicTo(19.0309, 16.1299, 18.3409, 14.9899, 17.0809, 14.1499)
    ..close()),
];

// Adapted for a clearly recognizable magnifier at toolbar sizes.
List<(double, Path)> _glyph4() => [
  (.4, Path()..addOval(Rect.fromCircle(center: const Offset(9.5, 9.5), radius: 6))),
  (1, Path()
    ..fillType = PathFillType.evenOdd
    ..addOval(Rect.fromCircle(center: const Offset(9.5, 9.5), radius: 8))
    ..addOval(Rect.fromCircle(center: const Offset(9.5, 9.5), radius: 5.8))),
  (1, Path()
    ..moveTo(14.5, 16.1)
    ..lineTo(19.5, 21.1)
    ..quadraticBezierTo(20.6, 22.2, 21.7, 21.1)
    ..quadraticBezierTo(22.8, 20, 21.7, 18.9)
    ..lineTo(16.7, 13.9)
    ..close()),
];

List<(double, Path)> _glyph5() => [
  (0.4, Path()
    ..moveTo(2, 12.8799)
    ..lineTo(2, 11.1199)
    ..cubicTo(2, 10.0799, 2.85, 9.21994, 3.9, 9.21994)
    ..cubicTo(5.71, 9.21994, 6.45, 7.93994, 5.54, 6.36994)
    ..cubicTo(5.02, 5.46994, 5.33, 4.29994, 6.24, 3.77994)
    ..lineTo(7.97, 2.78994)
    ..cubicTo(8.76, 2.31994, 9.78, 2.59994, 10.25, 3.38994)
    ..lineTo(10.36, 3.57994)
    ..cubicTo(11.26, 5.14994, 12.74, 5.14994, 13.65, 3.57994)
    ..lineTo(13.76, 3.38994)
    ..cubicTo(14.23, 2.59994, 15.25, 2.31994, 16.04, 2.78994)
    ..lineTo(17.77, 3.77994)
    ..cubicTo(18.68, 4.29994, 18.99, 5.46994, 18.47, 6.36994)
    ..cubicTo(17.56, 7.93994, 18.3, 9.21994, 20.11, 9.21994)
    ..cubicTo(21.15, 9.21994, 22.01, 10.0699, 22.01, 11.1199)
    ..lineTo(22.01, 12.8799)
    ..cubicTo(22.01, 13.9199, 21.16, 14.7799, 20.11, 14.7799)
    ..cubicTo(18.3, 14.7799, 17.56, 16.0599, 18.47, 17.6299)
    ..cubicTo(18.99, 18.5399, 18.68, 19.6999, 17.77, 20.2199)
    ..lineTo(16.04, 21.2099)
    ..cubicTo(15.25, 21.6799, 14.23, 21.3999, 13.76, 20.6099)
    ..lineTo(13.65, 20.4199)
    ..cubicTo(12.75, 18.8499, 11.27, 18.8499, 10.36, 20.4199)
    ..lineTo(10.25, 20.6099)
    ..cubicTo(9.78, 21.3999, 8.76, 21.6799, 7.97, 21.2099)
    ..lineTo(6.24, 20.2199)
    ..cubicTo(5.33, 19.6999, 5.02, 18.5299, 5.54, 17.6299)
    ..cubicTo(6.45, 16.0599, 5.71, 14.7799, 3.9, 14.7799)
    ..cubicTo(2.85, 14.7799, 2, 13.9199, 2, 12.8799)
    ..close()),
  (1, Path()
    ..moveTo(12, 15.25)
    ..cubicTo(13.7949, 15.25, 15.25, 13.7949, 15.25, 12)
    ..cubicTo(15.25, 10.2051, 13.7949, 8.75, 12, 8.75)
    ..cubicTo(10.2051, 8.75, 8.75, 10.2051, 8.75, 12)
    ..cubicTo(8.75, 13.7949, 10.2051, 15.25, 12, 15.25)
    ..close()),
];

List<(double, Path)> _glyph6() => [
  (1, Path()
    ..moveTo(22, 8.6901)
    ..cubicTo(22, 9.8801, 21.81, 10.9801, 21.48, 12.0001)
    ..lineTo(2.52, 12.0001)
    ..cubicTo(2.19, 10.9801, 2, 9.8801, 2, 8.6901)
    ..cubicTo(2, 5.6001, 4.49, 3.1001, 7.56, 3.1001)
    ..cubicTo(9.37, 3.1001, 10.99, 3.9801, 12, 5.3301)
    ..cubicTo(13.01, 3.9801, 14.63, 3.1001, 16.44, 3.1001)
    ..cubicTo(19.51, 3.1001, 22, 5.6001, 22, 8.6901)
    ..close()),
  (0.4, Path()
    ..moveTo(21.4795, 12)
    ..cubicTo(19.8995, 17, 15.0295, 19.99, 12.6195, 20.81)
    ..cubicTo(12.2795, 20.93, 11.7195, 20.93, 11.3795, 20.81)
    ..cubicTo(8.96953, 19.99, 4.09953, 17, 2.51953, 12)
    ..lineTo(21.4795, 12)
    ..close()),
];

List<(double, Path)> _glyph7() => [
  (1, Path()
    ..moveTo(17.2004, 12.3999)
    ..cubicTo(14.5504, 12.3999, 12.4004, 14.5499, 12.4004, 17.1999)
    ..cubicTo(12.4004, 18.0999, 12.6504, 18.9499, 13.1004, 19.6699)
    ..cubicTo(13.9304, 21.0599, 15.4504, 21.9999, 17.2004, 21.9999)
    ..cubicTo(18.9504, 21.9999, 20.4804, 21.0599, 21.3004, 19.6699)
    ..cubicTo(21.7404, 18.9499, 22.0004, 18.0999, 22.0004, 17.1999)
    ..cubicTo(22.0004, 14.5499, 19.8504, 12.3999, 17.2004, 12.3999)
    ..close()
    ..moveTo(19.5804, 16.5699)
    ..lineTo(17.0204, 18.9299)
    ..cubicTo(16.8804, 19.0599, 16.6904, 19.1299, 16.5104, 19.1299)
    ..cubicTo(16.3204, 19.1299, 16.1304, 19.0599, 15.9804, 18.9099)
    ..lineTo(14.8004, 17.7299)
    ..cubicTo(14.5104, 17.4399, 14.5104, 16.9599, 14.8004, 16.6699)
    ..cubicTo(15.0904, 16.3799, 15.5704, 16.3799, 15.8604, 16.6699)
    ..lineTo(16.5304, 17.3399)
    ..lineTo(18.5604, 15.4599)
    ..cubicTo(18.8604, 15.1799, 19.3404, 15.1999, 19.6204, 15.4999)
    ..cubicTo(19.9004, 15.8099, 19.8804, 16.2899, 19.5804, 16.5699)
    ..close()),
  (0.4, Path()
    ..moveTo(22, 8.69009)
    ..cubicTo(22, 9.88009, 21.81, 10.9801, 21.48, 12.0001)
    ..cubicTo(21.27, 12.6701, 21, 13.3101, 20.68, 13.9001)
    ..cubicTo(19.8, 12.9701, 18.57, 12.4001, 17.2, 12.4001)
    ..cubicTo(14.55, 12.4001, 12.4, 14.5501, 12.4, 17.2001)
    ..cubicTo(12.4, 18.4301, 12.87, 19.5501, 13.63, 20.4001)
    ..cubicTo(13.26, 20.5701, 12.92, 20.7101, 12.62, 20.8101)
    ..cubicTo(12.28, 20.9301, 11.72, 20.9301, 11.38, 20.8101)
    ..cubicTo(8.97, 19.9901, 4.1, 17.0001, 2.52, 12.0001)
    ..cubicTo(2.19, 10.9801, 2, 9.88009, 2, 8.69009)
    ..cubicTo(2, 5.60009, 4.49, 3.1001, 7.56, 3.1001)
    ..cubicTo(9.37, 3.1001, 10.99, 3.98008, 12, 5.33008)
    ..cubicTo(13.01, 3.98008, 14.63, 3.1001, 16.44, 3.1001)
    ..cubicTo(19.51, 3.1001, 22, 5.60009, 22, 8.69009)
    ..close()),
];

List<(double, Path)> _glyph8() => [
  (0.4, Path()
    ..moveTo(5.5, 12)
    ..cubicTo(5.5, 8.41, 8.41, 5.5, 12, 5.5)
    ..cubicTo(15.59, 5.5, 18.5, 8.41, 18.5, 12)
    ..cubicTo(18.5, 14.08, 17.52, 15.94, 16, 17.13)
    ..lineTo(15.99, 17.13)
    ..cubicTo(14.89, 17.99, 13.51, 18.5, 12, 18.5)
    ..cubicTo(10.51, 18.5, 9.14, 18, 8.04, 17.15)
    ..lineTo(8.03, 17.15)
    ..cubicTo(6.49, 15.96, 5.5, 14.1, 5.5, 12)
    ..close()),
  (1, Path()
    ..moveTo(8.0293, 17.1499)
    ..lineTo(8.0393, 17.1499)
    ..cubicTo(9.1393, 17.9999, 10.5093, 18.4999, 11.9993, 18.4999)
    ..cubicTo(13.5093, 18.4999, 14.8893, 17.9899, 15.9893, 17.1299)
    ..lineTo(15.9993, 17.1299)
    ..lineTo(15.4893, 19.5999)
    ..cubicTo(14.9993, 21.4999, 13.8993, 21.9999, 12.5493, 21.9999)
    ..lineTo(11.4593, 21.9999)
    ..cubicTo(10.1093, 21.9999, 8.9993, 21.4999, 8.5193, 19.5899)
    ..lineTo(8.0293, 17.1499)
    ..close()),
  (1, Path()
    ..moveTo(8.0293, 6.85)
    ..lineTo(8.0393, 6.85)
    ..cubicTo(9.1393, 6, 10.5093, 5.5, 11.9993, 5.5)
    ..cubicTo(13.5093, 5.5, 14.8893, 6.01, 15.9893, 6.87)
    ..lineTo(15.9993, 6.87)
    ..lineTo(15.4893, 4.4)
    ..cubicTo(14.9993, 2.5, 13.8993, 2, 12.5493, 2)
    ..lineTo(11.4593, 2)
    ..cubicTo(10.1093, 2, 8.9993, 2.5, 8.5193, 4.41)
    ..lineTo(8.0293, 6.85)
    ..close()),
  (1, Path()
    ..moveTo(13.4, 14.5999)
    ..cubicTo(13.21, 14.5999, 13.02, 14.5299, 12.87, 14.3799)
    ..lineTo(11.47, 12.9799)
    ..cubicTo(11.33, 12.8399, 11.25, 12.6499, 11.25, 12.4499)
    ..lineTo(11.25, 9.65991)
    ..cubicTo(11.25, 9.24991, 11.59, 8.90991, 12, 8.90991)
    ..cubicTo(12.41, 8.90991, 12.75, 9.24991, 12.75, 9.65991)
    ..lineTo(12.75, 12.1399)
    ..lineTo(13.93, 13.3199)
    ..cubicTo(14.22, 13.6099, 14.22, 14.0899, 13.93, 14.3799)
    ..cubicTo(13.78, 14.5299, 13.59, 14.5999, 13.4, 14.5999)
    ..close()),
];

List<(double, Path)> _glyph9() => [
  (0.4, Path()
    ..moveTo(20.5, 10.19)
    ..lineTo(17.61, 10.19)
    ..cubicTo(15.24, 10.19, 13.31, 8.26, 13.31, 5.89)
    ..lineTo(13.31, 3)
    ..cubicTo(13.31, 2.45, 12.86, 2, 12.31, 2)
    ..lineTo(8.07, 2)
    ..cubicTo(4.99, 2, 2.5, 4, 2.5, 7.57)
    ..lineTo(2.5, 16.43)
    ..cubicTo(2.5, 20, 4.99, 22, 8.07, 22)
    ..lineTo(15.93, 22)
    ..cubicTo(19.01, 22, 21.5, 20, 21.5, 16.43)
    ..lineTo(21.5, 11.19)
    ..cubicTo(21.5, 10.64, 21.05, 10.19, 20.5, 10.19)
    ..close()),
  (1, Path()
    ..moveTo(15.7997, 2.20999)
    ..cubicTo(15.3897, 1.79999, 14.6797, 2.07999, 14.6797, 2.64999)
    ..lineTo(14.6797, 6.13999)
    ..cubicTo(14.6797, 7.59999, 15.9197, 8.80999, 17.4297, 8.80999)
    ..cubicTo(18.3797, 8.81999, 19.6997, 8.81999, 20.8297, 8.81999)
    ..cubicTo(21.3997, 8.81999, 21.6997, 8.14999, 21.2997, 7.74999)
    ..cubicTo(19.8597, 6.29999, 17.2797, 3.68999, 15.7997, 2.20999)
    ..close()),
  (1, Path()
    ..moveTo(12.2795, 14.72)
    ..cubicTo(11.9895, 14.43, 11.5095, 14.43, 11.2195, 14.72)
    ..lineTo(10.4995, 15.44)
    ..lineTo(10.4995, 11.25)
    ..cubicTo(10.4995, 10.84, 10.1595, 10.5, 9.74945, 10.5)
    ..cubicTo(9.33945, 10.5, 8.99945, 10.84, 8.99945, 11.25)
    ..lineTo(8.99945, 15.44)
    ..lineTo(8.27945, 14.72)
    ..cubicTo(7.98945, 14.43, 7.50945, 14.43, 7.21945, 14.72)
    ..cubicTo(6.92945, 15.01, 6.92945, 15.49, 7.21945, 15.78)
    ..lineTo(9.21945, 17.78)
    ..cubicTo(9.22945, 17.79, 9.23945, 17.79, 9.23945, 17.8)
    ..cubicTo(9.29945, 17.86, 9.37945, 17.91, 9.45945, 17.95)
    ..cubicTo(9.55945, 17.98, 9.64945, 18, 9.74945, 18)
    ..cubicTo(9.84945, 18, 9.93945, 17.98, 10.0295, 17.94)
    ..cubicTo(10.1195, 17.9, 10.1995, 17.85, 10.2795, 17.78)
    ..lineTo(12.2795, 15.78)
    ..cubicTo(12.5695, 15.49, 12.5695, 15.01, 12.2795, 14.72)
    ..close()),
];

List<(double, Path)> _glyph10() => [
  (1, Path()
    ..moveTo(18.7, 8.97989)
    ..lineTo(4.14, 17.7099)
    ..cubicTo(4.05, 17.3799, 4, 17.0299, 4, 16.6699)
    ..lineTo(4, 7.32989)
    ..cubicTo(4, 4.24989, 7.33, 2.32989, 10, 3.86989)
    ..lineTo(14.04, 6.19989)
    ..lineTo(18.09, 8.53989)
    ..cubicTo(18.31, 8.66989, 18.52, 8.80989, 18.7, 8.97989)
    ..close()),
  (0.4, Path()
    ..moveTo(18.0907, 15.4598)
    ..lineTo(14.0407, 17.7998)
    ..lineTo(10.0007, 20.1298)
    ..cubicTo(8.0907, 21.2298, 5.8407, 20.5698, 4.7207, 18.9598)
    ..lineTo(5.1407, 18.7098)
    ..lineTo(19.5807, 10.0498)
    ..cubicTo(20.5807, 11.8498, 20.0907, 14.3098, 18.0907, 15.4598)
    ..close()),
];

List<(double, Path)> _glyph11() => [
  (1, Path()
    ..moveTo(10.65, 19.11)
    ..lineTo(10.65, 4.89)
    ..cubicTo(10.65, 3.54, 10.08, 3, 8.64, 3)
    ..lineTo(5.01, 3)
    ..cubicTo(3.57, 3, 3, 3.54, 3, 4.89)
    ..lineTo(3, 19.11)
    ..cubicTo(3, 20.46, 3.57, 21, 5.01, 21)
    ..lineTo(8.64, 21)
    ..cubicTo(10.08, 21, 10.65, 20.46, 10.65, 19.11)
    ..close()),
  (0.4, Path()
    ..moveTo(20.9996, 19.11)
    ..lineTo(20.9996, 4.89)
    ..cubicTo(20.9996, 3.54, 20.4296, 3, 18.9896, 3)
    ..lineTo(15.3596, 3)
    ..cubicTo(13.9296, 3, 13.3496, 3.54, 13.3496, 4.89)
    ..lineTo(13.3496, 19.11)
    ..cubicTo(13.3496, 20.46, 13.9196, 21, 15.3596, 21)
    ..lineTo(18.9896, 21)
    ..cubicTo(20.4296, 21, 20.9996, 20.46, 20.9996, 19.11)
    ..close()),
];

List<(double, Path)> _glyph12() => [
  (0.4, Path()
    ..moveTo(20.2409, 7.22005)
    ..lineTo(20.2409, 16.7901)
    ..cubicTo(20.2409, 18.7501, 18.111, 19.98, 16.411, 19)
    ..lineTo(12.261, 16.61)
    ..lineTo(8.11094, 14.21)
    ..cubicTo(6.41094, 13.23, 6.41094, 10.78, 8.11094, 9.80004)
    ..lineTo(12.261, 7.40004)
    ..lineTo(16.411, 5.01006)
    ..cubicTo(18.111, 4.03006, 20.2409, 5.25005, 20.2409, 7.22005)
    ..close()),
  (1, Path()
    ..moveTo(3.75977, 18.9298)
    ..cubicTo(3.34977, 18.9298, 3.00977, 18.5898, 3.00977, 18.1798)
    ..lineTo(3.00977, 5.81982)
    ..cubicTo(3.00977, 5.40982, 3.34977, 5.06982, 3.75977, 5.06982)
    ..cubicTo(4.16977, 5.06982, 4.50977, 5.40982, 4.50977, 5.81982)
    ..lineTo(4.50977, 18.1798)
    ..cubicTo(4.50977, 18.5898, 4.16977, 18.9298, 3.75977, 18.9298)
    ..close()),
];

List<(double, Path)> _glyph13() => [
  (0.4, Path()
    ..moveTo(3.75977, 7.22005)
    ..lineTo(3.75977, 16.7901)
    ..cubicTo(3.75977, 18.7501, 5.88975, 19.98, 7.58975, 19)
    ..lineTo(11.7397, 16.61)
    ..lineTo(15.8898, 14.21)
    ..cubicTo(17.5898, 13.23, 17.5898, 10.78, 15.8898, 9.80004)
    ..lineTo(11.7397, 7.40004)
    ..lineTo(7.58975, 5.01006)
    ..cubicTo(5.88975, 4.03006, 3.75977, 5.25005, 3.75977, 7.22005)
    ..close()),
  (1, Path()
    ..moveTo(20.2402, 18.9298)
    ..cubicTo(19.8302, 18.9298, 19.4902, 18.5898, 19.4902, 18.1798)
    ..lineTo(19.4902, 5.81982)
    ..cubicTo(19.4902, 5.40982, 19.8302, 5.06982, 20.2402, 5.06982)
    ..cubicTo(20.6502, 5.06982, 20.9902, 5.40982, 20.9902, 5.81982)
    ..lineTo(20.9902, 18.1798)
    ..cubicTo(20.9902, 18.5898, 20.6602, 18.9298, 20.2402, 18.9298)
    ..close()),
];

List<(double, Path)> _glyph14() => [
  (0.4, Path()
    ..moveTo(11.9707, 22)
    ..cubicTo(17.4936, 22, 21.9707, 17.5228, 21.9707, 12)
    ..cubicTo(21.9707, 6.47715, 17.4936, 2, 11.9707, 2)
    ..cubicTo(6.44786, 2, 1.9707, 6.47715, 1.9707, 12)
    ..cubicTo(1.9707, 17.5228, 6.44786, 22, 11.9707, 22)
    ..close()),
  (1, Path()
    ..moveTo(14.9694, 10.2301)
    ..lineTo(12.0694, 8.56012)
    ..cubicTo(11.3494, 8.14012, 10.4794, 8.14012, 9.75938, 8.56012)
    ..cubicTo(9.03938, 8.98012, 8.60938, 9.72012, 8.60938, 10.5601)
    ..lineTo(8.60938, 13.9101)
    ..cubicTo(8.60938, 14.7401, 9.03938, 15.4901, 9.75938, 15.9101)
    ..cubicTo(10.1194, 16.1201, 10.5194, 16.2201, 10.9094, 16.2201)
    ..cubicTo(11.3094, 16.2201, 11.6994, 16.1201, 12.0594, 15.9101)
    ..lineTo(14.9594, 14.2401)
    ..cubicTo(15.6794, 13.8201, 16.1094, 13.0801, 16.1094, 12.2401)
    ..cubicTo(16.1294, 11.4001, 15.6994, 10.6501, 14.9694, 10.2301)
    ..close()),
];

List<(double, Path)> _glyph15() => [
  (0.4, Path()
    ..moveTo(21.7507, 17.9799)
    ..cubicTo(21.7507, 17.9599, 21.7407, 17.9399, 21.7407, 17.9199)
    ..cubicTo(21.7307, 17.8399, 21.7207, 17.7599, 21.6907, 17.6899)
    ..cubicTo(21.6507, 17.5999, 21.6007, 17.5299, 21.5407, 17.4599)
    ..cubicTo(21.5407, 17.4599, 21.5407, 17.4499, 21.5307, 17.4499)
    ..cubicTo(21.4607, 17.3799, 21.3807, 17.3299, 21.2907, 17.2899)
    ..cubicTo(21.2007, 17.2499, 21.1007, 17.2299, 21.0007, 17.2299)
    ..lineTo(16.3307, 17.2499)
    ..cubicTo(16.3307, 17.2499, 16.3307, 17.2499, 16.3207, 17.2499)
    ..cubicTo(15.7207, 17.2499, 15.1407, 16.9699, 14.7807, 16.4899)
    ..lineTo(13.5607, 14.9199)
    ..cubicTo(13.3107, 14.5899, 12.8407, 14.5299, 12.5107, 14.7899)
    ..cubicTo(12.1807, 15.0499, 12.1207, 15.5099, 12.3807, 15.8399)
    ..lineTo(13.6007, 17.4099)
    ..cubicTo(14.2507, 18.2499, 15.2707, 18.7499, 16.3307, 18.7499)
    ..lineTo(16.3407, 18.7499)
    ..lineTo(19.1907, 18.7399)
    ..lineTo(18.4807, 19.4499)
    ..cubicTo(18.1907, 19.7399, 18.1907, 20.2199, 18.4807, 20.5099)
    ..cubicTo(18.6307, 20.6599, 18.8207, 20.7299, 19.0107, 20.7299)
    ..cubicTo(19.2007, 20.7299, 19.3907, 20.6599, 19.5407, 20.5099)
    ..lineTo(21.5407, 18.5099)
    ..cubicTo(21.6107, 18.4399, 21.6607, 18.3599, 21.7007, 18.2699)
    ..cubicTo(21.7307, 18.1699, 21.7507, 18.0699, 21.7507, 17.9799)
    ..close()),
  (0.4, Path()
    ..moveTo(8.42026, 6.68976)
    ..cubicTo(7.77026, 5.78976, 6.73024, 5.25977, 5.62024, 5.25977)
    ..cubicTo(5.61024, 5.25977, 5.61025, 5.25977, 5.60025, 5.25977)
    ..lineTo(2.99023, 5.26978)
    ..cubicTo(2.58023, 5.26978, 2.24023, 5.60978, 2.24023, 6.01978)
    ..cubicTo(2.24023, 6.42978, 2.58023, 6.76978, 2.99023, 6.76978)
    ..lineTo(5.60025, 6.75977)
    ..lineTo(5.61023, 6.75977)
    ..cubicTo(6.24023, 6.75977, 6.83025, 7.05976, 7.19025, 7.56976)
    ..lineTo(8.27023, 9.06976)
    ..cubicTo(8.42023, 9.26976, 8.65025, 9.37976, 8.88025, 9.37976)
    ..cubicTo(9.03025, 9.37976, 9.19025, 9.32975, 9.32025, 9.23975)
    ..cubicTo(9.66025, 8.99975, 9.73023, 8.52976, 9.49023, 8.18976)
    ..lineTo(8.42026, 6.68976)
    ..close()),
  (1, Path()
    ..moveTo(21.7402, 6.07974)
    ..cubicTo(21.7402, 6.05974, 21.7502, 6.03976, 21.7502, 6.02976)
    ..cubicTo(21.7502, 5.92976, 21.7302, 5.82972, 21.6902, 5.73972)
    ..cubicTo(21.6502, 5.64972, 21.6002, 5.56973, 21.5302, 5.49973)
    ..lineTo(19.5302, 3.49973)
    ..cubicTo(19.2402, 3.20973, 18.7602, 3.20973, 18.4702, 3.49973)
    ..cubicTo(18.1802, 3.78973, 18.1802, 4.26972, 18.4702, 4.55972)
    ..lineTo(19.1802, 5.26975)
    ..lineTo(16.4503, 5.25974)
    ..cubicTo(16.4403, 5.25974, 16.4402, 5.25974, 16.4302, 5.25974)
    ..cubicTo(15.2802, 5.25974, 14.2002, 5.82971, 13.5602, 6.79971)
    ..lineTo(7.17026, 16.3797)
    ..cubicTo(6.81026, 16.9197, 6.20023, 17.2497, 5.55023, 17.2497)
    ..lineTo(5.54025, 17.2497)
    ..lineTo(2.99023, 17.2397)
    ..cubicTo(2.58023, 17.2397, 2.24023, 17.5697, 2.24023, 17.9897)
    ..cubicTo(2.24023, 18.3997, 2.57023, 18.7397, 2.99023, 18.7397)
    ..lineTo(5.54025, 18.7497)
    ..cubicTo(5.55025, 18.7497, 5.55024, 18.7497, 5.56024, 18.7497)
    ..cubicTo(6.72024, 18.7497, 7.79024, 18.1797, 8.43024, 17.2097)
    ..lineTo(14.8203, 7.62973)
    ..cubicTo(15.1803, 7.08973, 15.7902, 6.75974, 16.4402, 6.75974)
    ..lineTo(16.4503, 6.75974)
    ..lineTo(21.0002, 6.77976)
    ..cubicTo(21.1002, 6.77976, 21.1903, 6.7597, 21.2903, 6.7197)
    ..cubicTo(21.3803, 6.6797, 21.4602, 6.62972, 21.5302, 6.55972)
    ..cubicTo(21.5302, 6.55972, 21.5303, 6.54971, 21.5403, 6.54971)
    ..cubicTo(21.6003, 6.47971, 21.6602, 6.40973, 21.6902, 6.31973)
    ..cubicTo(21.7202, 6.23973, 21.7302, 6.15974, 21.7402, 6.07974)
    ..close()),
];

List<(double, Path)> _glyph16() => [
  (1, Path()
    ..moveTo(17.4201, 4.40994)
    ..lineTo(5.39011, 4.40994)
    ..lineTo(7.27008, 2.53)
    ..cubicTo(7.56008, 2.24, 7.56008, 1.75994, 7.27008, 1.46994)
    ..cubicTo(6.98008, 1.17994, 6.50008, 1.17994, 6.21008, 1.46994)
    ..lineTo(3.05008, 4.62998)
    ..cubicTo(2.98008, 4.69998, 2.93011, 4.77997, 2.89011, 4.86997)
    ..cubicTo(2.85011, 4.95997, 2.83008, 5.05994, 2.83008, 5.15994)
    ..cubicTo(2.83008, 5.25994, 2.85011, 5.35998, 2.89011, 5.44998)
    ..cubicTo(2.93011, 5.53998, 2.98008, 5.61997, 3.05008, 5.68997)
    ..lineTo(6.21008, 8.84995)
    ..cubicTo(6.36008, 8.99995, 6.55008, 9.06998, 6.74008, 9.06998)
    ..cubicTo(6.93008, 9.06998, 7.12008, 8.99995, 7.27008, 8.84995)
    ..cubicTo(7.56008, 8.55995, 7.56008, 8.07995, 7.27008, 7.78995)
    ..lineTo(5.39011, 5.90994)
    ..lineTo(17.4201, 5.90994)
    ..cubicTo(18.6601, 5.90994, 19.6701, 6.91994, 19.6701, 8.15994)
    ..lineTo(19.6701, 11.48)
    ..cubicTo(19.6701, 11.89, 20.0101, 12.23, 20.4201, 12.23)
    ..cubicTo(20.8301, 12.23, 21.1701, 11.89, 21.1701, 11.48)
    ..lineTo(21.1701, 8.15994)
    ..cubicTo(21.1701, 6.08994, 19.4901, 4.40994, 17.4201, 4.40994)
    ..close()),
  (0.4, Path()
    ..moveTo(21.1701, 18.84)
    ..cubicTo(21.1701, 18.74, 21.1501, 18.64, 21.1101, 18.55)
    ..cubicTo(21.0701, 18.46, 21.0201, 18.38, 20.9501, 18.31)
    ..lineTo(17.7901, 15.15)
    ..cubicTo(17.5001, 14.86, 17.0201, 14.86, 16.7301, 15.15)
    ..cubicTo(16.4401, 15.44, 16.4401, 15.92, 16.7301, 16.21)
    ..lineTo(18.6101, 18.09)
    ..lineTo(6.58008, 18.09)
    ..cubicTo(5.34008, 18.09, 4.33008, 17.08, 4.33008, 15.84)
    ..lineTo(4.33008, 12.52)
    ..cubicTo(4.33008, 12.11, 3.99008, 11.77, 3.58008, 11.77)
    ..cubicTo(3.17008, 11.77, 2.83008, 12.11, 2.83008, 12.52)
    ..lineTo(2.83008, 15.84)
    ..cubicTo(2.83008, 17.91, 4.51008, 19.59, 6.58008, 19.59)
    ..lineTo(18.6101, 19.59)
    ..lineTo(16.7301, 21.47)
    ..cubicTo(16.4401, 21.76, 16.4401, 22.24, 16.7301, 22.53)
    ..cubicTo(16.8801, 22.68, 17.0701, 22.75, 17.2601, 22.75)
    ..cubicTo(17.4501, 22.75, 17.6401, 22.68, 17.7901, 22.53)
    ..lineTo(20.9501, 19.37)
    ..cubicTo(21.0201, 19.3, 21.0701, 19.22, 21.1101, 19.13)
    ..cubicTo(21.1501, 19.04, 21.1701, 18.94, 21.1701, 18.84)
    ..close()),
];

List<(double, Path)> _glyph17() => [
  (0.4, Path()
    ..moveTo(3.91, 17.1799)
    ..cubicTo(3.72, 17.1799, 3.53, 17.1099, 3.38, 16.9599)
    ..cubicTo(2.01, 15.5799, 1.25, 13.7599, 1.25, 11.8299)
    ..cubicTo(1.25, 7.81994, 4.5, 4.55992, 8.5, 4.55992)
    ..lineTo(14.57, 4.57994)
    ..lineTo(13.48, 3.5399)
    ..cubicTo(13.18, 3.2499, 13.17, 2.77991, 13.46, 2.47991)
    ..cubicTo(13.75, 2.17991, 14.22, 2.16995, 14.52, 2.45995)
    ..lineTo(16.96, 4.79991)
    ..cubicTo(17.18, 5.00991, 17.25, 5.33992, 17.14, 5.61992)
    ..cubicTo(17.03, 5.89992, 16.75, 6.08995, 16.44, 6.08995)
    ..lineTo(8.48999, 6.06993)
    ..cubicTo(5.31999, 6.06993, 2.73999, 8.65995, 2.73999, 11.84)
    ..cubicTo(2.73999, 13.37, 3.33999, 14.8199, 4.42999, 15.9099)
    ..cubicTo(4.71999, 16.1999, 4.71999, 16.6799, 4.42999, 16.9699)
    ..cubicTo(4.28999, 17.1099, 4.1, 17.1799, 3.91, 17.1799)
    ..close()),
  (0.4, Path()
    ..moveTo(9.99991, 21.75)
    ..cubicTo(9.80991, 21.75, 9.62992, 21.6799, 9.47992, 21.5399)
    ..lineTo(7.03992, 19.2)
    ..cubicTo(6.81992, 18.99, 6.7499, 18.66, 6.8599, 18.38)
    ..cubicTo(6.9799, 18.1, 7.25991, 17.9499, 7.55991, 17.9099)
    ..lineTo(15.5099, 17.93)
    ..cubicTo(18.6799, 17.93, 21.2599, 15.3399, 21.2599, 12.1599)
    ..cubicTo(21.2599, 10.6299, 20.6599, 9.18, 19.5699, 8.09)
    ..cubicTo(19.2799, 7.8, 19.2799, 7.32, 19.5699, 7.03)
    ..cubicTo(19.8599, 6.74, 20.3399, 6.74, 20.6299, 7.03)
    ..cubicTo(21.9999, 8.41, 22.7599, 10.2299, 22.7599, 12.1599)
    ..cubicTo(22.7599, 16.1699, 19.5099, 19.43, 15.5099, 19.43)
    ..lineTo(9.43991, 19.4099)
    ..lineTo(10.5299, 20.45)
    ..cubicTo(10.8299, 20.74, 10.8399, 21.21, 10.5499, 21.51)
    ..cubicTo(10.3899, 21.67, 10.1999, 21.75, 9.99991, 21.75)
    ..close()),
  (1, Path()
    ..moveTo(12.2505, 15.4201)
    ..cubicTo(11.8405, 15.4201, 11.5005, 15.0801, 11.5005, 14.6701)
    ..lineTo(11.5005, 11.2801)
    ..lineTo(11.3105, 11.4901)
    ..cubicTo(11.0305, 11.8001, 10.5605, 11.8201, 10.2505, 11.5501)
    ..cubicTo(9.94049, 11.2801, 9.92049, 10.8001, 10.1905, 10.4901)
    ..lineTo(11.6905, 8.82008)
    ..cubicTo(11.9005, 8.59008, 12.2305, 8.51007, 12.5205, 8.62007)
    ..cubicTo(12.8105, 8.73007, 13.0005, 9.01008, 13.0005, 9.32008)
    ..lineTo(13.0005, 14.6701)
    ..cubicTo(13.0005, 15.0901, 12.6605, 15.4201, 12.2505, 15.4201)
    ..close()),
];

// Menu controls provide their own surface; draw only three dots.
// Give horizontal overflow the same optical weight as the adjacent
// toolbar glyphs while keeping the original 24-unit icon viewport.
List<(double, Path)> _glyph18() => [
  (1, Path()
    ..addOval(Rect.fromCircle(center: const Offset(5, 12), radius: 2.2))
    ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 2.2))
    ..addOval(Rect.fromCircle(center: const Offset(19, 12), radius: 2.2))),
];

List<(double, Path)> _glyph19() => [
  (1, Path()
    ..addOval(Rect.fromCircle(center: const Offset(12, 5), radius: 2.2))
    ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 2.2))
    ..addOval(Rect.fromCircle(center: const Offset(12, 19), radius: 2.2))),
];

List<(double, Path)> _glyph20() => [
  (0.4, Path()
    ..moveTo(13.2297, 8.52002)
    ..lineTo(8.17969, 12.31)
    ..lineTo(8.17969, 17.92)
    ..cubicTo(8.17969, 18.88, 9.33969, 19.36, 10.0197, 18.68)
    ..lineTo(15.1997, 13.5)
    ..cubicTo(16.0297, 12.67, 16.0297, 11.32, 15.1997, 10.49)
    ..lineTo(13.2297, 8.52002)
    ..close()),
  (1, Path()
    ..moveTo(8.17969, 6.07993)
    ..lineTo(8.17969, 12.3099)
    ..lineTo(13.2297, 8.51993)
    ..lineTo(10.0197, 5.30993)
    ..cubicTo(9.33969, 4.63993, 8.17969, 5.11993, 8.17969, 6.07993)
    ..close()),
];

List<(double, Path)> _glyph21() => [
  (0.4, Path()
    ..moveTo(10.7702, 8.52002)
    ..lineTo(15.8202, 12.31)
    ..lineTo(15.8202, 17.92)
    ..cubicTo(15.8202, 18.88, 14.6602, 19.36, 13.9802, 18.68)
    ..lineTo(8.80023, 13.51)
    ..cubicTo(7.97023, 12.68, 7.97023, 11.33, 8.80023, 10.5)
    ..lineTo(10.7702, 8.52002)
    ..close()),
  (1, Path()
    ..moveTo(15.8195, 6.07993)
    ..lineTo(15.8195, 12.3099)
    ..lineTo(10.7695, 8.51993)
    ..lineTo(13.9795, 5.30993)
    ..cubicTo(14.6595, 4.63993, 15.8195, 5.11993, 15.8195, 6.07993)
    ..close()),
];

List<(double, Path)> _glyph22() => [
  (0.4, Path()
    ..moveTo(15.4807, 13.2302)
    ..lineTo(11.6907, 8.18018)
    ..lineTo(6.08072, 8.18018)
    ..cubicTo(5.12072, 8.18018, 4.64073, 9.34018, 5.32073, 10.0202)
    ..lineTo(10.5007, 15.2002)
    ..cubicTo(11.3307, 16.0302, 12.6807, 16.0302, 13.5107, 15.2002)
    ..lineTo(15.4807, 13.2302)
    ..close()),
  (1, Path()
    ..moveTo(17.9195, 8.18018)
    ..lineTo(11.6895, 8.18018)
    ..lineTo(15.4795, 13.2302)
    ..lineTo(18.6895, 10.0202)
    ..cubicTo(19.3595, 9.34018, 18.8795, 8.18018, 17.9195, 8.18018)
    ..close()),
];

List<(double, Path)> _glyph23() => [
  (0.4, Path()
    ..moveTo(22, 7.81)
    ..lineTo(22, 16.18)
    ..cubicTo(22, 19.82, 19.83, 21.99, 16.19, 21.99)
    ..lineTo(7.81, 21.99)
    ..cubicTo(4.17, 22, 2, 19.83, 2, 16.19)
    ..lineTo(2, 7.81)
    ..cubicTo(2, 4.17, 4.17, 2, 7.81, 2)
    ..lineTo(16.18, 2)
    ..cubicTo(19.83, 2, 22, 4.17, 22, 7.81)
    ..close()),
  (1, Path()
    ..moveTo(12.5309, 5.47)
    ..lineTo(16.8209, 9.76)
    ..cubicTo(17.1109, 10.05, 17.1109, 10.53, 16.8209, 10.82)
    ..cubicTo(16.5309, 11.11, 16.0509, 11.11, 15.7609, 10.82)
    ..lineTo(12.7509, 7.81)
    ..lineTo(12.7509, 18)
    ..cubicTo(12.7509, 18.41, 12.4109, 18.75, 12.0009, 18.75)
    ..cubicTo(11.5909, 18.75, 11.2509, 18.41, 11.2509, 18)
    ..lineTo(11.2509, 7.81)
    ..lineTo(8.24094, 10.82)
    ..cubicTo(7.95094, 11.11, 7.47094, 11.11, 7.18094, 10.82)
    ..cubicTo(7.03094, 10.67, 6.96094, 10.48, 6.96094, 10.29)
    ..cubicTo(6.96094, 10.1, 7.04094, 9.9, 7.18094, 9.76)
    ..lineTo(11.4709, 5.47)
    ..cubicTo(11.6109, 5.33, 11.8009, 5.25, 12.0009, 5.25)
    ..cubicTo(12.2009, 5.25, 12.3909, 5.33, 12.5309, 5.47)
    ..close()),
];

List<(double, Path)> _glyph24() => [
  (0.4, Path()
    ..moveTo(12, 22)
    ..cubicTo(17.5228, 22, 22, 17.5228, 22, 12)
    ..cubicTo(22, 6.47715, 17.5228, 2, 12, 2)
    ..cubicTo(6.47715, 2, 2, 6.47715, 2, 12)
    ..cubicTo(2, 17.5228, 6.47715, 22, 12, 22)
    ..close()),
  (1, Path()
    ..moveTo(15.4995, 11.2499)
    ..lineTo(10.3095, 11.2499)
    ..lineTo(12.0295, 9.52994)
    ..cubicTo(12.3195, 9.23994, 12.3195, 8.75994, 12.0295, 8.46994)
    ..cubicTo(11.7395, 8.17994, 11.2595, 8.17994, 10.9695, 8.46994)
    ..lineTo(7.96945, 11.4699)
    ..cubicTo(7.67945, 11.7599, 7.67945, 12.2399, 7.96945, 12.5299)
    ..lineTo(10.9695, 15.5299)
    ..cubicTo(11.1195, 15.6799, 11.3095, 15.7499, 11.4995, 15.7499)
    ..cubicTo(11.6895, 15.7499, 11.8795, 15.6799, 12.0295, 15.5299)
    ..cubicTo(12.3195, 15.2399, 12.3195, 14.7599, 12.0295, 14.4699)
    ..lineTo(10.3095, 12.7499)
    ..lineTo(15.4995, 12.7499)
    ..cubicTo(15.9095, 12.7499, 16.2495, 12.4099, 16.2495, 11.9999)
    ..cubicTo(16.2495, 11.5899, 15.9095, 11.2499, 15.4995, 11.2499)
    ..close()),
];

List<(double, Path)> _glyph25() => [
  (0.4, Path()
    ..moveTo(12, 22)
    ..cubicTo(17.5228, 22, 22, 17.5228, 22, 12)
    ..cubicTo(22, 6.47715, 17.5228, 2, 12, 2)
    ..cubicTo(6.47715, 2, 2, 6.47715, 2, 12)
    ..cubicTo(2, 17.5228, 6.47715, 22, 12, 22)
    ..close()),
  (1, Path()
    ..moveTo(16.03, 11.4699)
    ..lineTo(13.03, 8.46994)
    ..cubicTo(12.74, 8.17994, 12.26, 8.17994, 11.97, 8.46994)
    ..cubicTo(11.68, 8.75994, 11.68, 9.23994, 11.97, 9.52994)
    ..lineTo(13.69, 11.2499)
    ..lineTo(8.5, 11.2499)
    ..cubicTo(8.09, 11.2499, 7.75, 11.5899, 7.75, 11.9999)
    ..cubicTo(7.75, 12.4099, 8.09, 12.7499, 8.5, 12.7499)
    ..lineTo(13.69, 12.7499)
    ..lineTo(11.97, 14.4699)
    ..cubicTo(11.68, 14.7599, 11.68, 15.2399, 11.97, 15.5299)
    ..cubicTo(12.12, 15.6799, 12.31, 15.7499, 12.5, 15.7499)
    ..cubicTo(12.69, 15.7499, 12.88, 15.6799, 13.03, 15.5299)
    ..lineTo(16.03, 12.5299)
    ..cubicTo(16.32, 12.2399, 16.32, 11.7599, 16.03, 11.4699)
    ..close()),
];

List<(double, Path)> _glyph26() => [
  (0.4, Path()
    ..moveTo(12, 22)
    ..cubicTo(17.5228, 22, 22, 17.5228, 22, 12)
    ..cubicTo(22, 6.47715, 17.5228, 2, 12, 2)
    ..cubicTo(6.47715, 2, 2, 6.47715, 2, 12)
    ..cubicTo(2, 17.5228, 6.47715, 22, 12, 22)
    ..close()),
  (1, Path()
    ..moveTo(15.5295, 10.9699)
    ..lineTo(12.5295, 7.96994)
    ..cubicTo(12.2395, 7.67994, 11.7595, 7.67994, 11.4695, 7.96994)
    ..lineTo(8.46945, 10.9699)
    ..cubicTo(8.17945, 11.2599, 8.17945, 11.7399, 8.46945, 12.0299)
    ..cubicTo(8.75945, 12.3199, 9.23945, 12.3199, 9.52945, 12.0299)
    ..lineTo(11.2495, 10.3099)
    ..lineTo(11.2495, 15.4999)
    ..cubicTo(11.2495, 15.9099, 11.5895, 16.2499, 11.9995, 16.2499)
    ..cubicTo(12.4095, 16.2499, 12.7495, 15.9099, 12.7495, 15.4999)
    ..lineTo(12.7495, 10.3099)
    ..lineTo(14.4695, 12.0299)
    ..cubicTo(14.6195, 12.1799, 14.8095, 12.2499, 14.9995, 12.2499)
    ..cubicTo(15.1895, 12.2499, 15.3795, 12.1799, 15.5295, 12.0299)
    ..cubicTo(15.8195, 11.7399, 15.8195, 11.2599, 15.5295, 10.9699)
    ..close()),
];

List<(double, Path)> _glyph27() => [
  (0.4, Path()
    ..moveTo(12, 22)
    ..cubicTo(17.5228, 22, 22, 17.5228, 22, 12)
    ..cubicTo(22, 6.47715, 17.5228, 2, 12, 2)
    ..cubicTo(6.47715, 2, 2, 6.47715, 2, 12)
    ..cubicTo(2, 17.5228, 6.47715, 22, 12, 22)
    ..close()),
  (1, Path()
    ..moveTo(15.5295, 11.97)
    ..cubicTo(15.2395, 11.68, 14.7595, 11.68, 14.4695, 11.97)
    ..lineTo(12.7495, 13.69)
    ..lineTo(12.7495, 8.5)
    ..cubicTo(12.7495, 8.09, 12.4095, 7.75, 11.9995, 7.75)
    ..cubicTo(11.5895, 7.75, 11.2495, 8.09, 11.2495, 8.5)
    ..lineTo(11.2495, 13.69)
    ..lineTo(9.52945, 11.97)
    ..cubicTo(9.23945, 11.68, 8.75945, 11.68, 8.46945, 11.97)
    ..cubicTo(8.17945, 12.26, 8.17945, 12.74, 8.46945, 13.03)
    ..lineTo(11.4695, 16.03)
    ..cubicTo(11.6195, 16.18, 11.8095, 16.25, 11.9995, 16.25)
    ..cubicTo(12.1895, 16.25, 12.3795, 16.18, 12.5295, 16.03)
    ..lineTo(15.5295, 13.03)
    ..cubicTo(15.8195, 12.74, 15.8195, 12.26, 15.5295, 11.97)
    ..close()),
];

List<(double, Path)> _glyph28() => [
  (0.4, Path()
    ..moveTo(12, 22)
    ..cubicTo(17.5228, 22, 22, 17.5228, 22, 12)
    ..cubicTo(22, 6.47715, 17.5228, 2, 12, 2)
    ..cubicTo(6.47715, 2, 2, 6.47715, 2, 12)
    ..cubicTo(2, 17.5228, 6.47715, 22, 12, 22)
    ..close()),
  (1, Path()
    ..moveTo(13.0594, 12.0001)
    ..lineTo(15.3594, 9.70011)
    ..cubicTo(15.6494, 9.41011, 15.6494, 8.93011, 15.3594, 8.64011)
    ..cubicTo(15.0694, 8.35011, 14.5894, 8.35011, 14.2994, 8.64011)
    ..lineTo(11.9994, 10.9401)
    ..lineTo(9.69937, 8.64011)
    ..cubicTo(9.40937, 8.35011, 8.92937, 8.35011, 8.63938, 8.64011)
    ..cubicTo(8.34938, 8.93011, 8.34938, 9.41011, 8.63938, 9.70011)
    ..lineTo(10.9394, 12.0001)
    ..lineTo(8.63938, 14.3001)
    ..cubicTo(8.34938, 14.5901, 8.34938, 15.0701, 8.63938, 15.3601)
    ..cubicTo(8.78938, 15.5101, 8.97937, 15.5801, 9.16937, 15.5801)
    ..cubicTo(9.35937, 15.5801, 9.54937, 15.5101, 9.69937, 15.3601)
    ..lineTo(11.9994, 13.0601)
    ..lineTo(14.2994, 15.3601)
    ..cubicTo(14.4494, 15.5101, 14.6394, 15.5801, 14.8294, 15.5801)
    ..cubicTo(15.0194, 15.5801, 15.2094, 15.5101, 15.3594, 15.3601)
    ..cubicTo(15.6494, 15.0701, 15.6494, 14.5901, 15.3594, 14.3001)
    ..lineTo(13.0594, 12.0001)
    ..close()),
];

// The upstream 'Check' asset depicts a split panel, not a selection tick.
// Use an original rounded tick for the semantic confirmation role.
List<(double, Path)> _glyph29() => [
  (1, Path()
    ..moveTo(3.5, 11.9)
    ..quadraticBezierTo(4.6, 10.8, 5.7, 11.9)
    ..lineTo(9.4, 15.6)
    ..lineTo(18.3, 6.7)
    ..quadraticBezierTo(19.4, 5.6, 20.5, 6.7)
    ..quadraticBezierTo(21.6, 7.8, 20.5, 8.9)
    ..lineTo(10.5, 18.9)
    ..quadraticBezierTo(9.4, 20, 8.3, 18.9)
    ..lineTo(3.5, 14.1)
    ..quadraticBezierTo(2.4, 13, 3.5, 11.9)
    ..close()),
];

List<(double, Path)> _glyph30() => [
  (0.4, Path()
    ..moveTo(12, 22)
    ..cubicTo(17.5228, 22, 22, 17.5228, 22, 12)
    ..cubicTo(22, 6.47715, 17.5228, 2, 12, 2)
    ..cubicTo(6.47715, 2, 2, 6.47715, 2, 12)
    ..cubicTo(2, 17.5228, 6.47715, 22, 12, 22)
    ..close()),
  (1, Path()
    ..moveTo(10.5795, 15.5801)
    ..cubicTo(10.3795, 15.5801, 10.1895, 15.5001, 10.0495, 15.3601)
    ..lineTo(7.21945, 12.5301)
    ..cubicTo(6.92945, 12.2401, 6.92945, 11.7601, 7.21945, 11.4701)
    ..cubicTo(7.50945, 11.1801, 7.98945, 11.1801, 8.27945, 11.4701)
    ..lineTo(10.5795, 13.7701)
    ..lineTo(15.7195, 8.6301)
    ..cubicTo(16.0095, 8.3401, 16.4895, 8.3401, 16.7795, 8.6301)
    ..cubicTo(17.0695, 8.9201, 17.0695, 9.4001, 16.7795, 9.6901)
    ..lineTo(11.1095, 15.3601)
    ..cubicTo(10.9695, 15.5001, 10.7795, 15.5801, 10.5795, 15.5801)
    ..close()),
];

List<(double, Path)> _glyph31() => [
  (0.4, Path()
    ..moveTo(16.19, 2)
    ..lineTo(7.81, 2)
    ..cubicTo(4.17, 2, 2, 4.17, 2, 7.81)
    ..lineTo(2, 16.18)
    ..cubicTo(2, 19.83, 4.17, 22, 7.81, 22)
    ..lineTo(16.18, 22)
    ..cubicTo(19.82, 22, 21.99, 19.83, 21.99, 16.19)
    ..lineTo(21.99, 7.81)
    ..cubicTo(22, 4.17, 19.83, 2, 16.19, 2)
    ..close()),
  (1, Path()
    ..moveTo(18, 11.25)
    ..lineTo(12.75, 11.25)
    ..lineTo(12.75, 6)
    ..cubicTo(12.75, 5.59, 12.41, 5.25, 12, 5.25)
    ..cubicTo(11.59, 5.25, 11.25, 5.59, 11.25, 6)
    ..lineTo(11.25, 11.25)
    ..lineTo(6, 11.25)
    ..cubicTo(5.59, 11.25, 5.25, 11.59, 5.25, 12)
    ..cubicTo(5.25, 12.41, 5.59, 12.75, 6, 12.75)
    ..lineTo(11.25, 12.75)
    ..lineTo(11.25, 18)
    ..cubicTo(11.25, 18.41, 11.59, 18.75, 12, 18.75)
    ..cubicTo(12.41, 18.75, 12.75, 18.41, 12.75, 18)
    ..lineTo(12.75, 12.75)
    ..lineTo(18, 12.75)
    ..cubicTo(18.41, 12.75, 18.75, 12.41, 18.75, 12)
    ..cubicTo(18.75, 11.59, 18.41, 11.25, 18, 11.25)
    ..close()),
];

List<(double, Path)> _glyph32() => [
  (0.4, Path()
    ..moveTo(16.19, 2)
    ..lineTo(7.81, 2)
    ..cubicTo(4.17, 2, 2, 4.17, 2, 7.81)
    ..lineTo(2, 16.18)
    ..cubicTo(2, 19.83, 4.17, 22, 7.81, 22)
    ..lineTo(16.18, 22)
    ..cubicTo(19.82, 22, 21.99, 19.83, 21.99, 16.19)
    ..lineTo(21.99, 7.81)
    ..cubicTo(22, 4.17, 19.83, 2, 16.19, 2)
    ..close()),
  (1, Path()
    ..moveTo(18, 12.75)
    ..lineTo(6, 12.75)
    ..cubicTo(5.59, 12.75, 5.25, 12.41, 5.25, 12)
    ..cubicTo(5.25, 11.59, 5.59, 11.25, 6, 11.25)
    ..lineTo(18, 11.25)
    ..cubicTo(18.41, 11.25, 18.75, 11.59, 18.75, 12)
    ..cubicTo(18.75, 12.41, 18.41, 12.75, 18, 12.75)
    ..close()),
];

List<(double, Path)> _glyph33() => [
  (1, Path()
    ..moveTo(21.0697, 5.23)
    ..cubicTo(19.4597, 5.07, 17.8497, 4.95, 16.2297, 4.86)
    ..lineTo(16.2297, 4.85)
    ..lineTo(16.0097, 3.55)
    ..cubicTo(15.8597, 2.63, 15.6397, 1.25, 13.2997, 1.25)
    ..lineTo(10.6797, 1.25)
    ..cubicTo(8.34967, 1.25, 8.12967, 2.57, 7.96967, 3.54)
    ..lineTo(7.75967, 4.82)
    ..cubicTo(6.82967, 4.88, 5.89967, 4.94, 4.96967, 5.03)
    ..lineTo(2.92967, 5.23)
    ..cubicTo(2.50967, 5.27, 2.20967, 5.64, 2.24967, 6.05)
    ..cubicTo(2.28967, 6.46, 2.64967, 6.76, 3.06967, 6.72)
    ..lineTo(5.10967, 6.52)
    ..cubicTo(10.3497, 6, 15.6297, 6.2, 20.9297, 6.73)
    ..cubicTo(20.9597, 6.73, 20.9797, 6.73, 21.0097, 6.73)
    ..cubicTo(21.3897, 6.73, 21.7197, 6.44, 21.7597, 6.05)
    ..cubicTo(21.7897, 5.64, 21.4897, 5.27, 21.0697, 5.23)
    ..close()),
  (0.4, Path()
    ..moveTo(19.2297, 8.14)
    ..cubicTo(18.9897, 7.89, 18.6597, 7.75, 18.3197, 7.75)
    ..lineTo(5.67975, 7.75)
    ..cubicTo(5.33975, 7.75, 4.99975, 7.89, 4.76975, 8.14)
    ..cubicTo(4.53975, 8.39, 4.40975, 8.73, 4.42975, 9.08)
    ..lineTo(5.04975, 19.34)
    ..cubicTo(5.15975, 20.86, 5.29975, 22.76, 8.78975, 22.76)
    ..lineTo(15.2097, 22.76)
    ..cubicTo(18.6997, 22.76, 18.8398, 20.87, 18.9497, 19.34)
    ..lineTo(19.5697, 9.09)
    ..cubicTo(19.5897, 8.73, 19.4597, 8.39, 19.2297, 8.14)
    ..close()),
  (1, Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(9.58008, 17)
    ..cubicTo(9.58008, 16.5858, 9.91586, 16.25, 10.3301, 16.25)
    ..lineTo(13.6601, 16.25)
    ..cubicTo(14.0743, 16.25, 14.4101, 16.5858, 14.4101, 17)
    ..cubicTo(14.4101, 17.4142, 14.0743, 17.75, 13.6601, 17.75)
    ..lineTo(10.3301, 17.75)
    ..cubicTo(9.91586, 17.75, 9.58008, 17.4142, 9.58008, 17)
    ..close()),
  (1, Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(8.75, 13)
    ..cubicTo(8.75, 12.5858, 9.08579, 12.25, 9.5, 12.25)
    ..lineTo(14.5, 12.25)
    ..cubicTo(14.9142, 12.25, 15.25, 12.5858, 15.25, 13)
    ..cubicTo(15.25, 13.4142, 14.9142, 13.75, 14.5, 13.75)
    ..lineTo(9.5, 13.75)
    ..cubicTo(9.08579, 13.75, 8.75, 13.4142, 8.75, 13)
    ..close()),
];

List<(double, Path)> _glyph34() => [
  (0.4, Path()
    ..moveTo(15.48, 3)
    ..lineTo(7.52, 3)
    ..cubicTo(4.07, 3, 2, 5.06, 2, 8.52)
    ..lineTo(2, 16.47)
    ..cubicTo(2, 19.94, 4.07, 22, 7.52, 22)
    ..lineTo(15.47, 22)
    ..cubicTo(18.93, 22, 20.99, 19.94, 20.99, 16.48)
    ..lineTo(20.99, 8.52)
    ..cubicTo(21, 5.06, 18.93, 3, 15.48, 3)
    ..close()),
  (1, Path()
    ..moveTo(21.0195, 2.97979)
    ..cubicTo(19.2295, 1.17979, 17.4795, 1.13979, 15.6395, 2.97979)
    ..lineTo(14.5095, 4.09979)
    ..cubicTo(14.4095, 4.19979, 14.3795, 4.33979, 14.4195, 4.46979)
    ..cubicTo(15.1195, 6.91979, 17.0795, 8.87979, 19.5295, 9.57979)
    ..cubicTo(19.5595, 9.58979, 19.6095, 9.58979, 19.6395, 9.58979)
    ..cubicTo(19.7395, 9.58979, 19.8395, 9.54979, 19.9095, 9.47979)
    ..lineTo(21.0195, 8.35979)
    ..cubicTo(21.9295, 7.44979, 22.3795, 6.57979, 22.3795, 5.68979)
    ..cubicTo(22.3795, 4.78979, 21.9295, 3.89979, 21.0195, 2.97979)
    ..close()),
  (1, Path()
    ..moveTo(17.8591, 10.4198)
    ..cubicTo(17.5891, 10.2898, 17.3291, 10.1598, 17.0891, 10.0098)
    ..cubicTo(16.8891, 9.88984, 16.6891, 9.75984, 16.4991, 9.61984)
    ..cubicTo(16.3391, 9.51984, 16.1591, 9.36984, 15.9791, 9.21984)
    ..cubicTo(15.9591, 9.20984, 15.8991, 9.15984, 15.8191, 9.07984)
    ..cubicTo(15.5091, 8.82984, 15.1791, 8.48984, 14.8691, 8.11984)
    ..cubicTo(14.8491, 8.09984, 14.7891, 8.03984, 14.7391, 7.94984)
    ..cubicTo(14.6391, 7.83984, 14.4891, 7.64984, 14.3591, 7.43984)
    ..cubicTo(14.2491, 7.29984, 14.1191, 7.09984, 13.9991, 6.88984)
    ..cubicTo(13.8491, 6.63984, 13.7191, 6.38984, 13.5991, 6.12984)
    ..cubicTo(13.4691, 5.84984, 13.3691, 5.58984, 13.2791, 5.33984)
    ..lineTo(7.89912, 10.7198)
    ..cubicTo(7.54912, 11.0698, 7.20912, 11.7298, 7.13912, 12.2198)
    ..lineTo(6.70912, 15.1998)
    ..cubicTo(6.61912, 15.8298, 6.78912, 16.4198, 7.17912, 16.8098)
    ..cubicTo(7.50912, 17.1398, 7.95912, 17.3098, 8.45912, 17.3098)
    ..cubicTo(8.56912, 17.3098, 8.67912, 17.2998, 8.78912, 17.2898)
    ..lineTo(11.7591, 16.8698)
    ..cubicTo(12.2491, 16.7998, 12.9091, 16.4698, 13.2591, 16.1098)
    ..lineTo(18.6391, 10.7298)
    ..cubicTo(18.3891, 10.6498, 18.1391, 10.5398, 17.8591, 10.4198)
    ..close()),
];

List<(double, Path)> _glyph35() => [
  (1, Path()
    ..moveTo(22, 11.0699)
    ..lineTo(22, 16.6499)
    ..cubicTo(22, 19.5999, 19.6, 21.9999, 16.65, 21.9999)
    ..lineTo(7.35, 21.9999)
    ..cubicTo(4.4, 21.9999, 2, 19.5999, 2, 16.6499)
    ..lineTo(2, 9.43994)
    ..lineTo(21.74, 9.43994)
    ..cubicTo(21.89, 9.88994, 21.97, 10.3499, 21.99, 10.8399)
    ..cubicTo(22, 10.9099, 22, 10.9999, 22, 11.0699)
    ..close()),
  (0.4, Path()
    ..moveTo(21.74, 9.44)
    ..lineTo(2, 9.44)
    ..lineTo(2, 6.42)
    ..cubicTo(2, 3.98, 3.98, 2, 6.42, 2)
    ..lineTo(8.75, 2)
    ..cubicTo(10.38, 2, 10.89, 2.53, 11.54, 3.4)
    ..lineTo(12.94, 5.26)
    ..cubicTo(13.25, 5.67, 13.29, 5.73, 13.87, 5.73)
    ..lineTo(16.66, 5.73)
    ..cubicTo(19.03, 5.72, 21.05, 7.28, 21.74, 9.44)
    ..close()),
];

List<(double, Path)> _glyph36() => [
  (0.4, Path()
    ..moveTo(19.2605, 2.8702)
    ..lineTo(14.8405, 1.4002)
    ..cubicTo(13.9205, 1.0902, 12.9905, 1.2002, 12.3105, 1.7002)
    ..cubicTo(11.6205, 2.2002, 11.2305, 3.0402, 11.2305, 4.0102)
    ..lineTo(11.2305, 7.7802)
    ..lineTo(18.1105, 10.0702)
    ..cubicTo(18.4505, 10.1902, 18.8005, 10.2402, 19.1305, 10.2402)
    ..cubicTo(19.6905, 10.2402, 20.2105, 10.0802, 20.6405, 9.7702)
    ..cubicTo(21.3305, 9.2702, 21.7205, 8.4302, 21.7205, 7.4602)
    ..lineTo(21.7205, 6.2802)
    ..cubicTo(21.7205, 4.8502, 20.6205, 3.3202, 19.2605, 2.8702)
    ..close()),
  (1, Path()
    ..moveTo(12.7207, 8.27002)
    ..lineTo(12.7207, 18)
    ..cubicTo(12.7207, 20.62, 10.5907, 22.75, 7.9707, 22.75)
    ..cubicTo(5.3507, 22.75, 3.2207, 20.62, 3.2207, 18)
    ..cubicTo(3.2207, 15.38, 5.3507, 13.25, 7.9707, 13.25)
    ..cubicTo(9.2307, 13.25, 10.3707, 13.75, 11.2207, 14.55)
    ..lineTo(11.2207, 7.77002)
    ..lineTo(12.7207, 8.27002)
    ..close()),
];

List<(double, Path)> _glyph37() => [
  (0.4, Path()
    ..moveTo(16.1898, 2)
    ..lineTo(7.81976, 2)
    ..cubicTo(4.17976, 2, 2.00977, 4.17, 2.00977, 7.81)
    ..lineTo(2.00977, 16.18)
    ..cubicTo(2.00977, 19.82, 4.17976, 21.99, 7.81976, 21.99)
    ..lineTo(16.1898, 21.99)
    ..cubicTo(19.8298, 21.99, 21.9998, 19.82, 21.9998, 16.18)
    ..lineTo(21.9998, 7.81)
    ..cubicTo(21.9998, 4.17, 19.8298, 2, 16.1898, 2)
    ..close()),
  (1, Path()
    ..moveTo(16.1407, 6.7099)
    ..cubicTo(15.8007, 6.4499, 15.2007, 6.1999, 14.2407, 6.4599)
    ..lineTo(11.2507, 7.27991)
    ..cubicTo(10.3207, 7.52991, 9.71075, 8.31986, 9.71075, 9.28986)
    ..lineTo(9.71075, 11.0399)
    ..lineTo(9.71075, 13.0699)
    ..cubicTo(9.50075, 13.0099, 9.29073, 12.9698, 9.06073, 12.9698)
    ..cubicTo(7.77073, 12.9698, 6.7207, 14.0199, 6.7207, 15.3099)
    ..cubicTo(6.7207, 16.5999, 7.77073, 17.6499, 9.06073, 17.6499)
    ..cubicTo(10.3407, 17.6499, 11.3808, 16.6099, 11.4008, 15.3399)
    ..cubicTo(11.4008, 15.3299, 11.4107, 15.3199, 11.4107, 15.3099)
    ..lineTo(11.4107, 11.6899)
    ..lineTo(15.1907, 10.6599)
    ..lineTo(15.1907, 12.0799)
    ..cubicTo(14.9807, 12.0199, 14.7707, 11.9799, 14.5407, 11.9799)
    ..cubicTo(13.2507, 11.9799, 12.2007, 13.0299, 12.2007, 14.3199)
    ..cubicTo(12.2007, 15.6099, 13.2507, 16.6599, 14.5407, 16.6599)
    ..cubicTo(15.8307, 16.6599, 16.8807, 15.6099, 16.8807, 14.3199)
    ..lineTo(16.8807, 9.55988)
    ..lineTo(16.8807, 8.48987)
    ..cubicTo(16.8807, 7.48987, 16.4707, 6.9699, 16.1407, 6.7099)
    ..close()
    ..moveTo(9.06073, 15.9599)
    ..cubicTo(8.70073, 15.9599, 8.41071, 15.6699, 8.41071, 15.3099)
    ..cubicTo(8.41071, 14.9499, 8.70073, 14.6599, 9.06073, 14.6599)
    ..cubicTo(9.42073, 14.6599, 9.71075, 14.9499, 9.71075, 15.3099)
    ..cubicTo(9.71075, 15.6699, 9.42073, 15.9599, 9.06073, 15.9599)
    ..close()
    ..moveTo(14.5407, 14.9599)
    ..cubicTo(14.1807, 14.9599, 13.8907, 14.6699, 13.8907, 14.3099)
    ..cubicTo(13.8907, 13.9499, 14.1807, 13.6599, 14.5407, 13.6599)
    ..cubicTo(14.9007, 13.6599, 15.1907, 13.9499, 15.1907, 14.3099)
    ..cubicTo(15.1807, 14.6699, 14.8907, 14.9599, 14.5407, 14.9599)
    ..close()),
];

List<(double, Path)> _glyph38() => [
  (0.4, Path()
    ..moveTo(2.74982, 18.65)
    ..cubicTo(2.33982, 18.65, 1.99982, 18.31, 1.99982, 17.9)
    ..lineTo(1.99982, 12.2)
    ..cubicTo(1.94982, 9.49005, 2.95982, 6.93005, 4.83982, 5.01005)
    ..cubicTo(6.71982, 3.10005, 9.23982, 2.05005, 11.9498, 2.05005)
    ..cubicTo(17.4898, 2.05005, 21.9998, 6.56005, 21.9998, 12.1)
    ..lineTo(21.9998, 17.8)
    ..cubicTo(21.9998, 18.21, 21.6598, 18.55, 21.2498, 18.55)
    ..cubicTo(20.8398, 18.55, 20.4998, 18.21, 20.4998, 17.8)
    ..lineTo(20.4998, 12.1)
    ..cubicTo(20.4998, 7.39005, 16.6698, 3.55005, 11.9498, 3.55005)
    ..cubicTo(9.63982, 3.55005, 7.49982, 4.44005, 5.90982, 6.06005)
    ..cubicTo(4.30982, 7.69005, 3.45982, 9.86005, 3.49982, 12.18)
    ..lineTo(3.49982, 17.89)
    ..cubicTo(3.49982, 18.31, 3.16982, 18.65, 2.74982, 18.65)
    ..close()),
  (1, Path()
    ..moveTo(5.94, 12.45)
    ..lineTo(5.81, 12.45)
    ..cubicTo(3.71, 12.45, 2, 14.16, 2, 16.26)
    ..lineTo(2, 18.14)
    ..cubicTo(2, 20.24, 3.71, 21.95, 5.81, 21.95)
    ..lineTo(5.94, 21.95)
    ..cubicTo(8.04, 21.95, 9.75, 20.24, 9.75, 18.14)
    ..lineTo(9.75, 16.26)
    ..cubicTo(9.75, 14.16, 8.04, 12.45, 5.94, 12.45)
    ..close()),
  (1, Path()
    ..moveTo(18.19, 12.45)
    ..lineTo(18.06, 12.45)
    ..cubicTo(15.96, 12.45, 14.25, 14.16, 14.25, 16.26)
    ..lineTo(14.25, 18.14)
    ..cubicTo(14.25, 20.24, 15.96, 21.95, 18.06, 21.95)
    ..lineTo(18.19, 21.95)
    ..cubicTo(20.29, 21.95, 22, 20.24, 22, 18.14)
    ..lineTo(22, 16.26)
    ..cubicTo(22, 14.16, 20.29, 12.45, 18.19, 12.45)
    ..close()),
];

List<(double, Path)> _glyph39() => [
  (1, Path()
    ..moveTo(20.4798, 10.6901)
    ..lineTo(2.00977, 15.7201)
    ..cubicTo(2.11977, 14.1301, 3.10977, 12.4601, 5.10977, 11.9701)
    ..cubicTo(4.51977, 9.6401, 5.01977, 7.4501, 6.53977, 5.8601)
    ..cubicTo(8.26977, 4.0501, 11.0298, 3.3301, 13.4098, 4.0701)
    ..cubicTo(15.5998, 4.7401, 17.1398, 6.5401, 17.6898, 9.0401)
    ..cubicTo(18.7798, 9.2901, 19.7498, 9.8601, 20.4798, 10.6901)
    ..close()),
  (0.4, Path()
    ..moveTo(20.17, 18.7399)
    ..cubicTo(19.13, 19.6899, 17.77, 20.2199, 16.35, 20.2199)
    ..lineTo(5.97, 20.2199)
    ..cubicTo(3.23, 20.0199, 2, 17.9099, 2, 16.0299)
    ..cubicTo(2, 15.9299, 2, 15.8299, 2.01, 15.7199)
    ..lineTo(20.48, 10.6899)
    ..cubicTo(21.05, 11.2999, 21.48, 12.0499, 21.74, 12.9099)
    ..cubicTo(22.4, 15.0799, 21.8, 17.3099, 20.17, 18.7399)
    ..close()),
];

List<(double, Path)> _glyph40() => [
  (0.4, Path()
    ..moveTo(20.5, 10.19)
    ..lineTo(17.61, 10.19)
    ..cubicTo(15.24, 10.19, 13.31, 8.26, 13.31, 5.89)
    ..lineTo(13.31, 3)
    ..cubicTo(13.31, 2.45, 12.86, 2, 12.31, 2)
    ..lineTo(8.07, 2)
    ..cubicTo(4.99, 2, 2.5, 4.00001, 2.5, 7.57001)
    ..lineTo(2.5, 16.43)
    ..cubicTo(2.5, 20, 4.99, 22, 8.07, 22)
    ..lineTo(15.93, 22)
    ..cubicTo(19.01, 22, 21.5, 20, 21.5, 16.43)
    ..lineTo(21.5, 11.19)
    ..cubicTo(21.5, 10.64, 21.05, 10.19, 20.5, 10.19)
    ..close()),
  (1, Path()
    ..moveTo(15.7997, 2.21)
    ..cubicTo(15.3897, 1.8, 14.6797, 2.07998, 14.6797, 2.64998)
    ..lineTo(14.6797, 6.13999)
    ..cubicTo(14.6797, 7.59999, 15.9197, 8.80999, 17.4297, 8.80999)
    ..cubicTo(18.3797, 8.81999, 19.6997, 8.82, 20.8297, 8.82)
    ..cubicTo(21.3997, 8.82, 21.6997, 8.14999, 21.2997, 7.74999)
    ..cubicTo(19.8597, 6.29999, 17.2797, 3.69, 15.7997, 2.21)
    ..close()),
  (1, Path()
    ..moveTo(14.7605, 19.2598)
    ..cubicTo(12.4105, 19.4298, 12.4105, 22.8298, 14.7605, 22.9998)
    ..lineTo(20.3205, 22.9998)
    ..cubicTo(20.9905, 22.9998, 21.6505, 22.7498, 22.1405, 22.2998)
    ..cubicTo(23.7905, 20.8598, 22.9105, 17.9798, 20.7405, 17.7098)
    ..cubicTo(19.9605, 13.0198, 13.1805, 14.7998, 14.7805, 19.2698)),
];

List<(double, Path)> _glyph41() => [
  (0.4, Path()
    ..moveTo(14.55, 22.42)
    ..cubicTo(14.22, 22.42, 13.91, 22.2, 13.82, 21.86)
    ..cubicTo(13.72, 21.46, 13.95, 21.05, 14.35, 20.94)
    ..cubicTo(18.41, 19.87, 21.24, 16.19, 21.24, 11.99)
    ..cubicTo(21.24, 6.89, 17.09, 2.74, 11.99, 2.74)
    ..cubicTo(7.66, 2.74, 4.82, 5.27, 3.49, 6.8)
    ..lineTo(6.43, 6.8)
    ..cubicTo(6.84, 6.8, 7.18, 7.14, 7.18, 7.55)
    ..cubicTo(7.18, 7.96, 6.86, 8.31, 6.44, 8.31)
    ..lineTo(2.01, 8.31)
    ..cubicTo(1.94, 8.31, 1.87, 8.3, 1.8, 8.28)
    ..cubicTo(1.71, 8.25, 1.63, 8.21, 1.56, 8.16)
    ..cubicTo(1.47, 8.1, 1.4, 8.02, 1.35, 7.93)
    ..cubicTo(1.3, 7.83, 1.26, 7.73, 1.25, 7.62)
    ..cubicTo(1.25, 7.59, 1.25, 7.57, 1.25, 7.54)
    ..lineTo(1.25, 3)
    ..cubicTo(1.25, 2.59, 1.59, 2.25, 2, 2.25)
    ..cubicTo(2.41, 2.25, 2.75, 2.59, 2.75, 3)
    ..lineTo(2.75, 5.39)
    ..cubicTo(4.38, 3.64, 7.45, 1.25, 12, 1.25)
    ..cubicTo(17.93, 1.25, 22.75, 6.07, 22.75, 12)
    ..cubicTo(22.75, 16.88, 19.46, 21.16, 14.74, 22.4)
    ..cubicTo(14.68, 22.41, 14.61, 22.42, 14.55, 22.42)
    ..close()),
  (1, Path()
    ..moveTo(11.29, 22.73)
    ..cubicTo(11.27, 22.73, 11.24, 22.73, 11.22, 22.72)
    ..cubicTo(10.15, 22.65, 9.1, 22.41, 8.1, 22.02)
    ..cubicTo(7.81, 21.91, 7.62, 21.62, 7.62, 21.31)
    ..cubicTo(7.62, 21.22, 7.64, 21.13, 7.67, 21.05)
    ..cubicTo(7.82, 20.67, 8.26, 20.47, 8.64, 20.62)
    ..cubicTo(9.5, 20.96, 10.41, 21.16, 11.33, 21.23)
    ..lineTo(11.34, 21.23)
    ..cubicTo(11.74, 21.25, 12.04, 21.59, 12.04, 21.99)
    ..cubicTo(12.04, 22, 12.04, 22.02, 12.04, 22.03)
    ..cubicTo(12.01, 22.42, 11.68, 22.73, 11.29, 22.73)
    ..close()
    ..moveTo(5.78, 20.58)
    ..cubicTo(5.61, 20.58, 5.45, 20.53, 5.31, 20.42)
    ..cubicTo(4.47, 19.75, 3.74, 18.96, 3.13, 18.07)
    ..cubicTo(3.04, 17.94, 2.99, 17.8, 2.99, 17.65)
    ..cubicTo(2.99, 17.4, 3.11, 17.17, 3.32, 17.03)
    ..cubicTo(3.65, 16.8, 4.14, 16.89, 4.36, 17.22)
    ..cubicTo(4.89, 17.99, 5.52, 18.67, 6.25, 19.24)
    ..cubicTo(6.42, 19.38, 6.53, 19.59, 6.53, 19.82)
    ..cubicTo(6.53, 19.99, 6.48, 20.16, 6.37, 20.3)
    ..cubicTo(6.23, 20.48, 6.01, 20.58, 5.78, 20.58)
    ..close()
    ..moveTo(2.44, 15.7)
    ..cubicTo(2.11, 15.7, 1.82, 15.49, 1.73, 15.18)
    ..cubicTo(1.41, 14.15, 1.25, 13.08, 1.25, 12)
    ..cubicTo(1.25, 11.59, 1.59, 11.25, 2, 11.25)
    ..cubicTo(2.41, 11.25, 2.75, 11.59, 2.75, 12)
    ..cubicTo(2.75, 12.93, 2.89, 13.85, 3.16, 14.73)
    ..cubicTo(3.18, 14.8, 3.19, 14.88, 3.19, 14.96)
    ..cubicTo(3.19, 15.29, 2.98, 15.57, 2.67, 15.67)
    ..cubicTo(2.59, 15.69, 2.52, 15.7, 2.44, 15.7)
    ..close()),
  (0.4, Path()
    ..moveTo(12, 16)
    ..cubicTo(14.2091, 16, 16, 14.2091, 16, 12)
    ..cubicTo(16, 9.79086, 14.2091, 8, 12, 8)
    ..cubicTo(9.79086, 8, 8, 9.79086, 8, 12)
    ..cubicTo(8, 14.2091, 9.79086, 16, 12, 16)
    ..close()),
];

List<(double, Path)> _glyph42() => [
  (1, Path()
    ..moveTo(7.24, 2)
    ..lineTo(5.34, 2)
    ..cubicTo(3.15, 2, 2, 3.15, 2, 5.33)
    ..lineTo(2, 7.23)
    ..cubicTo(2, 9.41, 3.15, 10.56, 5.33, 10.56)
    ..lineTo(7.23, 10.56)
    ..cubicTo(9.41, 10.56, 10.56, 9.41, 10.56, 7.23)
    ..lineTo(10.56, 5.33)
    ..cubicTo(10.57, 3.15, 9.42, 2, 7.24, 2)
    ..close()),
  (0.4, Path()
    ..moveTo(18.6695, 2)
    ..lineTo(16.7695, 2)
    ..cubicTo(14.5895, 2, 13.4395, 3.15, 13.4395, 5.33)
    ..lineTo(13.4395, 7.23)
    ..cubicTo(13.4395, 9.41, 14.5895, 10.56, 16.7695, 10.56)
    ..lineTo(18.6695, 10.56)
    ..cubicTo(20.8495, 10.56, 21.9995, 9.41, 21.9995, 7.23)
    ..lineTo(21.9995, 5.33)
    ..cubicTo(21.9995, 3.15, 20.8495, 2, 18.6695, 2)
    ..close()),
  (1, Path()
    ..moveTo(18.6695, 13.4302)
    ..lineTo(16.7695, 13.4302)
    ..cubicTo(14.5895, 13.4302, 13.4395, 14.5802, 13.4395, 16.7602)
    ..lineTo(13.4395, 18.6602)
    ..cubicTo(13.4395, 20.8402, 14.5895, 21.9902, 16.7695, 21.9902)
    ..lineTo(18.6695, 21.9902)
    ..cubicTo(20.8495, 21.9902, 21.9995, 20.8402, 21.9995, 18.6602)
    ..lineTo(21.9995, 16.7602)
    ..cubicTo(21.9995, 14.5802, 20.8495, 13.4302, 18.6695, 13.4302)
    ..close()),
  (0.4, Path()
    ..moveTo(7.24, 13.4302)
    ..lineTo(5.34, 13.4302)
    ..cubicTo(3.15, 13.4302, 2, 14.5802, 2, 16.7602)
    ..lineTo(2, 18.6602)
    ..cubicTo(2, 20.8502, 3.15, 22.0002, 5.33, 22.0002)
    ..lineTo(7.23, 22.0002)
    ..cubicTo(9.41, 22.0002, 10.56, 20.8502, 10.56, 18.6702)
    ..lineTo(10.56, 16.7702)
    ..cubicTo(10.57, 14.5802, 9.42, 13.4302, 7.24, 13.4302)
    ..close()),
];

List<(double, Path)> _glyph43() => [
  (0.4, Path()
    ..moveTo(21.9897, 6.01996)
    ..cubicTo(22.0097, 6.25996, 21.9897, 6.50995, 21.9297, 6.75995)
    ..lineTo(18.5597, 20.2899)
    ..cubicTo(18.3197, 21.2999, 17.4198, 21.9999, 16.3798, 21.9999)
    ..lineTo(3.23974, 21.9999)
    ..cubicTo(1.72974, 21.9999, 0.659755, 20.5199, 1.09976, 19.0699)
    ..lineTo(5.30975, 5.53992)
    ..cubicTo(5.59975, 4.59992, 6.46976, 3.95996, 7.44976, 3.95996)
    ..lineTo(19.7498, 3.95996)
    ..cubicTo(20.7097, 3.95996, 21.4898, 4.52996, 21.8198, 5.32996)
    ..cubicTo(21.9198, 5.53996, 21.9697, 5.77996, 21.9897, 6.01996)
    ..close()),
  (1, Path()
    ..moveTo(22.9908, 19.62)
    ..cubicTo(23.0908, 20.91, 22.0709, 22, 20.7809, 22)
    ..lineTo(16.3809, 22)
    ..cubicTo(17.4209, 22, 18.3209, 21.3, 18.5609, 20.29)
    ..lineTo(21.9308, 6.76001)
    ..cubicTo(21.9908, 6.51001, 22.0108, 6.26002, 21.9908, 6.02002)
    ..lineTo(22.0009, 6)
    ..lineTo(22.9908, 19.62)
    ..close()),
  (1, Path()
    ..moveTo(9.67977, 7.12989)
    ..cubicTo(9.61977, 7.12989, 9.55977, 7.11987, 9.49977, 7.10987)
    ..cubicTo(9.09977, 7.00987, 8.84979, 6.6099, 8.94979, 6.1999)
    ..lineTo(9.98976, 1.87989)
    ..cubicTo(10.0898, 1.47989, 10.4898, 1.2399, 10.8998, 1.3299)
    ..cubicTo(11.2998, 1.4299, 11.5498, 1.82987, 11.4498, 2.23987)
    ..lineTo(10.4098, 6.55988)
    ..cubicTo(10.3298, 6.89988, 10.0198, 7.12989, 9.67977, 7.12989)
    ..close()),
  (1, Path()
    ..moveTo(16.3795, 7.1398)
    ..cubicTo(16.3295, 7.1398, 16.2694, 7.13978, 16.2194, 7.11978)
    ..cubicTo(15.8194, 7.02978, 15.5595, 6.62977, 15.6395, 6.22977)
    ..lineTo(16.5794, 1.8898)
    ..cubicTo(16.6694, 1.4798, 17.0694, 1.22978, 17.4694, 1.30978)
    ..cubicTo(17.8694, 1.39978, 18.1294, 1.7998, 18.0494, 2.1998)
    ..lineTo(17.1094, 6.53976)
    ..cubicTo(17.0394, 6.89977, 16.7295, 7.1398, 16.3795, 7.1398)
    ..close()),
  (1, Path()
    ..moveTo(15.6992, 12.75)
    ..lineTo(7.69922, 12.75)
    ..cubicTo(7.28922, 12.75, 6.94922, 12.41, 6.94922, 12)
    ..cubicTo(6.94922, 11.59, 7.28922, 11.25, 7.69922, 11.25)
    ..lineTo(15.6992, 11.25)
    ..cubicTo(16.1092, 11.25, 16.4492, 11.59, 16.4492, 12)
    ..cubicTo(16.4492, 12.41, 16.1092, 12.75, 15.6992, 12.75)
    ..close()),
  (1, Path()
    ..moveTo(14.6992, 16.75)
    ..lineTo(6.69922, 16.75)
    ..cubicTo(6.28922, 16.75, 5.94922, 16.41, 5.94922, 16)
    ..cubicTo(5.94922, 15.59, 6.28922, 15.25, 6.69922, 15.25)
    ..lineTo(14.6992, 15.25)
    ..cubicTo(15.1092, 15.25, 15.4492, 15.59, 15.4492, 16)
    ..cubicTo(15.4492, 16.41, 15.1092, 16.75, 14.6992, 16.75)
    ..close()),
];

List<(double, Path)> _glyph44() => [
  (0.4, Path()
    ..moveTo(16.19, 2)
    ..lineTo(7.81, 2)
    ..cubicTo(4.17, 2, 2, 4.17, 2, 7.81)
    ..lineTo(2, 16.18)
    ..cubicTo(2, 19.83, 4.17, 22, 7.81, 22)
    ..lineTo(16.18, 22)
    ..cubicTo(19.82, 22, 21.99, 19.83, 21.99, 16.19)
    ..lineTo(21.99, 7.81)
    ..cubicTo(22, 4.17, 19.83, 2, 16.19, 2)
    ..close()),
  (1, Path()
    ..moveTo(18, 8.5)
    ..lineTo(6, 8.5)
    ..cubicTo(5.59, 8.5, 5.25, 8.16, 5.25, 7.75)
    ..cubicTo(5.25, 7.34, 5.59, 7, 6, 7)
    ..lineTo(18, 7)
    ..cubicTo(18.41, 7, 18.75, 7.34, 18.75, 7.75)
    ..cubicTo(18.75, 8.16, 18.41, 8.5, 18, 8.5)
    ..close()),
  (1, Path()
    ..moveTo(16, 12.75)
    ..lineTo(8, 12.75)
    ..cubicTo(7.59, 12.75, 7.25, 12.41, 7.25, 12)
    ..cubicTo(7.25, 11.59, 7.59, 11.25, 8, 11.25)
    ..lineTo(16, 11.25)
    ..cubicTo(16.41, 11.25, 16.75, 11.59, 16.75, 12)
    ..cubicTo(16.75, 12.41, 16.41, 12.75, 16, 12.75)
    ..close()),
  (1, Path()
    ..moveTo(13.3302, 17)
    ..lineTo(10.6602, 17)
    ..cubicTo(10.2502, 17, 9.91016, 16.66, 9.91016, 16.25)
    ..cubicTo(9.91016, 15.84, 10.2502, 15.5, 10.6602, 15.5)
    ..lineTo(13.3302, 15.5)
    ..cubicTo(13.7402, 15.5, 14.0802, 15.84, 14.0802, 16.25)
    ..cubicTo(14.0802, 16.66, 13.7502, 17, 13.3302, 17)
    ..close()),
];

List<(double, Path)> _glyph45() => [
  (0.4, Path()
    ..moveTo(20.6191, 8.45)
    ..cubicTo(19.5691, 3.83, 15.5391, 1.75, 11.9991, 1.75)
    ..cubicTo(11.9991, 1.75, 11.9991, 1.75, 11.9891, 1.75)
    ..cubicTo(8.45912, 1.75, 4.41912, 3.82, 3.36912, 8.44)
    ..cubicTo(2.19912, 13.6, 5.35912, 17.97, 8.21912, 20.72)
    ..cubicTo(9.27912, 21.74, 10.6391, 22.25, 11.9991, 22.25)
    ..cubicTo(13.3591, 22.25, 14.7191, 21.74, 15.7691, 20.72)
    ..cubicTo(18.6291, 17.97, 21.7891, 13.61, 20.6191, 8.45)
    ..close()),
  (1, Path()
    ..moveTo(11.9996, 13.4602)
    ..cubicTo(13.7393, 13.4602, 15.1496, 12.0499, 15.1496, 10.3102)
    ..cubicTo(15.1496, 8.57046, 13.7393, 7.16016, 11.9996, 7.16016)
    ..cubicTo(10.2599, 7.16016, 8.84961, 8.57046, 8.84961, 10.3102)
    ..cubicTo(8.84961, 12.0499, 10.2599, 13.4602, 11.9996, 13.4602)
    ..close()),
];

List<(double, Path)> _glyph46() => [
  (0.4, Path()
    ..moveTo(12, 22)
    ..cubicTo(17.5228, 22, 22, 17.5228, 22, 12)
    ..cubicTo(22, 6.47715, 17.5228, 2, 12, 2)
    ..cubicTo(6.47715, 2, 2, 6.47715, 2, 12)
    ..cubicTo(2, 17.5228, 6.47715, 22, 12, 22)
    ..close()),
  (1, Path()
    ..moveTo(12, 13.75)
    ..cubicTo(12.41, 13.75, 12.75, 13.41, 12.75, 13)
    ..lineTo(12.75, 8)
    ..cubicTo(12.75, 7.59, 12.41, 7.25, 12, 7.25)
    ..cubicTo(11.59, 7.25, 11.25, 7.59, 11.25, 8)
    ..lineTo(11.25, 13)
    ..cubicTo(11.25, 13.41, 11.59, 13.75, 12, 13.75)
    ..close()),
  (1, Path()
    ..moveTo(12.92, 15.6209)
    ..cubicTo(12.87, 15.5009, 12.8, 15.3909, 12.71, 15.2909)
    ..cubicTo(12.61, 15.2009, 12.5, 15.1309, 12.38, 15.0809)
    ..cubicTo(12.14, 14.9809, 11.86, 14.9809, 11.62, 15.0809)
    ..cubicTo(11.5, 15.1309, 11.39, 15.2009, 11.29, 15.2909)
    ..cubicTo(11.2, 15.3909, 11.13, 15.5009, 11.08, 15.6209)
    ..cubicTo(11.03, 15.7409, 11, 15.8709, 11, 16.0009)
    ..cubicTo(11, 16.1309, 11.03, 16.2609, 11.08, 16.3809)
    ..cubicTo(11.13, 16.5109, 11.2, 16.6109, 11.29, 16.7109)
    ..cubicTo(11.39, 16.8009, 11.5, 16.8709, 11.62, 16.9209)
    ..cubicTo(11.74, 16.9709, 11.87, 17.0009, 12, 17.0009)
    ..cubicTo(12.13, 17.0009, 12.26, 16.9709, 12.38, 16.9209)
    ..cubicTo(12.5, 16.8709, 12.61, 16.8009, 12.71, 16.7109)
    ..cubicTo(12.8, 16.6109, 12.87, 16.5109, 12.92, 16.3809)
    ..cubicTo(12.97, 16.2609, 13, 16.1309, 13, 16.0009)
    ..cubicTo(13, 15.8709, 12.97, 15.7409, 12.92, 15.6209)
    ..close()),
];

List<(double, Path)> _glyph47() => [
  (0.4, Path()
    ..moveTo(20.3601, 12.7296)
    ..cubicTo(19.9901, 12.7296, 19.6801, 12.4496, 19.6401, 12.0796)
    ..cubicTo(19.4001, 9.87958, 18.2201, 7.89958, 16.4001, 6.63958)
    ..cubicTo(16.0701, 6.40958, 15.9901, 5.95958, 16.2201, 5.62958)
    ..cubicTo(16.4501, 5.29958, 16.9001, 5.21958, 17.2301, 5.44958)
    ..cubicTo(19.4001, 6.95958, 20.8001, 9.31958, 21.0901, 11.9296)
    ..cubicTo(21.1301, 12.3296, 20.8401, 12.6896, 20.4401, 12.7296)
    ..cubicTo(20.4101, 12.7296, 20.3901, 12.7296, 20.3601, 12.7296)
    ..close()),
  (0.4, Path()
    ..moveTo(3.7398, 12.7792)
    ..cubicTo(3.7198, 12.7792, 3.6898, 12.7792, 3.6698, 12.7792)
    ..cubicTo(3.2698, 12.7392, 2.9798, 12.3792, 3.0198, 11.9792)
    ..cubicTo(3.2898, 9.36922, 4.6698, 7.00922, 6.8198, 5.48922)
    ..cubicTo(7.1398, 5.25922, 7.5998, 5.33922, 7.8298, 5.65922)
    ..cubicTo(8.0598, 5.98922, 7.9798, 6.43922, 7.6598, 6.66922)
    ..cubicTo(5.8598, 7.94922, 4.6898, 9.92922, 4.4698, 12.1192)
    ..cubicTo(4.4298, 12.4992, 4.1098, 12.7792, 3.7398, 12.7792)
    ..close()),
  (0.4, Path()
    ..moveTo(15.9901, 21.1003)
    ..cubicTo(14.7601, 21.6903, 13.4401, 21.9903, 12.0601, 21.9903)
    ..cubicTo(10.6201, 21.9903, 9.2501, 21.6703, 7.9701, 21.0203)
    ..cubicTo(7.6101, 20.8503, 7.4701, 20.4103, 7.6501, 20.0503)
    ..cubicTo(7.8201, 19.6903, 8.2601, 19.5503, 8.6201, 19.7203)
    ..cubicTo(9.2501, 20.0403, 9.9201, 20.2603, 10.6001, 20.3903)
    ..cubicTo(11.5201, 20.5703, 12.4601, 20.5803, 13.3801, 20.4203)
    ..cubicTo(14.0601, 20.3003, 14.7301, 20.0903, 15.3501, 19.7903)
    ..cubicTo(15.7201, 19.6203, 16.1601, 19.7603, 16.3201, 20.1303)
    ..cubicTo(16.5001, 20.4903, 16.3601, 20.9303, 15.9901, 21.1003)
    ..close()),
  (1, Path()
    ..moveTo(12.05, 2.00977)
    ..cubicTo(10.5, 2.00977, 9.22998, 3.26977, 9.22998, 4.82977)
    ..cubicTo(9.22998, 6.38977, 10.49, 7.64977, 12.05, 7.64977)
    ..cubicTo(13.61, 7.64977, 14.87, 6.38977, 14.87, 4.82977)
    ..cubicTo(14.87, 3.26977, 13.61, 2.00977, 12.05, 2.00977)
    ..close()),
  (1, Path()
    ..moveTo(5.04998, 13.8691)
    ..cubicTo(3.49998, 13.8691, 2.22998, 15.1291, 2.22998, 16.6891)
    ..cubicTo(2.22998, 18.2491, 3.48998, 19.5091, 5.04998, 19.5091)
    ..cubicTo(6.60998, 19.5091, 7.86998, 18.2491, 7.86998, 16.6891)
    ..cubicTo(7.86998, 15.1291, 6.59998, 13.8691, 5.04998, 13.8691)
    ..close()),
  (1, Path()
    ..moveTo(18.9499, 13.8691)
    ..cubicTo(17.3999, 13.8691, 16.1299, 15.1291, 16.1299, 16.6891)
    ..cubicTo(16.1299, 18.2491, 17.3899, 19.5091, 18.9499, 19.5091)
    ..cubicTo(20.5099, 19.5091, 21.7699, 18.2491, 21.7699, 16.6891)
    ..cubicTo(21.7699, 15.1291, 20.5099, 13.8691, 18.9499, 13.8691)
    ..close()),
];

List<(double, Path)> _glyph48() => [
  (1, Path()
    ..moveTo(12.5002, 14.75)
    ..lineTo(10.0002, 14.75)
    ..cubicTo(9.59024, 14.75, 9.25024, 14.41, 9.25024, 14)
    ..cubicTo(9.25024, 13.59, 9.59024, 13.25, 10.0002, 13.25)
    ..lineTo(12.5002, 13.25)
    ..cubicTo(15.1202, 13.25, 17.2502, 11.12, 17.2502, 8.5)
    ..cubicTo(17.2502, 5.88, 15.1202, 3.75, 12.5002, 3.75)
    ..lineTo(7.50024, 3.75)
    ..cubicTo(4.88024, 3.75, 2.75024, 5.88, 2.75024, 8.5)
    ..cubicTo(2.75024, 9.6, 3.14023, 10.67, 3.84023, 11.52)
    ..cubicTo(4.10023, 11.84, 4.06023, 12.31, 3.74023, 12.58)
    ..cubicTo(3.42023, 12.84, 2.95024, 12.8, 2.68024, 12.48)
    ..cubicTo(1.75024, 11.36, 1.24023, 9.95, 1.24023, 8.5)
    ..cubicTo(1.24023, 5.05, 4.04023, 2.25, 7.49023, 2.25)
    ..lineTo(12.4902, 2.25)
    ..cubicTo(15.9402, 2.25, 18.7402, 5.05, 18.7402, 8.5)
    ..cubicTo(18.7402, 11.95, 15.9502, 14.75, 12.5002, 14.75)
    ..close()),
  (0.4, Path()
    ..moveTo(16.5, 21.75)
    ..lineTo(11.5, 21.75)
    ..cubicTo(8.05, 21.75, 5.25, 18.95, 5.25, 15.5)
    ..cubicTo(5.25, 12.05, 8.05, 9.25, 11.5, 9.25)
    ..lineTo(14, 9.25)
    ..cubicTo(14.41, 9.25, 14.75, 9.59, 14.75, 10)
    ..cubicTo(14.75, 10.41, 14.41, 10.75, 14, 10.75)
    ..lineTo(11.5, 10.75)
    ..cubicTo(8.88, 10.75, 6.75, 12.88, 6.75, 15.5)
    ..cubicTo(6.75, 18.12, 8.88, 20.25, 11.5, 20.25)
    ..lineTo(16.5, 20.25)
    ..cubicTo(19.12, 20.25, 21.25, 18.12, 21.25, 15.5)
    ..cubicTo(21.25, 14.4, 20.86, 13.33, 20.16, 12.48)
    ..cubicTo(19.9, 12.16, 19.94, 11.69, 20.26, 11.42)
    ..cubicTo(20.58, 11.15, 21.05, 11.2, 21.32, 11.52)
    ..cubicTo(22.25, 12.64, 22.76, 14.05, 22.76, 15.5)
    ..cubicTo(22.75, 18.95, 19.95, 21.75, 16.5, 21.75)
    ..close()),
];

List<(double, Path)> _glyph49() => [
  (1, Path()
    ..moveTo(18.75, 8)
    ..lineTo(18.75, 10.1)
    ..cubicTo(18.31, 10.04, 17.81, 10.01, 17.25, 10)
    ..lineTo(17.25, 8)
    ..cubicTo(17.25, 4.85, 16.36, 2.75, 12, 2.75)
    ..cubicTo(7.64, 2.75, 6.75, 4.85, 6.75, 8)
    ..lineTo(6.75, 10)
    ..cubicTo(6.19, 10.01, 5.69, 10.04, 5.25, 10.1)
    ..lineTo(5.25, 8)
    ..cubicTo(5.25, 5.1, 5.95, 1.25, 12, 1.25)
    ..cubicTo(18.05, 1.25, 18.75, 5.1, 18.75, 8)
    ..close()),
  (0.4, Path()
    ..moveTo(22, 15)
    ..lineTo(22, 17)
    ..cubicTo(22, 21, 21, 22, 17, 22)
    ..lineTo(7, 22)
    ..cubicTo(3, 22, 2, 21, 2, 17)
    ..lineTo(2, 15)
    ..cubicTo(2, 11.66, 2.7, 10.41, 5.25, 10.1)
    ..cubicTo(5.69, 10.04, 6.19, 10.01, 6.75, 10)
    ..lineTo(17.25, 10)
    ..cubicTo(17.81, 10.01, 18.31, 10.04, 18.75, 10.1)
    ..cubicTo(21.3, 10.41, 22, 11.66, 22, 15)
    ..close()),
  (1, Path()
    ..moveTo(8, 17.0001)
    ..cubicTo(7.87, 17.0001, 7.74, 16.9701, 7.62, 16.9201)
    ..cubicTo(7.49, 16.8701, 7.39001, 16.8001, 7.29001, 16.7101)
    ..cubicTo(7.11001, 16.5201, 7, 16.2601, 7, 16.0001)
    ..cubicTo(7, 15.8701, 7.02999, 15.7401, 7.07999, 15.6201)
    ..cubicTo(7.12999, 15.5001, 7.20001, 15.3901, 7.29001, 15.2901)
    ..cubicTo(7.39001, 15.2001, 7.49, 15.1301, 7.62, 15.0801)
    ..cubicTo(7.99, 14.9201, 8.42999, 15.0101, 8.70999, 15.2901)
    ..cubicTo(8.79999, 15.3901, 8.87001, 15.5001, 8.92001, 15.6201)
    ..cubicTo(8.97001, 15.7401, 9, 15.8701, 9, 16.0001)
    ..cubicTo(9, 16.2601, 8.88999, 16.5201, 8.70999, 16.7101)
    ..cubicTo(8.51999, 16.8901, 8.26, 17.0001, 8, 17.0001)
    ..close()),
  (1, Path()
    ..moveTo(12, 17)
    ..cubicTo(11.73, 17, 11.48, 16.89, 11.29, 16.71)
    ..cubicTo(11.2, 16.61, 11.13, 16.5, 11.08, 16.38)
    ..cubicTo(11.03, 16.26, 11, 16.13, 11, 16)
    ..cubicTo(11, 15.73, 11.11, 15.48, 11.29, 15.29)
    ..cubicTo(11.66, 14.92, 12.33, 14.92, 12.71, 15.29)
    ..cubicTo(12.89, 15.48, 13, 15.73, 13, 16)
    ..cubicTo(13, 16.13, 12.97, 16.26, 12.92, 16.38)
    ..cubicTo(12.87, 16.5, 12.8, 16.61, 12.71, 16.71)
    ..cubicTo(12.52, 16.89, 12.26, 17, 12, 17)
    ..close()),
  (1, Path()
    ..moveTo(16, 17)
    ..cubicTo(15.74, 17, 15.48, 16.89, 15.29, 16.71)
    ..cubicTo(15.11, 16.52, 15, 16.27, 15, 16)
    ..cubicTo(15, 15.73, 15.11, 15.48, 15.29, 15.29)
    ..cubicTo(15.67, 14.92, 16.34, 14.92, 16.71, 15.29)
    ..cubicTo(16.75, 15.34, 16.79, 15.39, 16.83, 15.45)
    ..cubicTo(16.87, 15.5, 16.9, 15.56, 16.92, 15.62)
    ..cubicTo(16.95, 15.68, 16.97, 15.74, 16.98, 15.8)
    ..cubicTo(16.99, 15.87, 17, 15.94, 17, 16)
    ..cubicTo(17, 16.26, 16.89, 16.52, 16.71, 16.71)
    ..cubicTo(16.52, 16.89, 16.26, 17, 16, 17)
    ..close()),
];

List<(double, Path)> _glyph50() => [
  (0.4, Path()
    ..moveTo(22, 7.81)
    ..lineTo(22, 13.9)
    ..lineTo(20.37, 12.5)
    ..cubicTo(19.59, 11.83, 18.33, 11.83, 17.55, 12.5)
    ..lineTo(13.39, 16.07)
    ..cubicTo(12.61, 16.74, 11.35, 16.74, 10.57, 16.07)
    ..lineTo(10.23, 15.79)
    ..cubicTo(9.52, 15.17, 8.39, 15.11, 7.59, 15.65)
    ..lineTo(2.67, 18.95)
    ..lineTo(2.56, 19.03)
    ..cubicTo(2.19, 18.23, 2, 17.28, 2, 16.19)
    ..lineTo(2, 7.81)
    ..cubicTo(2, 4.17, 4.17, 2, 7.81, 2)
    ..lineTo(16.19, 2)
    ..cubicTo(19.83, 2, 22, 4.17, 22, 7.81)
    ..close()),
  (1, Path()
    ..moveTo(8.99914, 10.3801)
    ..cubicTo(10.3136, 10.3801, 11.3791, 9.31456, 11.3791, 8.00012)
    ..cubicTo(11.3791, 6.68568, 10.3136, 5.62012, 8.99914, 5.62012)
    ..cubicTo(7.6847, 5.62012, 6.61914, 6.68568, 6.61914, 8.00012)
    ..cubicTo(6.61914, 9.31456, 7.6847, 10.3801, 8.99914, 10.3801)
    ..close()),
  (1, Path()
    ..moveTo(22.0005, 13.9001)
    ..lineTo(22.0005, 16.1901)
    ..cubicTo(22.0005, 19.8301, 19.8305, 22.0001, 16.1905, 22.0001)
    ..lineTo(7.81055, 22.0001)
    ..cubicTo(5.26055, 22.0001, 3.42055, 20.9301, 2.56055, 19.0301)
    ..lineTo(2.67055, 18.9501)
    ..lineTo(7.59055, 15.6501)
    ..cubicTo(8.39055, 15.1101, 9.52055, 15.1701, 10.2305, 15.7901)
    ..lineTo(10.5705, 16.0701)
    ..cubicTo(11.3505, 16.7401, 12.6105, 16.7401, 13.3905, 16.0701)
    ..lineTo(17.5505, 12.5001)
    ..cubicTo(18.3305, 11.8301, 19.5905, 11.8301, 20.3705, 12.5001)
    ..lineTo(22.0005, 13.9001)
    ..close()),
];

List<(double, Path)> _glyph51() => [
  (1, Path()
    ..moveTo(18.0003, 16.7498)
    ..cubicTo(17.8403, 16.7498, 17.6903, 16.6998, 17.5503, 16.5998)
    ..cubicTo(17.2203, 16.3498, 17.1503, 15.8798, 17.4003, 15.5498)
    ..cubicTo(18.9703, 13.4598, 18.9703, 10.5398, 17.4003, 8.44978)
    ..cubicTo(17.1503, 8.11978, 17.2203, 7.64978, 17.5503, 7.39978)
    ..cubicTo(17.8803, 7.14978, 18.3503, 7.21978, 18.6003, 7.54978)
    ..cubicTo(20.5603, 10.1698, 20.5603, 13.8298, 18.6003, 16.4498)
    ..cubicTo(18.4503, 16.6498, 18.2303, 16.7498, 18.0003, 16.7498)
    ..close()),
  (1, Path()
    ..moveTo(19.8304, 19.2498)
    ..cubicTo(19.6704, 19.2498, 19.5204, 19.1998, 19.3804, 19.0998)
    ..cubicTo(19.0504, 18.8498, 18.9804, 18.3798, 19.2304, 18.0498)
    ..cubicTo(21.9004, 14.4898, 21.9004, 9.50978, 19.2304, 5.94978)
    ..cubicTo(18.9804, 5.61978, 19.0504, 5.14978, 19.3804, 4.89978)
    ..cubicTo(19.7104, 4.64978, 20.1804, 4.71978, 20.4304, 5.04978)
    ..cubicTo(23.5004, 9.13978, 23.5004, 14.8598, 20.4304, 18.9498)
    ..cubicTo(20.2904, 19.1498, 20.0604, 19.2498, 19.8304, 19.2498)
    ..close()),
  (0.4, Path()
    ..moveTo(15.75, 7.41021)
    ..lineTo(15.75, 16.5902)
    ..cubicTo(15.75, 18.3102, 15.13, 19.6002, 14.02, 20.2202)
    ..cubicTo(13.57, 20.4702, 13.07, 20.5902, 12.55, 20.5902)
    ..cubicTo(11.75, 20.5902, 10.89, 20.3202, 10.01, 19.7702)
    ..lineTo(7.09, 17.9402)
    ..cubicTo(6.89, 17.8202, 6.66, 17.7502, 6.43, 17.7502)
    ..lineTo(5.5, 17.7502)
    ..lineTo(5.5, 6.25021)
    ..lineTo(6.43, 6.25021)
    ..cubicTo(6.66, 6.25021, 6.89, 6.18021, 7.09, 6.06021)
    ..lineTo(10.01, 4.23021)
    ..cubicTo(11.47, 3.32021, 12.9, 3.16021, 14.02, 3.78021)
    ..cubicTo(15.13, 4.40021, 15.75, 5.69021, 15.75, 7.41021)
    ..close()),
  (1, Path()
    ..moveTo(5.5, 6.25)
    ..lineTo(5.5, 17.75)
    ..lineTo(5, 17.75)
    ..cubicTo(2.58, 17.75, 1.25, 16.42, 1.25, 14)
    ..lineTo(1.25, 10)
    ..cubicTo(1.25, 7.58, 2.58, 6.25, 5, 6.25)
    ..lineTo(5.5, 6.25)
    ..close()),
];

List<(double, Path)> _glyph52() => [
  (1, Path()
    ..moveTo(18.0003, 16.7498)
    ..cubicTo(17.8403, 16.7498, 17.6903, 16.6998, 17.5503, 16.5998)
    ..cubicTo(17.2203, 16.3498, 17.1503, 15.8798, 17.4003, 15.5498)
    ..cubicTo(18.6603, 13.8698, 18.9303, 11.6398, 18.1203, 9.70983)
    ..cubicTo(17.9603, 9.32983, 18.1403, 8.88983, 18.5203, 8.72983)
    ..cubicTo(18.9003, 8.56983, 19.3403, 8.74983, 19.5003, 9.12983)
    ..cubicTo(20.5203, 11.5498, 20.1703, 14.3598, 18.6003, 16.4598)
    ..cubicTo(18.4503, 16.6498, 18.2303, 16.7498, 18.0003, 16.7498)
    ..close()),
  (1, Path()
    ..moveTo(19.8304, 19.2502)
    ..cubicTo(19.6704, 19.2502, 19.5204, 19.2002, 19.3804, 19.1002)
    ..cubicTo(19.0504, 18.8502, 18.9804, 18.3802, 19.2304, 18.0502)
    ..cubicTo(21.3704, 15.2002, 21.8404, 11.3802, 20.4604, 8.0902)
    ..cubicTo(20.3004, 7.7102, 20.4804, 7.2702, 20.8604, 7.1102)
    ..cubicTo(21.2404, 6.9502, 21.6804, 7.1302, 21.8404, 7.5102)
    ..cubicTo(23.4304, 11.2902, 22.8904, 15.6702, 20.4304, 18.9502)
    ..cubicTo(20.2904, 19.1502, 20.0604, 19.2502, 19.8304, 19.2502)
    ..close()),
  (0.4, Path()
    ..moveTo(14.0405, 12.96)
    ..cubicTo(14.6705, 12.33, 15.7505, 12.78, 15.7505, 13.67)
    ..lineTo(15.7505, 16.6)
    ..cubicTo(15.7505, 18.32, 15.1305, 19.61, 14.0205, 20.23)
    ..cubicTo(13.5705, 20.48, 13.0705, 20.6, 12.5505, 20.6)
    ..cubicTo(11.7505, 20.6, 10.8905, 20.33, 10.0105, 19.78)
    ..lineTo(9.37047, 19.38)
    ..cubicTo(8.83047, 19.04, 8.74047, 18.28, 9.19047, 17.83)
    ..lineTo(14.0405, 12.96)
    ..close()),
  (0.4, Path()
    ..moveTo(14.02, 3.78021)
    ..cubicTo(12.9, 3.16021, 11.47, 3.32021, 10.01, 4.23021)
    ..lineTo(7.09, 6.06021)
    ..cubicTo(6.89, 6.18021, 6.66, 6.25021, 6.43, 6.25021)
    ..lineTo(5.5, 6.25021)
    ..lineTo(5, 6.25021)
    ..cubicTo(2.58, 6.25021, 1.25, 7.58021, 1.25, 10.0002)
    ..lineTo(1.25, 14.0002)
    ..cubicTo(1.25, 16.4202, 2.58, 17.7502, 5, 17.7502)
    ..lineTo(5.5, 17.7502)
    ..lineTo(6.25, 17.7502)
    ..lineTo(15.75, 8.25021)
    ..lineTo(15.75, 7.41021)
    ..cubicTo(15.75, 5.69021, 15.13, 4.40021, 14.02, 3.78021)
    ..close()),
  (1, Path()
    ..moveTo(21.7709, 2.22988)
    ..cubicTo(21.4709, 1.92988, 20.9809, 1.92988, 20.6809, 2.22988)
    ..lineTo(2.23086, 20.6899)
    ..cubicTo(1.93086, 20.9899, 1.93086, 21.4799, 2.23086, 21.7799)
    ..cubicTo(2.38086, 21.9199, 2.57086, 21.9999, 2.77086, 21.9999)
    ..cubicTo(2.97086, 21.9999, 3.16086, 21.9199, 3.31086, 21.7699)
    ..lineTo(21.7709, 3.30988)
    ..cubicTo(22.0809, 3.00988, 22.0809, 2.52988, 21.7709, 2.22988)
    ..close()),
];

List<(double, Path)> _glyph53() => [
  (0.4, Path()
    ..moveTo(19.3399, 14.4899)
    ..lineTo(18.3399, 12.8299)
    ..cubicTo(18.1299, 12.4599, 17.9399, 11.7599, 17.9399, 11.3499)
    ..lineTo(17.9399, 8.8199)
    ..cubicTo(17.9399, 5.5599, 15.2899, 2.8999, 12.0199, 2.8999)
    ..cubicTo(8.74994, 2.8999, 6.09994, 5.5599, 6.09994, 8.8199)
    ..lineTo(6.09994, 11.3499)
    ..cubicTo(6.09994, 11.7599, 5.90994, 12.4599, 5.69994, 12.8199)
    ..lineTo(4.68994, 14.4899)
    ..cubicTo(4.28994, 15.1599, 4.19994, 15.8999, 4.44994, 16.5799)
    ..cubicTo(4.68994, 17.2499, 5.25994, 17.7699, 5.99994, 18.0199)
    ..cubicTo(7.93994, 18.6799, 9.97994, 18.9999, 12.0199, 18.9999)
    ..cubicTo(14.0599, 18.9999, 16.0999, 18.6799, 18.0399, 18.0299)
    ..cubicTo(18.7399, 17.7999, 19.2799, 17.2699, 19.5399, 16.5799)
    ..cubicTo(19.7999, 15.8899, 19.7299, 15.1299, 19.3399, 14.4899)
    ..close()),
  (1, Path()
    ..moveTo(14.2508, 3.32)
    ..cubicTo(13.5608, 3.05, 12.8108, 2.9, 12.0208, 2.9)
    ..cubicTo(11.2408, 2.9, 10.4908, 3.04, 9.80078, 3.32)
    ..cubicTo(10.2308, 2.51, 11.0808, 2, 12.0208, 2)
    ..cubicTo(12.9708, 2, 13.8108, 2.51, 14.2508, 3.32)
    ..close()),
  (1, Path()
    ..moveTo(14.8297, 20.01)
    ..cubicTo(14.4097, 21.17, 13.2997, 22, 11.9997, 22)
    ..cubicTo(11.2097, 22, 10.4297, 21.68, 9.87969, 21.11)
    ..cubicTo(9.55969, 20.81, 9.31969, 20.41, 9.17969, 20)
    ..cubicTo(9.30969, 20.02, 9.43969, 20.03, 9.57969, 20.05)
    ..cubicTo(9.80969, 20.08, 10.0497, 20.11, 10.2897, 20.13)
    ..cubicTo(10.8597, 20.18, 11.4397, 20.21, 12.0197, 20.21)
    ..cubicTo(12.5897, 20.21, 13.1597, 20.18, 13.7197, 20.13)
    ..cubicTo(13.9297, 20.11, 14.1397, 20.1, 14.3397, 20.07)
    ..cubicTo(14.4997, 20.05, 14.6597, 20.03, 14.8297, 20.01)
    ..close()),
];

List<(double, Path)> _glyph54() => [
  (0.4, Path()
    ..moveTo(22, 3.75)
    ..lineTo(2, 3.75)
    ..cubicTo(1.59, 3.75, 1.25, 3.41, 1.25, 3)
    ..cubicTo(1.25, 2.59, 1.59, 2.25, 2, 2.25)
    ..lineTo(22, 2.25)
    ..cubicTo(22.41, 2.25, 22.75, 2.59, 22.75, 3)
    ..cubicTo(22.75, 3.41, 22.41, 3.75, 22, 3.75)
    ..close()),
  (0.4, Path()
    ..moveTo(11, 9.75)
    ..lineTo(2, 9.75)
    ..cubicTo(1.59, 9.75, 1.25, 9.41, 1.25, 9)
    ..cubicTo(1.25, 8.59, 1.59, 8.25, 2, 8.25)
    ..lineTo(11, 8.25)
    ..cubicTo(11.41, 8.25, 11.75, 8.59, 11.75, 9)
    ..cubicTo(11.75, 9.41, 11.41, 9.75, 11, 9.75)
    ..close()),
  (0.4, Path()
    ..moveTo(8, 15.75)
    ..lineTo(2, 15.75)
    ..cubicTo(1.59, 15.75, 1.25, 15.41, 1.25, 15)
    ..cubicTo(1.25, 14.59, 1.59, 14.25, 2, 14.25)
    ..lineTo(8, 14.25)
    ..cubicTo(8.41, 14.25, 8.75, 14.59, 8.75, 15)
    ..cubicTo(8.75, 15.41, 8.41, 15.75, 8, 15.75)
    ..close()),
  (0.4, Path()
    ..moveTo(6, 21.75)
    ..lineTo(2, 21.75)
    ..cubicTo(1.59, 21.75, 1.25, 21.41, 1.25, 21)
    ..cubicTo(1.25, 20.59, 1.59, 20.25, 2, 20.25)
    ..lineTo(6, 20.25)
    ..cubicTo(6.41, 20.25, 6.75, 20.59, 6.75, 21)
    ..cubicTo(6.75, 21.41, 6.41, 21.75, 6, 21.75)
    ..close()),
  (1, Path()
    ..moveTo(21.8602, 7.68019)
    ..cubicTo(21.2702, 7.23019, 20.4602, 7.14022, 19.5102, 7.40022)
    ..lineTo(15.1602, 8.58021)
    ..cubicTo(13.9902, 8.90021, 13.2702, 9.85018, 13.2702, 11.0502)
    ..lineTo(13.2702, 13.6002)
    ..lineTo(13.2702, 17.2802)
    ..cubicTo(12.8502, 17.0402, 12.3602, 16.8902, 11.8402, 16.8902)
    ..cubicTo(10.2302, 16.8902, 8.91016, 18.2002, 8.91016, 19.8202)
    ..cubicTo(8.91016, 21.4302, 10.2202, 22.7502, 11.8402, 22.7502)
    ..cubicTo(13.4602, 22.7502, 14.7702, 21.4402, 14.7702, 19.8202)
    ..lineTo(14.7702, 14.1702)
    ..lineTo(21.2502, 12.4002)
    ..lineTo(21.2502, 15.8302)
    ..cubicTo(20.8302, 15.5902, 20.3402, 15.4402, 19.8202, 15.4402)
    ..cubicTo(18.2102, 15.4402, 16.8902, 16.7502, 16.8902, 18.3702)
    ..cubicTo(16.8902, 19.9802, 18.2002, 21.3002, 19.8202, 21.3002)
    ..cubicTo(21.4402, 21.3002, 22.7502, 19.9902, 22.7502, 18.3702)
    ..lineTo(22.7502, 11.4202)
    ..lineTo(22.7502, 9.87019)
    ..cubicTo(22.7502, 8.86019, 22.4502, 8.12019, 21.8602, 7.68019)
    ..close()
    ..moveTo(11.8402, 21.2502)
    ..cubicTo(11.0502, 21.2502, 10.4102, 20.6102, 10.4102, 19.8202)
    ..cubicTo(10.4102, 19.0302, 11.0502, 18.3902, 11.8402, 18.3902)
    ..cubicTo(12.6302, 18.3902, 13.2702, 19.0302, 13.2702, 19.8202)
    ..cubicTo(13.2702, 20.6102, 12.6302, 21.2502, 11.8402, 21.2502)
    ..close()
    ..moveTo(19.8202, 19.8002)
    ..cubicTo(19.0302, 19.8002, 18.3902, 19.1602, 18.3902, 18.3702)
    ..cubicTo(18.3902, 17.5802, 19.0302, 16.9402, 19.8202, 16.9402)
    ..cubicTo(20.6102, 16.9402, 21.2502, 17.5802, 21.2502, 18.3702)
    ..cubicTo(21.2502, 19.1602, 20.6102, 19.8002, 19.8202, 19.8002)
    ..close()),
];

List<(double, Path)> _glyph55() => [
  (0.6, Path()
    ..moveTo(14, 16)
    ..cubicTo(14, 17.77, 13.23, 19.37, 12, 20.46)
    ..cubicTo(10.94, 21.42, 9.54, 22, 8, 22)
    ..cubicTo(4.69, 22, 2, 19.31, 2, 16)
    ..cubicTo(2, 13.24, 3.88, 10.9, 6.42, 10.21)
    ..cubicTo(7.11, 11.95, 8.59, 13.29, 10.42, 13.79)
    ..cubicTo(10.92, 13.93, 11.45, 14, 12, 14)
    ..cubicTo(12.55, 14, 13.08, 13.93, 13.58, 13.79)
    ..cubicTo(13.85, 14.47, 14, 15.22, 14, 16)
    ..close()),
  (1, Path()
    ..moveTo(18, 8)
    ..cubicTo(18, 8.78, 17.85, 9.53, 17.58, 10.21)
    ..cubicTo(16.89, 11.95, 15.41, 13.29, 13.58, 13.79)
    ..cubicTo(13.08, 13.93, 12.55, 14, 12, 14)
    ..cubicTo(11.45, 14, 10.92, 13.93, 10.42, 13.79)
    ..cubicTo(8.59, 13.29, 7.11, 11.95, 6.42, 10.21)
    ..cubicTo(6.15, 9.53, 6, 8.78, 6, 8)
    ..cubicTo(6, 4.69, 8.69, 2, 12, 2)
    ..cubicTo(15.31, 2, 18, 4.69, 18, 8)
    ..close()),
  (0.4, Path()
    ..moveTo(22, 16)
    ..cubicTo(22, 19.31, 19.31, 22, 16, 22)
    ..cubicTo(14.46, 22, 13.06, 21.42, 12, 20.46)
    ..cubicTo(13.23, 19.37, 14, 17.77, 14, 16)
    ..cubicTo(14, 15.22, 13.85, 14.47, 13.58, 13.79)
    ..cubicTo(15.41, 13.29, 16.89, 11.95, 17.58, 10.21)
    ..cubicTo(20.12, 10.9, 22, 13.24, 22, 16)
    ..close()),
];

List<(double, Path)> _glyph56() => [
  (0.4, Path()
    ..moveTo(10, 3.75)
    ..lineTo(11.25, 3.75)
    ..lineTo(11.25, 8.5)
    ..cubicTo(11.25, 8.91, 11.59, 9.25, 12, 9.25)
    ..cubicTo(12.41, 9.25, 12.75, 8.91, 12.75, 8.5)
    ..lineTo(12.75, 3.75)
    ..lineTo(14, 3.75)
    ..cubicTo(14.41, 3.75, 14.75, 3.41, 14.75, 3)
    ..cubicTo(14.75, 2.59, 14.41, 2.25, 14, 2.25)
    ..lineTo(10, 2.25)
    ..cubicTo(9.59, 2.25, 9.25, 2.59, 9.25, 3)
    ..cubicTo(9.25, 3.41, 9.59, 3.75, 10, 3.75)
    ..close()),
  (0.4, Path()
    ..moveTo(14, 20.25)
    ..lineTo(12.75, 20.25)
    ..lineTo(12.75, 15.5)
    ..cubicTo(12.75, 15.09, 12.41, 14.75, 12, 14.75)
    ..cubicTo(11.59, 14.75, 11.25, 15.09, 11.25, 15.5)
    ..lineTo(11.25, 20.25)
    ..lineTo(10, 20.25)
    ..cubicTo(9.59, 20.25, 9.25, 20.59, 9.25, 21)
    ..cubicTo(9.25, 21.41, 9.59, 21.75, 10, 21.75)
    ..lineTo(14, 21.75)
    ..cubicTo(14.41, 21.75, 14.75, 21.41, 14.75, 21)
    ..cubicTo(14.75, 20.59, 14.41, 20.25, 14, 20.25)
    ..close()),
  (0.4, Path()
    ..moveTo(2.8294, 9.87994)
    ..cubicTo(2.9494, 9.94994, 3.0794, 9.97994, 3.1994, 9.97994)
    ..cubicTo(3.4594, 9.97994, 3.7094, 9.84993, 3.8494, 9.59993)
    ..lineTo(4.4794, 8.51994)
    ..lineTo(8.5994, 10.8999)
    ..cubicTo(8.7094, 10.9699, 8.8394, 10.9999, 8.9694, 10.9999)
    ..cubicTo(9.2294, 10.9999, 9.4794, 10.8699, 9.6194, 10.6199)
    ..cubicTo(9.8294, 10.2599, 9.6994, 9.79993, 9.3494, 9.59993)
    ..lineTo(5.2394, 7.21994)
    ..lineTo(5.8594, 6.13994)
    ..cubicTo(6.0694, 5.77994, 5.9394, 5.31993, 5.5894, 5.11993)
    ..cubicTo(5.2294, 4.90993, 4.7694, 5.02994, 4.5694, 5.38994)
    ..lineTo(2.5694, 8.84993)
    ..cubicTo(2.3494, 9.21993, 2.4694, 9.66994, 2.8294, 9.87994)
    ..close()),
  (0.4, Path()
    ..moveTo(21.1704, 14.1199)
    ..cubicTo(20.8104, 13.9099, 20.3504, 14.0299, 20.1504, 14.3899)
    ..lineTo(19.5204, 15.4699)
    ..lineTo(15.4004, 13.0999)
    ..cubicTo(15.0404, 12.8899, 14.5804, 13.0199, 14.3804, 13.3699)
    ..cubicTo(14.1704, 13.7299, 14.3004, 14.1899, 14.6504, 14.3899)
    ..lineTo(18.7604, 16.7699)
    ..lineTo(18.1404, 17.8499)
    ..cubicTo(17.9304, 18.2099, 18.0604, 18.6699, 18.4104, 18.8699)
    ..cubicTo(18.5304, 18.9399, 18.6604, 18.9699, 18.7804, 18.9699)
    ..cubicTo(19.0404, 18.9699, 19.2904, 18.8399, 19.4304, 18.5899)
    ..lineTo(21.4304, 15.1299)
    ..cubicTo(21.6504, 14.7799, 21.5304, 14.3299, 21.1704, 14.1199)
    ..close()),
  (0.4, Path()
    ..moveTo(18.7704, 7.21994)
    ..lineTo(14.6604, 9.59994)
    ..cubicTo(14.3004, 9.80994, 14.1804, 10.2699, 14.3904, 10.6199)
    ..cubicTo(14.5304, 10.8599, 14.7804, 10.9999, 15.0404, 10.9999)
    ..cubicTo(15.1704, 10.9999, 15.3004, 10.9699, 15.4104, 10.8999)
    ..lineTo(19.5204, 8.51994)
    ..lineTo(20.1504, 9.59994)
    ..cubicTo(20.2904, 9.83994, 20.5404, 9.97994, 20.8004, 9.97994)
    ..cubicTo(20.9304, 9.97994, 21.0604, 9.94994, 21.1704, 9.87994)
    ..cubicTo(21.5304, 9.66994, 21.6504, 9.20994, 21.4404, 8.85994)
    ..lineTo(19.4404, 5.39994)
    ..cubicTo(19.2304, 5.03994, 18.7704, 4.91994, 18.4204, 5.12994)
    ..cubicTo(18.0604, 5.33994, 17.9404, 5.79994, 18.1504, 6.14995)
    ..lineTo(18.7704, 7.21994)
    ..close()),
  (0.4, Path()
    ..moveTo(5.23036, 16.7799)
    ..lineTo(9.34036, 14.3999)
    ..cubicTo(9.70037, 14.1899, 9.82036, 13.7299, 9.61036, 13.3799)
    ..cubicTo(9.40036, 13.0199, 8.94036, 12.8999, 8.59036, 13.1099)
    ..lineTo(4.48036, 15.4899)
    ..lineTo(3.85036, 14.4099)
    ..cubicTo(3.64036, 14.0499, 3.18036, 13.9299, 2.83036, 14.1399)
    ..cubicTo(2.47036, 14.3499, 2.35036, 14.8099, 2.56036, 15.1599)
    ..lineTo(4.56036, 18.6199)
    ..cubicTo(4.70036, 18.8599, 4.95036, 18.9999, 5.21036, 18.9999)
    ..cubicTo(5.34036, 18.9999, 5.47036, 18.9699, 5.58036, 18.8999)
    ..cubicTo(5.94036, 18.6899, 6.06036, 18.2299, 5.85036, 17.8799)
    ..lineTo(5.23036, 16.7799)
    ..close()),
  (1, Path()
    ..moveTo(15.5, 12)
    ..cubicTo(15.5, 12.64, 15.33, 13.23, 15.03, 13.75)
    ..cubicTo(14.42, 14.8, 13.29, 15.5, 12, 15.5)
    ..cubicTo(10.71, 15.5, 9.58, 14.8, 8.97, 13.75)
    ..cubicTo(8.67, 13.23, 8.5, 12.64, 8.5, 12)
    ..cubicTo(8.5, 11.36, 8.67, 10.77, 8.97, 10.25)
    ..cubicTo(9.58, 9.2, 10.71, 8.5, 12, 8.5)
    ..cubicTo(13.29, 8.5, 14.42, 9.2, 15.03, 10.25)
    ..cubicTo(15.33, 10.77, 15.5, 11.36, 15.5, 12)
    ..close()),
];

List<(double, Path)> _glyph57() => [
  (1, Path()
    ..moveTo(9.00068, 19.0001)
    ..cubicTo(9.00068, 19.8401, 9.13068, 20.6601, 9.37068, 21.4201)
    ..cubicTo(5.53068, 20.0901, 2.63068, 16.5601, 2.33068, 12.4301)
    ..cubicTo(2.03068, 8.04012, 4.56068, 3.94012, 8.65068, 2.22012)
    ..cubicTo(9.71068, 1.78012, 10.2507, 2.10012, 10.4807, 2.33012)
    ..cubicTo(10.7007, 2.55012, 11.0107, 3.08012, 10.5707, 4.09012)
    ..cubicTo(10.1207, 5.13012, 9.90068, 6.23012, 9.90068, 7.37012)
    ..cubicTo(9.91068, 9.41012, 10.7107, 11.3001, 12.0107, 12.7501)
    ..cubicTo(10.1807, 14.2101, 9.00068, 16.4701, 9.00068, 19.0001)
    ..close()),
  (0.4, Path()
    ..moveTo(21.21, 17.72)
    ..cubicTo(19.23, 20.41, 16.09, 21.99, 12.74, 21.99)
    ..cubicTo(12.58, 21.99, 12.42, 21.98, 12.26, 21.97)
    ..cubicTo(11.26, 21.93, 10.29, 21.74, 9.37, 21.42)
    ..cubicTo(9.13, 20.66, 9, 19.84, 9, 19)
    ..cubicTo(9, 16.47, 10.18, 14.21, 12.01, 12.75)
    ..cubicTo(13.48, 14.4, 15.59, 15.47, 17.92, 15.57)
    ..cubicTo(18.55, 15.6, 19.18, 15.55, 19.8, 15.44)
    ..cubicTo(20.92, 15.24, 21.37, 15.66, 21.53, 15.93)
    ..cubicTo(21.7, 16.2, 21.88, 16.79, 21.21, 17.72)
    ..close()),
];

List<(double, Path)> _glyph58() => [
  (0.4, Path()
    ..moveTo(18.3495, 19.68)
    ..cubicTo(17.7995, 21.09, 16.4595, 22, 14.9495, 22)
    ..lineTo(9.04949, 22)
    ..cubicTo(7.52949, 22, 6.19949, 21.09, 5.64949, 19.68)
    ..cubicTo(5.09949, 18.26, 5.47949, 16.69, 6.59949, 15.67)
    ..lineTo(10.6495, 12)
    ..lineTo(13.3595, 12)
    ..lineTo(17.3995, 15.67)
    ..cubicTo(18.5195, 16.69, 18.8895, 18.26, 18.3495, 19.68)
    ..close()),
  (1, Path()
    ..moveTo(13.82, 18.14)
    ..lineTo(10.18, 18.14)
    ..cubicTo(9.8, 18.14, 9.5, 17.83, 9.5, 17.46)
    ..cubicTo(9.5, 17.08, 9.81, 16.78, 10.18, 16.78)
    ..lineTo(13.82, 16.78)
    ..cubicTo(14.2, 16.78, 14.5, 17.09, 14.5, 17.46)
    ..cubicTo(14.5, 17.83, 14.19, 18.14, 13.82, 18.14)
    ..close()),
  (1, Path()
    ..moveTo(18.3506, 4.32)
    ..cubicTo(17.8006, 2.91, 16.4606, 2, 14.9506, 2)
    ..lineTo(9.05065, 2)
    ..cubicTo(7.54065, 2, 6.20065, 2.91, 5.65065, 4.32)
    ..cubicTo(5.11065, 5.74, 5.48065, 7.31, 6.61065, 8.33)
    ..lineTo(10.6506, 12)
    ..lineTo(13.3606, 12)
    ..lineTo(17.4006, 8.33)
    ..cubicTo(18.5206, 7.31, 18.8906, 5.74, 18.3506, 4.32)
    ..close()
    ..moveTo(13.8206, 7.23)
    ..lineTo(10.1806, 7.23)
    ..cubicTo(9.80065, 7.23, 9.50065, 6.92, 9.50065, 6.55)
    ..cubicTo(9.50065, 6.18, 9.81065, 5.87, 10.1806, 5.87)
    ..lineTo(13.8206, 5.87)
    ..cubicTo(14.2006, 5.87, 14.5006, 6.18, 14.5006, 6.55)
    ..cubicTo(14.5006, 6.92, 14.1906, 7.23, 13.8206, 7.23)
    ..close()),
];

List<(double, Path)> _glyph59() => [
  (0.4, Path()
    ..moveTo(20.5, 10.19)
    ..lineTo(17.61, 10.19)
    ..cubicTo(15.24, 10.19, 13.31, 8.26, 13.31, 5.89)
    ..lineTo(13.31, 3)
    ..cubicTo(13.31, 2.45, 12.86, 2, 12.31, 2)
    ..lineTo(8.07, 2)
    ..cubicTo(4.99, 2, 2.5, 4, 2.5, 7.57)
    ..lineTo(2.5, 16.43)
    ..cubicTo(2.5, 20, 4.99, 22, 8.07, 22)
    ..lineTo(15.93, 22)
    ..cubicTo(19.01, 22, 21.5, 20, 21.5, 16.43)
    ..lineTo(21.5, 11.19)
    ..cubicTo(21.5, 10.64, 21.05, 10.19, 20.5, 10.19)
    ..close()),
  (1, Path()
    ..moveTo(15.7997, 2.20999)
    ..cubicTo(15.3897, 1.79999, 14.6797, 2.07999, 14.6797, 2.64999)
    ..lineTo(14.6797, 6.13999)
    ..cubicTo(14.6797, 7.59999, 15.9197, 8.80999, 17.4297, 8.80999)
    ..cubicTo(18.3797, 8.81999, 19.6997, 8.81999, 20.8297, 8.81999)
    ..cubicTo(21.3997, 8.81999, 21.6997, 8.14999, 21.2997, 7.74999)
    ..cubicTo(19.8597, 6.29999, 17.2797, 3.68999, 15.7997, 2.20999)
    ..close()),
  (1, Path()
    ..moveTo(13.5, 13.75)
    ..lineTo(7.5, 13.75)
    ..cubicTo(7.09, 13.75, 6.75, 13.41, 6.75, 13)
    ..cubicTo(6.75, 12.59, 7.09, 12.25, 7.5, 12.25)
    ..lineTo(13.5, 12.25)
    ..cubicTo(13.91, 12.25, 14.25, 12.59, 14.25, 13)
    ..cubicTo(14.25, 13.41, 13.91, 13.75, 13.5, 13.75)
    ..close()),
  (1, Path()
    ..moveTo(11.5, 17.75)
    ..lineTo(7.5, 17.75)
    ..cubicTo(7.09, 17.75, 6.75, 17.41, 6.75, 17)
    ..cubicTo(6.75, 16.59, 7.09, 16.25, 7.5, 16.25)
    ..lineTo(11.5, 16.25)
    ..cubicTo(11.91, 16.25, 12.25, 16.59, 12.25, 17)
    ..cubicTo(12.25, 17.41, 11.91, 17.75, 11.5, 17.75)
    ..close()),
];

List<(double, Path)> _glyph60() => [
  (0.4, Path()
    ..moveTo(16, 2)
    ..lineTo(8, 2)
    ..cubicTo(4, 2, 2, 4, 2, 8)
    ..lineTo(2, 21)
    ..cubicTo(2, 21.55, 2.45, 22, 3, 22)
    ..lineTo(16, 22)
    ..cubicTo(20, 22, 22, 20, 22, 16)
    ..lineTo(22, 8)
    ..cubicTo(22, 4, 20, 2, 16, 2)
    ..close()),
  (1, Path()
    ..moveTo(17, 8.75)
    ..lineTo(7, 8.75)
    ..cubicTo(6.59, 8.75, 6.25, 9.09, 6.25, 9.5)
    ..cubicTo(6.25, 9.91, 6.59, 10.25, 7, 10.25)
    ..lineTo(17, 10.25)
    ..cubicTo(17.41, 10.25, 17.75, 9.91, 17.75, 9.5)
    ..cubicTo(17.75, 9.09, 17.41, 8.75, 17, 8.75)
    ..close()),
  (1, Path()
    ..moveTo(14, 13.75)
    ..lineTo(7, 13.75)
    ..cubicTo(6.59, 13.75, 6.25, 14.09, 6.25, 14.5)
    ..cubicTo(6.25, 14.91, 6.59, 15.25, 7, 15.25)
    ..lineTo(14, 15.25)
    ..cubicTo(14.41, 15.25, 14.75, 14.91, 14.75, 14.5)
    ..cubicTo(14.75, 14.09, 14.41, 13.75, 14, 13.75)
    ..close()),
];

List<(double, Path)> _glyph61() => [
  (0.4, Path()
    ..moveTo(16.24, 2)
    ..lineTo(7.76, 2)
    ..cubicTo(5, 2, 4, 3, 4, 5.81)
    ..lineTo(4, 18.19)
    ..cubicTo(4, 21, 5, 22, 7.76, 22)
    ..lineTo(16.23, 22)
    ..cubicTo(19, 22, 20, 21, 20, 18.19)
    ..lineTo(20, 5.81)
    ..cubicTo(20, 3, 19, 2, 16.24, 2)
    ..close()),
  (1, Path()
    ..moveTo(14, 6.25)
    ..lineTo(10, 6.25)
    ..cubicTo(9.59, 6.25, 9.25, 5.91, 9.25, 5.5)
    ..cubicTo(9.25, 5.09, 9.59, 4.75, 10, 4.75)
    ..lineTo(14, 4.75)
    ..cubicTo(14.41, 4.75, 14.75, 5.09, 14.75, 5.5)
    ..cubicTo(14.75, 5.91, 14.41, 6.25, 14, 6.25)
    ..close()),
  (1, Path()
    ..moveTo(12, 19.3)
    ..cubicTo(12.9665, 19.3, 13.75, 18.5165, 13.75, 17.55)
    ..cubicTo(13.75, 16.5835, 12.9665, 15.8, 12, 15.8)
    ..cubicTo(11.0335, 15.8, 10.25, 16.5835, 10.25, 17.55)
    ..cubicTo(10.25, 18.5165, 11.0335, 19.3, 12, 19.3)
    ..close()),
];

List<(double, Path)> _glyph62() => [
  (0.4, Path()
    ..moveTo(21.97, 6.41)
    ..lineTo(21.97, 12.91)
    ..lineTo(2, 12.91)
    ..lineTo(2, 6.41)
    ..cubicTo(2, 3.98, 3.98, 2, 6.41, 2)
    ..lineTo(17.56, 2)
    ..cubicTo(19.99, 2, 21.97, 3.98, 21.97, 6.41)
    ..close()),
  (1, Path()
    ..moveTo(2, 12.9199)
    ..lineTo(2, 13.1199)
    ..cubicTo(2, 15.5599, 3.98, 17.5299, 6.41, 17.5299)
    ..lineTo(10.25, 17.5299)
    ..cubicTo(10.8, 17.5299, 11.25, 17.9799, 11.25, 18.5299)
    ..lineTo(11.25, 19.4999)
    ..cubicTo(11.25, 20.0499, 10.8, 20.4999, 10.25, 20.4999)
    ..lineTo(7.83, 20.4999)
    ..cubicTo(7.42, 20.4999, 7.08, 20.8399, 7.08, 21.2499)
    ..cubicTo(7.08, 21.6599, 7.41, 21.9999, 7.83, 21.9999)
    ..lineTo(16.18, 21.9999)
    ..cubicTo(16.59, 21.9999, 16.93, 21.6599, 16.93, 21.2499)
    ..cubicTo(16.93, 20.8399, 16.59, 20.4999, 16.18, 20.4999)
    ..lineTo(13.76, 20.4999)
    ..cubicTo(13.21, 20.4999, 12.76, 20.0499, 12.76, 19.4999)
    ..lineTo(12.76, 18.5299)
    ..cubicTo(12.76, 17.9799, 13.21, 17.5299, 13.76, 17.5299)
    ..lineTo(17.57, 17.5299)
    ..cubicTo(20.01, 17.5299, 21.98, 15.5499, 21.98, 13.1199)
    ..lineTo(21.98, 12.9199)
    ..lineTo(2, 12.9199)
    ..close()),
];

List<(double, Path)> _glyph63() => [
  (1, Path()
    ..moveTo(19.3697, 4.89012)
    ..lineTo(13.5097, 2.28012)
    ..cubicTo(12.6497, 1.90012, 11.3497, 1.90012, 10.4897, 2.28012)
    ..lineTo(4.62969, 4.89012)
    ..cubicTo(3.14969, 5.55012, 2.92969, 6.45012, 2.92969, 6.93012)
    ..cubicTo(2.92969, 7.41012, 3.14969, 8.31012, 4.62969, 8.97012)
    ..lineTo(10.4897, 11.5801)
    ..cubicTo(10.9197, 11.7701, 11.4597, 11.8701, 11.9997, 11.8701)
    ..cubicTo(12.5397, 11.8701, 13.0797, 11.7701, 13.5097, 11.5801)
    ..lineTo(19.3697, 8.97012)
    ..cubicTo(20.8497, 8.31012, 21.0697, 7.41012, 21.0697, 6.93012)
    ..cubicTo(21.0697, 6.45012, 20.8597, 5.55012, 19.3697, 4.89012)
    ..close()),
  (0.4, Path()
    ..moveTo(12.0003, 17.04)
    ..cubicTo(11.6203, 17.04, 11.2403, 16.96, 10.8903, 16.81)
    ..lineTo(4.15031, 13.81)
    ..cubicTo(3.12031, 13.35, 2.32031, 12.12, 2.32031, 10.99)
    ..cubicTo(2.32031, 10.58, 2.65031, 10.25, 3.06031, 10.25)
    ..cubicTo(3.47031, 10.25, 3.80031, 10.58, 3.80031, 10.99)
    ..cubicTo(3.80031, 11.53, 4.25031, 12.23, 4.75031, 12.45)
    ..lineTo(11.4903, 15.45)
    ..cubicTo(11.8103, 15.59, 12.1803, 15.59, 12.5003, 15.45)
    ..lineTo(19.2403, 12.45)
    ..cubicTo(19.7403, 12.23, 20.1903, 11.54, 20.1903, 10.99)
    ..cubicTo(20.1903, 10.58, 20.5203, 10.25, 20.9303, 10.25)
    ..cubicTo(21.3403, 10.25, 21.6703, 10.58, 21.6703, 10.99)
    ..cubicTo(21.6703, 12.11, 20.8703, 13.35, 19.8403, 13.81)
    ..lineTo(13.1003, 16.81)
    ..cubicTo(12.7603, 16.96, 12.3803, 17.04, 12.0003, 17.04)
    ..close()),
  (0.4, Path()
    ..moveTo(12.0003, 22)
    ..cubicTo(11.6203, 22, 11.2403, 21.92, 10.8903, 21.77)
    ..lineTo(4.15031, 18.77)
    ..cubicTo(3.04031, 18.28, 2.32031, 17.17, 2.32031, 15.95)
    ..cubicTo(2.32031, 15.54, 2.65031, 15.21, 3.06031, 15.21)
    ..cubicTo(3.47031, 15.21, 3.80031, 15.54, 3.80031, 15.95)
    ..cubicTo(3.80031, 16.58, 4.17031, 17.15, 4.75031, 17.41)
    ..lineTo(11.4903, 20.41)
    ..cubicTo(11.8103, 20.55, 12.1803, 20.55, 12.5003, 20.41)
    ..lineTo(19.2403, 17.41)
    ..cubicTo(19.8103, 17.16, 20.1903, 16.58, 20.1903, 15.95)
    ..cubicTo(20.1903, 15.54, 20.5203, 15.21, 20.9303, 15.21)
    ..cubicTo(21.3403, 15.21, 21.6703, 15.54, 21.6703, 15.95)
    ..cubicTo(21.6703, 17.17, 20.9503, 18.27, 19.8403, 18.77)
    ..lineTo(13.1003, 21.77)
    ..cubicTo(12.7603, 21.92, 12.3803, 22, 12.0003, 22)
    ..close()),
];

List<(double, Path)> _glyph64() => [
  (0.4, Path()
    ..moveTo(16.19, 2)
    ..lineTo(7.81, 2)
    ..cubicTo(4.17, 2, 2, 4.17, 2, 7.81)
    ..lineTo(2, 16.18)
    ..cubicTo(2, 19.83, 4.17, 22, 7.81, 22)
    ..lineTo(16.18, 22)
    ..cubicTo(19.82, 22, 21.99, 19.83, 21.99, 16.19)
    ..lineTo(21.99, 7.81)
    ..cubicTo(22, 4.17, 19.83, 2, 16.19, 2)
    ..close()),
  (1, Path()
    ..moveTo(16.7475, 7)
    ..lineTo(11.9175, 7)
    ..cubicTo(11.5075, 7, 11.1675, 7.34, 11.1675, 7.75)
    ..cubicTo(11.1675, 8.16, 11.5075, 8.5, 11.9175, 8.5)
    ..lineTo(14.9375, 8.5)
    ..lineTo(7.2175, 16.22)
    ..cubicTo(6.9275, 16.51, 6.9275, 16.99, 7.2175, 17.28)
    ..cubicTo(7.3675, 17.43, 7.5575, 17.5, 7.7475, 17.5)
    ..cubicTo(7.9375, 17.5, 8.1275, 17.43, 8.2775, 17.28)
    ..lineTo(15.9975, 9.56)
    ..lineTo(15.9975, 12.58)
    ..cubicTo(15.9975, 12.99, 16.3375, 13.33, 16.7475, 13.33)
    ..cubicTo(17.1575, 13.33, 17.4975, 12.99, 17.4975, 12.58)
    ..lineTo(17.4975, 7.75)
    ..cubicTo(17.4975, 7.34, 17.1575, 7, 16.7475, 7)
    ..close()),
];

List<(double, Path)> _glyph65() => [
  (0.4, Path()
    ..moveTo(17, 18.4299)
    ..lineTo(13, 18.4299)
    ..lineTo(8.54999, 21.39)
    ..cubicTo(7.88999, 21.83, 7, 21.3599, 7, 20.5599)
    ..lineTo(7, 18.4299)
    ..cubicTo(4, 18.4299, 2, 16.4299, 2, 13.4299)
    ..lineTo(2, 7.42993)
    ..cubicTo(2, 4.42993, 4, 2.42993, 7, 2.42993)
    ..lineTo(17, 2.42993)
    ..cubicTo(20, 2.42993, 22, 4.42993, 22, 7.42993)
    ..lineTo(22, 13.4299)
    ..cubicTo(22, 16.4299, 20, 18.4299, 17, 18.4299)
    ..close()),
  (1, Path()
    ..moveTo(11.9998, 12.1099)
    ..cubicTo(11.5898, 12.1099, 11.2498, 11.7699, 11.2498, 11.3599)
    ..lineTo(11.2498, 11.1499)
    ..cubicTo(11.2498, 9.9899, 12.0998, 9.41989, 12.4198, 9.19989)
    ..cubicTo(12.7898, 8.94989, 12.9098, 8.7799, 12.9098, 8.5199)
    ..cubicTo(12.9098, 8.0199, 12.4998, 7.60986, 11.9998, 7.60986)
    ..cubicTo(11.4998, 7.60986, 11.0898, 8.0199, 11.0898, 8.5199)
    ..cubicTo(11.0898, 8.9299, 10.7498, 9.2699, 10.3398, 9.2699)
    ..cubicTo(9.92984, 9.2699, 9.58984, 8.9299, 9.58984, 8.5199)
    ..cubicTo(9.58984, 7.1899, 10.6698, 6.10986, 11.9998, 6.10986)
    ..cubicTo(13.3298, 6.10986, 14.4098, 7.1899, 14.4098, 8.5199)
    ..cubicTo(14.4098, 9.6599, 13.5698, 10.2299, 13.2598, 10.4399)
    ..cubicTo(12.8698, 10.6999, 12.7498, 10.8699, 12.7498, 11.1499)
    ..lineTo(12.7498, 11.3599)
    ..cubicTo(12.7498, 11.7799, 12.4098, 12.1099, 11.9998, 12.1099)
    ..close()),
  (1, Path()
    ..moveTo(12, 14.6001)
    ..cubicTo(11.58, 14.6001, 11.25, 14.2601, 11.25, 13.8501)
    ..cubicTo(11.25, 13.4401, 11.59, 13.1001, 12, 13.1001)
    ..cubicTo(12.41, 13.1001, 12.75, 13.4401, 12.75, 13.8501)
    ..cubicTo(12.75, 14.2601, 12.42, 14.6001, 12, 14.6001)
    ..close()),
];

List<(double, Path)> _glyph66() => [
  (0.4, Path()
    ..moveTo(21.0802, 8.58003)
    ..lineTo(21.0802, 15.42)
    ..cubicTo(21.0802, 16.54, 20.4802, 17.58, 19.5102, 18.15)
    ..lineTo(13.5702, 21.58)
    ..cubicTo(12.6002, 22.14, 11.4002, 22.14, 10.4202, 21.58)
    ..lineTo(4.48016, 18.15)
    ..cubicTo(3.51016, 17.59, 2.91016, 16.55, 2.91016, 15.42)
    ..lineTo(2.91016, 8.58003)
    ..cubicTo(2.91016, 7.46003, 3.51016, 6.41999, 4.48016, 5.84999)
    ..lineTo(10.4202, 2.42)
    ..cubicTo(11.3902, 1.86, 12.5902, 1.86, 13.5702, 2.42)
    ..lineTo(19.5102, 5.84999)
    ..cubicTo(20.4802, 6.41999, 21.0802, 7.45003, 21.0802, 8.58003)
    ..close()),
  (1, Path()
    ..moveTo(12, 13.75)
    ..cubicTo(11.59, 13.75, 11.25, 13.41, 11.25, 13)
    ..lineTo(11.25, 7.75)
    ..cubicTo(11.25, 7.34, 11.59, 7, 12, 7)
    ..cubicTo(12.41, 7, 12.75, 7.34, 12.75, 7.75)
    ..lineTo(12.75, 13)
    ..cubicTo(12.75, 13.41, 12.41, 13.75, 12, 13.75)
    ..close()),
  (1, Path()
    ..moveTo(12, 17.2499)
    ..cubicTo(11.87, 17.2499, 11.74, 17.2198, 11.62, 17.1698)
    ..cubicTo(11.49, 17.1198, 11.39, 17.0499, 11.29, 16.9599)
    ..cubicTo(11.2, 16.8599, 11.13, 16.7499, 11.07, 16.6299)
    ..cubicTo(11.02, 16.5099, 11, 16.3799, 11, 16.2499)
    ..cubicTo(11, 15.9899, 11.1, 15.7298, 11.29, 15.5398)
    ..cubicTo(11.39, 15.4498, 11.49, 15.3799, 11.62, 15.3299)
    ..cubicTo(11.99, 15.1699, 12.43, 15.2598, 12.71, 15.5398)
    ..cubicTo(12.8, 15.6398, 12.87, 15.7399, 12.92, 15.8699)
    ..cubicTo(12.97, 15.9899, 13, 16.1199, 13, 16.2499)
    ..cubicTo(13, 16.3799, 12.97, 16.5099, 12.92, 16.6299)
    ..cubicTo(12.87, 16.7499, 12.8, 16.8599, 12.71, 16.9599)
    ..cubicTo(12.52, 17.1499, 12.27, 17.2499, 12, 17.2499)
    ..close()),
];

List<(double, Path)> _glyph67() => [
  (0.4, Path()
    ..moveTo(17, 20.5)
    ..lineTo(7, 20.5)
    ..cubicTo(4, 20.5, 2, 19, 2, 15.5)
    ..lineTo(2, 8.5)
    ..cubicTo(2, 5, 4, 3.5, 7, 3.5)
    ..lineTo(17, 3.5)
    ..cubicTo(20, 3.5, 22, 5, 22, 8.5)
    ..lineTo(22, 15.5)
    ..cubicTo(22, 19, 20, 20.5, 17, 20.5)
    ..close()),
  (1, Path()
    ..moveTo(12.0008, 12.87)
    ..cubicTo(11.1608, 12.87, 10.3108, 12.61, 9.66076, 12.08)
    ..lineTo(6.53075, 9.57997)
    ..cubicTo(6.21075, 9.31997, 6.15076, 8.84997, 6.41076, 8.52997)
    ..cubicTo(6.67076, 8.20997, 7.14076, 8.14997, 7.46076, 8.40997)
    ..lineTo(10.5908, 10.91)
    ..cubicTo(11.3508, 11.52, 12.6407, 11.52, 13.4007, 10.91)
    ..lineTo(16.5308, 8.40997)
    ..cubicTo(16.8508, 8.14997, 17.3308, 8.19997, 17.5808, 8.52997)
    ..cubicTo(17.8408, 8.84997, 17.7908, 9.32997, 17.4608, 9.57997)
    ..lineTo(14.3308, 12.08)
    ..cubicTo(13.6908, 12.61, 12.8408, 12.87, 12.0008, 12.87)
    ..close()),
];

List<(double, Path)> _glyph68() => [
  (0.4, Path()
    ..moveTo(16.19, 2)
    ..lineTo(7.81, 2)
    ..cubicTo(4.17, 2, 2, 4.17, 2, 7.81)
    ..lineTo(2, 16.18)
    ..cubicTo(2, 19.83, 4.17, 22, 7.81, 22)
    ..lineTo(16.18, 22)
    ..cubicTo(19.82, 22, 21.99, 19.83, 21.99, 16.19)
    ..lineTo(21.99, 7.81)
    ..cubicTo(22, 4.17, 19.83, 2, 16.19, 2)
    ..close()),
  (1, Path()
    ..moveTo(7, 14.3499)
    ..cubicTo(6.59, 14.3499, 6.25, 14.0099, 6.25, 13.5999)
    ..lineTo(6.25, 10.3999)
    ..cubicTo(6.25, 9.9899, 6.59, 9.6499, 7, 9.6499)
    ..cubicTo(7.41, 9.6499, 7.75, 9.9899, 7.75, 10.3999)
    ..lineTo(7.75, 13.6099)
    ..cubicTo(7.75, 14.0199, 7.41, 14.3499, 7, 14.3499)
    ..close()),
  (1, Path()
    ..moveTo(12, 16.0902)
    ..cubicTo(11.59, 16.0902, 11.25, 15.7502, 11.25, 15.3402)
    ..lineTo(11.25, 8.66016)
    ..cubicTo(11.25, 8.25016, 11.59, 7.91016, 12, 7.91016)
    ..cubicTo(12.41, 7.91016, 12.75, 8.25016, 12.75, 8.66016)
    ..lineTo(12.75, 15.3402)
    ..cubicTo(12.75, 15.7502, 12.41, 16.0902, 12, 16.0902)
    ..close()),
  (1, Path()
    ..moveTo(17, 14.3499)
    ..cubicTo(16.59, 14.3499, 16.25, 14.0099, 16.25, 13.5999)
    ..lineTo(16.25, 10.3999)
    ..cubicTo(16.25, 9.9899, 16.59, 9.6499, 17, 9.6499)
    ..cubicTo(17.41, 9.6499, 17.75, 9.9899, 17.75, 10.3999)
    ..lineTo(17.75, 13.6099)
    ..cubicTo(17.75, 14.0199, 17.41, 14.3499, 17, 14.3499)
    ..close()),
];

List<(double, Path)> _glyph69() => [
  (0.4, Path()
    ..moveTo(19.3198, 10)
    ..lineTo(4.68977, 10)
    ..cubicTo(3.20977, 10, 2.00977, 8.79001, 2.00977, 7.32001)
    ..lineTo(2.00977, 4.69001)
    ..cubicTo(2.00977, 3.21001, 3.21977, 2.01001, 4.68977, 2.01001)
    ..lineTo(19.3198, 2.01001)
    ..cubicTo(20.7998, 2.01001, 21.9998, 3.22001, 21.9998, 4.69001)
    ..lineTo(21.9998, 7.32001)
    ..cubicTo(21.9998, 8.79001, 20.7898, 10, 19.3198, 10)
    ..close()),
  (0.4, Path()
    ..moveTo(19.3198, 22)
    ..lineTo(4.68977, 22)
    ..cubicTo(3.20977, 22, 2.00977, 20.79, 2.00977, 19.32)
    ..lineTo(2.00977, 16.69)
    ..cubicTo(2.00977, 15.21, 3.21977, 14.01, 4.68977, 14.01)
    ..lineTo(19.3198, 14.01)
    ..cubicTo(20.7998, 14.01, 21.9998, 15.22, 21.9998, 16.69)
    ..lineTo(21.9998, 19.32)
    ..cubicTo(21.9998, 20.79, 20.7898, 22, 19.3198, 22)
    ..close()),
  (1, Path()
    ..moveTo(6, 7.75)
    ..cubicTo(5.59, 7.75, 5.25, 7.41, 5.25, 7)
    ..lineTo(5.25, 5)
    ..cubicTo(5.25, 4.59, 5.59, 4.25, 6, 4.25)
    ..cubicTo(6.41, 4.25, 6.75, 4.59, 6.75, 5)
    ..lineTo(6.75, 7)
    ..cubicTo(6.75, 7.41, 6.41, 7.75, 6, 7.75)
    ..close()),
  (1, Path()
    ..moveTo(10, 7.75)
    ..cubicTo(9.59, 7.75, 9.25, 7.41, 9.25, 7)
    ..lineTo(9.25, 5)
    ..cubicTo(9.25, 4.59, 9.59, 4.25, 10, 4.25)
    ..cubicTo(10.41, 4.25, 10.75, 4.59, 10.75, 5)
    ..lineTo(10.75, 7)
    ..cubicTo(10.75, 7.41, 10.41, 7.75, 10, 7.75)
    ..close()),
  (1, Path()
    ..moveTo(6, 19.75)
    ..cubicTo(5.59, 19.75, 5.25, 19.41, 5.25, 19)
    ..lineTo(5.25, 17)
    ..cubicTo(5.25, 16.59, 5.59, 16.25, 6, 16.25)
    ..cubicTo(6.41, 16.25, 6.75, 16.59, 6.75, 17)
    ..lineTo(6.75, 19)
    ..cubicTo(6.75, 19.41, 6.41, 19.75, 6, 19.75)
    ..close()),
  (1, Path()
    ..moveTo(10, 19.75)
    ..cubicTo(9.59, 19.75, 9.25, 19.41, 9.25, 19)
    ..lineTo(9.25, 17)
    ..cubicTo(9.25, 16.59, 9.59, 16.25, 10, 16.25)
    ..cubicTo(10.41, 16.25, 10.75, 16.59, 10.75, 17)
    ..lineTo(10.75, 19)
    ..cubicTo(10.75, 19.41, 10.41, 19.75, 10, 19.75)
    ..close()),
  (1, Path()
    ..moveTo(18, 6.75)
    ..lineTo(14, 6.75)
    ..cubicTo(13.59, 6.75, 13.25, 6.41, 13.25, 6)
    ..cubicTo(13.25, 5.59, 13.59, 5.25, 14, 5.25)
    ..lineTo(18, 5.25)
    ..cubicTo(18.41, 5.25, 18.75, 5.59, 18.75, 6)
    ..cubicTo(18.75, 6.41, 18.41, 6.75, 18, 6.75)
    ..close()),
  (1, Path()
    ..moveTo(18, 18.75)
    ..lineTo(14, 18.75)
    ..cubicTo(13.59, 18.75, 13.25, 18.41, 13.25, 18)
    ..cubicTo(13.25, 17.59, 13.59, 17.25, 14, 17.25)
    ..lineTo(18, 17.25)
    ..cubicTo(18.41, 17.25, 18.75, 17.59, 18.75, 18)
    ..cubicTo(18.75, 18.41, 18.41, 18.75, 18, 18.75)
    ..close()),
];

List<(double, Path)> _glyph70() => [
  (0.4, Path()
    ..moveTo(14.9, 2)
    ..lineTo(9.10001, 2)
    ..cubicTo(8.42001, 2, 7.46, 2.4, 6.98, 2.88)
    ..lineTo(2.88, 6.98001)
    ..cubicTo(2.4, 7.46001, 2, 8.42001, 2, 9.10001)
    ..lineTo(2, 14.9)
    ..cubicTo(2, 15.58, 2.4, 16.54, 2.88, 17.02)
    ..lineTo(6.98, 21.12)
    ..cubicTo(7.46, 21.6, 8.42001, 22, 9.10001, 22)
    ..lineTo(14.9, 22)
    ..cubicTo(15.58, 22, 16.54, 21.6, 17.02, 21.12)
    ..lineTo(21.12, 17.02)
    ..cubicTo(21.6, 16.54, 22, 15.58, 22, 14.9)
    ..lineTo(22, 9.10001)
    ..cubicTo(22, 8.42001, 21.6, 7.46001, 21.12, 6.98001)
    ..lineTo(17.02, 2.88)
    ..cubicTo(16.54, 2.4, 15.58, 2, 14.9, 2)
    ..close()),
  (1, Path()
    ..moveTo(3.02094, 21.75)
    ..cubicTo(2.83094, 21.75, 2.64094, 21.68, 2.49094, 21.53)
    ..cubicTo(2.20094, 21.24, 2.20094, 20.76, 2.49094, 20.47)
    ..lineTo(20.4709, 2.48996)
    ..cubicTo(20.7609, 2.19996, 21.2409, 2.19996, 21.5309, 2.48996)
    ..cubicTo(21.8209, 2.77996, 21.8209, 3.25996, 21.5309, 3.54996)
    ..lineTo(3.55094, 21.53)
    ..cubicTo(3.41094, 21.68, 3.22094, 21.75, 3.02094, 21.75)
    ..close()),
];

List<(double, Path)> _glyph71() => [
  (0.4, Path()
    ..moveTo(16.19, 2)
    ..lineTo(7.81, 2)
    ..cubicTo(4.17, 2, 2, 4.17, 2, 7.81)
    ..lineTo(2, 16.18)
    ..cubicTo(2, 19.83, 4.17, 22, 7.81, 22)
    ..lineTo(16.18, 22)
    ..cubicTo(19.82, 22, 21.99, 19.83, 21.99, 16.19)
    ..lineTo(21.99, 7.81)
    ..cubicTo(22, 4.17, 19.83, 2, 16.19, 2)
    ..close()),
  (1, Path()
    ..moveTo(17, 8.25)
    ..lineTo(7, 8.25)
    ..cubicTo(6.59, 8.25, 6.25, 7.91, 6.25, 7.5)
    ..cubicTo(6.25, 7.09, 6.59, 6.75, 7, 6.75)
    ..lineTo(17, 6.75)
    ..cubicTo(17.41, 6.75, 17.75, 7.09, 17.75, 7.5)
    ..cubicTo(17.75, 7.91, 17.41, 8.25, 17, 8.25)
    ..close()),
  (1, Path()
    ..moveTo(17, 12.75)
    ..lineTo(7, 12.75)
    ..cubicTo(6.59, 12.75, 6.25, 12.41, 6.25, 12)
    ..cubicTo(6.25, 11.59, 6.59, 11.25, 7, 11.25)
    ..lineTo(17, 11.25)
    ..cubicTo(17.41, 11.25, 17.75, 11.59, 17.75, 12)
    ..cubicTo(17.75, 12.41, 17.41, 12.75, 17, 12.75)
    ..close()),
  (1, Path()
    ..moveTo(17, 17.25)
    ..lineTo(7, 17.25)
    ..cubicTo(6.59, 17.25, 6.25, 16.91, 6.25, 16.5)
    ..cubicTo(6.25, 16.09, 6.59, 15.75, 7, 15.75)
    ..lineTo(17, 15.75)
    ..cubicTo(17.41, 15.75, 17.75, 16.09, 17.75, 16.5)
    ..cubicTo(17.75, 16.91, 17.41, 17.25, 17, 17.25)
    ..close()),
];

List<(double, Path)> _glyph72() => [
  (1, Path()
    ..moveTo(3, 16.5)
    ..cubicTo(2.59, 16.5, 2.25, 16.16, 2.25, 15.75)
    ..lineTo(2.25, 8.25)
    ..cubicTo(2.25, 7.84, 2.59, 7.5, 3, 7.5)
    ..cubicTo(3.41, 7.5, 3.75, 7.84, 3.75, 8.25)
    ..lineTo(3.75, 15.75)
    ..cubicTo(3.75, 16.16, 3.41, 16.5, 3, 16.5)
    ..close()),
  (0.4, Path()
    ..moveTo(7.5, 19)
    ..cubicTo(7.09, 19, 6.75, 18.66, 6.75, 18.25)
    ..lineTo(6.75, 5.75)
    ..cubicTo(6.75, 5.34, 7.09, 5, 7.5, 5)
    ..cubicTo(7.91, 5, 8.25, 5.34, 8.25, 5.75)
    ..lineTo(8.25, 18.25)
    ..cubicTo(8.25, 18.66, 7.91, 19, 7.5, 19)
    ..close()),
  (1, Path()
    ..moveTo(12, 21.5)
    ..cubicTo(11.59, 21.5, 11.25, 21.16, 11.25, 20.75)
    ..lineTo(11.25, 3.25)
    ..cubicTo(11.25, 2.84, 11.59, 2.5, 12, 2.5)
    ..cubicTo(12.41, 2.5, 12.75, 2.84, 12.75, 3.25)
    ..lineTo(12.75, 20.75)
    ..cubicTo(12.75, 21.16, 12.41, 21.5, 12, 21.5)
    ..close()),
  (0.4, Path()
    ..moveTo(16.5, 19)
    ..cubicTo(16.09, 19, 15.75, 18.66, 15.75, 18.25)
    ..lineTo(15.75, 5.75)
    ..cubicTo(15.75, 5.34, 16.09, 5, 16.5, 5)
    ..cubicTo(16.91, 5, 17.25, 5.34, 17.25, 5.75)
    ..lineTo(17.25, 18.25)
    ..cubicTo(17.25, 18.66, 16.91, 19, 16.5, 19)
    ..close()),
  (1, Path()
    ..moveTo(21, 16.5)
    ..cubicTo(20.59, 16.5, 20.25, 16.16, 20.25, 15.75)
    ..lineTo(20.25, 8.25)
    ..cubicTo(20.25, 7.84, 20.59, 7.5, 21, 7.5)
    ..cubicTo(21.41, 7.5, 21.75, 7.84, 21.75, 8.25)
    ..lineTo(21.75, 15.75)
    ..cubicTo(21.75, 16.16, 21.41, 16.5, 21, 16.5)
    ..close()),
];

List<(double, Path)> _glyph73() => [
  (1, Path()
    ..moveTo(18.5, 22.75)
    ..cubicTo(16.16, 22.75, 14.25, 20.84, 14.25, 18.5)
    ..lineTo(14.25, 18)
    ..cubicTo(14.25, 17.59, 14.59, 17.25, 15, 17.25)
    ..cubicTo(15.41, 17.25, 15.75, 17.59, 15.75, 18)
    ..lineTo(15.75, 18.5)
    ..cubicTo(15.75, 20.02, 16.98, 21.25, 18.5, 21.25)
    ..cubicTo(20.02, 21.25, 21.25, 20.02, 21.25, 18.5)
    ..cubicTo(21.25, 16.98, 20.02, 15.75, 18.5, 15.75)
    ..lineTo(2, 15.75)
    ..cubicTo(1.59, 15.75, 1.25, 15.41, 1.25, 15)
    ..cubicTo(1.25, 14.59, 1.59, 14.25, 2, 14.25)
    ..lineTo(18.5, 14.25)
    ..cubicTo(20.84, 14.25, 22.75, 16.16, 22.75, 18.5)
    ..cubicTo(22.75, 20.84, 20.84, 22.75, 18.5, 22.75)
    ..close()),
  (0.4, Path()
    ..moveTo(18.5, 12.75)
    ..lineTo(2, 12.75)
    ..cubicTo(1.59, 12.75, 1.25, 12.41, 1.25, 12)
    ..cubicTo(1.25, 11.59, 1.59, 11.25, 2, 11.25)
    ..lineTo(18.5, 11.25)
    ..cubicTo(20.02, 11.25, 21.25, 10.02, 21.25, 8.5)
    ..cubicTo(21.25, 6.98, 20.02, 5.75, 18.5, 5.75)
    ..cubicTo(16.98, 5.75, 15.75, 6.98, 15.75, 8.5)
    ..lineTo(15.75, 9)
    ..cubicTo(15.75, 9.41, 15.41, 9.75, 15, 9.75)
    ..cubicTo(14.59, 9.75, 14.25, 9.41, 14.25, 9)
    ..lineTo(14.25, 8.5)
    ..cubicTo(14.25, 6.16, 16.16, 4.25, 18.5, 4.25)
    ..cubicTo(20.84, 4.25, 22.75, 6.16, 22.75, 8.5)
    ..cubicTo(22.75, 10.84, 20.84, 12.75, 18.5, 12.75)
    ..close()),
  (1, Path()
    ..moveTo(9.31, 9.75012)
    ..lineTo(2, 9.75012)
    ..cubicTo(1.59, 9.75012, 1.25, 9.41012, 1.25, 9.00012)
    ..cubicTo(1.25, 8.59012, 1.59, 8.25012, 2, 8.25012)
    ..lineTo(9.31, 8.25012)
    ..cubicTo(10.38, 8.25012, 11.25, 7.38012, 11.25, 6.31012)
    ..cubicTo(11.25, 5.24012, 10.38, 4.37012, 9.31, 4.37012)
    ..cubicTo(8.24, 4.37012, 7.37, 5.24012, 7.37, 6.31012)
    ..lineTo(7.37, 6.69012)
    ..cubicTo(7.37, 7.10012, 7.03, 7.44012, 6.62, 7.44012)
    ..cubicTo(6.21, 7.44012, 5.87, 7.11012, 5.87, 6.69012)
    ..lineTo(5.87, 6.31012)
    ..cubicTo(5.87, 4.41012, 7.41, 2.87012, 9.31, 2.87012)
    ..cubicTo(11.21, 2.87012, 12.75, 4.41012, 12.75, 6.31012)
    ..cubicTo(12.75, 8.21012, 11.21, 9.75012, 9.31, 9.75012)
    ..close()),
];

List<(double, Path)> _glyph74() => [
  (0.4, Path()
    ..moveTo(7.81, 2)
    ..lineTo(16.18, 2)
    ..cubicTo(19.83, 2, 22, 4.17, 22, 7.81)
    ..lineTo(22, 16.18)
    ..cubicTo(22, 19.82, 19.83, 21.99, 16.19, 21.99)
    ..lineTo(7.81, 21.99)
    ..cubicTo(4.17, 22, 2, 19.83, 2, 16.19)
    ..lineTo(2, 7.81)
    ..cubicTo(2, 4.17, 4.17, 2, 7.81, 2)
    ..close()),
  (1, Path()
    ..moveTo(10.2405, 6.25)
    ..cubicTo(9.82047, 6.25, 9.49047, 6.59, 9.49047, 7)
    ..lineTo(9.49047, 15.19)
    ..lineTo(7.82047, 13.52)
    ..cubicTo(7.53047, 13.23, 7.05047, 13.23, 6.76047, 13.52)
    ..cubicTo(6.47047, 13.81, 6.47047, 14.29, 6.76047, 14.58)
    ..lineTo(9.71047, 17.53)
    ..cubicTo(9.78047, 17.6, 9.86047, 17.65, 9.95047, 17.69)
    ..cubicTo(10.0405, 17.73, 10.1405, 17.75, 10.2405, 17.75)
    ..cubicTo(10.3405, 17.75, 10.4305, 17.73, 10.5305, 17.69)
    ..cubicTo(10.7105, 17.61, 10.8605, 17.47, 10.9405, 17.28)
    ..cubicTo(10.9805, 17.19, 11.0005, 17.09, 11.0005, 16.99)
    ..lineTo(11.0005, 7)
    ..cubicTo(10.9905, 6.59, 10.6505, 6.25, 10.2405, 6.25)
    ..close()),
  (1, Path()
    ..moveTo(17.2398, 9.42)
    ..lineTo(14.2898, 6.47)
    ..cubicTo(14.2198, 6.4, 14.1398, 6.35, 14.0498, 6.31)
    ..cubicTo(13.8698, 6.23, 13.6598, 6.23, 13.4798, 6.31)
    ..cubicTo(13.2998, 6.39, 13.1498, 6.53, 13.0698, 6.72)
    ..cubicTo(13.0298, 6.81, 13.0098, 6.9, 13.0098, 7)
    ..lineTo(13.0098, 17)
    ..cubicTo(13.0098, 17.41, 13.3498, 17.75, 13.7598, 17.75)
    ..cubicTo(14.1698, 17.75, 14.5098, 17.41, 14.5098, 17)
    ..lineTo(14.5098, 8.81)
    ..lineTo(16.1798, 10.48)
    ..cubicTo(16.3298, 10.63, 16.5198, 10.7, 16.7098, 10.7)
    ..cubicTo(16.8998, 10.7, 17.0898, 10.63, 17.2398, 10.48)
    ..cubicTo(17.5298, 10.19, 17.5298, 9.71, 17.2398, 9.42)
    ..close()),
];

List<(double, Path)> _glyph75() => [
  (1, Path()
    ..moveTo(16, 12.9)
    ..lineTo(16, 17.1)
    ..cubicTo(16, 20.6, 14.6, 22, 11.1, 22)
    ..lineTo(6.9, 22)
    ..cubicTo(3.4, 22, 2, 20.6, 2, 17.1)
    ..lineTo(2, 12.9)
    ..cubicTo(2, 9.4, 3.4, 8, 6.9, 8)
    ..lineTo(11.1, 8)
    ..cubicTo(14.6, 8, 16, 9.4, 16, 12.9)
    ..close()),
  (0.4, Path()
    ..moveTo(17.0998, 2)
    ..lineTo(12.8998, 2)
    ..cubicTo(9.44976, 2, 8.04977, 3.37, 8.00977, 6.75)
    ..lineTo(11.0998, 6.75)
    ..cubicTo(15.2998, 6.75, 17.2498, 8.7, 17.2498, 12.9)
    ..lineTo(17.2498, 15.99)
    ..cubicTo(20.6298, 15.95, 21.9998, 14.55, 21.9998, 11.1)
    ..lineTo(21.9998, 6.9)
    ..cubicTo(21.9998, 3.4, 20.5998, 2, 17.0998, 2)
    ..close()),
];

List<(double, Path)> _glyph76() => [
  (0.4, Path()
    ..moveTo(21.74, 9.44)
    ..lineTo(2, 9.44)
    ..lineTo(2, 6.42)
    ..cubicTo(2, 3.98, 3.98, 2, 6.42, 2)
    ..lineTo(8.75, 2)
    ..cubicTo(10.38, 2, 10.89, 2.53, 11.54, 3.4)
    ..lineTo(12.94, 5.26)
    ..cubicTo(13.25, 5.67, 13.29, 5.73, 13.87, 5.73)
    ..lineTo(16.66, 5.73)
    ..cubicTo(19.03, 5.72, 21.05, 7.28, 21.74, 9.44)
    ..close()),
  (1, Path()
    ..moveTo(21.99, 10.8399)
    ..cubicTo(21.97, 10.3499, 21.89, 9.88994, 21.74, 9.43994)
    ..lineTo(2, 9.43994)
    ..lineTo(2, 16.6499)
    ..cubicTo(2, 19.5999, 4.4, 21.9999, 7.35, 21.9999)
    ..lineTo(16.65, 21.9999)
    ..cubicTo(19.6, 21.9999, 22, 19.5999, 22, 16.6499)
    ..lineTo(22, 11.0699)
    ..cubicTo(22, 10.9999, 22, 10.9099, 21.99, 10.8399)
    ..close()
    ..moveTo(14.5, 16.2499)
    ..lineTo(12.81, 16.2499)
    ..lineTo(12.81, 17.9999)
    ..cubicTo(12.81, 18.4099, 12.47, 18.7499, 12.06, 18.7499)
    ..cubicTo(11.65, 18.7499, 11.31, 18.4099, 11.31, 17.9999)
    ..lineTo(11.31, 16.2499)
    ..lineTo(9.5, 16.2499)
    ..cubicTo(9.09, 16.2499, 8.75, 15.9099, 8.75, 15.4999)
    ..cubicTo(8.75, 15.0899, 9.09, 14.7499, 9.5, 14.7499)
    ..lineTo(11.31, 14.7499)
    ..lineTo(11.31, 12.9999)
    ..cubicTo(11.31, 12.5899, 11.65, 12.2499, 12.06, 12.2499)
    ..cubicTo(12.47, 12.2499, 12.81, 12.5899, 12.81, 12.9999)
    ..lineTo(12.81, 14.7499)
    ..lineTo(14.5, 14.7499)
    ..cubicTo(14.91, 14.7499, 15.25, 15.0899, 15.25, 15.4999)
    ..cubicTo(15.25, 15.9099, 14.91, 16.2499, 14.5, 16.2499)
    ..close()),
];

List<(double, Path)> _glyph77() => [
  (0.4, Path()
    ..moveTo(21, 22)
    ..lineTo(3, 22)
    ..cubicTo(2.59, 22, 2.25, 21.66, 2.25, 21.25)
    ..cubicTo(2.25, 20.84, 2.59, 20.5, 3, 20.5)
    ..lineTo(21, 20.5)
    ..cubicTo(21.41, 20.5, 21.75, 20.84, 21.75, 21.25)
    ..cubicTo(21.75, 21.66, 21.41, 22, 21, 22)
    ..close()),
  (0.4, Path()
    ..moveTo(19.0206, 3.48016)
    ..cubicTo(17.0806, 1.54016, 15.1806, 1.49016, 13.1906, 3.48016)
    ..lineTo(11.9806, 4.69016)
    ..cubicTo(11.8806, 4.79016, 11.8406, 4.95016, 11.8806, 5.09016)
    ..cubicTo(12.6406, 7.74016, 14.7606, 9.86016, 17.4106, 10.6202)
    ..cubicTo(17.4506, 10.6302, 17.4906, 10.6402, 17.5306, 10.6402)
    ..cubicTo(17.6406, 10.6402, 17.7406, 10.6002, 17.8206, 10.5202)
    ..lineTo(19.0206, 9.31016)
    ..cubicTo(20.0106, 8.33016, 20.4906, 7.38016, 20.4906, 6.42016)
    ..cubicTo(20.5006, 5.43016, 20.0206, 4.47016, 19.0206, 3.48016)
    ..close()),
  (1, Path()
    ..moveTo(15.6103, 11.5298)
    ..cubicTo(15.3203, 11.3898, 15.0403, 11.2498, 14.7703, 11.0898)
    ..cubicTo(14.5503, 10.9598, 14.3403, 10.8198, 14.1303, 10.6698)
    ..cubicTo(13.9603, 10.5598, 13.7603, 10.3998, 13.5703, 10.2398)
    ..cubicTo(13.5503, 10.2298, 13.4803, 10.1698, 13.4003, 10.0898)
    ..cubicTo(13.0703, 9.8098, 12.7003, 9.4498, 12.3703, 9.0498)
    ..cubicTo(12.3403, 9.0298, 12.2903, 8.9598, 12.2203, 8.8698)
    ..cubicTo(12.1203, 8.7498, 11.9503, 8.5498, 11.8003, 8.3198)
    ..cubicTo(11.6803, 8.1698, 11.5403, 7.9498, 11.4103, 7.7298)
    ..cubicTo(11.2503, 7.4598, 11.1103, 7.1898, 10.9703, 6.9098)
    ..cubicTo(10.8303, 6.6098, 10.7203, 6.3198, 10.6203, 6.0498)
    ..lineTo(4.34032, 12.3298)
    ..cubicTo(4.21032, 12.4598, 4.09032, 12.7098, 4.06032, 12.8798)
    ..lineTo(3.52032, 16.7098)
    ..cubicTo(3.42032, 17.3898, 3.61032, 18.0298, 4.03032, 18.4598)
    ..cubicTo(4.39032, 18.8098, 4.89032, 18.9998, 5.43032, 18.9998)
    ..cubicTo(5.55032, 18.9998, 5.67032, 18.9898, 5.79032, 18.9698)
    ..lineTo(9.63032, 18.4298)
    ..cubicTo(9.81032, 18.3998, 10.0603, 18.2798, 10.1803, 18.1498)
    ..lineTo(16.4603, 11.8698)
    ..cubicTo(16.1803, 11.7698, 15.9103, 11.6598, 15.6103, 11.5298)
    ..close()),
];

List<(double, Path)> _glyph78() => [
  (0.4, Path()
    ..moveTo(21.6509, 10.03)
    ..cubicTo(21.2609, 9.46997, 20.5709, 9.14997, 19.7809, 9.14997)
    ..lineTo(15.6809, 9.14997)
    ..cubicTo(15.4109, 9.14997, 15.1609, 9.03998, 14.9909, 8.83998)
    ..cubicTo(14.8109, 8.63998, 14.7409, 8.35997, 14.7809, 8.06997)
    ..lineTo(15.2909, 4.78997)
    ..cubicTo(15.5109, 3.80997, 14.8609, 2.70998, 13.8809, 2.37998)
    ..cubicTo(12.9709, 2.03998, 11.9009, 2.49998, 11.4709, 3.14998)
    ..lineTo(7.25086, 9.41998)
    ..lineTo(7.13086, 9.61998)
    ..lineTo(7.13086, 18.46)
    ..lineTo(7.28086, 18.61)
    ..lineTo(10.4509, 21.06)
    ..cubicTo(10.8709, 21.48, 11.8209, 21.71, 12.4909, 21.71)
    ..lineTo(16.3909, 21.71)
    ..cubicTo(17.7309, 21.71, 19.0809, 20.7, 19.3809, 19.47)
    ..lineTo(21.8409, 11.98)
    ..cubicTo(22.1009, 11.27, 22.0309, 10.58, 21.6509, 10.03)
    ..close()),
  (1, Path()
    ..moveTo(5.21, 6.37988)
    ..lineTo(4.18, 6.37988)
    ..cubicTo(2.63, 6.37988, 2, 6.97988, 2, 8.45988)
    ..lineTo(2, 18.5199)
    ..cubicTo(2, 19.9999, 2.63, 20.5999, 4.18, 20.5999)
    ..lineTo(5.21, 20.5999)
    ..cubicTo(6.76, 20.5999, 7.39, 19.9999, 7.39, 18.5199)
    ..lineTo(7.39, 8.45988)
    ..cubicTo(7.39, 6.97988, 6.76, 6.37988, 5.21, 6.37988)
    ..close()),
];

List<(double, Path)> _glyph79() => [
  (0.4, Path()
    ..moveTo(10.7509, 2.45007)
    ..cubicTo(11.4409, 1.86007, 12.5709, 1.86007, 13.2709, 2.45007)
    ..lineTo(14.8509, 3.81007)
    ..cubicTo(15.1509, 4.07007, 15.7109, 4.28007, 16.1109, 4.28007)
    ..lineTo(17.8109, 4.28007)
    ..cubicTo(18.8709, 4.28007, 19.7409, 5.15007, 19.7409, 6.21007)
    ..lineTo(19.7409, 7.91007)
    ..cubicTo(19.7409, 8.30007, 19.9509, 8.87007, 20.2109, 9.17007)
    ..lineTo(21.5709, 10.7501)
    ..cubicTo(22.1609, 11.4401, 22.1609, 12.5701, 21.5709, 13.2701)
    ..lineTo(20.2109, 14.8501)
    ..cubicTo(19.9509, 15.1501, 19.7409, 15.7101, 19.7409, 16.1101)
    ..lineTo(19.7409, 17.8101)
    ..cubicTo(19.7409, 18.8701, 18.8709, 19.7401, 17.8109, 19.7401)
    ..lineTo(16.1109, 19.7401)
    ..cubicTo(15.7209, 19.7401, 15.1509, 19.9501, 14.8509, 20.2101)
    ..lineTo(13.2709, 21.5701)
    ..cubicTo(12.5809, 22.1601, 11.4509, 22.1601, 10.7509, 21.5701)
    ..lineTo(9.17086, 20.2101)
    ..cubicTo(8.87086, 19.9501, 8.31086, 19.7401, 7.91086, 19.7401)
    ..lineTo(6.18086, 19.7401)
    ..cubicTo(5.12086, 19.7401, 4.25086, 18.8701, 4.25086, 17.8101)
    ..lineTo(4.25086, 16.1001)
    ..cubicTo(4.25086, 15.7101, 4.04086, 15.1501, 3.79086, 14.8501)
    ..lineTo(2.44086, 13.2601)
    ..cubicTo(1.86086, 12.5701, 1.86086, 11.4501, 2.44086, 10.7601)
    ..lineTo(3.79086, 9.17007)
    ..cubicTo(4.04086, 8.87007, 4.25086, 8.31007, 4.25086, 7.92007)
    ..lineTo(4.25086, 6.20007)
    ..cubicTo(4.25086, 5.14007, 5.12086, 4.27007, 6.18086, 4.27007)
    ..lineTo(7.91086, 4.27007)
    ..cubicTo(8.30086, 4.27007, 8.87086, 4.06007, 9.17086, 3.80007)
    ..lineTo(10.7509, 2.45007)
    ..close()),
  (1, Path()
    ..moveTo(10.7905, 15.17)
    ..cubicTo(10.5905, 15.17, 10.4005, 15.09, 10.2605, 14.95)
    ..lineTo(7.84055, 12.53)
    ..cubicTo(7.55055, 12.24, 7.55055, 11.76, 7.84055, 11.47)
    ..cubicTo(8.13055, 11.18, 8.61055, 11.18, 8.90055, 11.47)
    ..lineTo(10.7905, 13.36)
    ..lineTo(15.0905, 9.06003)
    ..cubicTo(15.3805, 8.77003, 15.8605, 8.77003, 16.1505, 9.06003)
    ..cubicTo(16.4405, 9.35003, 16.4405, 9.83003, 16.1505, 10.12)
    ..lineTo(11.3205, 14.95)
    ..cubicTo(11.1805, 15.09, 10.9905, 15.17, 10.7905, 15.17)
    ..close()),
];


// Original adaptation: clock face, counter-clockwise history arrow and hands.
List<(double, Path)> _historyGlyph() => [
  (.4, Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 7.2))),
  (1, Path()
    ..arcTo(const Rect.fromLTWH(2, 2, 20, 20), -2.45, 5.55, true)
    ..lineTo(4.2, 12.3)
    ..arcTo(const Rect.fromLTWH(4.2, 4.2, 15.6, 15.6), 3.1, -5.55, false)
    ..close()
    ..moveTo(1.8, 3.3)
    ..lineTo(1.8, 10.1)
    ..lineTo(8.5, 10.1)
    ..lineTo(5.4, 7)
    ..close()),
  (1, Path()
    ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(10.9, 6.8, 2.2, 6.5), const Radius.circular(1.1)))
    ..moveTo(11.3, 12.9)
    ..lineTo(15.4, 15.6)
    ..quadraticBezierTo(16.4, 16.3, 17, 15.3)
    ..quadraticBezierTo(17.6, 14.4, 16.5, 13.7)
    ..lineTo(12.5, 11)
    ..close()),
];

// PUI Demo: Box 2.
List<(double, Path)> _extraGlyph0() => [
  (0.4, Path()
    ..moveTo(5.32914, 19.42)
    ..cubicTo(5.21914, 19.42, 5.09914, 19.39, 4.99914, 19.34)
    ..lineTo(2.77914, 18.23)
    ..cubicTo(2.52914, 18.1, 2.36914, 17.84, 2.36914, 17.56)
    ..lineTo(2.36914, 14.78)
    ..cubicTo(2.36914, 14.37, 2.70914, 14.03, 3.11914, 14.03)
    ..cubicTo(3.52914, 14.03, 3.86914, 14.37, 3.86914, 14.78)
    ..lineTo(3.86914, 17.09)
    ..lineTo(5.67914, 17.99)
    ..cubicTo(6.04914, 18.18, 6.19913, 18.63, 6.01913, 19)
    ..cubicTo(5.86913, 19.26, 5.60914, 19.42, 5.32914, 19.42)
    ..close()),
  (1.0, Path()
    ..moveTo(11.9995, 22.75)
    ..cubicTo(11.9395, 22.75, 11.8795, 22.74, 11.8295, 22.73)
    ..cubicTo(11.7695, 22.72, 11.7095, 22.69, 11.6495, 22.66)
    ..lineTo(9.43948, 21.56)
    ..cubicTo(9.06948, 21.37, 8.91947, 20.92, 9.09947, 20.55)
    ..cubicTo(9.28947, 20.18, 9.73947, 20.03, 10.1095, 20.21)
    ..lineTo(11.2495, 20.78)
    ..lineTo(11.2495, 19.22)
    ..cubicTo(11.2495, 18.81, 11.5895, 18.47, 11.9995, 18.47)
    ..cubicTo(12.4095, 18.47, 12.7495, 18.81, 12.7495, 19.22)
    ..lineTo(12.7495, 20.78)
    ..lineTo(13.8895, 20.21)
    ..cubicTo(14.2595, 20.03, 14.7095, 20.18, 14.8995, 20.55)
    ..cubicTo(15.0895, 20.92, 14.9395, 21.37, 14.5595, 21.56)
    ..lineTo(12.3495, 22.66)
    ..cubicTo(12.2895, 22.69, 12.2295, 22.71, 12.1695, 22.73)
    ..cubicTo(12.1095, 22.74, 12.0595, 22.75, 11.9995, 22.75)
    ..close()),
  (0.4, Path()
    ..moveTo(18.6702, 19.42)
    ..cubicTo(18.4002, 19.42, 18.1302, 19.27, 18.0002, 19.01)
    ..cubicTo(17.8102, 18.64, 17.9602, 18.19, 18.3402, 18)
    ..lineTo(20.1502, 17.1001)
    ..lineTo(20.1502, 14.79)
    ..cubicTo(20.1502, 14.38, 20.4902, 14.04, 20.9002, 14.04)
    ..cubicTo(21.3102, 14.04, 21.6502, 14.38, 21.6502, 14.79)
    ..lineTo(21.6502, 17.5701)
    ..cubicTo(21.6502, 17.8501, 21.4902, 18.1101, 21.2402, 18.2401)
    ..lineTo(19.0202, 19.3501)
    ..cubicTo(18.8902, 19.3901, 18.7802, 19.42, 18.6702, 19.42)
    ..close()),
  (1.0, Path()
    ..moveTo(11.9995, 14.42)
    ..cubicTo(11.5895, 14.42, 11.2495, 14.08, 11.2495, 13.67)
    ..lineTo(11.2495, 11.36)
    ..lineTo(9.43948, 10.4601)
    ..cubicTo(9.06948, 10.2701, 8.91947, 9.82004, 9.09947, 9.45004)
    ..cubicTo(9.28947, 9.08004, 9.73947, 8.93005, 10.1095, 9.11005)
    ..lineTo(11.9995, 10.05)
    ..lineTo(13.8895, 9.11005)
    ..cubicTo(14.2595, 8.93005, 14.7095, 9.07004, 14.8995, 9.45004)
    ..cubicTo(15.0895, 9.82004, 14.9395, 10.2701, 14.5595, 10.4601)
    ..lineTo(12.7495, 11.36)
    ..lineTo(12.7495, 13.67)
    ..cubicTo(12.7495, 14.08, 12.4095, 14.42, 11.9995, 14.42)
    ..close()),
  (0.4, Path()
    ..moveTo(3.10938, 9.96988)
    ..cubicTo(2.69938, 9.96988, 2.35938, 9.62988, 2.35938, 9.21988)
    ..lineTo(2.35938, 6.45988)
    ..lineTo(2.35938, 6.44987)
    ..cubicTo(2.35938, 6.38987, 2.36937, 6.32987, 2.37937, 6.27987)
    ..cubicTo(2.39937, 6.19987, 2.42938, 6.12987, 2.46938, 6.05987)
    ..cubicTo(2.49938, 6.00987, 2.52937, 5.96987, 2.56937, 5.92987)
    ..cubicTo(2.60937, 5.88987, 2.65937, 5.84988, 2.70937, 5.81988)
    ..cubicTo(2.72937, 5.80988, 2.75937, 5.78987, 2.77937, 5.77987)
    ..lineTo(4.98937, 4.67987)
    ..cubicTo(5.35937, 4.49987, 5.80937, 4.63988, 5.99937, 5.01988)
    ..cubicTo(6.18937, 5.38988, 6.03938, 5.83987, 5.65938, 6.02987)
    ..lineTo(4.77937, 6.46988)
    ..lineTo(5.65938, 6.90988)
    ..cubicTo(6.02938, 7.09988, 6.17937, 7.54987, 5.99937, 7.91987)
    ..cubicTo(5.81937, 8.28987, 5.35937, 8.43987, 4.98937, 8.25987)
    ..lineTo(3.84937, 7.68988)
    ..lineTo(3.84937, 9.24987)
    ..cubicTo(3.85937, 9.63987, 3.52937, 9.96988, 3.10938, 9.96988)
    ..close()),
  (1.0, Path()
    ..moveTo(14.2198, 3.86004)
    ..cubicTo(14.1098, 3.86004, 13.9898, 3.83004, 13.8898, 3.78004)
    ..lineTo(11.9998, 2.84004)
    ..lineTo(10.1098, 3.78004)
    ..cubicTo(9.73979, 3.97004, 9.28979, 3.82004, 9.09979, 3.44004)
    ..cubicTo(8.90979, 3.07004, 9.05979, 2.62003, 9.43979, 2.43003)
    ..lineTo(11.6598, 1.32005)
    ..cubicTo(11.8698, 1.21005, 12.1198, 1.21005, 12.3298, 1.32005)
    ..lineTo(14.5498, 2.43003)
    ..cubicTo(14.9198, 2.62003, 15.0698, 3.07004, 14.8898, 3.44004)
    ..cubicTo(14.7598, 3.71004, 14.4998, 3.86004, 14.2198, 3.86004)
    ..close()),
  (0.4, Path()
    ..moveTo(20.8904, 9.97002)
    ..cubicTo(20.4804, 9.97002, 20.1404, 9.63001, 20.1404, 9.22002)
    ..lineTo(20.1404, 7.66002)
    ..lineTo(19.0004, 8.23001)
    ..cubicTo(18.6304, 8.42001, 18.1804, 8.27001, 17.9904, 7.89001)
    ..cubicTo(17.8004, 7.52001, 17.9504, 7.07002, 18.3304, 6.88002)
    ..lineTo(19.2104, 6.44002)
    ..lineTo(18.3304, 6.00001)
    ..cubicTo(17.9604, 5.81001, 17.8104, 5.36002, 17.9904, 4.99002)
    ..cubicTo(18.1704, 4.62002, 18.6304, 4.47001, 19.0004, 4.65001)
    ..lineTo(21.2104, 5.75001)
    ..cubicTo(21.2304, 5.76001, 21.2604, 5.77001, 21.2804, 5.79001)
    ..cubicTo(21.3404, 5.82001, 21.3904, 5.87001, 21.4404, 5.92001)
    ..cubicTo(21.4704, 5.96001, 21.5004, 6.00001, 21.5304, 6.04001)
    ..cubicTo(21.5704, 6.11001, 21.6004, 6.18001, 21.6204, 6.26001)
    ..cubicTo(21.6304, 6.32001, 21.6404, 6.38001, 21.6404, 6.43001)
    ..lineTo(21.6404, 6.44002)
    ..lineTo(21.6404, 9.20001)
    ..cubicTo(21.6404, 9.64001, 21.3004, 9.97002, 20.8904, 9.97002)
    ..close()),
];

// PUI Demo: Activity.
List<(double, Path)> _extraGlyph1() => [
  (0.4, Path()
    ..moveTo(16.19, 2)
    ..lineTo(7.81, 2)
    ..cubicTo(4.17, 2, 2, 4.17, 2, 7.81)
    ..lineTo(2, 16.18)
    ..cubicTo(2, 19.83, 4.17, 22, 7.81, 22)
    ..lineTo(16.18, 22)
    ..cubicTo(19.82, 22, 21.99, 19.83, 21.99, 16.19)
    ..lineTo(21.99, 7.81)
    ..cubicTo(22, 4.17, 19.83, 2, 16.19, 2)
    ..close()),
  (1.0, Path()
    ..moveTo(7.33011, 15.24)
    ..cubicTo(7.17011, 15.24, 7.01011, 15.19, 6.87011, 15.08)
    ..cubicTo(6.54011, 14.83, 6.48011, 14.36, 6.73011, 14.03)
    ..lineTo(9.11011, 10.94)
    ..cubicTo(9.40011, 10.57, 9.81011, 10.33, 10.2801, 10.27)
    ..cubicTo(10.7401, 10.21, 11.2101, 10.34, 11.5801, 10.63)
    ..lineTo(13.4101, 12.07)
    ..cubicTo(13.4801, 12.13, 13.5501, 12.13, 13.6001, 12.12)
    ..cubicTo(13.6401, 12.12, 13.7101, 12.1, 13.7701, 12.02)
    ..lineTo(16.0801, 9.04001)
    ..cubicTo(16.3301, 8.71001, 16.8101, 8.65001, 17.1301, 8.91001)
    ..cubicTo(17.4601, 9.16001, 17.5201, 9.63001, 17.2601, 9.96001)
    ..lineTo(14.9501, 12.94)
    ..cubicTo(14.6601, 13.31, 14.2501, 13.55, 13.7801, 13.6)
    ..cubicTo(13.3101, 13.66, 12.8501, 13.53, 12.4801, 13.24)
    ..lineTo(10.6501, 11.8)
    ..cubicTo(10.5801, 11.74, 10.5001, 11.74, 10.4601, 11.75)
    ..cubicTo(10.4201, 11.75, 10.3501, 11.77, 10.2901, 11.85)
    ..lineTo(7.91011, 14.94)
    ..cubicTo(7.78011, 15.14, 7.56011, 15.24, 7.33011, 15.24)
    ..close()),
];

// PUI Demo: Category 2.
List<(double, Path)> _extraGlyph2() => [
  (0.4, Path()
    ..moveTo(18.6695, 2)
    ..lineTo(16.7695, 2)
    ..cubicTo(14.5895, 2, 13.4395, 3.15, 13.4395, 5.33)
    ..lineTo(13.4395, 7.23)
    ..cubicTo(13.4395, 9.41, 14.5895, 10.56, 16.7695, 10.56)
    ..lineTo(18.6695, 10.56)
    ..cubicTo(20.8495, 10.56, 21.9995, 9.41, 21.9995, 7.23)
    ..lineTo(21.9995, 5.33)
    ..cubicTo(21.9995, 3.15, 20.8495, 2, 18.6695, 2)
    ..close()),
  (0.4, Path()
    ..moveTo(7.24, 13.4302)
    ..lineTo(5.34, 13.4302)
    ..cubicTo(3.15, 13.4302, 2, 14.5802, 2, 16.7602)
    ..lineTo(2, 18.6602)
    ..cubicTo(2, 20.8502, 3.15, 22.0002, 5.33, 22.0002)
    ..lineTo(7.23, 22.0002)
    ..cubicTo(9.41, 22.0002, 10.56, 20.8502, 10.56, 18.6702)
    ..lineTo(10.56, 16.7702)
    ..cubicTo(10.57, 14.5802, 9.42, 13.4302, 7.24, 13.4302)
    ..close()),
  (1.0, Path()
    ..moveTo(6.29, 10.58)
    ..cubicTo(8.6593, 10.58, 10.58, 8.6593, 10.58, 6.29)
    ..cubicTo(10.58, 3.9207, 8.6593, 2, 6.29, 2)
    ..cubicTo(3.9207, 2, 2, 3.9207, 2, 6.29)
    ..cubicTo(2, 8.6593, 3.9207, 10.58, 6.29, 10.58)
    ..close()),
  (1.0, Path()
    ..moveTo(17.7099, 21.9999)
    ..cubicTo(20.0792, 21.9999, 21.9999, 20.0792, 21.9999, 17.7099)
    ..cubicTo(21.9999, 15.3406, 20.0792, 13.4199, 17.7099, 13.4199)
    ..cubicTo(15.3406, 13.4199, 13.4199, 15.3406, 13.4199, 17.7099)
    ..cubicTo(13.4199, 20.0792, 15.3406, 21.9999, 17.7099, 21.9999)
    ..close()),
];

// PUI Demo: Magic Star.
List<(double, Path)> _extraGlyph3() => [
  (1.0, Path()
    ..moveTo(17.2902, 4.13998)
    ..lineTo(17.2202, 7.92998)
    ..cubicTo(17.2102, 8.44998, 17.5403, 9.13998, 17.9603, 9.44998)
    ..lineTo(20.4403, 11.33)
    ..cubicTo(22.0303, 12.53, 21.7703, 14, 19.8703, 14.6)
    ..lineTo(16.6403, 15.61)
    ..cubicTo(16.1003, 15.78, 15.5303, 16.37, 15.3903, 16.92)
    ..lineTo(14.6203, 19.86)
    ..cubicTo(14.0103, 22.18, 12.4902, 22.41, 11.2302, 20.37)
    ..lineTo(9.47024, 17.52)
    ..cubicTo(9.15024, 17, 8.39024, 16.61, 7.79024, 16.64)
    ..lineTo(4.45028, 16.81)
    ..cubicTo(2.06028, 16.93, 1.38027, 15.55, 2.94027, 13.73)
    ..lineTo(4.92025, 11.43)
    ..cubicTo(5.29025, 11, 5.46024, 10.2, 5.29024, 9.65999)
    ..lineTo(4.28029, 6.42998)
    ..cubicTo(3.69029, 4.52998, 4.75028, 3.47999, 6.64028, 4.09999)
    ..lineTo(9.59029, 5.06999)
    ..cubicTo(10.0903, 5.22999, 10.8403, 5.11998, 11.2603, 4.80998)
    ..lineTo(14.3403, 2.58998)
    ..cubicTo(16.0003, 1.38998, 17.3302, 2.08998, 17.2902, 4.13998)
    ..close()),
  (0.4, Path()
    ..moveTo(21.4403, 20.4699)
    ..lineTo(18.4103, 17.4399)
    ..cubicTo(18.1203, 17.1499, 17.6403, 17.1499, 17.3503, 17.4399)
    ..cubicTo(17.0603, 17.7299, 17.0603, 18.2099, 17.3503, 18.4999)
    ..lineTo(20.3803, 21.5299)
    ..cubicTo(20.5303, 21.6799, 20.7203, 21.7499, 20.9103, 21.7499)
    ..cubicTo(21.1003, 21.7499, 21.2903, 21.6799, 21.4403, 21.5299)
    ..cubicTo(21.7303, 21.2399, 21.7303, 20.7599, 21.4403, 20.4699)
    ..close()),
];

// PUI Demo: Hierarchy.
List<(double, Path)> _extraGlyph4() => [
  (1.0, Path()
    ..moveTo(5.25, 8.5)
    ..cubicTo(7.04493, 8.5, 8.5, 7.04493, 8.5, 5.25)
    ..cubicTo(8.5, 3.45507, 7.04493, 2, 5.25, 2)
    ..cubicTo(3.45507, 2, 2, 3.45507, 2, 5.25)
    ..cubicTo(2, 7.04493, 3.45507, 8.5, 5.25, 8.5)
    ..close()),
  (1.0, Path()
    ..moveTo(5, 22)
    ..cubicTo(6.65685, 22, 8, 20.6569, 8, 19)
    ..cubicTo(8, 17.3431, 6.65685, 16, 5, 16)
    ..cubicTo(3.34315, 16, 2, 17.3431, 2, 19)
    ..cubicTo(2, 20.6569, 3.34315, 22, 5, 22)
    ..close()),
  (1.0, Path()
    ..moveTo(19, 22)
    ..cubicTo(20.6569, 22, 22, 20.6569, 22, 19)
    ..cubicTo(22, 17.3431, 20.6569, 16, 19, 16)
    ..cubicTo(17.3431, 16, 16, 17.3431, 16, 19)
    ..cubicTo(16, 20.6569, 17.3431, 22, 19, 22)
    ..close()),
  (0.4, Path()
    ..moveTo(19.17, 15.9802)
    ..cubicTo(18.2, 13.2002, 15.58, 11.3302, 12.63, 11.3302)
    ..cubicTo(12.62, 11.3302, 12.61, 11.3302, 12.6, 11.3302)
    ..lineTo(9.07, 11.3402)
    ..cubicTo(7.55, 11.3602, 6.19, 10.3302, 5.78, 8.85023)
    ..lineTo(5.78, 7.00023)
    ..cubicTo(5.78, 6.58023, 5.44, 6.24023, 5.01, 6.24023)
    ..cubicTo(4.58, 6.24023, 4.25, 6.58023, 4.25, 7.00023)
    ..lineTo(4.25, 18.2202)
    ..cubicTo(4.25, 18.6402, 4.59, 18.9802, 5.01, 18.9802)
    ..cubicTo(5.43, 18.9802, 5.78, 18.6402, 5.78, 18.2202)
    ..lineTo(5.78, 11.6002)
    ..cubicTo(6.66, 12.3802, 7.81, 12.8602, 9.06, 12.8602)
    ..cubicTo(9.07, 12.8602, 9.07, 12.8602, 9.08, 12.8602)
    ..lineTo(12.61, 12.8502)
    ..cubicTo(12.62, 12.8502, 12.62, 12.8502, 12.63, 12.8502)
    ..cubicTo(14.92, 12.8502, 16.97, 14.3002, 17.72, 16.4702)
    ..cubicTo(17.83, 16.7902, 18.13, 16.9802, 18.44, 16.9802)
    ..cubicTo(18.52, 16.9802, 18.61, 16.9702, 18.69, 16.9402)
    ..cubicTo(19.1, 16.8202, 19.31, 16.3802, 19.17, 15.9802)
    ..close()),
];

// PUI Demo: Code Circle.
List<(double, Path)> _extraGlyph5() => [
  (0.4, Path()
    ..moveTo(12, 22)
    ..cubicTo(17.5228, 22, 22, 17.5228, 22, 12)
    ..cubicTo(22, 6.47715, 17.5228, 2, 12, 2)
    ..cubicTo(6.47715, 2, 2, 6.47715, 2, 12)
    ..cubicTo(2, 17.5228, 6.47715, 22, 12, 22)
    ..close()),
  (1.0, Path()
    ..moveTo(7.99945, 14.75)
    ..cubicTo(7.80945, 14.75, 7.61945, 14.68, 7.46945, 14.53)
    ..lineTo(5.46945, 12.53)
    ..cubicTo(5.17945, 12.24, 5.17945, 11.7599, 5.46945, 11.4699)
    ..lineTo(7.46945, 9.46994)
    ..cubicTo(7.75945, 9.17994, 8.23945, 9.17994, 8.52945, 9.46994)
    ..cubicTo(8.81945, 9.75994, 8.81945, 10.24, 8.52945, 10.53)
    ..lineTo(7.05945, 12)
    ..lineTo(8.52945, 13.4699)
    ..cubicTo(8.81945, 13.7599, 8.81945, 14.24, 8.52945, 14.53)
    ..cubicTo(8.37945, 14.68, 8.18945, 14.75, 7.99945, 14.75)
    ..close()),
  (1.0, Path()
    ..moveTo(15.9995, 14.75)
    ..cubicTo(15.8095, 14.75, 15.6195, 14.68, 15.4695, 14.53)
    ..cubicTo(15.1795, 14.24, 15.1795, 13.7599, 15.4695, 13.4699)
    ..lineTo(16.9395, 12)
    ..lineTo(15.4695, 10.53)
    ..cubicTo(15.1795, 10.24, 15.1795, 9.75994, 15.4695, 9.46994)
    ..cubicTo(15.7595, 9.17994, 16.2395, 9.17994, 16.5295, 9.46994)
    ..lineTo(18.5295, 11.4699)
    ..cubicTo(18.8195, 11.7599, 18.8195, 12.24, 18.5295, 12.53)
    ..lineTo(16.5295, 14.53)
    ..cubicTo(16.3795, 14.68, 16.1895, 14.75, 15.9995, 14.75)
    ..close()),
  (1.0, Path()
    ..moveTo(11.0001, 15.0801)
    ..cubicTo(10.9001, 15.0801, 10.8001, 15.0601, 10.7101, 15.0201)
    ..cubicTo(10.3301, 14.8601, 10.1501, 14.4201, 10.3201, 14.0301)
    ..lineTo(12.3201, 9.36004)
    ..cubicTo(12.4801, 8.98004, 12.9201, 8.80002, 13.3001, 8.97002)
    ..cubicTo(13.6801, 9.13002, 13.8601, 9.57008, 13.6901, 9.96008)
    ..lineTo(11.6901, 14.6301)
    ..cubicTo(11.5701, 14.9101, 11.2901, 15.0801, 11.0001, 15.0801)
    ..close()),
];

// PUI Demo: Element Plus.
List<(double, Path)> _extraGlyph6() => [
  (1.0, Path()
    ..moveTo(20.5, 16.75)
    ..lineTo(18.25, 16.75)
    ..lineTo(18.25, 14.5)
    ..cubicTo(18.25, 14.09, 17.91, 13.75, 17.5, 13.75)
    ..cubicTo(17.09, 13.75, 16.75, 14.09, 16.75, 14.5)
    ..lineTo(16.75, 16.75)
    ..lineTo(14.5, 16.75)
    ..cubicTo(14.09, 16.75, 13.75, 17.09, 13.75, 17.5)
    ..cubicTo(13.75, 17.91, 14.09, 18.25, 14.5, 18.25)
    ..lineTo(16.75, 18.25)
    ..lineTo(16.75, 20.5)
    ..cubicTo(16.75, 20.91, 17.09, 21.25, 17.5, 21.25)
    ..cubicTo(17.91, 21.25, 18.25, 20.91, 18.25, 20.5)
    ..lineTo(18.25, 18.25)
    ..lineTo(20.5, 18.25)
    ..cubicTo(20.91, 18.25, 21.25, 17.91, 21.25, 17.5)
    ..cubicTo(21.25, 17.09, 20.91, 16.75, 20.5, 16.75)
    ..close()),
  (0.4, Path()
    ..moveTo(22, 8.52)
    ..lineTo(22, 3.98)
    ..cubicTo(22, 2.57, 21.36, 2, 19.77, 2)
    ..lineTo(15.73, 2)
    ..cubicTo(14.14, 2, 13.5, 2.57, 13.5, 3.98)
    ..lineTo(13.5, 8.51)
    ..cubicTo(13.5, 9.93, 14.14, 10.49, 15.73, 10.49)
    ..lineTo(19.77, 10.49)
    ..cubicTo(21.36, 10.5, 22, 9.93, 22, 8.52)
    ..close()),
  (1.0, Path()
    ..moveTo(10.5, 8.52)
    ..lineTo(10.5, 3.98)
    ..cubicTo(10.5, 2.57, 9.86, 2, 8.27, 2)
    ..lineTo(4.23, 2)
    ..cubicTo(2.64, 2, 2, 2.57, 2, 3.98)
    ..lineTo(2, 8.51)
    ..cubicTo(2, 9.93, 2.64, 10.49, 4.23, 10.49)
    ..lineTo(8.27, 10.49)
    ..cubicTo(9.86, 10.5, 10.5, 9.93, 10.5, 8.52)
    ..close()),
  (0.4, Path()
    ..moveTo(10.5, 19.77)
    ..lineTo(10.5, 15.73)
    ..cubicTo(10.5, 14.14, 9.86, 13.5, 8.27, 13.5)
    ..lineTo(4.23, 13.5)
    ..cubicTo(2.64, 13.5, 2, 14.14, 2, 15.73)
    ..lineTo(2, 19.77)
    ..cubicTo(2, 21.36, 2.64, 22, 4.23, 22)
    ..lineTo(8.27, 22)
    ..cubicTo(9.86, 22, 10.5, 21.36, 10.5, 19.77)
    ..close()),
];

// PUI Demo: Text.
List<(double, Path)> _extraGlyph7() => [
  (0.4, Path()
    ..moveTo(22, 7.81)
    ..lineTo(22, 16.19)
    ..cubicTo(22, 19.83, 19.83, 22, 16.19, 22)
    ..lineTo(7.81, 22)
    ..cubicTo(7.61, 22, 7.41, 21.99, 7.22, 21.98)
    ..cubicTo(5.99, 21.9, 4.95, 21.55, 4.13, 20.95)
    ..cubicTo(3.71, 20.66, 3.34, 20.29, 3.05, 19.87)
    ..cubicTo(2.36, 18.92, 2, 17.68, 2, 16.19)
    ..lineTo(2, 7.81)
    ..cubicTo(2, 4.37, 3.94, 2.24, 7.22, 2.03)
    ..cubicTo(7.41, 2.01, 7.61, 2, 7.81, 2)
    ..lineTo(16.19, 2)
    ..cubicTo(17.68, 2, 18.92, 2.36, 19.87, 3.05)
    ..cubicTo(20.29, 3.34, 20.66, 3.71, 20.95, 4.13)
    ..cubicTo(21.64, 5.08, 22, 6.32, 22, 7.81)
    ..close()),
  (1.0, Path()
    ..moveTo(16.67, 5.64014)
    ..lineTo(7.33, 5.64014)
    ..cubicTo(6.18, 5.64014, 5.25, 6.57014, 5.25, 7.72014)
    ..lineTo(5.25, 8.90014)
    ..cubicTo(5.25, 9.31014, 5.59, 9.65014, 6, 9.65014)
    ..cubicTo(6.41, 9.65014, 6.75, 9.31014, 6.75, 8.90014)
    ..lineTo(6.75, 7.72014)
    ..cubicTo(6.75, 7.40014, 7.01, 7.14014, 7.33, 7.14014)
    ..lineTo(11.25, 7.14014)
    ..lineTo(11.25, 16.8601)
    ..lineTo(9.47, 16.8601)
    ..cubicTo(9.06, 16.8601, 8.72, 17.2001, 8.72, 17.6101)
    ..cubicTo(8.72, 18.0201, 9.06, 18.3601, 9.47, 18.3601)
    ..lineTo(14.54, 18.3601)
    ..cubicTo(14.95, 18.3601, 15.29, 18.0201, 15.29, 17.6101)
    ..cubicTo(15.29, 17.2001, 14.95, 16.8601, 14.54, 16.8601)
    ..lineTo(12.76, 16.8601)
    ..lineTo(12.76, 7.14014)
    ..lineTo(16.68, 7.14014)
    ..cubicTo(17, 7.14014, 17.26, 7.40014, 17.26, 7.72014)
    ..lineTo(17.26, 8.90014)
    ..cubicTo(17.26, 9.31014, 17.6, 9.65014, 18.01, 9.65014)
    ..cubicTo(18.42, 9.65014, 18.76, 9.31014, 18.76, 8.90014)
    ..lineTo(18.76, 7.72014)
    ..cubicTo(18.75, 6.58014, 17.82, 5.64014, 16.67, 5.64014)
    ..close()),
];

// PUI Demo: Monitor Mobbile.
List<(double, Path)> _extraGlyph8() => [
  (0.4, Path()
    ..moveTo(16.7998, 2)
    ..lineTo(6.20977, 2)
    ..cubicTo(3.88977, 2, 2.00977, 3.88, 2.00977, 6.19)
    ..lineTo(2.00977, 12.37)
    ..lineTo(2.00977, 12.56)
    ..cubicTo(2.00977, 14.88, 3.88977, 16.75, 6.19977, 16.75)
    ..lineTo(9.79977, 16.75)
    ..cubicTo(10.3498, 16.75, 10.7998, 17.2, 10.7998, 17.75)
    ..lineTo(10.7998, 18.57)
    ..cubicTo(10.7998, 19.12, 10.3498, 19.57, 9.79977, 19.57)
    ..lineTo(7.54977, 19.57)
    ..cubicTo(7.15977, 19.57, 6.83977, 19.89, 6.83977, 20.28)
    ..cubicTo(6.83977, 20.67, 7.15977, 20.99, 7.54977, 20.99)
    ..lineTo(15.4798, 20.99)
    ..cubicTo(15.8698, 20.99, 16.1898, 20.67, 16.1898, 20.28)
    ..cubicTo(16.1898, 19.89, 15.8698, 19.57, 15.4798, 19.57)
    ..lineTo(13.2298, 19.57)
    ..cubicTo(12.6798, 19.57, 12.2298, 19.12, 12.2298, 18.57)
    ..lineTo(12.2298, 17.75)
    ..cubicTo(12.2298, 17.2, 12.6798, 16.75, 13.2298, 16.75)
    ..lineTo(16.7998, 16.75)
    ..cubicTo(19.1198, 16.75, 20.9898, 14.87, 20.9898, 12.56)
    ..lineTo(20.9898, 12.37)
    ..lineTo(20.9898, 6.19)
    ..cubicTo(20.9898, 3.88, 19.1098, 2, 16.7998, 2)
    ..close()),
  (1.0, Path()
    ..moveTo(19.6402, 9.5)
    ..lineTo(14.3502, 9.5)
    ..cubicTo(12.6202, 9.5, 11.9902, 10.13, 11.9902, 11.88)
    ..lineTo(11.9902, 19.61)
    ..cubicTo(11.9902, 21.37, 12.6102, 21.99, 14.3502, 21.99)
    ..lineTo(19.6402, 21.99)
    ..cubicTo(21.3702, 21.99, 22.0002, 21.36, 22.0002, 19.61)
    ..lineTo(22.0002, 11.88)
    ..cubicTo(22.0002, 10.12, 21.3802, 9.5, 19.6402, 9.5)
    ..close()
    ..moveTo(17.0002, 20.32)
    ..cubicTo(16.3902, 20.32, 15.9002, 19.83, 15.9002, 19.22)
    ..cubicTo(15.9002, 18.61, 16.3902, 18.12, 17.0002, 18.12)
    ..cubicTo(17.6102, 18.12, 18.1002, 18.61, 18.1002, 19.22)
    ..cubicTo(18.1002, 19.83, 17.6102, 20.32, 17.0002, 20.32)
    ..close()),
  (0.4, Path()
    ..moveTo(18.1004, 19.2201)
    ..cubicTo(18.1004, 19.8301, 17.6104, 20.3201, 17.0004, 20.3201)
    ..cubicTo(16.3904, 20.3201, 15.9004, 19.8301, 15.9004, 19.2201)
    ..cubicTo(15.9004, 18.6101, 16.3904, 18.1201, 17.0004, 18.1201)
    ..cubicTo(17.6104, 18.1201, 18.1004, 18.6201, 18.1004, 19.2201)
    ..close()),
];

// PUI Demo: Direct Inbox.
List<(double, Path)> _extraGlyph9() => [
  (0.4, Path()
    ..moveTo(16.19, 4)
    ..lineTo(7.81, 4)
    ..cubicTo(4.17, 4, 2, 6.17, 2, 9.81)
    ..lineTo(2, 16.18)
    ..cubicTo(2, 19.83, 4.17, 22, 7.81, 22)
    ..lineTo(16.18, 22)
    ..cubicTo(19.82, 22, 21.99, 19.83, 21.99, 16.19)
    ..lineTo(21.99, 9.81)
    ..cubicTo(22, 6.17, 19.83, 4, 16.19, 4)
    ..close()),
  (1.0, Path()
    ..moveTo(21.3, 12.23)
    ..lineTo(17.82, 12.23)
    ..cubicTo(16.84, 12.23, 15.97, 12.77, 15.53, 13.65)
    ..lineTo(14.69, 15.31)
    ..cubicTo(14.49, 15.71, 14.09, 15.96, 13.65, 15.96)
    ..lineTo(10.37, 15.96)
    ..cubicTo(10.06, 15.96, 9.62, 15.89, 9.33, 15.31)
    ..lineTo(8.49, 13.66)
    ..cubicTo(8.05, 12.79, 7.17, 12.24, 6.2, 12.24)
    ..lineTo(2.7, 12.24)
    ..cubicTo(2.31, 12.24, 2, 12.55, 2, 12.94)
    ..lineTo(2, 16.2)
    ..cubicTo(2, 19.83, 4.18, 22, 7.82, 22)
    ..lineTo(16.2, 22)
    ..cubicTo(19.63, 22, 21.74, 20.12, 22, 16.78)
    ..lineTo(22, 12.93)
    ..cubicTo(22, 12.55, 21.69, 12.23, 21.3, 12.23)
    ..close()),
  (1.0, Path()
    ..moveTo(14.5295, 6.47)
    ..cubicTo(14.2395, 6.18, 13.7595, 6.18, 13.4695, 6.47)
    ..lineTo(12.7495, 7.19)
    ..lineTo(12.7495, 2)
    ..cubicTo(12.7495, 1.59, 12.4095, 1.25, 11.9995, 1.25)
    ..cubicTo(11.5895, 1.25, 11.2495, 1.59, 11.2495, 2)
    ..lineTo(11.2495, 7.19)
    ..lineTo(10.5295, 6.47)
    ..cubicTo(10.2395, 6.18, 9.75945, 6.18, 9.46945, 6.47)
    ..cubicTo(9.17945, 6.76, 9.17945, 7.24, 9.46945, 7.53)
    ..lineTo(11.4695, 9.53)
    ..cubicTo(11.4795, 9.54, 11.4895, 9.54, 11.4895, 9.55)
    ..cubicTo(11.5495, 9.61, 11.6295, 9.66, 11.7095, 9.7)
    ..cubicTo(11.8095, 9.73, 11.8995, 9.75, 11.9995, 9.75)
    ..cubicTo(12.0995, 9.75, 12.1895, 9.73, 12.2795, 9.69)
    ..cubicTo(12.3695, 9.65, 12.4495, 9.6, 12.5295, 9.53)
    ..lineTo(14.5295, 7.53)
    ..cubicTo(14.8195, 7.24, 14.8195, 6.76, 14.5295, 6.47)
    ..close()),
];

// PUI Demo: Arrow Swap Horizontal.
List<(double, Path)> _extraGlyph10() => [
  (0.4, Path()
    ..moveTo(7.81, 2)
    ..lineTo(16.18, 2)
    ..cubicTo(19.83, 2, 22, 4.17, 22, 7.81)
    ..lineTo(22, 16.18)
    ..cubicTo(22, 19.82, 19.83, 21.99, 16.19, 21.99)
    ..lineTo(7.81, 21.99)
    ..cubicTo(4.17, 22, 2, 19.83, 2, 16.19)
    ..lineTo(2, 7.81)
    ..cubicTo(2, 4.17, 4.17, 2, 7.81, 2)
    ..close()),
  (1.0, Path()
    ..moveTo(17.69, 13.4798)
    ..cubicTo(17.61, 13.2998, 17.47, 13.1498, 17.28, 13.0698)
    ..cubicTo(17.19, 13.0298, 17.09, 13.0098, 16.99, 13.0098)
    ..lineTo(7, 13.0098)
    ..cubicTo(6.59, 13.0098, 6.25, 13.3498, 6.25, 13.7598)
    ..cubicTo(6.25, 14.1698, 6.59, 14.5098, 7, 14.5098)
    ..lineTo(15.19, 14.5098)
    ..lineTo(13.52, 16.1798)
    ..cubicTo(13.23, 16.4698, 13.23, 16.9498, 13.52, 17.2398)
    ..cubicTo(13.67, 17.3898, 13.86, 17.4598, 14.05, 17.4598)
    ..cubicTo(14.24, 17.4598, 14.43, 17.3898, 14.58, 17.2398)
    ..lineTo(17.53, 14.2898)
    ..cubicTo(17.6, 14.2198, 17.65, 14.1398, 17.69, 14.0498)
    ..cubicTo(17.77, 13.8598, 17.77, 13.6598, 17.69, 13.4798)
    ..close()),
  (1.0, Path()
    ..moveTo(6.31, 10.52)
    ..cubicTo(6.39, 10.7, 6.53, 10.85, 6.72, 10.93)
    ..cubicTo(6.81, 10.97, 6.9, 10.99, 7, 10.99)
    ..lineTo(17, 10.99)
    ..cubicTo(17.41, 10.99, 17.75, 10.65, 17.75, 10.24)
    ..cubicTo(17.75, 9.82998, 17.41, 9.48998, 17, 9.48998)
    ..lineTo(8.81, 9.48998)
    ..lineTo(10.48, 7.81998)
    ..cubicTo(10.77, 7.52998, 10.77, 7.04998, 10.48, 6.75998)
    ..cubicTo(10.19, 6.46998, 9.71, 6.46998, 9.42, 6.75998)
    ..lineTo(6.47, 9.70998)
    ..cubicTo(6.4, 9.77998, 6.35, 9.85998, 6.31, 9.94998)
    ..cubicTo(6.23, 10.14, 6.23, 10.34, 6.31, 10.52)
    ..close()),
];

// PUI Demo: Driver 2.
List<(double, Path)> _extraGlyph11() => [
  (0.4, Path()
    ..moveTo(16.1898, 2)
    ..lineTo(7.81976, 2)
    ..cubicTo(4.17976, 2, 2.00977, 4.17, 2.00977, 7.81)
    ..lineTo(2.00977, 16.18)
    ..cubicTo(2.00977, 19.82, 4.17976, 21.99, 7.81976, 21.99)
    ..lineTo(16.1898, 21.99)
    ..cubicTo(19.8298, 21.99, 21.9998, 19.82, 21.9998, 16.18)
    ..lineTo(21.9998, 7.81)
    ..cubicTo(21.9998, 4.17, 19.8298, 2, 16.1898, 2)
    ..close()),
  (1.0, Path()
    ..moveTo(6, 9)
    ..cubicTo(5.59, 9, 5.25, 8.66, 5.25, 8.25)
    ..lineTo(5.25, 6.25)
    ..cubicTo(5.25, 5.84, 5.59, 5.5, 6, 5.5)
    ..cubicTo(6.41, 5.5, 6.75, 5.84, 6.75, 6.25)
    ..lineTo(6.75, 8.25)
    ..cubicTo(6.75, 8.66, 6.41, 9, 6, 9)
    ..close()),
  (1.0, Path()
    ..moveTo(10, 9)
    ..cubicTo(9.59, 9, 9.25, 8.66, 9.25, 8.25)
    ..lineTo(9.25, 6.25)
    ..cubicTo(9.25, 5.84, 9.59, 5.5, 10, 5.5)
    ..cubicTo(10.41, 5.5, 10.75, 5.84, 10.75, 6.25)
    ..lineTo(10.75, 8.25)
    ..cubicTo(10.75, 8.66, 10.41, 9, 10, 9)
    ..close()),
  (1.0, Path()
    ..moveTo(6, 18.75)
    ..cubicTo(5.59, 18.75, 5.25, 18.41, 5.25, 18)
    ..lineTo(5.25, 16)
    ..cubicTo(5.25, 15.59, 5.59, 15.25, 6, 15.25)
    ..cubicTo(6.41, 15.25, 6.75, 15.59, 6.75, 16)
    ..lineTo(6.75, 18)
    ..cubicTo(6.75, 18.41, 6.41, 18.75, 6, 18.75)
    ..close()),
  (1.0, Path()
    ..moveTo(10, 18.75)
    ..cubicTo(9.59, 18.75, 9.25, 18.41, 9.25, 18)
    ..lineTo(9.25, 16)
    ..cubicTo(9.25, 15.59, 9.59, 15.25, 10, 15.25)
    ..cubicTo(10.41, 15.25, 10.75, 15.59, 10.75, 16)
    ..lineTo(10.75, 18)
    ..cubicTo(10.75, 18.41, 10.41, 18.75, 10, 18.75)
    ..close()),
  (1.0, Path()
    ..moveTo(18, 8)
    ..lineTo(14, 8)
    ..cubicTo(13.59, 8, 13.25, 7.66, 13.25, 7.25)
    ..cubicTo(13.25, 6.84, 13.59, 6.5, 14, 6.5)
    ..lineTo(18, 6.5)
    ..cubicTo(18.41, 6.5, 18.75, 6.84, 18.75, 7.25)
    ..cubicTo(18.75, 7.66, 18.41, 8, 18, 8)
    ..close()),
  (1.0, Path()
    ..moveTo(18, 17.75)
    ..lineTo(14, 17.75)
    ..cubicTo(13.59, 17.75, 13.25, 17.41, 13.25, 17)
    ..cubicTo(13.25, 16.59, 13.59, 16.25, 14, 16.25)
    ..lineTo(18, 16.25)
    ..cubicTo(18.41, 16.25, 18.75, 16.59, 18.75, 17)
    ..cubicTo(18.75, 17.41, 18.41, 17.75, 18, 17.75)
    ..close()),
  (1.0, Path()
    ..moveTo(22, 11.25)
    ..lineTo(2, 11.25)
    ..lineTo(2, 12.75)
    ..lineTo(22, 12.75)
    ..lineTo(22, 11.25)
    ..close()),
];

// PUI Demo: Translate.
List<(double, Path)> _extraGlyph12() => [
  (0.4, Path()
    ..moveTo(16.9198, 22.0001)
    ..cubicTo(14.1198, 22.0001, 11.8398, 19.7301, 11.8398, 16.9201)
    ..cubicTo(11.8398, 14.1201, 14.1098, 11.8401, 16.9198, 11.8401)
    ..cubicTo(19.7198, 11.8401, 21.9998, 14.1101, 21.9998, 16.9201)
    ..cubicTo(21.9998, 19.7301, 19.7298, 22.0001, 16.9198, 22.0001)
    ..close()),
  (0.4, Path()
    ..moveTo(5.02, 2)
    ..lineTo(8.94, 2)
    ..cubicTo(11.01, 2, 12.01, 2.99999, 11.96, 5.01999)
    ..lineTo(11.96, 8.94)
    ..cubicTo(12.01, 11.01, 11.01, 12.01, 8.94, 11.96)
    ..lineTo(5.02, 11.96)
    ..cubicTo(3, 12, 2, 11, 2, 8.92999)
    ..lineTo(2, 5.01001)
    ..cubicTo(2, 3.00001, 3, 2, 5.02, 2)
    ..close()),
  (1.0, Path()
    ..moveTo(9.00969, 8.25992)
    ..cubicTo(8.69969, 8.25992, 8.40969, 8.13991, 8.13969, 7.93991)
    ..cubicTo(8.38969, 7.53991, 8.5697, 7.08991, 8.6597, 6.59991)
    ..lineTo(8.99969, 6.59991)
    ..cubicTo(9.40969, 6.59991, 9.74969, 6.25991, 9.74969, 5.84991)
    ..cubicTo(9.74969, 5.43991, 9.40969, 5.09991, 8.99969, 5.09991)
    ..lineTo(8.00969, 5.09991)
    ..cubicTo(7.99969, 5.09991, 7.9897, 5.09991, 7.9897, 5.09991)
    ..lineTo(7.9697, 5.09991)
    ..lineTo(7.7097, 5.09991)
    ..cubicTo(7.6697, 4.71991, 7.3597, 4.41992, 6.9697, 4.41992)
    ..cubicTo(6.5797, 4.41992, 6.26969, 4.71991, 6.22969, 5.09991)
    ..lineTo(4.9397, 5.09991)
    ..cubicTo(4.5297, 5.09991, 4.1897, 5.43991, 4.1897, 5.84991)
    ..cubicTo(4.1897, 6.25991, 4.5297, 6.59991, 4.9397, 6.59991)
    ..lineTo(7.1097, 6.59991)
    ..cubicTo(6.8097, 7.55991, 5.94969, 8.25992, 4.92969, 8.25992)
    ..cubicTo(4.51969, 8.25992, 4.17969, 8.59992, 4.17969, 9.00992)
    ..cubicTo(4.17969, 9.41992, 4.51969, 9.75992, 4.92969, 9.75992)
    ..cubicTo(5.73969, 9.75992, 6.4897, 9.48992, 7.1097, 9.03992)
    ..cubicTo(7.6597, 9.49992, 8.31969, 9.75992, 8.99969, 9.75992)
    ..cubicTo(9.40969, 9.75992, 9.74969, 9.41992, 9.74969, 9.00992)
    ..cubicTo(9.74969, 8.59992, 9.41969, 8.25992, 9.00969, 8.25992)
    ..close()),
  (1.0, Path()
    ..moveTo(9, 22.75)
    ..cubicTo(4.73, 22.75, 1.25, 19.27, 1.25, 15)
    ..cubicTo(1.25, 14.59, 1.59, 14.25, 2, 14.25)
    ..cubicTo(2.41, 14.25, 2.75, 14.59, 2.75, 15)
    ..cubicTo(2.75, 17.96, 4.81, 20.44, 7.58, 21.09)
    ..lineTo(7.31, 20.64)
    ..cubicTo(7.1, 20.28, 7.21001, 19.82, 7.57001, 19.61)
    ..cubicTo(7.92001, 19.4, 8.39001, 19.51, 8.60001, 19.87)
    ..lineTo(9.64999, 21.62)
    ..cubicTo(9.78999, 21.85, 9.79, 22.14, 9.66, 22.37)
    ..cubicTo(9.52, 22.6, 9.27, 22.75, 9, 22.75)
    ..close()),
  (1.0, Path()
    ..moveTo(22.0004, 9.75)
    ..cubicTo(21.5904, 9.75, 21.2504, 9.41, 21.2504, 9)
    ..cubicTo(21.2504, 6.04, 19.1904, 3.56, 16.4204, 2.91)
    ..lineTo(16.6904, 3.35999)
    ..cubicTo(16.9004, 3.71999, 16.7904, 4.18001, 16.4304, 4.39001)
    ..cubicTo(16.0804, 4.60001, 15.6104, 4.49001, 15.4004, 4.13)
    ..lineTo(14.3504, 2.38)
    ..cubicTo(14.2104, 2.15, 14.2104, 1.86, 14.3404, 1.63)
    ..cubicTo(14.4704, 1.39, 14.7204, 1.25, 14.9904, 1.25)
    ..cubicTo(19.2604, 1.25, 22.7404, 4.73, 22.7404, 9)
    ..cubicTo(22.7504, 9.41, 22.4104, 9.75, 22.0004, 9.75)
    ..close()),
  (1.0, Path()
    ..moveTo(19.7296, 18.3301)
    ..lineTo(17.5896, 14.0601)
    ..cubicTo(17.4596, 13.8101, 17.1996, 13.6401, 16.9196, 13.6401)
    ..cubicTo(16.6396, 13.6401, 16.3796, 13.8001, 16.2496, 14.0501)
    ..lineTo(14.1096, 18.3201)
    ..cubicTo(13.9196, 18.6901, 14.0696, 19.1401, 14.4496, 19.3301)
    ..cubicTo(14.5596, 19.3801, 14.6696, 19.4101, 14.7796, 19.4101)
    ..cubicTo(15.0496, 19.4101, 15.3196, 19.2601, 15.4496, 19.0001)
    ..lineTo(15.6196, 18.6601)
    ..lineTo(18.2096, 18.6601)
    ..lineTo(18.3796, 19.0001)
    ..cubicTo(18.5696, 19.3701, 19.0196, 19.5201, 19.3896, 19.3401)
    ..cubicTo(19.7696, 19.1501, 19.9196, 18.7001, 19.7296, 18.3301)
    ..close()
    ..moveTo(16.3796, 17.1601)
    ..lineTo(16.9295, 16.0701)
    ..lineTo(17.4796, 17.1601)
    ..lineTo(16.3796, 17.1601)
    ..close()),
];

// PUI Demo: Quote Down.
List<(double, Path)> _extraGlyph13() => [
  (1.0, Path()
    ..moveTo(15.9101, 12.3699)
    ..lineTo(20.6001, 12.3699)
    ..cubicTo(20.5201, 17.0399, 19.6001, 17.8099, 16.7301, 19.5099)
    ..cubicTo(16.4001, 19.7099, 16.2901, 20.1299, 16.4901, 20.4699)
    ..cubicTo(16.6901, 20.7999, 17.1101, 20.91, 17.4501, 20.71)
    ..cubicTo(20.8301, 18.71, 22.0101, 17.4899, 22.0101, 11.6699)
    ..lineTo(22.0101, 6.27997)
    ..cubicTo(22.0101, 4.56997, 20.6201, 3.18994, 18.9201, 3.18994)
    ..lineTo(15.9201, 3.18994)
    ..cubicTo(14.1601, 3.18994, 12.8301, 4.51997, 12.8301, 6.27997)
    ..lineTo(12.8301, 9.27997)
    ..cubicTo(12.8201, 11.04, 14.1501, 12.3699, 15.9101, 12.3699)
    ..close()),
  (0.4, Path()
    ..moveTo(5.08982, 12.3699)
    ..lineTo(9.77982, 12.3699)
    ..cubicTo(9.69982, 17.0399, 8.77982, 17.8099, 5.90982, 19.5099)
    ..cubicTo(5.57982, 19.7099, 5.46982, 20.1299, 5.66982, 20.4699)
    ..cubicTo(5.86982, 20.7999, 6.28982, 20.91, 6.62982, 20.71)
    ..cubicTo(10.0098, 18.71, 11.1898, 17.4899, 11.1898, 11.6699)
    ..lineTo(11.1898, 6.27997)
    ..cubicTo(11.1898, 4.56997, 9.79982, 3.18994, 8.09982, 3.18994)
    ..lineTo(5.09982, 3.18994)
    ..cubicTo(3.33982, 3.18994, 2.00982, 4.51997, 2.00982, 6.27997)
    ..lineTo(2.00982, 9.27997)
    ..cubicTo(1.99982, 11.04, 3.32982, 12.3699, 5.08982, 12.3699)
    ..close()),
];

// PUI Demo: Key.
List<(double, Path)> _extraGlyph14() => [
  (0.4, Path()
    ..moveTo(19.7906, 4.22007)
    ..cubicTo(16.8306, 1.27007, 12.0306, 1.27007, 9.09063, 4.22007)
    ..cubicTo(7.02063, 6.27007, 6.40063, 9.22007, 7.20063, 11.8201)
    ..lineTo(2.50063, 16.5201)
    ..cubicTo(2.17063, 16.8601, 1.94063, 17.5301, 2.01063, 18.0101)
    ..lineTo(2.31063, 20.1901)
    ..cubicTo(2.42063, 20.9101, 3.09063, 21.5901, 3.81063, 21.6901)
    ..lineTo(5.99063, 21.9901)
    ..cubicTo(6.47063, 22.0601, 7.14063, 21.8401, 7.48063, 21.4901)
    ..lineTo(8.30063, 20.6701)
    ..cubicTo(8.50063, 20.4801, 8.50063, 20.1601, 8.30063, 19.9601)
    ..lineTo(6.36063, 18.0201)
    ..cubicTo(6.07063, 17.7301, 6.07063, 17.2501, 6.36063, 16.9601)
    ..cubicTo(6.65063, 16.6701, 7.13063, 16.6701, 7.42063, 16.9601)
    ..lineTo(9.37063, 18.9101)
    ..cubicTo(9.56063, 19.1001, 9.88063, 19.1001, 10.0706, 18.9101)
    ..lineTo(12.1906, 16.8001)
    ..cubicTo(14.7806, 17.6101, 17.7306, 16.9801, 19.7906, 14.9301)
    ..cubicTo(22.7406, 11.9801, 22.7406, 7.17007, 19.7906, 4.22007)
    ..close()
    ..moveTo(14.5006, 12.0001)
    ..cubicTo(13.1206, 12.0001, 12.0006, 10.8801, 12.0006, 9.50007)
    ..cubicTo(12.0006, 8.12007, 13.1206, 7.00007, 14.5006, 7.00007)
    ..cubicTo(15.8806, 7.00007, 17.0006, 8.12007, 17.0006, 9.50007)
    ..cubicTo(17.0006, 10.8801, 15.8806, 12.0001, 14.5006, 12.0001)
    ..close()),
  (1.0, Path()
    ..moveTo(14.5, 12)
    ..cubicTo(15.8807, 12, 17, 10.8807, 17, 9.5)
    ..cubicTo(17, 8.11929, 15.8807, 7, 14.5, 7)
    ..cubicTo(13.1193, 7, 12, 8.11929, 12, 9.5)
    ..cubicTo(12, 10.8807, 13.1193, 12, 14.5, 12)
    ..close()),
];

// PUI Demo: Color Swatch.
List<(double, Path)> _extraGlyph15() => [
  (0.4, Path()
    ..moveTo(22, 16.5)
    ..lineTo(22, 19.5)
    ..cubicTo(22, 21, 21, 22, 19.5, 22)
    ..lineTo(6, 22)
    ..cubicTo(6.41, 22, 6.83, 21.94, 7.22, 21.81)
    ..cubicTo(7.33, 21.77, 7.43999, 21.73, 7.54999, 21.68)
    ..cubicTo(7.89999, 21.54, 8.24001, 21.34, 8.54001, 21.08)
    ..cubicTo(8.63001, 21.01, 8.73001, 20.92, 8.82001, 20.83)
    ..lineTo(8.85999, 20.79)
    ..lineTo(15.66, 14)
    ..lineTo(19.5, 14)
    ..cubicTo(21, 14, 22, 15, 22, 16.5)
    ..close()),
  (0.6, Path()
    ..moveTo(18.3694, 11.29)
    ..lineTo(15.6594, 14)
    ..lineTo(8.85938, 20.79)
    ..cubicTo(9.55937, 20.07, 9.99939, 19.08, 9.99939, 18)
    ..lineTo(9.99939, 8.33996)
    ..lineTo(12.7094, 5.62996)
    ..cubicTo(13.7694, 4.56996, 15.1894, 4.56996, 16.2494, 5.62996)
    ..lineTo(18.3694, 7.74996)
    ..cubicTo(19.4294, 8.80996, 19.4294, 10.23, 18.3694, 11.29)
    ..close()),
  (1.0, Path()
    ..moveTo(7.5, 2)
    ..lineTo(4.5, 2)
    ..cubicTo(3, 2, 2, 3, 2, 4.5)
    ..lineTo(2, 18)
    ..cubicTo(2, 18.27, 2.02999, 18.54, 2.07999, 18.8)
    ..cubicTo(2.10999, 18.93, 2.13999, 19.06, 2.17999, 19.19)
    ..cubicTo(2.22999, 19.34, 2.28, 19.49, 2.34, 19.63)
    ..cubicTo(2.35, 19.64, 2.35001, 19.65, 2.35001, 19.65)
    ..cubicTo(2.36001, 19.65, 2.36001, 19.65, 2.35001, 19.66)
    ..cubicTo(2.49001, 19.94, 2.65, 20.21, 2.84, 20.46)
    ..cubicTo(2.95, 20.59, 3.06001, 20.71, 3.17001, 20.83)
    ..cubicTo(3.28001, 20.95, 3.4, 21.05, 3.53, 21.15)
    ..lineTo(3.54001, 21.16)
    ..cubicTo(3.79001, 21.35, 4.06, 21.51, 4.34, 21.65)
    ..cubicTo(4.35, 21.64, 4.35001, 21.64, 4.35001, 21.65)
    ..cubicTo(4.50001, 21.72, 4.65, 21.77, 4.81, 21.82)
    ..cubicTo(4.94, 21.86, 5.07001, 21.89, 5.20001, 21.92)
    ..cubicTo(5.46001, 21.97, 5.73, 22, 6, 22)
    ..cubicTo(6.41, 22, 6.83, 21.94, 7.22, 21.81)
    ..cubicTo(7.33, 21.77, 7.43999, 21.73, 7.54999, 21.68)
    ..cubicTo(7.89999, 21.54, 8.24001, 21.34, 8.54001, 21.08)
    ..cubicTo(8.63001, 21.01, 8.73001, 20.92, 8.82001, 20.83)
    ..lineTo(8.85999, 20.79)
    ..cubicTo(9.55999, 20.07, 10, 19.08, 10, 18)
    ..lineTo(10, 4.5)
    ..cubicTo(10, 3, 9, 2, 7.5, 2)
    ..close()
    ..moveTo(6, 19.5)
    ..cubicTo(5.17, 19.5, 4.5, 18.83, 4.5, 18)
    ..cubicTo(4.5, 17.17, 5.17, 16.5, 6, 16.5)
    ..cubicTo(6.83, 16.5, 7.5, 17.17, 7.5, 18)
    ..cubicTo(7.5, 18.83, 6.83, 19.5, 6, 19.5)
    ..close()),
];

// PUI Demo: Blur.
List<(double, Path)> _extraGlyph16() => [
  (0.4, Path()
    ..moveTo(12.6103, 2.21)
    ..cubicTo(12.2503, 1.93, 11.7503, 1.93, 11.3903, 2.21)
    ..cubicTo(9.49032, 3.66, 3.88028, 8.39, 3.91028, 13.9)
    ..cubicTo(3.91028, 18.36, 7.54031, 22, 12.0103, 22)
    ..cubicTo(16.4803, 22, 20.1103, 18.37, 20.1103, 13.91)
    ..cubicTo(20.1203, 8.48, 14.5003, 3.67, 12.6103, 2.21)
    ..close()),
  (1.0, Path()
    ..moveTo(20.09, 14.2)
    ..cubicTo(20.07, 14.81, 19.98, 15.41, 19.82, 15.99)
    ..lineTo(12.75, 19.43)
    ..lineTo(12.75, 21.97)
    ..cubicTo(12.5, 21.99, 12.25, 22, 12, 22)
    ..cubicTo(11.75, 22, 11.5, 21.99, 11.25, 21.97)
    ..lineTo(11.25, 2.31)
    ..cubicTo(11.3, 2.27, 11.34, 2.24, 11.38, 2.21)
    ..cubicTo(11.75, 1.93, 12.25, 1.93, 12.61, 2.21)
    ..cubicTo(12.65, 2.24, 12.7, 2.28, 12.75, 2.32)
    ..lineTo(12.75, 7.76)
    ..lineTo(16.53, 5.92)
    ..cubicTo(16.86, 6.3, 17.17, 6.69, 17.48, 7.1)
    ..cubicTo(17.44, 7.14, 17.4, 7.17, 17.35, 7.19)
    ..lineTo(12.75, 9.43)
    ..lineTo(12.75, 12.76)
    ..lineTo(19.04, 9.7)
    ..cubicTo(19.05, 9.7, 19.05, 9.69, 19.06, 9.69)
    ..cubicTo(19.28, 10.14, 19.47, 10.6, 19.62, 11.08)
    ..lineTo(12.75, 14.43)
    ..lineTo(12.75, 17.76)
    ..lineTo(19.37, 14.54)
    ..lineTo(20.09, 14.2)
    ..close()),
];

// PUI Demo: Slider Horizontal.
List<(double, Path)> _extraGlyph17() => [
  (1.0, Path()
    ..moveTo(3.5, 5.06006)
    ..lineTo(3.5, 18.9401)
    ..cubicTo(3.5, 19.3501, 3.16, 19.6901, 2.75, 19.6901)
    ..cubicTo(2.34, 19.6901, 2, 19.3501, 2, 18.9401)
    ..lineTo(2, 5.06006)
    ..cubicTo(2, 4.65006, 2.34, 4.31006, 2.75, 4.31006)
    ..cubicTo(3.16, 4.31006, 3.5, 4.65006, 3.5, 5.06006)
    ..close()),
  (1.0, Path()
    ..moveTo(22, 5.06006)
    ..lineTo(22, 18.9401)
    ..cubicTo(22, 19.3501, 21.66, 19.6901, 21.25, 19.6901)
    ..cubicTo(20.84, 19.6901, 20.5, 19.3501, 20.5, 18.9401)
    ..lineTo(20.5, 5.06006)
    ..cubicTo(20.5, 4.65006, 20.84, 4.31006, 21.25, 4.31006)
    ..cubicTo(21.66, 4.31006, 22, 4.65006, 22, 5.06006)
    ..close()),
  (0.4, Path()
    ..moveTo(7.59961, 21.25)
    ..lineTo(16.3996, 21.25)
    ..cubicTo(18.0596, 21.25, 19.3996, 19.91, 19.3996, 18.25)
    ..lineTo(19.3996, 5.75)
    ..cubicTo(19.3996, 4.09, 18.0596, 2.75, 16.3996, 2.75)
    ..lineTo(7.59961, 2.75)
    ..cubicTo(5.93961, 2.75, 4.59961, 4.09, 4.59961, 5.75)
    ..lineTo(4.59961, 18.25)
    ..cubicTo(4.59961, 19.91, 5.93961, 21.25, 7.59961, 21.25)
    ..close()),
];

// PUI Demo: Music Dashboard.
List<(double, Path)> _extraGlyph18() => [
  (1.0, Path()
    ..moveTo(7, 2.0498)
    ..lineTo(7, 21.9498)
    ..cubicTo(3.85, 21.6598, 2, 19.5498, 2, 16.1898)
    ..lineTo(2, 7.80981)
    ..cubicTo(2, 4.44981, 3.85, 2.3398, 7, 2.0498)
    ..close()),
  (0.4, Path()
    ..moveTo(22, 7.81)
    ..lineTo(22, 16.19)
    ..cubicTo(22, 19.83, 19.83, 22, 16.19, 22)
    ..lineTo(7.81, 22)
    ..cubicTo(7.53, 22, 7.26, 21.99, 7, 21.95)
    ..lineTo(7, 2.04999)
    ..cubicTo(7.26, 2.00999, 7.53, 2, 7.81, 2)
    ..lineTo(16.19, 2)
    ..cubicTo(19.83, 2, 22, 4.17, 22, 7.81)
    ..close()),
  (1.0, Path()
    ..moveTo(18.4902, 6.79976)
    ..cubicTo(18.1702, 6.54976, 17.5902, 6.30977, 16.6702, 6.55977)
    ..lineTo(13.6902, 7.37977)
    ..cubicTo(12.8002, 7.60977, 12.2202, 8.35976, 12.2202, 9.29976)
    ..lineTo(12.2202, 11.0498)
    ..lineTo(12.2202, 13.2098)
    ..cubicTo(11.9902, 13.1298, 11.7402, 13.0698, 11.4802, 13.0698)
    ..cubicTo(10.2402, 13.0698, 9.24023, 14.0798, 9.24023, 15.3098)
    ..cubicTo(9.24023, 16.5398, 10.2502, 17.5498, 11.4802, 17.5498)
    ..cubicTo(12.7002, 17.5498, 13.7002, 16.5597, 13.7202, 15.3497)
    ..cubicTo(13.7202, 15.3397, 13.7302, 15.3298, 13.7302, 15.3198)
    ..lineTo(13.7302, 11.6198)
    ..lineTo(17.7002, 10.5397)
    ..lineTo(17.7002, 12.2197)
    ..cubicTo(17.4702, 12.1397, 17.2202, 12.0798, 16.9502, 12.0798)
    ..cubicTo(15.7102, 12.0798, 14.7102, 13.0898, 14.7102, 14.3198)
    ..cubicTo(14.7102, 15.5598, 15.7202, 16.5598, 16.9502, 16.5598)
    ..cubicTo(18.1702, 16.5598, 19.1702, 15.5697, 19.1902, 14.3497)
    ..cubicTo(19.1902, 14.3397, 19.2002, 14.3298, 19.2002, 14.3098)
    ..lineTo(19.2002, 9.54976)
    ..lineTo(19.2002, 8.47975)
    ..cubicTo(19.1802, 7.71975, 18.9502, 7.15976, 18.4902, 6.79976)
    ..close()
    ..moveTo(11.4702, 16.0498)
    ..cubicTo(11.0602, 16.0498, 10.7302, 15.7198, 10.7302, 15.3098)
    ..cubicTo(10.7302, 14.8998, 11.0602, 14.5698, 11.4702, 14.5698)
    ..cubicTo(11.8802, 14.5698, 12.2102, 14.8998, 12.2102, 15.3098)
    ..cubicTo(12.2102, 15.7198, 11.8702, 16.0498, 11.4702, 16.0498)
    ..close()
    ..moveTo(16.9302, 15.0498)
    ..cubicTo(16.5202, 15.0498, 16.1902, 14.7198, 16.1902, 14.3098)
    ..cubicTo(16.1902, 13.8998, 16.5202, 13.5698, 16.9302, 13.5698)
    ..cubicTo(17.3402, 13.5698, 17.6702, 13.8998, 17.6702, 14.3098)
    ..cubicTo(17.6702, 14.7198, 17.3402, 15.0498, 16.9302, 15.0498)
    ..close()),
];

// PUI Demo: Element 3.
List<(double, Path)> _extraGlyph19() => [
  (0.4, Path()
    ..moveTo(22, 8.52)
    ..lineTo(22, 3.98)
    ..cubicTo(22, 2.57, 21.36, 2, 19.77, 2)
    ..lineTo(15.73, 2)
    ..cubicTo(14.14, 2, 13.5, 2.57, 13.5, 3.98)
    ..lineTo(13.5, 8.51)
    ..cubicTo(13.5, 9.93, 14.14, 10.49, 15.73, 10.49)
    ..lineTo(19.77, 10.49)
    ..cubicTo(21.36, 10.5, 22, 9.93, 22, 8.52)
    ..close()),
  (1.0, Path()
    ..moveTo(22, 19.77)
    ..lineTo(22, 15.73)
    ..cubicTo(22, 14.14, 21.36, 13.5, 19.77, 13.5)
    ..lineTo(15.73, 13.5)
    ..cubicTo(14.14, 13.5, 13.5, 14.14, 13.5, 15.73)
    ..lineTo(13.5, 19.77)
    ..cubicTo(13.5, 21.36, 14.14, 22, 15.73, 22)
    ..lineTo(19.77, 22)
    ..cubicTo(21.36, 22, 22, 21.36, 22, 19.77)
    ..close()),
  (1.0, Path()
    ..moveTo(10.5, 8.52)
    ..lineTo(10.5, 3.98)
    ..cubicTo(10.5, 2.57, 9.86, 2, 8.27, 2)
    ..lineTo(4.23, 2)
    ..cubicTo(2.64, 2, 2, 2.57, 2, 3.98)
    ..lineTo(2, 8.51)
    ..cubicTo(2, 9.93, 2.64, 10.49, 4.23, 10.49)
    ..lineTo(8.27, 10.49)
    ..cubicTo(9.86, 10.5, 10.5, 9.93, 10.5, 8.52)
    ..close()),
  (0.4, Path()
    ..moveTo(10.5, 19.77)
    ..lineTo(10.5, 15.73)
    ..cubicTo(10.5, 14.14, 9.86, 13.5, 8.27, 13.5)
    ..lineTo(4.23, 13.5)
    ..cubicTo(2.64, 13.5, 2, 14.14, 2, 15.73)
    ..lineTo(2, 19.77)
    ..cubicTo(2, 21.36, 2.64, 22, 4.23, 22)
    ..lineTo(8.27, 22)
    ..cubicTo(9.86, 22, 10.5, 21.36, 10.5, 19.77)
    ..close()),
];

// PUI Demo: Eye Slash.
List<(double, Path)> _extraGlyph20() => [
  (0.4, Path()
    ..moveTo(21.2496, 9.15004)
    ..cubicTo(20.7596, 8.37004, 20.1996, 7.67004, 19.6196, 7.04004)
    ..lineTo(15.8496, 10.81)
    ..cubicTo(15.9696, 11.18, 16.0396, 11.58, 16.0396, 12)
    ..cubicTo(16.0396, 14.24, 14.2296, 16.04, 11.9996, 16.04)
    ..cubicTo(11.5796, 16.04, 11.1796, 15.97, 10.8096, 15.85)
    ..lineTo(7.34961, 19.31)
    ..cubicTo(8.80961, 20.13, 10.3896, 20.56, 11.9996, 20.56)
    ..cubicTo(13.7796, 20.56, 15.5096, 20.04, 17.0896, 19.07)
    ..cubicTo(18.6696, 18.09, 20.0896, 16.66, 21.2496, 14.84)
    ..cubicTo(22.2496, 13.28, 22.2496, 10.72, 21.2496, 9.15004)
    ..close()),
  (1.0, Path()
    ..moveTo(14.0206, 9.97989)
    ..lineTo(9.98062, 14.0199)
    ..cubicTo(9.47062, 13.4999, 9.14062, 12.7799, 9.14062, 11.9999)
    ..cubicTo(9.14062, 10.4299, 10.4206, 9.13989, 12.0006, 9.13989)
    ..cubicTo(12.7806, 9.13989, 13.5006, 9.46989, 14.0206, 9.97989)
    ..close()),
  (0.4, Path()
    ..moveTo(18.25, 5.74993)
    ..lineTo(14.86, 9.13993)
    ..cubicTo(14.13, 8.39993, 13.12, 7.95993, 12, 7.95993)
    ..cubicTo(9.76, 7.95993, 7.96, 9.76993, 7.96, 11.9999)
    ..cubicTo(7.96, 13.1199, 8.41, 14.1299, 9.14, 14.8599)
    ..lineTo(5.76, 18.2499)
    ..lineTo(5.75, 18.2499)
    ..cubicTo(4.64, 17.3499, 3.62, 16.1999, 2.75, 14.8399)
    ..cubicTo(1.75, 13.2699, 1.75, 10.7199, 2.75, 9.14993)
    ..cubicTo(3.91, 7.32993, 5.33, 5.89993, 6.91, 4.91993)
    ..cubicTo(8.49, 3.95993, 10.22, 3.42993, 12, 3.42993)
    ..cubicTo(14.23, 3.42993, 16.39, 4.24993, 18.25, 5.74993)
    ..close()),
  (1.0, Path()
    ..moveTo(14.8601, 12.0001)
    ..cubicTo(14.8601, 13.5701, 13.5801, 14.8601, 12.0001, 14.8601)
    ..cubicTo(11.9401, 14.8601, 11.8901, 14.8601, 11.8301, 14.8401)
    ..lineTo(14.8401, 11.8301)
    ..cubicTo(14.8601, 11.8901, 14.8601, 11.9401, 14.8601, 12.0001)
    ..close()),
  (1.0, Path()
    ..moveTo(21.7709, 2.22988)
    ..cubicTo(21.4709, 1.92988, 20.9809, 1.92988, 20.6809, 2.22988)
    ..lineTo(2.23086, 20.6899)
    ..cubicTo(1.93086, 20.9899, 1.93086, 21.4799, 2.23086, 21.7799)
    ..cubicTo(2.38086, 21.9199, 2.57086, 21.9999, 2.77086, 21.9999)
    ..cubicTo(2.97086, 21.9999, 3.16086, 21.9199, 3.31086, 21.7699)
    ..lineTo(21.7709, 3.30988)
    ..cubicTo(22.0809, 3.00988, 22.0809, 2.52988, 21.7709, 2.22988)
    ..close()),
];

// PUI Demo: Scan.
List<(double, Path)> _extraGlyph21() => [
  (0.4, Path()
    ..moveTo(2.77, 10)
    ..cubicTo(2.34, 10, 2, 9.66, 2, 9.23)
    ..lineTo(2, 6.92)
    ..cubicTo(2, 4.21, 4.21, 2, 6.92, 2)
    ..lineTo(9.23, 2)
    ..cubicTo(9.66, 2, 10, 2.34, 10, 2.77)
    ..cubicTo(10, 3.2, 9.66, 3.54, 9.23, 3.54)
    ..lineTo(6.92, 3.54)
    ..cubicTo(5.05, 3.54, 3.54, 5.06, 3.54, 6.92)
    ..lineTo(3.54, 9.23)
    ..cubicTo(3.54, 9.66, 3.19, 10, 2.77, 10)
    ..close()),
  (0.4, Path()
    ..moveTo(21.23, 10)
    ..cubicTo(20.81, 10, 20.46, 9.66, 20.46, 9.23)
    ..lineTo(20.46, 6.92)
    ..cubicTo(20.46, 5.05, 18.94, 3.54, 17.08, 3.54)
    ..lineTo(14.77, 3.54)
    ..cubicTo(14.34, 3.54, 14, 3.19, 14, 2.77)
    ..cubicTo(14, 2.35, 14.34, 2, 14.77, 2)
    ..lineTo(17.08, 2)
    ..cubicTo(19.79, 2, 22, 4.21, 22, 6.92)
    ..lineTo(22, 9.23)
    ..cubicTo(22, 9.66, 21.66, 10, 21.23, 10)
    ..close()),
  (1.0, Path()
    ..moveTo(17.0799, 21.9999)
    ..lineTo(15.6899, 21.9999)
    ..cubicTo(15.2699, 21.9999, 14.9199, 21.6599, 14.9199, 21.2299)
    ..cubicTo(14.9199, 20.8099, 15.2599, 20.4599, 15.6899, 20.4599)
    ..lineTo(17.0799, 20.4599)
    ..cubicTo(18.9499, 20.4599, 20.4599, 18.9399, 20.4599, 17.0799)
    ..lineTo(20.4599, 15.6999)
    ..cubicTo(20.4599, 15.2799, 20.7999, 14.9299, 21.2299, 14.9299)
    ..cubicTo(21.6499, 14.9299, 21.9999, 15.2699, 21.9999, 15.6999)
    ..lineTo(21.9999, 17.0799)
    ..cubicTo(21.9999, 19.7899, 19.7899, 21.9999, 17.0799, 21.9999)
    ..close()),
  (1.0, Path()
    ..moveTo(9.23, 22)
    ..lineTo(6.92, 22)
    ..cubicTo(4.21, 22, 2, 19.79, 2, 17.08)
    ..lineTo(2, 14.77)
    ..cubicTo(2, 14.34, 2.34, 14, 2.77, 14)
    ..cubicTo(3.2, 14, 3.54, 14.34, 3.54, 14.77)
    ..lineTo(3.54, 17.08)
    ..cubicTo(3.54, 18.95, 5.06, 20.46, 6.92, 20.46)
    ..lineTo(9.23, 20.46)
    ..cubicTo(9.65, 20.46, 10, 20.8, 10, 21.23)
    ..cubicTo(10, 21.66, 9.66, 22, 9.23, 22)
    ..close()),
  (1.0, Path()
    ..moveTo(18.4595, 11.23)
    ..lineTo(17.0995, 11.23)
    ..lineTo(6.89953, 11.23)
    ..lineTo(5.53953, 11.23)
    ..cubicTo(5.10953, 11.23, 4.76953, 11.58, 4.76953, 12)
    ..cubicTo(4.76953, 12.42, 5.10953, 12.77, 5.53953, 12.77)
    ..lineTo(6.89953, 12.77)
    ..lineTo(17.0995, 12.77)
    ..lineTo(18.4595, 12.77)
    ..cubicTo(18.8895, 12.77, 19.2295, 12.42, 19.2295, 12)
    ..cubicTo(19.2295, 11.58, 18.8895, 11.23, 18.4595, 11.23)
    ..close()),
  (1.0, Path()
    ..moveTo(6.90039, 13.94)
    ..lineTo(6.90039, 14.27)
    ..cubicTo(6.90039, 15.93, 8.24039, 17.27, 9.90039, 17.27)
    ..lineTo(14.1004, 17.27)
    ..cubicTo(15.7604, 17.27, 17.1004, 15.93, 17.1004, 14.27)
    ..lineTo(17.1004, 13.94)
    ..cubicTo(17.1004, 13.82, 17.0104, 13.73, 16.8904, 13.73)
    ..lineTo(7.11039, 13.73)
    ..cubicTo(6.99039, 13.73, 6.90039, 13.82, 6.90039, 13.94)
    ..close()),
  (0.4, Path()
    ..moveTo(6.90039, 10.06)
    ..lineTo(6.90039, 9.72998)
    ..cubicTo(6.90039, 8.06998, 8.24039, 6.72998, 9.90039, 6.72998)
    ..lineTo(14.1004, 6.72998)
    ..cubicTo(15.7604, 6.72998, 17.1004, 8.06998, 17.1004, 9.72998)
    ..lineTo(17.1004, 10.06)
    ..cubicTo(17.1004, 10.18, 17.0104, 10.27, 16.8904, 10.27)
    ..lineTo(7.11039, 10.27)
    ..cubicTo(6.99039, 10.27, 6.90039, 10.18, 6.90039, 10.06)
    ..close()),
];

// PUI Demo: Unlock.
List<(double, Path)> _extraGlyph22() => [
  (0.4, Path()
    ..moveTo(11.9991, 17.3501)
    ..cubicTo(12.8994, 17.3501, 13.6291, 16.6203, 13.6291, 15.7201)
    ..cubicTo(13.6291, 14.8199, 12.8994, 14.0901, 11.9991, 14.0901)
    ..cubicTo(11.0989, 14.0901, 10.3691, 14.8199, 10.3691, 15.7201)
    ..cubicTo(10.3691, 16.6203, 11.0989, 17.3501, 11.9991, 17.3501)
    ..close()),
  (1.0, Path()
    ..moveTo(16.65, 9.43994)
    ..lineTo(7.35, 9.43994)
    ..cubicTo(3.25, 9.43994, 2, 10.6899, 2, 14.7899)
    ..lineTo(2, 16.6499)
    ..cubicTo(2, 20.7499, 3.25, 21.9999, 7.35, 21.9999)
    ..lineTo(16.65, 21.9999)
    ..cubicTo(20.75, 21.9999, 22, 20.7499, 22, 16.6499)
    ..lineTo(22, 14.7899)
    ..cubicTo(22, 10.6899, 20.75, 9.43994, 16.65, 9.43994)
    ..close()
    ..moveTo(12, 18.7399)
    ..cubicTo(10.33, 18.7399, 8.98, 17.3799, 8.98, 15.7199)
    ..cubicTo(8.98, 14.0599, 10.33, 12.6999, 12, 12.6999)
    ..cubicTo(13.67, 12.6999, 15.02, 14.0599, 15.02, 15.7199)
    ..cubicTo(15.02, 17.3799, 13.67, 18.7399, 12, 18.7399)
    ..close()),
  (0.4, Path()
    ..moveTo(7.1207, 9.45)
    ..lineTo(7.1207, 8.28)
    ..cubicTo(7.1207, 5.35, 7.9507, 3.4, 12.0007, 3.4)
    ..cubicTo(16.3307, 3.4, 16.8807, 5.51, 16.8807, 7.35)
    ..cubicTo(16.8807, 7.74, 17.1907, 8.05, 17.5807, 8.05)
    ..cubicTo(17.9707, 8.05, 18.2807, 7.74, 18.2807, 7.35)
    ..cubicTo(18.2807, 3.8, 16.1707, 2, 12.0007, 2)
    ..cubicTo(6.3707, 2, 5.7207, 5.58, 5.7207, 8.28)
    ..lineTo(5.7207, 9.53)
    ..cubicTo(6.1407, 9.48, 6.6107, 9.45, 7.1207, 9.45)
    ..close()),
];

// PUI Demo: Undo.
List<(double, Path)> _extraGlyph23() => [
  (0.4, Path()
    ..moveTo(7.81, 2)
    ..lineTo(16.18, 2)
    ..cubicTo(19.83, 2, 22, 4.17, 22, 7.81)
    ..lineTo(22, 16.18)
    ..cubicTo(22, 19.82, 19.83, 21.99, 16.19, 21.99)
    ..lineTo(7.81, 21.99)
    ..cubicTo(4.17, 22, 2, 19.83, 2, 16.19)
    ..lineTo(2, 7.81)
    ..cubicTo(2, 4.17, 4.17, 2, 7.81, 2)
    ..close()),
  (1.0, Path()
    ..moveTo(13.9195, 8.98006)
    ..lineTo(8.76945, 8.98006)
    ..lineTo(9.09945, 8.65006)
    ..cubicTo(9.38945, 8.36006, 9.38945, 7.88006, 9.09945, 7.59006)
    ..cubicTo(8.80945, 7.30006, 8.32945, 7.30006, 8.03945, 7.59006)
    ..lineTo(6.46945, 9.16006)
    ..cubicTo(6.17945, 9.45006, 6.17945, 9.93006, 6.46945, 10.2201)
    ..lineTo(8.03945, 11.7901)
    ..cubicTo(8.18945, 11.9401, 8.37945, 12.0101, 8.56945, 12.0101)
    ..cubicTo(8.75945, 12.0101, 8.94945, 11.9401, 9.09945, 11.7901)
    ..cubicTo(9.38945, 11.5001, 9.38945, 11.0201, 9.09945, 10.7301)
    ..lineTo(8.83945, 10.4701)
    ..lineTo(13.9195, 10.4701)
    ..cubicTo(15.1995, 10.4701, 16.2495, 11.5101, 16.2495, 12.8001)
    ..cubicTo(16.2495, 14.0901, 15.2095, 15.1301, 13.9195, 15.1301)
    ..lineTo(8.99945, 15.1301)
    ..cubicTo(8.58945, 15.1301, 8.24945, 15.4701, 8.24945, 15.8801)
    ..cubicTo(8.24945, 16.2901, 8.58945, 16.6301, 8.99945, 16.6301)
    ..lineTo(13.9195, 16.6301)
    ..cubicTo(16.0295, 16.6301, 17.7495, 14.9101, 17.7495, 12.8001)
    ..cubicTo(17.7495, 10.6901, 16.0295, 8.98006, 13.9195, 8.98006)
    ..close()),
];

// PUI Demo: Redo.
List<(double, Path)> _extraGlyph24() => [
  (0.4, Path()
    ..moveTo(7.81, 2)
    ..lineTo(16.18, 2)
    ..cubicTo(19.83, 2, 22, 4.17, 22, 7.81)
    ..lineTo(22, 16.18)
    ..cubicTo(22, 19.82, 19.83, 21.99, 16.19, 21.99)
    ..lineTo(7.81, 21.99)
    ..cubicTo(4.17, 22, 2, 19.83, 2, 16.19)
    ..lineTo(2, 7.81)
    ..cubicTo(2, 4.17, 4.17, 2, 7.81, 2)
    ..close()),
  (1.0, Path()
    ..moveTo(17.53, 9.15957)
    ..lineTo(15.96, 7.58957)
    ..cubicTo(15.67, 7.29957, 15.19, 7.29957, 14.9, 7.58957)
    ..cubicTo(14.61, 7.87957, 14.61, 8.35957, 14.9, 8.64957)
    ..lineTo(15.23, 8.97957)
    ..lineTo(10.08, 8.97957)
    ..cubicTo(7.97, 8.97957, 6.25, 10.6996, 6.25, 12.8096)
    ..cubicTo(6.25, 14.9196, 7.97, 16.6396, 10.08, 16.6396)
    ..lineTo(15, 16.6396)
    ..cubicTo(15.41, 16.6396, 15.75, 16.2996, 15.75, 15.8896)
    ..cubicTo(15.75, 15.4796, 15.41, 15.1396, 15, 15.1396)
    ..lineTo(10.08, 15.1396)
    ..cubicTo(8.8, 15.1396, 7.75, 14.0996, 7.75, 12.8096)
    ..cubicTo(7.75, 11.5196, 8.79, 10.4796, 10.08, 10.4796)
    ..lineTo(15.16, 10.4796)
    ..lineTo(14.9, 10.7396)
    ..cubicTo(14.61, 11.0296, 14.61, 11.5096, 14.9, 11.7996)
    ..cubicTo(15.05, 11.9496, 15.24, 12.0196, 15.43, 12.0196)
    ..cubicTo(15.62, 12.0196, 15.81, 11.9496, 15.96, 11.7996)
    ..lineTo(17.53, 10.2296)
    ..cubicTo(17.82, 9.92957, 17.82, 9.45957, 17.53, 9.15957)
    ..close()),
];

// PUI Demo: Maximize 2.
List<(double, Path)> _extraGlyph25() => [
  (0.4, Path()
    ..moveTo(16.19, 2)
    ..lineTo(7.81, 2)
    ..cubicTo(4.17, 2, 2, 4.17, 2, 7.81)
    ..lineTo(2, 16.18)
    ..cubicTo(2, 19.83, 4.17, 22, 7.81, 22)
    ..lineTo(16.18, 22)
    ..cubicTo(19.82, 22, 21.99, 19.83, 21.99, 16.19)
    ..lineTo(21.99, 7.81)
    ..cubicTo(22, 4.17, 19.83, 2, 16.19, 2)
    ..close()),
  (1.0, Path()
    ..moveTo(2.75, 9.97)
    ..cubicTo(2.34, 9.97, 2, 9.64, 2, 9.22)
    ..lineTo(2, 6.91)
    ..cubicTo(2, 4.2, 4.2, 2, 6.91, 2)
    ..lineTo(9.22, 2)
    ..cubicTo(9.63, 2, 9.97, 2.34, 9.97, 2.75)
    ..cubicTo(9.97, 3.16, 9.64, 3.5, 9.22, 3.5)
    ..lineTo(6.91, 3.5)
    ..cubicTo(5.03, 3.5, 3.5, 5.03, 3.5, 6.91)
    ..lineTo(3.5, 9.22)
    ..cubicTo(3.5, 9.64, 3.16, 9.97, 2.75, 9.97)
    ..close()),
  (1.0, Path()
    ..moveTo(21.2493, 9.97)
    ..cubicTo(20.8393, 9.97, 20.4993, 9.63, 20.4993, 9.22)
    ..lineTo(20.4993, 6.91)
    ..cubicTo(20.4993, 5.03, 18.9693, 3.5, 17.0893, 3.5)
    ..lineTo(14.7793, 3.5)
    ..cubicTo(14.3693, 3.5, 14.0293, 3.16, 14.0293, 2.75)
    ..cubicTo(14.0293, 2.34, 14.3593, 2, 14.7793, 2)
    ..lineTo(17.0893, 2)
    ..cubicTo(19.7993, 2, 21.9993, 4.2, 21.9993, 6.91)
    ..lineTo(21.9993, 9.22)
    ..cubicTo(21.9993, 9.64, 21.6593, 9.97, 21.2493, 9.97)
    ..close()),
  (1.0, Path()
    ..moveTo(17.0892, 22.0002)
    ..lineTo(15.6992, 22.0002)
    ..cubicTo(15.2892, 22.0002, 14.9492, 21.6602, 14.9492, 21.2502)
    ..cubicTo(14.9492, 20.8402, 15.2892, 20.5002, 15.6992, 20.5002)
    ..lineTo(17.0892, 20.5002)
    ..cubicTo(18.9692, 20.5002, 20.4992, 18.9702, 20.4992, 17.0902)
    ..lineTo(20.4992, 15.7002)
    ..cubicTo(20.4992, 15.2902, 20.8392, 14.9502, 21.2492, 14.9502)
    ..cubicTo(21.6592, 14.9502, 21.9992, 15.2902, 21.9992, 15.7002)
    ..lineTo(21.9992, 17.0902)
    ..cubicTo(21.9992, 19.8002, 19.7992, 22.0002, 17.0892, 22.0002)
    ..close()),
  (1.0, Path()
    ..moveTo(9.22, 21.9998)
    ..lineTo(6.91, 21.9998)
    ..cubicTo(4.2, 21.9998, 2, 19.7998, 2, 17.0898)
    ..lineTo(2, 14.7798)
    ..cubicTo(2, 14.3698, 2.34, 14.0298, 2.75, 14.0298)
    ..cubicTo(3.16, 14.0298, 3.5, 14.3698, 3.5, 14.7798)
    ..lineTo(3.5, 17.0898)
    ..cubicTo(3.5, 18.9698, 5.03, 20.4998, 6.91, 20.4998)
    ..lineTo(9.22, 20.4998)
    ..cubicTo(9.63, 20.4998, 9.97, 20.8398, 9.97, 21.2498)
    ..cubicTo(9.97, 21.6598, 9.64, 21.9998, 9.22, 21.9998)
    ..close()),
];

// PUI Demo: Maximize 4.
List<(double, Path)> _extraGlyph26() => [
  (0.4, Path()
    ..moveTo(16.19, 2)
    ..lineTo(7.81, 2)
    ..cubicTo(4.17, 2, 2, 4.17, 2, 7.81)
    ..lineTo(2, 16.18)
    ..cubicTo(2, 19.83, 4.17, 22, 7.81, 22)
    ..lineTo(16.18, 22)
    ..cubicTo(19.82, 22, 21.99, 19.83, 21.99, 16.19)
    ..lineTo(21.99, 7.81)
    ..cubicTo(22, 4.17, 19.83, 2, 16.19, 2)
    ..close()),
  (1.0, Path()
    ..moveTo(18.6899, 5.71)
    ..cubicTo(18.6099, 5.53, 18.4699, 5.38, 18.2799, 5.3)
    ..cubicTo(18.1899, 5.27, 18.0999, 5.25, 17.9999, 5.25)
    ..lineTo(13.9999, 5.25)
    ..cubicTo(13.5899, 5.25, 13.2499, 5.59, 13.2499, 6)
    ..cubicTo(13.2499, 6.41, 13.5899, 6.75, 13.9999, 6.75)
    ..lineTo(16.1899, 6.75)
    ..lineTo(12.4699, 10.47)
    ..cubicTo(12.1799, 10.76, 12.1799, 11.24, 12.4699, 11.53)
    ..cubicTo(12.6199, 11.68, 12.8099, 11.75, 12.9999, 11.75)
    ..cubicTo(13.1899, 11.75, 13.3799, 11.68, 13.5299, 11.53)
    ..lineTo(17.2499, 7.81)
    ..lineTo(17.2499, 10)
    ..cubicTo(17.2499, 10.41, 17.5899, 10.75, 17.9999, 10.75)
    ..cubicTo(18.4099, 10.75, 18.7499, 10.41, 18.7499, 10)
    ..lineTo(18.7499, 6)
    ..cubicTo(18.7499, 5.9, 18.7299, 5.81, 18.6899, 5.71)
    ..close()),
  (1.0, Path()
    ..moveTo(11.53, 12.4695)
    ..cubicTo(11.24, 12.1795, 10.76, 12.1795, 10.47, 12.4695)
    ..lineTo(6.75, 16.1895)
    ..lineTo(6.75, 13.9995)
    ..cubicTo(6.75, 13.5895, 6.41, 13.2495, 6, 13.2495)
    ..cubicTo(5.59, 13.2495, 5.25, 13.5895, 5.25, 13.9995)
    ..lineTo(5.25, 17.9995)
    ..cubicTo(5.25, 18.0995, 5.27, 18.1895, 5.31, 18.2895)
    ..cubicTo(5.39, 18.4695, 5.53, 18.6195, 5.72, 18.6995)
    ..cubicTo(5.8, 18.7295, 5.9, 18.7495, 6, 18.7495)
    ..lineTo(10, 18.7495)
    ..cubicTo(10.41, 18.7495, 10.75, 18.4095, 10.75, 17.9995)
    ..cubicTo(10.75, 17.5895, 10.41, 17.2495, 10, 17.2495)
    ..lineTo(7.81, 17.2495)
    ..lineTo(11.53, 13.5295)
    ..cubicTo(11.82, 13.2395, 11.82, 12.7595, 11.53, 12.4695)
    ..close()),
];

// PUI Demo: Grid 1.
List<(double, Path)> _extraGlyph27() => [
  (1.0, Path()
    ..moveTo(8.51, 2)
    ..lineTo(8.51, 8.5)
    ..lineTo(2, 8.5)
    ..lineTo(2, 7.81)
    ..cubicTo(2, 4.17, 4.17, 2, 7.81, 2)
    ..lineTo(8.51, 2)
    ..close()),
  (1.0, Path()
    ..moveTo(21.9998, 7.81)
    ..lineTo(21.9998, 8.5)
    ..lineTo(15.5098, 8.5)
    ..lineTo(15.5098, 2)
    ..lineTo(16.1898, 2)
    ..cubicTo(19.8298, 2, 21.9998, 4.17, 21.9998, 7.81)
    ..close()),
  (1.0, Path()
    ..moveTo(21.9998, 15.5)
    ..lineTo(21.9998, 16.19)
    ..cubicTo(21.9998, 19.83, 19.8298, 22, 16.1898, 22)
    ..lineTo(15.5098, 22)
    ..lineTo(15.5098, 15.5)
    ..lineTo(21.9998, 15.5)
    ..close()),
  (1.0, Path()
    ..moveTo(8.51, 15.5)
    ..lineTo(8.51, 22)
    ..lineTo(7.81, 22)
    ..cubicTo(4.17, 22, 2, 19.83, 2, 16.19)
    ..lineTo(2, 15.5)
    ..lineTo(8.51, 15.5)
    ..close()),
  (0.4, Path()
    ..moveTo(8.51, 8.5)
    ..lineTo(2, 8.5)
    ..lineTo(2, 15.5)
    ..lineTo(8.51, 15.5)
    ..lineTo(8.51, 8.5)
    ..close()),
  (0.4, Path()
    ..moveTo(21.9998, 8.5)
    ..lineTo(15.5098, 8.5)
    ..lineTo(15.5098, 15.5)
    ..lineTo(21.9998, 15.5)
    ..lineTo(21.9998, 8.5)
    ..close()),
  (1.0, Path()
    ..moveTo(15.5098, 8.5)
    ..lineTo(8.50977, 8.5)
    ..lineTo(8.50977, 15.5)
    ..lineTo(15.5098, 15.5)
    ..lineTo(15.5098, 8.5)
    ..close()),
  (0.4, Path()
    ..moveTo(15.5098, 2)
    ..lineTo(8.50977, 2)
    ..lineTo(8.50977, 8.5)
    ..lineTo(15.5098, 8.5)
    ..lineTo(15.5098, 2)
    ..close()),
  (0.4, Path()
    ..moveTo(15.5098, 15.5)
    ..lineTo(8.50977, 15.5)
    ..lineTo(8.50977, 22)
    ..lineTo(15.5098, 22)
    ..lineTo(15.5098, 15.5)
    ..close()),
];

// PUI Demo: Document.
List<(double, Path)> _extraGlyph28() => [
  (0.4, Path()
    ..moveTo(20.5, 10.19)
    ..lineTo(17.61, 10.19)
    ..cubicTo(15.24, 10.19, 13.31, 8.26, 13.31, 5.89)
    ..lineTo(13.31, 3)
    ..cubicTo(13.31, 2.45, 12.86, 2, 12.31, 2)
    ..lineTo(8.07, 2)
    ..cubicTo(4.99, 2, 2.5, 4, 2.5, 7.57)
    ..lineTo(2.5, 16.43)
    ..cubicTo(2.5, 20, 4.99, 22, 8.07, 22)
    ..lineTo(15.93, 22)
    ..cubicTo(19.01, 22, 21.5, 20, 21.5, 16.43)
    ..lineTo(21.5, 11.19)
    ..cubicTo(21.5, 10.64, 21.05, 10.19, 20.5, 10.19)
    ..close()),
  (1.0, Path()
    ..moveTo(15.7997, 2.20999)
    ..cubicTo(15.3897, 1.79999, 14.6797, 2.07999, 14.6797, 2.64999)
    ..lineTo(14.6797, 6.13999)
    ..cubicTo(14.6797, 7.59999, 15.9197, 8.80999, 17.4297, 8.80999)
    ..cubicTo(18.3797, 8.81999, 19.6997, 8.81999, 20.8297, 8.81999)
    ..cubicTo(21.3997, 8.81999, 21.6997, 8.14999, 21.2997, 7.74999)
    ..cubicTo(19.8597, 6.29999, 17.2797, 3.68999, 15.7997, 2.20999)
    ..close()),
];

// PUI Demo: Shop.
List<(double, Path)> _extraGlyph29() => [
  (0.4, Path()
    ..moveTo(21.3709, 11.3901)
    ..lineTo(21.3709, 17.3801)
    ..cubicTo(21.3709, 20.1401, 19.1309, 22.3801, 16.3709, 22.3801)
    ..lineTo(7.63086, 22.3801)
    ..cubicTo(4.87086, 22.3801, 2.63086, 20.1401, 2.63086, 17.3801)
    ..lineTo(2.63086, 11.4601)
    ..cubicTo(3.39086, 12.2801, 4.47086, 12.7501, 5.64086, 12.7501)
    ..cubicTo(6.90086, 12.7501, 8.11086, 12.1201, 8.87086, 11.1101)
    ..cubicTo(9.55086, 12.1201, 10.7109, 12.7501, 12.0009, 12.7501)
    ..cubicTo(13.2809, 12.7501, 14.4209, 12.1501, 15.1109, 11.1501)
    ..cubicTo(15.8809, 12.1401, 17.0709, 12.7501, 18.3109, 12.7501)
    ..cubicTo(19.5209, 12.7501, 20.6209, 12.2601, 21.3709, 11.3901)
    ..close()),
  (1.0, Path()
    ..moveTo(14.9894, 1.25)
    ..lineTo(8.98936, 1.25)
    ..lineTo(8.24936, 8.61)
    ..cubicTo(8.18936, 9.29, 8.28936, 9.93, 8.53936, 10.51)
    ..cubicTo(9.11936, 11.87, 10.4794, 12.75, 11.9994, 12.75)
    ..cubicTo(13.5394, 12.75, 14.8694, 11.89, 15.4694, 10.52)
    ..cubicTo(15.6494, 10.09, 15.7594, 9.59, 15.7694, 9.08)
    ..lineTo(15.7694, 8.89)
    ..lineTo(14.9894, 1.25)
    ..close()),
  (0.6, Path()
    ..moveTo(22.3598, 8.27)
    ..lineTo(22.0698, 5.5)
    ..cubicTo(21.6498, 2.48, 20.2798, 1.25, 17.3498, 1.25)
    ..lineTo(13.5098, 1.25)
    ..lineTo(14.2498, 8.75)
    ..cubicTo(14.2598, 8.85, 14.2698, 8.96, 14.2698, 9.15)
    ..cubicTo(14.3298, 9.67, 14.4898, 10.15, 14.7298, 10.58)
    ..cubicTo(15.4498, 11.9, 16.8498, 12.75, 18.3098, 12.75)
    ..cubicTo(19.6398, 12.75, 20.8398, 12.16, 21.5898, 11.12)
    ..cubicTo(22.1898, 10.32, 22.4598, 9.31, 22.3598, 8.27)
    ..close()),
  (0.6, Path()
    ..moveTo(6.58965, 1.25)
    ..cubicTo(3.64965, 1.25, 2.28965, 2.48, 1.85965, 5.53)
    ..lineTo(1.58965, 8.28)
    ..cubicTo(1.48965, 9.35, 1.77965, 10.39, 2.40965, 11.2)
    ..cubicTo(3.16965, 12.19, 4.33965, 12.75, 5.63965, 12.75)
    ..cubicTo(7.09965, 12.75, 8.49965, 11.9, 9.20965, 10.6)
    ..cubicTo(9.46965, 10.15, 9.63965, 9.63, 9.68965, 9.09)
    ..lineTo(10.4697, 1.26)
    ..lineTo(6.58965, 1.26)
    ..lineTo(6.58965, 1.25)
    ..close()),
  (1.0, Path()
    ..moveTo(11.3491, 16.66)
    ..cubicTo(10.0791, 16.79, 9.11914, 17.87, 9.11914, 19.15)
    ..lineTo(9.11914, 22.38)
    ..lineTo(14.8691, 22.38)
    ..lineTo(14.8691, 19.5)
    ..cubicTo(14.8791, 17.41, 13.6491, 16.42, 11.3491, 16.66)
    ..close()),
];

// PUI Demo: Cloud Connection.
List<(double, Path)> _extraGlyph30() => [
  (0.4, Path()
    ..moveTo(19.2007, 14.7799)
    ..cubicTo(18.3407, 15.5699, 17.2007, 16.0099, 16.0307, 15.9999)
    ..lineTo(6.3707, 15.9999)
    ..cubicTo(2.3007, 15.7099, 2.2907, 9.79993, 6.3707, 9.50993)
    ..lineTo(6.41071, 9.50993)
    ..cubicTo(3.62071, 1.74993, 15.4107, -1.34009, 16.7607, 6.79991)
    ..cubicTo(20.5307, 7.27991, 22.0607, 12.2899, 19.2007, 14.7799)
    ..close()),
  (1.0, Path()
    ..moveTo(18.75, 21)
    ..cubicTo(18.75, 21.41, 18.41, 21.75, 18, 21.75)
    ..lineTo(14, 21.75)
    ..cubicTo(13.95, 21.75, 13.91, 21.75, 13.86, 21.73)
    ..cubicTo(13.57, 22.47, 12.84, 23, 12, 23)
    ..cubicTo(11.16, 23, 10.43, 22.47, 10.14, 21.73)
    ..cubicTo(10.09, 21.75, 10.05, 21.75, 10, 21.75)
    ..lineTo(6, 21.75)
    ..cubicTo(5.59, 21.75, 5.25, 21.41, 5.25, 21)
    ..cubicTo(5.25, 20.59, 5.59, 20.25, 6, 20.25)
    ..lineTo(10, 20.25)
    ..cubicTo(10.05, 20.25, 10.09, 20.25, 10.14, 20.27)
    ..cubicTo(10.34, 19.75, 10.75, 19.34, 11.27, 19.14)
    ..cubicTo(11.25, 19.09, 11.25, 19.05, 11.25, 19)
    ..lineTo(11.25, 16)
    ..lineTo(12.75, 16)
    ..lineTo(12.75, 19)
    ..cubicTo(12.75, 19.05, 12.75, 19.09, 12.73, 19.14)
    ..cubicTo(13.25, 19.34, 13.66, 19.75, 13.86, 20.27)
    ..cubicTo(13.91, 20.25, 13.95, 20.25, 14, 20.25)
    ..lineTo(18, 20.25)
    ..cubicTo(18.41, 20.25, 18.75, 20.59, 18.75, 21)
    ..close()),
];

// PUI Demo: Text Bold.
List<(double, Path)> _extraGlyph31() => [
  (0.4, Path()
    ..moveTo(22, 7.81)
    ..lineTo(22, 16.19)
    ..cubicTo(22, 19.83, 19.83, 22, 16.19, 22)
    ..lineTo(7.81, 22)
    ..cubicTo(7.61, 22, 7.41, 21.99, 7.22, 21.98)
    ..cubicTo(5.99, 21.9, 4.95, 21.55, 4.13, 20.95)
    ..cubicTo(3.71, 20.66, 3.34, 20.29, 3.05, 19.87)
    ..cubicTo(2.36, 18.92, 2, 17.68, 2, 16.19)
    ..lineTo(2, 7.81)
    ..cubicTo(2, 4.37, 3.94, 2.24, 7.22, 2.03)
    ..cubicTo(7.41, 2.01, 7.61, 2, 7.81, 2)
    ..lineTo(16.19, 2)
    ..cubicTo(17.68, 2, 18.92, 2.36, 19.87, 3.05)
    ..cubicTo(20.29, 3.34, 20.66, 3.71, 20.95, 4.13)
    ..cubicTo(21.64, 5.08, 22, 6.32, 22, 7.81)
    ..close()),
  (1.0, Path()
    ..moveTo(15.03, 11.49)
    ..cubicTo(15.63, 10.83, 16, 9.96, 16, 9)
    ..cubicTo(16, 6.93, 14.32, 5.25, 12.25, 5.25)
    ..lineTo(9.01, 5.25)
    ..cubicTo(7.9, 5.25, 7, 6.15, 7, 7.26)
    ..lineTo(7, 16.74)
    ..cubicTo(7, 17.85, 7.9, 18.75, 9.01, 18.75)
    ..lineTo(13.75, 18.75)
    ..cubicTo(15.82, 18.75, 17.5, 17.07, 17.5, 15)
    ..cubicTo(17.5, 13.38, 16.47, 12.02, 15.03, 11.49)
    ..close()
    ..moveTo(8.5, 7.26)
    ..cubicTo(8.5, 6.98, 8.73, 6.75, 9.01, 6.75)
    ..lineTo(12.25, 6.75)
    ..cubicTo(13.49, 6.75, 14.5, 7.76, 14.5, 9)
    ..cubicTo(14.5, 10.24, 13.49, 11.25, 12.25, 11.25)
    ..lineTo(8.5, 11.25)
    ..lineTo(8.5, 7.26)
    ..close()
    ..moveTo(13.75, 17.25)
    ..lineTo(9.01, 17.25)
    ..cubicTo(8.73, 17.25, 8.5, 17.02, 8.5, 16.74)
    ..lineTo(8.5, 12.75)
    ..lineTo(13.75, 12.75)
    ..cubicTo(14.99, 12.75, 16, 13.76, 16, 15)
    ..cubicTo(16, 16.24, 14.99, 17.25, 13.75, 17.25)
    ..close()),
];
