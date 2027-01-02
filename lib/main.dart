import 'dart:io';

import 'package:flutter/material.dart';

import 'ui/design_system/glass_surface.dart';
import 'ui/design_system/iconography.dart';
import 'package:media_kit/media_kit.dart';

import 'core/app_controller.dart';
import 'services/native_lifecycle.dart';
import 'services/crash_journal.dart';
import 'services/native_licenses.dart';
import 'ui/app_identity.dart';
import 'ui/app_shell.dart';
import 'ui/system_bars.dart';
import 'ui/app_theme.dart';
import 'ui/playback_shortcuts.dart';
import 'ui/player_bar.dart';
import 'ui/design_system/miuix_theme_scope.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  CrashJournal.install();
  await recordDartStartup();
  await configureSystemBars();
  if (Platform.isAndroid) {
    registerAndroidNativeLicenses();
  } else {
    MediaKit.ensureInitialized();
  }
  registerLyricEncodingLicense();
  registerPuiIconLicense();
  runApp(const _Bootstrap());
}

class _Bootstrap extends StatefulWidget {
  const _Bootstrap();
  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  final _navigator = GlobalKey<NavigatorState>();
  late final Future<SylphyApp> ready = SylphyApp.bootstrap().catchError(
    (Object error, StackTrace stack) {
      CrashJournal.active?.record('Bootstrap', error, stack);
      Error.throwWithStackTrace(error, stack);
    },
  );
  @override
  Widget build(BuildContext context) => FutureBuilder<SylphyApp>(
    future: ready,
    builder: (context, snapshot) {
      final app = snapshot.data;
      return AnimatedBuilder(
        animation: app == null
            ? const AlwaysStoppedAnimation(0)
            : Listenable.merge([app.appearance, app.desktopPreferences]),
        builder: (context, _) => MaterialApp(
          navigatorKey: _navigator,
          themeMode: app?.appearance.mode ?? ThemeMode.system,
          builder: (context, child) {
            final route = child ?? const SizedBox.shrink();
            if (app == null) return AppSystemBars(child: route);
            final content = SylphyIconScope(
              family: app.appearance.iconFamily,
              overflowDirection: app.appearance.overflowDirection,
              surfaceMaterial: app.appearance.surfaceMaterial,
              child: MiuixThemeScope(
                appearance: app.appearance,
                child: AppSystemBars(
                  statusBarMode: app.appearance.statusBarMode,
                  child: HeaderBlurScope(
                    downsample: app.appearance.downsampleHeaderBlur,
                    child: route,
                  ),
                ),
              ),
            );
            return PlaybackShortcuts(
              app: app,
              child: _DesktopAnimationVisibility(child: content),
              onQueue: () {
                final target = _navigator.currentState?.overlay?.context;
                if (target != null) PlayerBar(app: app).showQueue(target);
              },
            );
          },
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (_) => appDisplayName(),
          theme: sylphyTheme(
            app?.appearance,
            Brightness.light,
            fontFamily: app?.desktopPreferences.fontFamily,
          ),
          darkTheme: sylphyTheme(
            app?.appearance,
            Brightness.dark,
            fontFamily: app?.desktopPreferences.fontFamily,
          ),
          home: snapshot.hasData
              ? SylphyShell(app: snapshot.data!)
              : Scaffold(
                  body: Center(
                    child: snapshot.hasError
                        ? SelectableText('启动失败：${snapshot.error}')
                        : const CircularProgressIndicator(),
                  ),
                ),
        ),
      );
    },
  );
}

/// A visible but unfocused window is still rendering. Only suspend tickers
/// when Flutter reports that the desktop window is hidden or not attached.
class _DesktopAnimationVisibility extends StatefulWidget {
  const _DesktopAnimationVisibility({required this.child});

  final Widget child;

  @override
  State<_DesktopAnimationVisibility> createState() =>
      _DesktopAnimationVisibilityState();
}

class _DesktopAnimationVisibilityState
    extends State<_DesktopAnimationVisibility>
    with WidgetsBindingObserver {
  final _desktop = Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  static bool _visible(AppLifecycleState? state) => switch (state) {
    AppLifecycleState.hidden ||
    AppLifecycleState.paused ||
    AppLifecycleState.detached => false,
    _ => true,
  };

  bool _enabled = true;

  @override
  void initState() {
    super.initState();
    if (_desktop) {
      final binding = WidgetsBinding.instance;
      _enabled = _visible(binding.lifecycleState);
      binding.addObserver(this);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final enabled = _visible(state);
    if (enabled != _enabled) setState(() => _enabled = enabled);
  }

  @override
  void dispose() {
    if (_desktop) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _desktop
      ? TickerMode(enabled: _enabled, child: widget.child)
      : widget.child;
}
