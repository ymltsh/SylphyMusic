import 'package:flutter/material.dart';
import '../core/app_controller.dart';

/// Only trusted native UI can select or release a playback target.
class PlaybackTargetButton extends StatelessWidget {
  const PlaybackTargetButton({super.key, required this.app, this.alwaysVisible = false});
  final SylphyApp app;
  final bool alwaysVisible;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app.plugins, app.playbackTarget.viewState]),
    builder: (context, _) {
      final target = app.playbackTarget;
      if (!alwaysVisible && !target.remote && target.candidates.isEmpty) {
        return const SizedBox.shrink();
      }
      return IconButton(
        tooltip: '${target.targetLabel} · ${target.status}',
        isSelected: target.remote,
        icon: Icon(target.remote ? Icons.cast_connected : Icons.cast),
        onPressed: target.switching ? null : () => choosePlaybackTarget(context, app),
      );
    },
  );
}

Future<void> choosePlaybackTarget(BuildContext context, SylphyApp app) async {
    final target = app.playbackTarget;
    final selected = await showDialog<String>(
      context: context, builder: (ctx) => AlertDialog(
        title: const Text('播放设备'),
        content: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${target.targetLabel} · ${target.status}'),
            const Text('选择其他设备后，本机将暂停播放。锁屏控制和睡眠定时仍仅控制本机。'),
            ListTile(title: const Text('本机播放'), onTap: () => Navigator.pop(ctx, 'local')),
            for (final plugin in target.candidates)
              if (plugin.id != target.selectedPluginId)
                ListTile(title: Text(plugin.manifest.name),
                  onTap: () => Navigator.pop(ctx, plugin.id)),
          ],
        )),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消'))],
      ),
    );
    if (!context.mounted || selected == null) return;
    try {
      if (selected == 'local') { target.selectLocal(); }
      else {
        final plugin = target.candidates.where((p) => p.id == selected).firstOrNull;
        if (plugin == null) throw StateError('播放目标已不可用');
        await target.select(plugin);
      }
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('无法切换播放设备，请检查连接。')),
      );
    }
  }
