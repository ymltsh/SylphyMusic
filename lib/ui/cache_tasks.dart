import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_controller.dart';
import 'design_system/adaptive_collapsing_chrome.dart';

class CacheTasksPage extends StatefulWidget {
  const CacheTasksPage({super.key, required this.app});
  final SylphyApp app;
  @override
  State<CacheTasksPage> createState() => _CacheTasksPageState();
}

class _CacheTasksPageState extends State<CacheTasksPage>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _visible = false;
  bool _routeCurrent = false;
  Future<List<Map<String, Object?>>>? records;

  static bool _visibleState(AppLifecycleState? state) =>
      state == null ||
      state == AppLifecycleState.resumed ||
      state == AppLifecycleState.inactive;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    _visible = _visibleState(binding.lifecycleState);
    binding.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _routeCurrent = ModalRoute.isCurrentOf(context) ?? true;
    if (_syncTimer()) records = _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _visible = _visibleState(state);
    if (_syncTimer()) reload();
  }

  // Only refresh the visible page. The cache job service itself is unaffected.
  bool _syncTimer() {
    if (!_visible || !_routeCurrent) {
      _timer?.cancel();
      _timer = null;
      return false;
    }
    if (_timer != null) return false;
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => reload());
    return true;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  Future<List<Map<String, Object?>>> _load() async {
    return widget.app.db.db.rawQuery('''
      SELECT j.id, j.label, j.state,COUNT(i.position) total,
      SUM(CASE WHEN i.state='done' THEN 1 ELSE 0 END) done,
      SUM(CASE WHEN i.state='failed' THEN 1 ELSE 0 END) failed
      FROM cache_jobs j LEFT JOIN cache_job_items i ON i.job_id=j.id
      GROUP BY j.id ORDER BY j.created DESC LIMIT 100
    ''');
  }

  void reload() {
    if (!mounted || !_visible || !_routeCurrent) return;
    setState(() => records = _load());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    extendBodyBehindAppBar: true,
    appBar: sylphyGradientAppBar(contentBehind: true,
      title: const Text('缓存任务'),
      actions: [
        IconButton(
          tooltip: widget.app.jobs.paused ? '继续缓存' : '暂停缓存',
          onPressed: () async {
            if (widget.app.jobs.paused) {
              await widget.app.jobs.resume();
            } else {
              await widget.app.jobs.pause();
            }
            reload();
          },
          icon: Icon(widget.app.jobs.paused ? Icons.play_arrow : Icons.pause),
        ),
        IconButton(onPressed: reload, icon: const Icon(Icons.refresh)),
      ],
    ),
    body: FutureBuilder<List<Map<String, Object?>>>(
      future: records,
      builder: (ctx, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final rows = snap.data!;
        if (rows.isEmpty) return const Center(child: Text('尚未创建缓存任务'));
        return ListView(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(ctx).top, bottom: MediaQuery.paddingOf(ctx).bottom),
          children: rows.map((r) {
            final total = (r['total'] as int? ?? 0),
                done = (r['done'] as int? ?? 0),
                failed = (r['failed'] as int? ?? 0);
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: ListTile(
                title: Text(r['label']?.toString() ?? ''),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${r['state']} · 完成 $done / $total · 失败 $failed'),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: total == 0 ? 0 : done / total,
                    ),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (r['state'] == 'failed')
                      IconButton(
                        tooltip: '重试失败项',
                        icon: const Icon(Icons.refresh),
                        onPressed: () async {
                          await widget.app.jobs.retry(r['id'] as String);
                          if (mounted) reload();
                        },
                      ),
                    IconButton(
                      tooltip:
                          r['state'] == 'pending' || r['state'] == 'running'
                          ? '取消并移除任务'
                          : '移除任务记录',
                      icon: const Icon(Icons.close),
                      onPressed: () => _remove(r['id'] as String),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    ),
  );
  Future<void> _remove(String id) async {
    try {
      await widget.app.jobs.removeJob(id);
      if (mounted) reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('无法取消或移除缓存任务：$e')));
      }
    }
  }
}
