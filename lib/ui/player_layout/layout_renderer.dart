import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../design_system/iconography.dart';

import '../../core/app_controller.dart';
import '../../core/models.dart';
import '../../core/player_layout.dart';
import '../../plugins/plugin_player_styles.dart';
import 'plugin_visual_style.dart';
import '../lyrics_view.dart';
import '../playback_controls.dart';
import '../player_bar.dart';
import '../player_cover.dart';
import '../player_visuals.dart';
import '../player_favorite.dart';
import '../player_quick_actions.dart';
import '../song_info_sheet.dart';
import 'metadata_text.dart';
import 'metadata_links.dart';
import 'plugin_component_widget.dart';

class PlayerWidgetContext {
  const PlayerWidgetContext({
    required this.app,
    this.track,
    this.lyrics,
    this.preview = false,
    this.onOpenLyrics,
    this.onOpenEditor,
    this.onQuality,
  });
  final SylphyApp app;
  final Track? track;
  final Future<String?>? lyrics;
  final bool preview;
  final VoidCallback? onOpenLyrics;
  final VoidCallback? onOpenEditor, onQuality;
}

typedef PlayerWidgetBuilder = Widget Function(
  BuildContext,
  PlayerElement,
  PlayerWidgetContext,
);

/// Both the editor and normal playback use this single registry.
class PlayerWidgetRegistry {
  static double? aspectRatio(SylphyApp app, PlayerElement e) => e.square ? 1.0 :
      e.type == PlayerPart.plugin
          ? app.plugins.playerComponent(e.pluginId,e.componentId)?.aspectRatio : null;

  static Rect bounds(SylphyApp app,PlayerLayout layout,PlayerElement e,Size size) =>
      constrainPlayerBounds(e,layout.rawBounds(e,size),size,aspectRatio:aspectRatio(app,e));

