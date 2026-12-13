import 'package:flutter/material.dart';
import 'design_system/material_popup_menu.dart';

import 'design_system/iconography.dart';

import '../core/app_controller.dart';
import '../core/models.dart';
import '../core/player_layout.dart';
import 'player_layout/plugin_component_widget.dart';
import 'plugin_player_shortcuts.dart';
import 'player_favorite.dart';
import 'player_action_row.dart';
import 'track_actions.dart';
import 'playback_target_button.dart';

class PlayerQuickActions extends StatelessWidget {
  const PlayerQuickActions({
    super.key,
    required this.app,
    this.track,
    this.preview = false,
    this.spacing,
    this.foregroundColor,
    this.onOpenLyrics,
    this.onOpenEditor,
    this.onQuality,
  });
  final SylphyApp app;
  final Track? track;
  final bool preview;
  final double? spacing;
  final Color? foregroundColor;
  final VoidCallback? onOpenLyrics, onOpenEditor, onQuality;

  Future<void> _toggleDesktopLyrics(BuildContext context) async {
    final enabled = !app.appearance.desktopLyricsEnabled;
    try {
      final applied = await app.desktopLyrics.setEnabled(enabled);
      if (enabled && !applied && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('请在系统设置中授权悬浮窗，返回后将自动开启')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('桌面歌词设置失败，请重试')));
      }
    }
  }

  void _timerSheet(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: ListenableBuilder(
        listenable: app.sleepTimer,
        builder: (context, _) => ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: const Text('睡眠定时'),
              subtitle: Text(
                app.sleepTimer.active
                    ? '约 ${(app.sleepTimer.remaining.inSeconds + 59) ~/ 60} 分钟后暂停播放，离开播放页仍有效'
                    : '倒计时结束后暂停播放',
              ),
            ),
            if (app.sleepTimer.error != null)
              ListTile(title: Text(app.sleepTimer.error!)),
            for (final minutes in [15, 30, 45, 60, 90])
              ListTile(
                title: Text('$minutes 分钟'),
                onTap: () {
                  app.sleepTimer.start(Duration(minutes: minutes));
                  Navigator.pop(context);
                },
              ),
            if (app.sleepTimer.active)
              ListTile(
                title: const Text('取消定时'),
                onTap: () {
                  app.sleepTimer.cancel();
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app.sleepTimer, app.appearance, app, app.plugins, app.playbackTarget.viewState]),
    builder: (context, _) => _layout([
      if (!preview && (app.playbackTarget.remote || app.playbackTarget.candidates.isNotEmpty))
        PlaybackTargetButton(app: app),
      IconButton(
        tooltip: '睡眠定时',
        isSelected: !preview && app.sleepTimer.active,
        onPressed: preview ? () {} : () => _timerSheet(context),
        icon: const SylphyIcon(Icons.timer_outlined),
        selectedIcon: const SylphyIcon(Icons.timer),
      ),
      IconButton(
        tooltip: '歌词页',
        onPressed: preview ? () {} : onOpenLyrics,
        icon: const SylphyIcon(Icons.lyrics_outlined),
      ),
      if (preview || track == null || track!.displayOnly)
        IconButton(
          tooltip: '收藏',
          onPressed: () {},
          icon: const SylphyIcon(Icons.favorite_border_rounded),
        )
      else
        PlayerFavorite(app: app, track: track!, color: foregroundColor),
      for(final shortcut in app.plugins.pinnedPlayerShortcuts)
          PluginComponentWidget(key:ValueKey(('shortcut',shortcut.pluginId,shortcut.componentId)),
            service:app.plugins,track:track?.libraryRef,preview:preview,color:foregroundColor,shortcut:true,
            element:PlayerElement(id:'shortcut:${shortcut.pluginId}:${shortcut.componentId}',type:PlayerPart.plugin,
              frame:const Rect.fromLTWH(0,0,1,1),radius:0,pluginId:shortcut.pluginId,componentId:shortcut.componentId)),
      if (!preview && app.plugins.contributedActions('player.actions').isNotEmpty)
        SylphyPopupMenuButton<String>(
          tooltip: '插件操作',
          icon: const SylphyIcon(Icons.extension_outlined),
          itemBuilder: (_) => [
            for (final action in app.plugins.contributedActions('player.actions'))
              PopupMenuItem(value: action.token, child: Text(action.label)),
          ],
          onSelected: (token) async {
            try {
              await app.plugins.runContribution('player.actions', token, track: track?.libraryRef);
            } catch (_) {
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('操作失败，请重试')),
              );
            }
          },
        ),
      if (preview)
        IconButton(
          tooltip: '更多',
          onPressed: () {},
          icon: const SylphyIcon(Icons.more_vert),
        )
      else
        SylphyPopupMenuButton<String>(
          tooltip: '更多',
          icon: SylphyIcon(Icons.more_horiz_rounded, color: foregroundColor),
          iconColor: foregroundColor,
          onSelected: (value) async {
            if (value == 'edit') {
              onOpenEditor?.call();
            } else if(value=='pluginShortcuts') {
              await editPluginPlayerShortcuts(context,app.plugins);
            } else if (value == 'desktopLyrics') {
              await _toggleDesktopLyrics(context);
            } else if (value == 'quality') {
              onQuality?.call();
            } else {
              final selectedTrack = track;
              if (selectedTrack == null || selectedTrack.displayOnly) return;
              try {
                await performTrackAction(context, app, value, selectedTrack);
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(const SnackBar(content: Text('操作失败，请重试')));
                }
              }
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'quality', child: Text('歌曲信息')),
            if (track!=null&&!track!.displayOnly) ...[
              const PopupMenuItem(value: 'playlist', child: Text('加入歌单')),
              PopupMenuItem(
                value: 'block',
                child: Text(
                  app.blacklist.contains(track!.ref.key) ? '取消屏蔽' : '加入歌曲黑名单',
                ),
              ),
            ],
            if (app.desktopLyrics.supported)
              PopupMenuItem<String>(
                value: 'desktopLyrics',
                child: Semantics(
                  checked: app.appearance.desktopLyricsEnabled,
                  child: Row(
                    children: [
                      const Expanded(child: Text('显示桌面歌词')),
                      const SizedBox(width: 16),
                      SizedBox(
                        width: 24,
                        child: app.appearance.desktopLyricsEnabled
                            ? const SylphyIcon(Icons.check, size: 24)
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            if (track!=null&&!track!.displayOnly) ...pluginTrackMenuItems(app),
            if(app.plugins.playerShortcuts.isNotEmpty || app.plugins.playerShortcutOrder!=null && app.plugins.enabled)
              const PopupMenuItem(value:'pluginShortcuts',child:Text('播放页快捷操作')),
            const PopupMenuItem(value: 'edit', child: Text('编辑播放页')),
          ],
        ),
    ]),
  );

  Widget _layout(List<Widget> actions) => PlayerActionRow(
    spacing: spacing,
    foregroundColor: foregroundColor,
    items: [for (final action in actions) PlayerActionItem(48,48,action)],
  );
}
