import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import '../core/listening_report.dart';
import '../core/recommendation_models.dart';
import 'cover_art.dart';
import 'design_system/adaptive_collapsing_chrome.dart';
import 'design_system/miuix_adaptive.dart';
import 'image_export.dart';
import 'listening_report_image.dart';
import 'route_player_bar.dart';
import 'rp_management_page.dart';
import 'settings_controls.dart';

typedef _ReportData = ({ListeningReport report, String preferredName});

class ListeningReportPage extends StatefulWidget {
  const ListeningReportPage({super.key, required this.app});
  final SylphyApp app;
  @override
  State<ListeningReportPage> createState() => _ListeningReportPageState();
}

class _ListeningReportPageState extends State<ListeningReportPage>
    with WidgetsBindingObserver {
  late ListeningRange _range = ListeningRange(
    ListeningPeriod.month,
    DateTime.now(),
  );
  late Future<_ReportData> _report = _load(_range);
  bool _exporting = false;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted && !_exporting)
      _refresh();
  }

  DateTime get _periodAnchor {
    final now = DateTime.now();
    return !now.isBefore(_range.start) && now.isBefore(_range.end)
        ? now
        : _range.start;
  }

  Future<_ReportData> _load(ListeningRange range) async {
    await widget.app.listeningAnalytics.flush();
    final report = await widget.app.listeningReports.load(range);
    final profile = await widget.app.userProfile.read();
    return (report: report, preferredName: profile.preferredName.trim());
  }

  bool _openingProfile = false;
  Future<void> _openProfile() async {
    if (_openingProfile || _exporting) return;
    _openingProfile = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => RpManagementPage(app: widget.app)),
      );
    } finally {
      _openingProfile = false;
      if (mounted) _refresh();
    }
  }

  Widget _summary(ListeningReport report, String preferredName) {
    final theme = Theme.of(context);
    return Text.rich(
      TextSpan(
        children: [
          if (preferredName.isNotEmpty)
            TextSpan(
              text: preferredName,
              style: TextStyle(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            )
          else
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: Semantics(
                button: true,
                label: '设置称呼',
                child: Tooltip(
                  message: '设置称呼',
                  child: InkWell(
                    onTap: _exporting ? null : _openProfile,
                    child: Container(
                      width: 64,
                      height: 32,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: theme.colorScheme.primary,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          TextSpan(text: report.summaryBody),
        ],
      ),
      style: theme.textTheme.titleLarge,
    );
  }

  void _refresh([ListeningRange? range]) {
    setState(() {
      _range = range ?? _range;
      _report = _load(_range);
    });
  }

  void _notice(String message) {
    if (mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _settings() async {
    var busy = false;
    final clear = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          scrollable: true,
          title: const Text('听歌报告设置'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Tooltip(
                    message: '收听数据仅保存在本机；关闭后不再新增，历史报告保留。',
                    child: Text('记录收听数据'),
                  ),
                  value: widget.app.listeningAnalytics.enabled,
                  onChanged: busy
                      ? null
                      : (value) async {
                          update(() => busy = true);
                          try {
                            await widget.app.listeningAnalytics.setEnabled(
                              value,
                            );
                          } catch (_) {
                            _notice('设置保存失败，请重试');
                          } finally {
                            if (dialogContext.mounted)
                              update(() => busy = false);
                          }
                        },
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: busy
                      ? null
                      : () => Navigator.pop(dialogContext, true),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('清除听歌报告'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy
                  ? null
                  : () => Navigator.pop(dialogContext, false),
              child: const Text('完成'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (clear == true) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('清除听歌报告？'),
          content: const Text('将删除全部听歌报告，无法撤销。已导出的图片保留。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('清除报告'),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        try {
          await widget.app.listeningAnalytics.clearReports();
          _notice('听歌报告已清除');
        } catch (_) {
          _notice('报告清除失败，请重试');
        }
      }
    }
    if (mounted) _refresh();
  }

  Future<void> _export(ListeningReport report, String preferredName) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    var saved = false;
    try {
      final db = widget.app.db;
      var width = await db.setting('report_export_width') == '1440'
          ? 1440
          : 1080;
      var theme = await db.setting('report_export_theme') ?? 'app';
      if (!['app', 'light', 'dark'].contains(theme)) theme = 'app';
      var share = false;
      if (!mounted) return;
      final options = await showDialog<({int width, String theme, bool share})>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, update) => AlertDialog(
            scrollable: true,
            title: const Text('导出听歌报告'),
            content: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('图片主题'),
                    trailing: DropdownButton<String>(
                      value: theme,
                      onChanged: (v) => update(() => theme = v ?? 'app'),
                      items: const [
                        DropdownMenuItem(value: 'app', child: Text('跟随应用')),
                        DropdownMenuItem(value: 'light', child: Text('浅色')),
                        DropdownMenuItem(value: 'dark', child: Text('深色')),
                      ],
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('图片清晰度'),
                    trailing: DropdownButton<int>(
                      value: width,
                      onChanged: (v) => update(() => width = v ?? 1080),
                      items: const [
                        DropdownMenuItem(value: 1080, child: Text('1080 px')),
                        DropdownMenuItem(value: 1440, child: Text('1440 px')),
                      ],
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('保存后分享'),
                    value: share,
                    onChanged: (v) => update(() => share = v),
                  ),
                  const Text('保存到 Pictures/SylphyMusic，包含歌曲前十名与歌手前五名。'),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, (
                  width: width,
                  theme: theme,
                  share: share,
                )),
                child: const Text('导出并保存'),
              ),
            ],
          ),
        ),
      );
      if (options == null || !mounted) return;
      await db.setSetting('report_export_width', '${options.width}');
      await db.setSetting('report_export_theme', options.theme);
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      final origin = box == null
          ? null
          : box.localToGlobal(Offset.zero) & box.size;
      final appScheme = Theme.of(context).colorScheme;
      final scheme = options.theme == 'app'
          ? appScheme
          : ColorScheme.fromSeed(
              seedColor: appScheme.primary,
              brightness: options.theme == 'dark'
                  ? Brightness.dark
                  : Brightness.light,
            );
      final covers = <String, Uint8List>{};
      for (final rank in report.tracks) {
        final track = rank.track;
        if (track == null || !rank.playable) continue;
        try {
          final file = await widget.app.artwork.load(track);
          if (file != null && await file.length() <= 8 * 1024 * 1024)
            covers[track.ref.key] = await file.readAsBytes();
        } catch (_) {
          /* A report can be shared without artwork. */
        }
      }
      final bytes = await ListeningReportImage.render(
        report,
        scheme: scheme,
        width: options.width,
        covers: covers,
        preferredName: preferredName,
      );
      final day = localDay(report.range.start);
      final location = await ImageExport.save(
        bytes,
        kind: 'report',
        period: day,
      );
      saved = true;
      _notice('图片已保存：$location');
      if (options.share && mounted) {
        await ImageExport.share(
          bytes,
          name: 'SylphyMusic-report-$day.png',
          title: '听歌报告 · ${report.range.title}',
          origin: origin,
        );
      }
    } catch (_) {
      _notice(saved ? '图片已保存，暂时无法打开分享面板' : '图片导出失败，请重试');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Widget _card(Widget child) => SylphyAdaptiveCard(
    cornerRadius: 24,
    materialOutlined: true,
    child: Padding(padding: const EdgeInsets.all(20), child: child),
  );

  Widget _ranking(
    String title,
    List<ListeningRank> ranks, {
    bool songs = false,
  }) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        for (var i = 0; i < ranks.length; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: songs && ranks[i].track != null && ranks[i].playable
                ? CoverArt(app: widget.app, track: ranks[i].track!, size: 48)
                : SizedBox(
                    width: 36,
                    child: Text(
                      '${i + 1}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
            title: Text(
              '${songs ? '${i + 1}. ' : ''}${ranks[i].title}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${songs ? '${ranks[i].artist} · ' : ''}${ranks[i].plays} 次 · ${listeningDuration(ranks[i].listenedMs)}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: songs
                ? Icon(
                    ranks[i].playable
                        ? Icons.play_arrow_rounded
                        : Icons.music_off_outlined,
                  )
                : null,
            onTap: !songs || !ranks[i].playable
                ? null
                : () async {
                    try {
                      final refs = ranks
                          .where((r) => r.playable && r.track != null)
                          .map((r) => r.track!.ref)
                          .toList();
                      final start = refs.indexOf(ranks[i].track!.ref);
                      if (start >= 0)
                        await widget.app.playbackTarget.setQueue(refs, start: start);
                    } catch (_) {
                      _notice('暂时无法播放，请检查音乐来源');
                    }
                  },
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    extendBody: true,
    appBar: sylphyGradientAppBar(
      leading: settingsBackButton(context),
      title: const Text('听歌报告'),
      actions: [
        IconButton(
          tooltip: '刷新',
          onPressed: _exporting ? null : _refresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
        IconButton(
          tooltip: '报告设置',
          onPressed: _exporting ? null : _settings,
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
    ),
    bottomNavigationBar: RoutePlayerBar(app: widget.app),
    body: SafeArea(
      top: false,
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: SizedBox(
                  width: 480,
                  child: SegmentedButton<ListeningPeriod>(
                    showSelectedIcon: false,
                    segments: [
                      for (final p in ListeningPeriod.values)
                        ButtonSegment(value: p, label: Text(p.label)),
                    ],
                    selected: {_range.period},
                    onSelectionChanged: _exporting
                        ? null
                        : (values) => _refresh(
                            ListeningRange(values.first, _periodAnchor),
                          ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: '上一期',
                      onPressed: _exporting
                          ? null
                          : () => _refresh(_range.shift(-1)),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        _range.title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: '下一期',
                      onPressed:
                          _exporting ||
                              _range.shift(1).start.isAfter(DateTime.now())
                          ? null
                          : () => _refresh(_range.shift(1)),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<_ReportData>(
                  future: _report,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done)
                      return const Center(child: CircularProgressIndicator());
                    if (snapshot.hasError || !snapshot.hasData)
                      return Center(
                        child: TextButton(
                          onPressed: _refresh,
                          child: const Text('报告读取失败，点击重试'),
                        ),
                      );
                    final report = snapshot.data!.report;
                    final preferredName = snapshot.data!.preferredName;
                    final theme = Theme.of(context);
                    return RefreshIndicator(
                      onRefresh: () async {
                        _refresh();
                        await _report;
                      },
                      child: ListView(
                        controller: _scroll,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 140),
                        children: [
                          if (!widget.app.listeningAnalytics.enabled)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                '收听记录已关闭，当前显示已有报告。',
                                style: TextStyle(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          _card(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _summary(report, preferredName),
                                const SizedBox(height: 8),
                                Text(
                                  listeningDuration(report.listenedMs),
                                  style: theme.textTheme.headlineMedium
                                      ?.copyWith(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${report.plays} 次有效播放',
                                  style: theme.textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 24),
                                Text(
                                  '收听时长 / 分钟',
                                  style: theme.textTheme.labelMedium,
                                ),
                                const SizedBox(height: 8),
                                Semantics(
                                  label:
                                      '收听时长趋势，${report.buckets.map((b) => '${b.label}：${listeningDuration(b.listenedMs)}').join('；')}',
                                  child: SizedBox(
                                    height: 200,
                                    width: double.infinity,
                                    child: CustomPaint(
                                      painter: ListeningTrendPainter(
                                        report.buckets,
                                        theme.colorScheme,
                                      ),
                                    ),
                                  ),
                                ),
                                Text(switch (report.range.period) {
                                  ListeningPeriod.day => '按小时',
                                  ListeningPeriod.week ||
                                  ListeningPeriod.month => '按日期',
                                  ListeningPeriod.year => '按月份',
                                }, style: theme.textTheme.labelSmall),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (report.listenedMs == 0)
                            _card(const Text('这个时段还没有收听记录')),
                          if (report.tracks.isNotEmpty)
                            _ranking('歌曲排行榜', report.tracks, songs: true),
                          if (report.artists.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            _ranking('歌手排行榜', report.artists),
                          ],
                          const SizedBox(height: 16),
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.icon(
                              onPressed: _exporting
                                  ? null
                                  : () => _export(report, preferredName),
                              icon: const Icon(Icons.ios_share_rounded),
                              label: Text(_exporting ? '正在导出…' : '导出报告'),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
