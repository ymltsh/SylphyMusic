import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_miuix/miuix.dart';

import '../../core/appearance.dart';
import 'pui_glyphs.dart';
import '../miuix/miuix_iconography.dart';

/// Independent icon family, inherited by routes and overlays. Unmapped
/// actions retain their original Material glyph instead of disappearing.
class SylphyIconScope extends InheritedWidget {
  const SylphyIconScope({
    super.key,
    required this.family,
    this.overflowDirection = OverflowIconDirection.horizontal,
    this.surfaceMaterial = UiSurfaceMaterial.liquidGlass,
    required super.child,
  });

  final UiIconFamily family;
  final OverflowIconDirection overflowDirection;
  final UiSurfaceMaterial surfaceMaterial;

  static UiSurfaceMaterial materialOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SylphyIconScope>()?.surfaceMaterial ??
      UiSurfaceMaterial.liquidGlass;

  static IconData orient(BuildContext context, IconData icon) {
    if (icon != Icons.more_vert && icon != Icons.more_vert_rounded &&
        icon != Icons.more_horiz && icon != Icons.more_horiz_rounded &&
        icon != CupertinoIcons.ellipsis && icon != CupertinoIcons.ellipsis_vertical) {
      return icon;
    }
    final direction = context.dependOnInheritedWidgetOfExactType<SylphyIconScope>()?.overflowDirection;
    return direction == OverflowIconDirection.vertical
        ? Icons.more_vert_rounded : Icons.more_horiz_rounded;
  }

  static UiIconFamily of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SylphyIconScope>()?.family ??
      UiIconFamily.material;

  @override
  bool updateShouldNotify(SylphyIconScope oldWidget) =>
      family != oldWidget.family || overflowDirection != oldWidget.overflowDirection ||
      surfaceMaterial != oldWidget.surfaceMaterial;
}

abstract final class SylphyIconography {
  static IconData resolve(BuildContext context, IconData icon) =>
      forFamily(SylphyIconScope.of(context), SylphyIconScope.orient(context, icon));

  static IconData forFamily(UiIconFamily family, IconData icon) =>
      switch (family) {
        UiIconFamily.cupertino => _cupertino[icon] ?? icon,
        UiIconFamily.miui => SylphyMiuixIconography.rounded(icon),
        _ => icon,
      };

  // Native Miuix vector paths take precedence over rounded font fallbacks.
  // Reuse the established semantic roles, not the Cupertino glyph artwork.
  static MiuixVectorIcon? miuiVector(IconData icon) {
    final role = _cupertino[icon] ?? icon;
    final name = _miuiNames[role];
    return name == null ? null : MiuixIcons.extended.byName(name);
  }

