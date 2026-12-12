class PluginLogEntry {
  const PluginLogEntry(this.time, this.level, this.message, this.guest);
  final DateTime time;
  final String level, message;
  final bool guest;
}

/// Local-only bounded diagnostics. No system log, database or telemetry.
/// Guest messages can contain private data, so never export them implicitly.
class PluginDiagnostics {
  final _entries = <String, List<PluginLogEntry>>{};
  static const _maxPerPlugin = 64;

  void add(String id, String level, String message, {bool guest = false}) {
    final text = message.length > 1024 ? message.substring(0, 1024) : message;
    final list = _entries.putIfAbsent(id, () => <PluginLogEntry>[]);
    if (list.length >= _maxPerPlugin) list.removeAt(0);
    list.add(PluginLogEntry(DateTime.now(), level, text, guest));
  }

  List<PluginLogEntry> entries(String id) =>
      List.unmodifiable(_entries[id] ?? const <PluginLogEntry>[]);

  void clear(String id) => _entries.remove(id);
  void clearAll() => _entries.clear();
}