  static final Map<PlayerPart, PlayerWidgetBuilder> builders = {
    PlayerPart.cover: (context, element, data) => LayoutBuilder(
      builder: (context, size) {
        final immersive = element.coverStyle == PlayerCoverStyle.immersive;
        final side = math.min(size.maxWidth, size.maxHeight);
        return Center(
          child: PlayerCover(
            key: ValueKey('cover/${element.id}'),
            app: data.app,
            track: data.track,
            size: immersive ? size.maxWidth : side,
            height: immersive ? size.maxHeight : null,
            style: element.coverStyle,
            fadeStart: element.coverFadeStart,
            fadeDirection: element.coverFadeDirection,
            radius: element.radius,
            rotate: element.coverRotation,
            playing: data.app.playbackTarget.playing,
            preview: data.preview,
          ),
        );
      },
    ),
    PlayerPart.title: (context, e, data) =>
        _text(context, e, data.track?.title ?? '风穿过森林', bold: true),
    PlayerPart.artist: (context, e, data) => _artist(context, e, data),
    PlayerPart.audioInfo: (context, e, data) => _audioInfo(context, e, data),
    PlayerPart.lyrics: (context, e, data) => _lyrics(context, e, data),
    PlayerPart.progress: (context, e, data) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(),
        child: PlayerProgress(
          style: e.progressStyle,
          thickness: e.progressThickness,
          waveAmplitude: e.waveAmplitude,
          waveLength: e.waveLength,
          app: data.app,
          preview: data.preview,
          color: elementColor(context, e)?.toARGB32(),
        ),
      ),
    ),
    PlayerPart.quickActions: (context, e, data) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(),
        child: PlayerQuickActions(
          spacing: e.quickActionSpacing,
          foregroundColor: elementColor(context, e),
          app: data.app,
          track: data.track,
          preview: data.preview,
          onOpenLyrics: data.onOpenLyrics,
          onOpenEditor: data.onOpenEditor,
          onQuality: data.onQuality,
        ),
      ),
    ),
    PlayerPart.controls: (context, e, data) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(),
        child: PlayerControls(
          app: data.app,
          preview: data.preview,
          color: e.buttonColor,
          foregroundColor: elementColor(context, e),
          radius: e.radius,
          playWidth: e.playWidth,
          playHeight: e.playHeight,
          spacing: e.controlSpacing < 0 ? null : e.controlSpacing,
        ),
      ),
    ),
    PlayerPart.queue: (context, e, data) => Center(
      child: IconButton(
        tooltip: '播放队列',
        color: elementColor(context, e),
        onPressed: data.preview
            ? () {}
            : () => PlayerBar(app: data.app).showQueue(context),
        icon: const SylphyIcon(Icons.queue_music_rounded),
      ),
    ),
    PlayerPart.favorite: (context, e, data) => Center(
      child: data.preview || data.track == null || data.track!.displayOnly
          ? IconButton(tooltip: '收藏', onPressed: data.preview ? () {} : null,
              icon: const SylphyIcon(Icons.favorite_border_rounded), color: elementColor(context,e))
          : PlayerFavorite(app: data.app, track: data.track!, color: elementColor(context,e)),
    ),
    PlayerPart.plugin: (context, e, data) => _pluginComponent(context, e, data),
    PlayerPart.decoration: (context, e, data) => DecoratedBox(
      decoration: BoxDecoration(
        color: elementColor(context,e) ?? Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(e.radius),
      ),
    ),
  };

  static Widget _pluginComponent(BuildContext context, PlayerElement e, PlayerWidgetContext data) {
    final visual = data.app.plugins.playerComponent(e.pluginId, e.componentId)?.visual;
    if (visual != null) {
      return PluginVisualLayers(
        key: ValueKey((e.id, e.pluginId, e.componentId)),
        style: visual.resolve(e.visualValues), app: data.app, track: data.track,
        pluginId: e.pluginId,instanceId:e.id,
        preview: data.preview, playing: data.app.playbackTarget.playing,
        strength: e.visualStrength, speed: e.visualSpeed,
      );
    }
    return PluginComponentWidget(
      key: ValueKey((e.id, e.pluginId, e.componentId)),
      service: data.app.plugins, element: e, track: data.track?.libraryRef,
      preview: data.preview,
      color: elementColor(context, e),
    );
  }

  static Widget build(
    BuildContext context,
    PlayerElement element,
    PlayerWidgetContext data,
  ) {
    if (element.visualStyle != null || element.type == PlayerPart.plugin) {
      return ListenableBuilder(
        listenable: data.app.plugins,
        builder: (context, _) => _build(context, element, data),
      );
    }
    return _build(context, element, data);
  }

  static Widget _build(BuildContext context, PlayerElement element, PlayerWidgetContext data) {
    final target = switch (element.type) {
      PlayerPart.cover => PlayerStyleTarget.cover,
      PlayerPart.progress => PlayerStyleTarget.progress,
      PlayerPart.controls => PlayerStyleTarget.controls,
      PlayerPart.decoration => PlayerStyleTarget.decoration,
      PlayerPart.title || PlayerPart.artist || PlayerPart.audioInfo || PlayerPart.lyrics => PlayerStyleTarget.text,
      _ => null,
    };
    final style = target == null ? null : data.app.plugins.playerStyle(element.visualStyle, target)?.resolve(element.visualValues);
    final child = style == null ? builders[element.type]!(context, element, data)
        : _styled(context, element, data, style);
    final isVinylCover =
        element.type == PlayerPart.cover &&
        element.coverStyle == PlayerCoverStyle.vinyl;
    // The disc and its artwork are bounded by PlayerCover. Let only its soft
    // shadow extend past the element frame instead of cutting it into a box.
    return Opacity(
      opacity: element.opacity,
      child: isVinylCover ? child : ClipRect(child: child),
    );
  }

  static Widget _styled(BuildContext context, PlayerElement e,
      PlayerWidgetContext data, PluginPlayerStyle style) {
    final scheme = Theme.of(context).colorScheme;
    if (style.target == PlayerStyleTarget.text) {
      return switch (e.type) {
        PlayerPart.title => _text(context, e, data.track?.title ?? '风穿过森林',
            bold: true, visual: style),
        PlayerPart.artist => _artist(context, e, data, visual: style),
        PlayerPart.lyrics => _lyrics(context, e, data, visual: style),
        PlayerPart.audioInfo => _audioInfo(context, e, data, visual: style),
        _ => builders[e.type]!(context, e, data),
      };
    }
    if (style.target == PlayerStyleTarget.progress) {
      final mode = PlayerProgressStyle.values.where((v) => v.name == style.text('track')).firstOrNull;
      return Center(child: PlayerProgress(
        app:data.app,preview:data.preview,style:mode ?? e.progressStyle,
        thickness:style.number('thickness') ?? e.progressThickness,
        waveAmplitude:style.number('amplitude') ?? e.waveAmplitude,
        waveLength:style.number('wavelength') ?? e.waveLength,
        color:style.color('activeColor') == null ? elementColor(context,e)?.toARGB32()
            : visualColor(context,style.color('activeColor'),scheme.primary).toARGB32(),
        inactiveColor:style.color('inactiveColor') == null ? null
            : visualColor(context,style.color('inactiveColor'),scheme.surfaceContainerHighest),
        thumbColor:style.color('thumbColor') == null ? null
            : visualColor(context,style.color('thumbColor'),scheme.primary),
        thumbRadius:style.number('thumbRadius'),
        segmentLength:style.number('segmentLength') ?? 8,
        segmentGap:style.number('segmentGap') ?? 6,
      ));
    }
    if (style.target == PlayerStyleTarget.controls) {
      return Center(child: PlayerControls(
        app:data.app,preview:data.preview,
        color:style.color('fill') == null ? e.buttonColor
            : visualColor(context,style.color('fill'),scheme.primary).toARGB32(),
        foregroundColor:style.color('foreground') == null ? elementColor(context,e)
            : visualColor(context,style.color('foreground'),scheme.onSurface),
        radius:style.number('radius') ?? e.radius,
        playWidth:e.playWidth,playHeight:e.playHeight,
        spacing:e.controlSpacing < 0 ? null : e.controlSpacing,
        iconScale:style.number('iconScale') ?? .56,
        iconFamily:style.text('icons'),customVisualStyle:true,
      ));
    }
    return PluginVisualLayers(
      style:style,app:data.app,track:data.track,preview:data.preview,
      pluginId: e.visualStyle?.split('/').first,
      playing:data.app.playbackTarget.playing,
      motion:e.type != PlayerPart.cover || e.coverRotation,
      strength:e.visualStrength,speed:e.visualSpeed,
    );
  }

  static Color? lyricHighlightColor(BuildContext context, PlayerElement e) => elementColor(context, e);

  static Color? elementColor(BuildContext context, PlayerElement e) {
    if (e.color != null) return Color(e.color!);
    if (!e.lyricFollowSystemColor) return null;
    return MediaQuery.platformBrightnessOf(context) == Brightness.dark
        ? Colors.white
        : Colors.black;
  }

  static Widget _lyrics(
    BuildContext context,
    PlayerElement e,
    PlayerWidgetContext data, {
    PluginPlayerStyle? visual,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final highlightColor = lyricHighlightColor(context, e);
    TextStyle? lineVisual(String state, Color color) => visual == null ? null
        : applyPluginTextStyle(context, TextStyle(color: color), visual.options, state: state);
    final activeVisual = lineVisual('active', highlightColor ?? scheme.primary);
    final pastVisual = lineVisual('past', scheme.onSurface.withValues(alpha: .42));
    final futureVisual = lineVisual('future', scheme.onSurface.withValues(alpha: .42));
    Widget message(String text) => Center(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: scheme.onSurface.withValues(alpha: .55),
          fontSize: 13,
        ),
      ),
    );
    final content = data.lyrics == null
        ? message('暂无歌词 · 点击查看')
        : FutureBuilder<String?>(
            future: data.lyrics,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return Center(
                  child: SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: highlightColor,
                    ),
                  ),
                );
              }
              final text = snapshot.data?.trim();
              if (snapshot.hasError || text == null || text.isEmpty) {
                return Center(
                  child: Text(
                    snapshot.hasError ? '歌词加载失败 · 点击查看' : '暂无歌词 · 点击查看',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.onSurface.withValues(alpha: .55),
                      fontSize: 13,
                    ),
                  ),
                );
              }
              return ListenableBuilder(
                listenable: data.app.playbackTarget,
                builder: (context, _) => LyricsPreview(
                  key: ValueKey('lyrics-preview/${e.id}'),
                  text: text,
                  position: data.app.playbackTarget.position,
                  fontSize: e.fontSize,
                  lineHeight: e.lyricLineHeight,
                  fontWeight: e.lyricFontWeight,
                  textAlign: switch (e.align) {
                    'left' => TextAlign.left,
                    'right' => TextAlign.right,
                    _ => TextAlign.center,
                  },
                  highlightColor: highlightColor,
                  activeVisual: activeVisual, pastVisual: pastVisual, futureVisual: futureVisual,
                  activeEffects:pluginTextEffects(context,visual?.options,state:'active'),
                  pastEffects:pluginTextEffects(context,visual?.options,state:'past'),
                  futureEffects:pluginTextEffects(context,visual?.options,state:'future'),
                  transitionDuration: Duration(milliseconds: (visual?.number('transitionMs') ?? 320).round()),
                ),
              );
            },
          );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('open-lyrics/${e.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: data.preview ? null : data.onOpenLyrics,
        child: content,
      ),
    );
  }

  static TextStyle _metadataVisual(BuildContext context, PlayerElement e,
      {bool bold = false, PluginPlayerStyle? visual}) {
    final base = TextStyle(
      fontSize: e.fontSize,
      fontWeight: e.lyricFontWeight ?? (bold ? FontWeight.w700 : FontWeight.w400),
      color: elementColor(context,e) ?? Theme.of(context).colorScheme.onSurface.withValues(alpha: bold ? 1 : .68),
    );
    return visual == null ? base : applyPluginTextStyle(context, base, visual.options);
  }

  static Widget _artist(BuildContext context, PlayerElement e, PlayerWidgetContext data,
      {PluginPlayerStyle? visual}) => PlayerMetadataLinks(
    app: data.app, track: data.track, preview: data.preview,
    textAlign: e.align == 'left' ? TextAlign.left
        : e.align == 'right' ? TextAlign.right : TextAlign.center,
    style: _metadataVisual(context, e, visual: visual),
    effects:pluginTextEffects(context,visual?.options),
  );

  static Widget _audioInfo(BuildContext context, PlayerElement e, PlayerWidgetContext data,
      {PluginPlayerStyle? visual}) {
    final label = SongInfoSheet.audioQualityLabel(data.track);
    if (label.isEmpty && !data.preview) return const SizedBox.shrink();
    return _text(context, e, label.isEmpty ? 'FLAC · 44.1 kHz / 24-bit · 1705 kbps' : label, visual: visual);
  }

  static Widget _text(
    BuildContext context,
    PlayerElement e,
    String text, {
    bool bold = false,
    PluginPlayerStyle? visual,
  }) => PlayerMetadataText(
    text: text,
    maxLines: bold ? 2 : 1,
    alignment: Alignment(
      e.align == 'left'
          ? -1
          : e.align == 'right'
          ? 1
          : 0,
      e.type == PlayerPart.title
          ? 1
          : e.type == PlayerPart.artist
          ? -1
          : 0,
    ),
    textAlign: e.align == 'left'
        ? TextAlign.left
        : e.align == 'right'
        ? TextAlign.right
        : TextAlign.center,
    style: _metadataVisual(context, e, bold: bold, visual: visual),
    effects:pluginTextEffects(context,visual?.options),
  );
}