  static final _miuiNames = <IconData, String>{
    CupertinoIcons.house: 'home',
    CupertinoIcons.music_albums: 'music',
    CupertinoIcons.music_note_list: 'playlist',
    CupertinoIcons.person: 'contactsCircle',
    CupertinoIcons.search: 'search',
    CupertinoIcons.gear_alt: 'settings',
    CupertinoIcons.heart: 'favorites',
    CupertinoIcons.heart_fill: 'favoritesFill',
    CupertinoIcons.clock: 'recent',
    CupertinoIcons.arrow_down_circle: 'download',
    CupertinoIcons.play_fill: 'play',
    CupertinoIcons.pause_fill: 'pause',
    CupertinoIcons.ellipsis: 'more',
    CupertinoIcons.ellipsis_vertical: 'more',
    CupertinoIcons.chevron_right: 'chevronForward',
    CupertinoIcons.chevron_left: 'chevronBackward',
    CupertinoIcons.chevron_down: 'expandMore',
    CupertinoIcons.chevron_up: 'expandLess',
    CupertinoIcons.back: 'back',
    CupertinoIcons.arrow_right: 'forward',
    CupertinoIcons.xmark: 'close',
    CupertinoIcons.check_mark: 'ok',
    CupertinoIcons.plus: 'add',
    CupertinoIcons.minus: 'remove',
    CupertinoIcons.trash: 'delete',
    CupertinoIcons.pencil: 'edit',
    CupertinoIcons.folder: 'folder',
    CupertinoIcons.music_note: 'music',
    CupertinoIcons.music_note_2: 'album',
    CupertinoIcons.cloud: 'cloudFill',
    CupertinoIcons.arrow_clockwise: 'refresh',
    CupertinoIcons.square_grid_2x2: 'gridView',
    CupertinoIcons.list_bullet: 'listView',
    CupertinoIcons.line_horizontal_3_decrease: 'sort',
    CupertinoIcons.location: 'location',
    CupertinoIcons.info: 'info',
    CupertinoIcons.share: 'share',
    CupertinoIcons.link: 'link',
    CupertinoIcons.lock: 'lock',
    CupertinoIcons.photo: 'image',
    CupertinoIcons.speaker_2: 'volumeUp',
    CupertinoIcons.speaker_slash: 'volumeOff',
    CupertinoIcons.slider_horizontal_3: 'tune',
    CupertinoIcons.paintbrush: 'theme',
    CupertinoIcons.timer: 'timer',
    CupertinoIcons.doc: 'file',
    CupertinoIcons.text_bubble: 'notes',
    CupertinoIcons.device_phone_portrait: 'phone',
    CupertinoIcons.square_stack: 'layers',
    CupertinoIcons.question_circle: 'help',
    CupertinoIcons.envelope: 'email',
    CupertinoIcons.nosign: 'blocklist',
    CupertinoIcons.line_horizontal_3: 'listView',
    CupertinoIcons.rectangle_stack: 'photos',
    CupertinoIcons.doc_on_doc: 'copy',
    CupertinoIcons.square_arrow_down: 'fileDownloads',
    CupertinoIcons.folder_badge_plus: 'addFolder',
    CupertinoIcons.square_pencil: 'edit',
  };

