import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'design_system/material_popup_menu.dart';

import 'package:flutter/rendering.dart';

import 'design_system/iconography.dart';
import 'design_system/adaptive_collapsing_chrome.dart';
import 'design_system/miuix_adaptive.dart';

import '../core/app_controller.dart';
import '../core/models.dart';
import 'music_source_ui.dart';

/// Music-source management presented as an easy-to-scan collection of cards.
/// Connection, indexing and deletion still go through SylphyApp in the shell.
class MusicSourcesPanel extends StatelessWidget {
  const MusicSourcesPanel({
    super.key,
    required this.app,
    required this.onAdd,
    required this.onSyncAll,
    required this.onImportFiles,
    required this.onImportFolder,
    required this.onSelect,
    required this.onAction,
  });

  final SylphyApp app;
  final VoidCallback onAdd;
  final VoidCallback onSyncAll;
  final VoidCallback onImportFiles;
  final VoidCallback onImportFolder;
  final ValueChanged<SourceProfile> onSelect;
  final Future<void> Function(SourceProfile, String) onAction;

  // A menu overlay can outlive the frame that opened it. Guard each action
  // against concurrent operations at invocation time, not only at build.
  void _whenIdle(VoidCallback action) {
    if (!app.busy) action();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app, app.appearance]),
    builder: (context, _) => Scaffold(
      appBar: sylphyGradientAppBar(
        title: const Text(
          '音乐源管理',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SylphyHeaderAction(
                  icon: Icons.sync_rounded,
                  tooltip: '同步全部',
                  onPressed: app.busy ? null : () => _whenIdle(onSyncAll),
                ),
                const SizedBox(width: 8),
                SylphyFoldedMoreMenu(
                  icon: Icons.add_rounded,
                  tooltip: '添加音乐来源',
                  enabled: !app.busy,
                  items: [
                    MenuItemButton(
                      leadingIcon: const SylphyIcon(
                        Icons.add_rounded,
                        size: 20,
                      ),
                      onPressed: app.busy ? null : () => _whenIdle(onAdd),
                      child: const Text('添加来源'),
                    ),
                    MenuItemButton(
                      leadingIcon: const SylphyIcon(
                        Icons.audio_file_outlined,
                        size: 20,
                      ),
                      onPressed: app.busy
                          ? null
                          : () => _whenIdle(onImportFiles),
                      child: const Text('导入文件'),
                    ),
                    MenuItemButton(
                      leadingIcon: const SylphyIcon(
                        Icons.create_new_folder_outlined,
                        size: 20,
                      ),
                      onPressed: app.busy
                          ? null
                          : () => _whenIdle(onImportFolder),
                      child: const Text('添加文件夹'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(top: false, child: _body(context)),
    ),
  );

  Widget _body(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 10),
              child: Text(
                '${app.sources.length} 个来源',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            if (app.sources.isEmpty)
              SylphyAdaptiveCard(
                materialFilled: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 40,
                    horizontal: 16,
                  ),
                  child: Column(
                    children: [
                      SylphyIcon(
                        Icons.library_music_outlined,
                        color: theme.colorScheme.primary,
                        size: 42,
                      ),
                      const SizedBox(height: 12),
                      Text('还没有音乐来源', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 6),
                      const Text('添加服务器或导入本地音乐，即可开始聆听。'),
                    ],
                  ),
                ),
              )
            else
              MusicSourceCardMotion(
                children: [
                  for (final source in app.sources)
                    Padding(
                      key: ValueKey(source.id),
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _SourceCard(
                        source: source,
                        providerAvailable: app.plugins.sourceProviderAvailable(
                          source,
                        ),
                        progress:
                            app.sourceSyncMessages[source.id] ??
                            app.index.progress[source.id]?.message,
                        syncing: app.sourceSyncing(source.id),
                        changing: app.sourceChanging(source.id),
                        canStartSync: !app.busy,
                        onOpen: () => onSelect(source),
                        onAction: (action) => onAction(source, action),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({
    required this.source,
    required this.providerAvailable,
    required this.progress,
    required this.syncing,
    required this.changing,
    required this.canStartSync,
    required this.onOpen,
    required this.onAction,
  });

  final SourceProfile source;
  final String? progress;
  final bool syncing;
  final bool changing, canStartSync, providerAvailable;
  final VoidCallback onOpen;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final kind = sourceOptionFor(source.kind);
    final baseDirectory = Uri.parse(source.webdavBasePath).pathSegments
        .join('/');
    final depthDescription = source.webdavMaxDepth < 0
        ? '不限'
        : '${source.webdavMaxDepth}';
    final remote =
        source.kind != SourceKind.local && source.kind != SourceKind.plugin;
    final metadata = [
      if (source.name.trim().toLowerCase() != kind.title.toLowerCase())
        kind.title,
      if (source.kind == SourceKind.plugin)
        providerAvailable ? '提供器可用' : '提供器未启用',
      if (remote && source.url.startsWith('http:')) '未加密连接',
      if (source.kind == SourceKind.webdav)
        '基础目录: /$baseDirectory · 层级: $depthDescription',
    ].join(' · ');
    final detailStyle = theme.textTheme.bodySmall?.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w400,
      color: colors.onSurfaceVariant,
    );
    return SylphyAdaptiveCard(
      materialFilled: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 8, 12, 4),
            leading: MusicSourceIcon(kind: source.kind, source: source),
            title: Text(
              source.name,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: remote || metadata.isNotEmpty
                ? Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (remote)
                          Tooltip(
                            message: source.url,
                            child: Text(
                              source.url,
                              style: detailStyle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        if (metadata.isNotEmpty) ...[
                          if (remote) const SizedBox(height: 2),
                          Tooltip(
                            message: metadata,
                            child: Text(
                              metadata,
                              style: detailStyle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                : null,
            trailing: SylphyPopupMenuButton<String>(
              tooltip: '更多来源操作',
              icon: const SylphyIcon(Icons.more_vert),
              enabled: !changing,
              onSelected: onAction,
              itemBuilder: (context) => [
                if (syncing)
                  const PopupMenuItem(
                    value: 'cancel_sync',
                    child: Text('取消同步'),
                  ),
                if (!changing && !syncing && source.kind != SourceKind.local)
                  const PopupMenuItem(
                    value: 'edit',
                    child: Text('编辑连接 / 重新登录'),
                  ),
                if (!changing &&
                    !syncing &&
                    source.kind == SourceKind.local &&
                    source.url != 'file:///')
                  const PopupMenuItem(value: 'scan', child: Text('重新扫描文件夹')),
                if (canStartSync &&
                    !changing &&
                    !syncing &&
                    source.enabled &&
                    source.kind != SourceKind.local)
                  const PopupMenuItem(value: 'sync', child: Text('同步此来源')),
                if (canStartSync &&
                    !changing &&
                    !syncing &&
                    source.enabled &&
                    source.kind == SourceKind.webdav)
                  const PopupMenuItem(
                    value: 'tags',
                    child: Text('补全 WebDAV 标签'),
                  ),
                if (!changing)
                  PopupMenuItem(
                    value: 'toggle',
                    child: Text(source.enabled ? '停用来源' : '重新启用'),
                  ),
                if (!changing && !syncing)
                  const PopupMenuItem(value: 'cache', child: Text('清除此来源缓存')),
                if (!changing && !syncing)
                  const PopupMenuItem(value: 'delete', child: Text('删除来源')),
              ],
            ),
          ),
          if (progress != null && progress!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
              child: Text(
                progress!,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          Divider(
            color: colors.outlineVariant.withValues(alpha: .35),
            height: 1,
            indent: 16,
            endIndent: 16,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 12, 0),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: onOpen,
                  icon: const SylphyIcon(
                    Icons.library_music_outlined,
                    size: 18,
                  ),
                  label: const Text('查看曲库'),
                ),
                const Spacer(),
                if (changing) ...[
                  const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '处理中',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 14,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
                MergeSemantics(
                  child: Semantics(
                    label: '${source.name} 启用状态',
                    child: Switch.adaptive(
                      value: source.enabled,
                      onChanged: changing ? null : (_) => onAction('toggle'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A small, non-lazy column for the source cards. Keyed children retain their
/// render objects across reordering; their real layout offsets are interpolated
/// instead of removing and reinserting them. Different card heights are fine.
class MusicSourceCardMotion extends StatefulWidget {
  const MusicSourceCardMotion({super.key, required this.children});

  final List<Widget> children;

  @override
  State<MusicSourceCardMotion> createState() => _MusicSourceCardMotionState();
}

class _MusicSourceCardMotionState extends State<MusicSourceCardMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _MotionColumn(
    controller: _controller,
    reduceMotion: MediaQuery.disableAnimationsOf(context),
    children: widget.children,
  );
}

class _MotionColumn extends MultiChildRenderObjectWidget {
  const _MotionColumn({
    required this.controller,
    required this.reduceMotion,
    required super.children,
  });

  final AnimationController controller;
  final bool reduceMotion;

  @override
  _RenderMotionColumn createRenderObject(BuildContext context) =>
      _RenderMotionColumn(controller, reduceMotion);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMotionColumn renderObject,
  ) {
    renderObject.reduceMotion = reduceMotion;
  }
}

class _MotionParentData extends ContainerBoxParentData<RenderBox> {
  Offset? target;
  Offset start = Offset.zero;
}

class _RenderMotionColumn extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _MotionParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _MotionParentData> {
  _RenderMotionColumn(this._controller, this._reduceMotion);

  final AnimationController _controller;
  bool _reduceMotion;
  List<RenderBox> _previousOrder = [];

  set reduceMotion(bool value) {
    if (_reduceMotion == value) return;
    _reduceMotion = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _MotionParentData) {
      child.parentData = _MotionParentData();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _controller.addListener(_tick);
  }

  @override
  void detach() {
    _controller.removeListener(_tick);
    super.detach();
  }

  Iterable<RenderBox> get _children sync* {
    var child = firstChild;
    while (child != null) {
      yield child;
      child = childAfter(child);
    }
  }

  BoxConstraints _cardConstraints(BoxConstraints constraints) =>
      BoxConstraints.tightFor(width: constraints.maxWidth);

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final childConstraints = _cardConstraints(constraints);
    var height = 0.0;
    for (final child in _children) {
      height += child.getDryLayout(childConstraints).height;
    }
    return constraints.constrain(Size(constraints.maxWidth, height));
  }

  @override
  void performLayout() {
    final children = _children.toList();
    final previous = _previousOrder.toSet();
    final current = children.toSet();
    final reordered = !listEquals(
      _previousOrder.where(current.contains).toList(),
      children.where(previous.contains).toList(),
    );
    _previousOrder = children;

    final childConstraints = _cardConstraints(constraints);
    var height = 0.0;
    var targetChanged = false;
    for (final child in children) {
      child.layout(childConstraints, parentUsesSize: true);
      final data = child.parentData! as _MotionParentData;
      final target = Offset(0, height);
      if (data.target != null && data.target != target) {
        targetChanged = true;
      }
      data.target = target;
      if (!previous.contains(child)) {
        // New cards have no previous visual position.
        data.offset = target;
        data.start = target;
      }
      height += child.size.height;
    }
    size = constraints.constrain(Size(constraints.maxWidth, height));

    if (!_reduceMotion &&
        targetChanged &&
        (reordered || _controller.isAnimating)) {
      // Retarget from the currently painted position on successive toggles.
      for (final child in children) {
        final data = child.parentData! as _MotionParentData;
        data.start = data.offset;
      }
      _controller.forward(from: 0);
    } else if (_reduceMotion || !_controller.isAnimating) {
      _controller.stop();
      for (final child in children) {
        final data = child.parentData! as _MotionParentData;
        data.offset = data.start = data.target!;
      }
    }
  }

  void _tick() {
    final progress = Curves.easeInOutCubic.transform(_controller.value);
    for (final child in _children) {
      final data = child.parentData! as _MotionParentData;
      if (data.target != null) {
        data.offset = Offset.lerp(data.start, data.target, progress)!;
      }
    }
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