class PlayerLayoutBackground extends StatelessWidget {
  const PlayerLayoutBackground({
    super.key,
    required this.layout,
    required this.data,
    this.showAmbientBlur = true,
  });
  final PlayerLayout layout;
  final PlayerWidgetContext data;
  final bool showAmbientBlur;
  @override
  Widget build(BuildContext context) {
    Widget native() => PlayerBackdrop(
      app: data.app,
      track: data.track,
      background: layout.background,
      opacity: layout.backgroundOpacity,
      layoutOwnsBlur: true,
      showAmbientBlur: showAmbientBlur,
    );
    if (layout.backgroundVisualStyle == null) return native();
    return ListenableBuilder(
      listenable: data.app.plugins,
      builder: (context, _) {
        final style = data.app.plugins.playerStyle(layout.backgroundVisualStyle, PlayerStyleTarget.background)?.resolve(layout.backgroundVisualValues);
        if (style == null || !showAmbientBlur) return native();
        return Stack(fit:StackFit.expand,children:[
          ColoredBox(color:Theme.of(context).colorScheme.surface),
          PluginVisualLayers(style:style,app:data.app,track:data.track,
            pluginId: layout.backgroundVisualStyle?.split('/').first,
            preview:data.preview,playing:data.app.playbackTarget.playing,
            strength:layout.backgroundOpacity,speed:layout.backgroundVisualSpeed),
        ]);
      },
    );
  }
}

class PlayerLayoutRenderer extends StatelessWidget {
  const PlayerLayoutRenderer({
    super.key,
    required this.layout,
    required this.data,
    this.drawBackground = true,
  });
  final PlayerLayout layout;
  final PlayerWidgetContext data;
  final bool drawBackground;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: data.app.plugins.playerComponentRevision,
    builder: (context, _) => LayoutBuilder(
    builder: (context, constraints) {
      final size = Size(
        math.max(1, constraints.maxWidth),
        math.max(1, constraints.maxHeight),
      );
      return SizedBox(
        width: size.width,
        height: size.height,
        child: Stack(
          children: [
            if (drawBackground)
              Positioned.fill(
                child: PlayerLayoutBackground(layout: layout, data: data),
              ),
            for (final e in layout.elements.where((e) => !e.hidden))
              Positioned.fromRect(
                key: ValueKey('player-element/${e.id}'),
                rect: PlayerWidgetRegistry.bounds(data.app,layout,e,size),
                child: PlayerWidgetRegistry.build(context, e, data),
              ),
          ],
        ),
      );
    },
  ));
}