  static final _cupertino = <IconData, IconData>{
    Icons.home: CupertinoIcons.house,
    Icons.home_outlined: CupertinoIcons.house,
    Icons.home_rounded: CupertinoIcons.house,
    Icons.cottage_rounded: CupertinoIcons.house,
    Icons.library_music: CupertinoIcons.music_albums,
    Icons.library_music_outlined: CupertinoIcons.music_albums,
    Icons.library_music_rounded: CupertinoIcons.music_albums,
    Icons.queue_music: CupertinoIcons.music_note_list,
    Icons.queue_music_outlined: CupertinoIcons.music_note_list,
    Icons.queue_music_rounded: CupertinoIcons.music_note_list,
    Icons.playlist_play: CupertinoIcons.music_note_list,
    Icons.playlist_play_rounded: CupertinoIcons.music_note_list,
    Icons.person: CupertinoIcons.person,
    Icons.person_outline: CupertinoIcons.person,
    Icons.person_rounded: CupertinoIcons.person,
    Icons.search: CupertinoIcons.search,
    Icons.search_outlined: CupertinoIcons.search,
    Icons.search_rounded: CupertinoIcons.search,
    Icons.settings: CupertinoIcons.gear_alt,
    Icons.settings_outlined: CupertinoIcons.gear_alt,
    Icons.settings_rounded: CupertinoIcons.gear_alt,
    Icons.favorite_border: CupertinoIcons.heart,
    Icons.favorite_border_rounded: CupertinoIcons.heart,
    Icons.favorite_outline: CupertinoIcons.heart,
    Icons.favorite: CupertinoIcons.heart_fill,
    Icons.favorite_rounded: CupertinoIcons.heart_fill,
    Icons.history: CupertinoIcons.clock,
    Icons.history_rounded: CupertinoIcons.clock,
    Icons.access_time: CupertinoIcons.clock,
    Icons.access_time_rounded: CupertinoIcons.clock,
    Icons.schedule: CupertinoIcons.clock,
    Icons.download: CupertinoIcons.arrow_down_circle,
    Icons.download_outlined: CupertinoIcons.arrow_down_circle,
    Icons.download_rounded: CupertinoIcons.arrow_down_circle,
    Icons.file_download_outlined: CupertinoIcons.arrow_down_circle,
    Icons.save_alt: CupertinoIcons.arrow_down_circle,
    Icons.play_arrow: CupertinoIcons.play_fill,
    Icons.play_arrow_rounded: CupertinoIcons.play_fill,
    Icons.pause: CupertinoIcons.pause_fill,
    Icons.pause_rounded: CupertinoIcons.pause_fill,
    Icons.skip_previous: CupertinoIcons.backward_end_fill,
    Icons.skip_previous_rounded: CupertinoIcons.backward_end_fill,
    Icons.skip_next: CupertinoIcons.forward_end_fill,
    Icons.skip_next_rounded: CupertinoIcons.forward_end_fill,
    Icons.play_circle: CupertinoIcons.play_circle_fill,
    Icons.play_circle_rounded: CupertinoIcons.play_circle_fill,
    Icons.shuffle: CupertinoIcons.shuffle,
    Icons.shuffle_rounded: CupertinoIcons.shuffle,
    Icons.repeat: CupertinoIcons.repeat,
    Icons.repeat_rounded: CupertinoIcons.repeat,
    Icons.repeat_one: CupertinoIcons.repeat_1,
    Icons.repeat_one_rounded: CupertinoIcons.repeat_1,
    Icons.more_horiz: CupertinoIcons.ellipsis,
    Icons.more_horiz_rounded: CupertinoIcons.ellipsis,
    Icons.more_vert: CupertinoIcons.ellipsis_vertical,
    Icons.more_vert_rounded: CupertinoIcons.ellipsis_vertical,
    Icons.chevron_right: CupertinoIcons.chevron_right,
    Icons.chevron_right_rounded: CupertinoIcons.chevron_right,
    Icons.navigate_next: CupertinoIcons.chevron_right,
    Icons.chevron_left: CupertinoIcons.chevron_left,
    Icons.chevron_left_rounded: CupertinoIcons.chevron_left,
    Icons.navigate_before: CupertinoIcons.chevron_left,
    Icons.expand_more: CupertinoIcons.chevron_down,
    Icons.expand_more_rounded: CupertinoIcons.chevron_down,
    Icons.keyboard_arrow_down: CupertinoIcons.chevron_down,
    Icons.expand_less: CupertinoIcons.chevron_up,
    Icons.expand_less_rounded: CupertinoIcons.chevron_up,
    Icons.keyboard_arrow_up: CupertinoIcons.chevron_up,
    Icons.arrow_back: CupertinoIcons.back,
    Icons.arrow_back_rounded: CupertinoIcons.back,
    Icons.arrow_back_ios: CupertinoIcons.back,
    Icons.arrow_back_ios_new: CupertinoIcons.back,
    Icons.arrow_forward: CupertinoIcons.arrow_right,
    Icons.arrow_forward_rounded: CupertinoIcons.arrow_right,
    Icons.arrow_upward: CupertinoIcons.arrow_up,
    Icons.arrow_upward_rounded: CupertinoIcons.arrow_up,
    Icons.arrow_downward: CupertinoIcons.arrow_down,
    Icons.arrow_downward_rounded: CupertinoIcons.arrow_down,
    Icons.close: CupertinoIcons.xmark,
    Icons.close_rounded: CupertinoIcons.xmark,
    Icons.clear: CupertinoIcons.xmark,
    Icons.clear_rounded: CupertinoIcons.xmark,
    Icons.check: CupertinoIcons.check_mark,
    Icons.check_rounded: CupertinoIcons.check_mark,
    Icons.done: CupertinoIcons.check_mark,
    Icons.check_circle: CupertinoIcons.check_mark_circled,
    Icons.check_circle_outline: CupertinoIcons.check_mark_circled,
    Icons.add: CupertinoIcons.plus,
    Icons.add_rounded: CupertinoIcons.plus,
    Icons.remove: CupertinoIcons.minus,
    Icons.remove_rounded: CupertinoIcons.minus,
    Icons.delete: CupertinoIcons.trash,
    Icons.delete_outline: CupertinoIcons.trash,
    Icons.delete_rounded: CupertinoIcons.trash,
    Icons.edit: CupertinoIcons.pencil,
    Icons.edit_outlined: CupertinoIcons.pencil,
    Icons.edit_rounded: CupertinoIcons.pencil,
    Icons.folder: CupertinoIcons.folder,
    Icons.folder_outlined: CupertinoIcons.folder,
    Icons.folder_rounded: CupertinoIcons.folder,
    Icons.music_note: CupertinoIcons.music_note,
    Icons.music_note_outlined: CupertinoIcons.music_note,
    Icons.music_note_rounded: CupertinoIcons.music_note,
    Icons.audiotrack_outlined: CupertinoIcons.music_note,
    Icons.album: CupertinoIcons.music_note_2,
    Icons.album_outlined: CupertinoIcons.music_note_2,
    Icons.album_rounded: CupertinoIcons.music_note_2,
    Icons.headphones: CupertinoIcons.headphones,
    Icons.headphones_rounded: CupertinoIcons.headphones,
    Icons.cloud: CupertinoIcons.cloud,
    Icons.cloud_outlined: CupertinoIcons.cloud,
    Icons.cloud_download: CupertinoIcons.cloud_download,
    Icons.cloud_download_outlined: CupertinoIcons.cloud_download,
    Icons.refresh: CupertinoIcons.arrow_clockwise,
    Icons.refresh_rounded: CupertinoIcons.arrow_clockwise,
    Icons.sync: CupertinoIcons.arrow_clockwise,
    Icons.sync_rounded: CupertinoIcons.arrow_clockwise,
    Icons.grid_view: CupertinoIcons.square_grid_2x2,
    Icons.grid_view_rounded: CupertinoIcons.square_grid_2x2,
    Icons.apps: CupertinoIcons.square_grid_2x2,
    Icons.apps_rounded: CupertinoIcons.square_grid_2x2,
    Icons.widgets_outlined: CupertinoIcons.square_grid_2x2,
    Icons.view_list: CupertinoIcons.list_bullet,
    Icons.view_list_rounded: CupertinoIcons.list_bullet,
    Icons.list: CupertinoIcons.list_bullet,
    Icons.list_alt: CupertinoIcons.list_bullet,
    Icons.sort: CupertinoIcons.line_horizontal_3_decrease,
    Icons.sort_rounded: CupertinoIcons.line_horizontal_3_decrease,
    Icons.gps_fixed: CupertinoIcons.location,
    Icons.gps_fixed_rounded: CupertinoIcons.location,
    Icons.my_location: CupertinoIcons.location,
    Icons.info: CupertinoIcons.info,
    Icons.info_outline_rounded: CupertinoIcons.info,
    Icons.share: CupertinoIcons.share,
    Icons.share_outlined: CupertinoIcons.share,
    Icons.share_rounded: CupertinoIcons.share,
    Icons.link: CupertinoIcons.link,
    Icons.link_outlined: CupertinoIcons.link,
    Icons.lock: CupertinoIcons.lock,
    Icons.lock_outline: CupertinoIcons.lock,
    Icons.image: CupertinoIcons.photo,
    Icons.image_outlined: CupertinoIcons.photo,
    Icons.wallpaper_outlined: CupertinoIcons.photo,
    Icons.volume_up: CupertinoIcons.speaker_2,
    Icons.volume_up_rounded: CupertinoIcons.speaker_2,
    Icons.volume_off: CupertinoIcons.speaker_slash,
    Icons.volume_off_rounded: CupertinoIcons.speaker_slash,
    Icons.notifications: CupertinoIcons.bell,
    Icons.notifications_outlined: CupertinoIcons.bell,
    Icons.tune: CupertinoIcons.slider_horizontal_3,
    Icons.tune_rounded: CupertinoIcons.slider_horizontal_3,
    Icons.equalizer: CupertinoIcons.slider_horizontal_3,
    Icons.equalizer_rounded: CupertinoIcons.slider_horizontal_3,
    Icons.palette: CupertinoIcons.paintbrush,
    Icons.palette_outlined: CupertinoIcons.paintbrush,
    Icons.format_color_fill_outlined: CupertinoIcons.paintbrush,
    Icons.brightness_6: CupertinoIcons.sun_max,
    Icons.brightness_6_outlined: CupertinoIcons.sun_max,
    Icons.light_mode: CupertinoIcons.sun_max,
    Icons.dark_mode: CupertinoIcons.moon,
    Icons.timer: CupertinoIcons.timer,
    Icons.timer_outlined: CupertinoIcons.timer,
    Icons.description: CupertinoIcons.doc,
    Icons.description_outlined: CupertinoIcons.doc,
    Icons.audio_file_outlined: CupertinoIcons.doc,
    Icons.lyrics: CupertinoIcons.text_bubble,
    Icons.lyrics_outlined: CupertinoIcons.text_bubble,
    Icons.smartphone: CupertinoIcons.device_phone_portrait,
    Icons.desktop_windows: CupertinoIcons.desktopcomputer,
    Icons.desktop_windows_outlined: CupertinoIcons.desktopcomputer,
    Icons.layers: CupertinoIcons.square_stack,
    Icons.layers_outlined: CupertinoIcons.square_stack,
    Icons.open_in_new: CupertinoIcons.square_arrow_up,
    Icons.open_in_new_rounded: CupertinoIcons.square_arrow_up,
    Icons.help_outline: CupertinoIcons.question_circle,
    Icons.help_outline_rounded: CupertinoIcons.question_circle,
    Icons.warning: CupertinoIcons.exclamationmark_triangle,
    Icons.warning_amber_rounded: CupertinoIcons.exclamationmark_triangle,
    Icons.error_outline: CupertinoIcons.exclamationmark_triangle,
    Icons.mail: CupertinoIcons.envelope,
    Icons.mail_outline: CupertinoIcons.envelope,
    Icons.insights_rounded: CupertinoIcons.chart_bar,
    Icons.bar_chart: CupertinoIcons.chart_bar,
    Icons.bar_chart_rounded: CupertinoIcons.chart_bar,
    Icons.analytics_outlined: CupertinoIcons.chart_bar,
    Icons.storage: CupertinoIcons.tray_full,
    Icons.storage_outlined: CupertinoIcons.tray_full,
    Icons.dns_outlined: CupertinoIcons.tray_full,
    Icons.block: CupertinoIcons.nosign,
    Icons.block_outlined: CupertinoIcons.nosign,
    Icons.menu: CupertinoIcons.line_horizontal_3,
    Icons.menu_rounded: CupertinoIcons.line_horizontal_3,
    Icons.graphic_eq: CupertinoIcons.waveform,
    Icons.graphic_eq_rounded: CupertinoIcons.waveform,
    Icons.air: CupertinoIcons.wind,
    Icons.air_rounded: CupertinoIcons.wind,
    Icons.view_carousel_outlined: CupertinoIcons.rectangle_stack,
    Icons.view_carousel_rounded: CupertinoIcons.rectangle_stack,
    Icons.swap_vert: CupertinoIcons.arrow_up_arrow_down,
    Icons.swap_vert_rounded: CupertinoIcons.arrow_up_arrow_down,
    Icons.arrow_drop_down: CupertinoIcons.arrowtriangle_down_fill,
    Icons.arrow_drop_down_rounded: CupertinoIcons.arrowtriangle_down_fill,
    Icons.copy: CupertinoIcons.doc_on_doc,
    Icons.content_copy: CupertinoIcons.doc_on_doc,
    Icons.content_copy_rounded: CupertinoIcons.doc_on_doc,
    Icons.file_download: CupertinoIcons.square_arrow_down,
    Icons.download_for_offline_outlined: CupertinoIcons.square_arrow_down,
    Icons.create_new_folder_outlined: CupertinoIcons.folder_badge_plus,
    Icons.edit_note: CupertinoIcons.square_pencil,
    Icons.edit_note_rounded: CupertinoIcons.square_pencil,
    Icons.thumb_up_outlined: CupertinoIcons.hand_thumbsup,
    Icons.error_outline_rounded: CupertinoIcons.exclamationmark_circle,
    Icons.verified_outlined: CupertinoIcons.checkmark_seal,
  };
}

