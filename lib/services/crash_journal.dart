import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';

/// Raw exceptions are deliberately separate from the allowlisted event log.
/// No database, platform bridge or asynchronous queue is used on this path.
class CrashJournal {
  CrashJournal(this.directory);

  final Directory directory;
  static CrashJournal? active;
  static bool _installed = false;
  bool _writing = false;
  File get file => File('${directory.path}${Platform.pathSeparator}crashes.txt');
  File get previous => File('${file.path}.1');

  static void install() {
    if (_installed) return;
    _installed = true;
    final flutterHandler = FlutterError.onError;
    FlutterError.onError = (details) {
      active?.record('Flutter', details.exception, details.stack);
      flutterHandler?.call(details);
    };
    final dispatcher = PlatformDispatcher.instance;
    final dartHandler = dispatcher.onError;
    dispatcher.onError = (error, stack) {
      active?.record('Dart', error, stack);
      return dartHandler?.call(error, stack) ?? false;
    };
  }

  void record(String runtime, Object error, StackTrace? stack) {
    if (_writing) return;
    _writing = true;
    try {
      directory.createSync(recursive: true);
      if (file.existsSync() && file.lengthSync() >= 1024 * 1024) {
        if (previous.existsSync()) previous.deleteSync();
        file.renameSync(previous.path);
      }
      file.writeAsStringSync(
        '\n=== ${DateTime.now().toUtc().toIso8601String()} pid=$pid $runtime ===\n$error\n${stack ?? ''}\n',
        mode: FileMode.append,
        flush: true,
      );
    } catch (_) {
      // Never replace or interfere with the original exception.
    } finally {
      _writing = false;
    }
  }

  Future<String> read() async {
    final output = StringBuffer();
    for (final item in [previous, file]) {
      if (await item.exists()) output.write(await item.readAsString());
    }
    return output.toString();
  }

  Future<void> clear() async {
    for (final item in [previous, file]) {
      if (await item.exists()) await item.delete();
    }
  }
}