/// Highlight feature-entry icons without recoloring neutral navigation,
/// playback controls, destructive actions or disabled affordances.
Color sylphyFeatureIconColor(BuildContext context) {
  final theme = Theme.of(context);
  final inherited = IconTheme.of(context);
  final foreground = inherited.color;
  if (foreground == theme.disabledColor ||
      (foreground != null && foreground.a <= .4)) {
    return foreground!;
  }
  return theme.colorScheme.primary;
}

/// Drop-in icon for application-owned controls. The underlying Icon preserves
/// inherited colors, sizing, RTL and accessibility semantics.
class SylphyIcon extends StatelessWidget {
  const SylphyIcon(
    this.icon, {
    super.key,
    this.size,
    this.family,
    this.highlighted = false,
    this.color,
    this.semanticLabel,
    this.textDirection,
    this.shadows,
    this.fill,
    this.weight,
    this.grade,
    this.opticalSize,
  });

  final IconData? icon;
  final UiIconFamily? family;
  final bool highlighted;
  final double? size, fill, weight, grade, opticalSize;
  final Color? color;
  final String? semanticLabel;
  final TextDirection? textDirection;
  final List<Shadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final chosen = family ?? SylphyIconScope.of(context);
    final glyph = icon == null ? null : SylphyIconScope.orient(context, icon!);
    final tintOverride = color ?? (highlighted ? sylphyFeatureIconColor(context) : null);
    if (chosen == UiIconFamily.miui && glyph != null) {
      final vector = glyph == Icons.more_vert_rounded
          ? null : SylphyIconography.miuiVector(glyph);
      if (vector != null) {
        final theme = IconTheme.of(context);
        final tint = tintOverride ?? theme.color ??
            Theme.of(context).colorScheme.onSurface;
        final effectiveTint = tint.withValues(alpha: tint.a * (theme.opacity ?? 1));
        final direction = textDirection ?? Directionality.maybeOf(context)
            ?? TextDirection.ltr;
        return Directionality(
          textDirection: direction,
          // A tight parent (e.g. InputDecorator's 48dp prefix slot) must
          // not enlarge the glyph. Align loosens the child's constraints.
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: MiuixIcon(
              vector: vector,
              size: size ?? theme.size ?? 24,
              tint: effectiveTint,
              contentDescription: semanticLabel,
            ),
          ),
        );
      }
    }
    if (chosen == UiIconFamily.pui && glyph != null) {
      final name = puiHistoryName(glyph) ??
          puiDirectIconName(glyph) ??
          puiIconName(SylphyIconography.forFamily(UiIconFamily.cupertino, glyph));
      if (name != null) {
        final theme = IconTheme.of(context);
        final dimension = size ?? theme.size ?? 24;
        final tint = tintOverride ?? theme.color ??
            Theme.of(context).colorScheme.onSurface;
        final effectiveTint = tint.withValues(
          alpha: tint.a * (theme.opacity ?? 1),
        );
        final direction = textDirection ?? Directionality.maybeOf(context);
        return Semantics(
          label: semanticLabel,
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: SizedBox.square(
              dimension: dimension,
              child: CustomPaint(
                painter: PuiGlyphPainter(
                  name,
                  effectiveTint,
                  mirror: glyph.matchTextDirection &&
                      direction == TextDirection.rtl,
                ),
              ),
            ),
          ),
        );
      }
    }
    return Icon(
      glyph == null ? null : (chosen == UiIconFamily.miui && glyph == Icons.more_vert_rounded
          ? Icons.more_vert_rounded : SylphyIconography.forFamily(chosen, glyph)),
      size: size,
      color: tintOverride,
      semanticLabel: semanticLabel,
      textDirection: textDirection,
      shadows: shadows,
      fill: fill,
      weight: weight,
      grade: grade,
      opticalSize: opticalSize,
    );
  }
}
