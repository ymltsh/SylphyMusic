import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/app_updates.dart';
import 'app_update_dialog.dart';
import 'official_qq_group.dart';
import 'settings_controls.dart';
import 'design_system/adaptive_collapsing_chrome.dart';

/// A project-focused About page with a hidden, music-themed constellation.
class AboutPage extends StatefulWidget {
  const AboutPage({
    super.key,
    required this.onCheckForUpdates,
    this.updateMirror = AppUpdates.defaultMirror,
  });

  static const qqGroup = OfficialQqGroup.number;
  final Future<UpdateCheck> Function({bool beta}) onCheckForUpdates;
  final String updateMirror;

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  late final Future<AppVersion> _version;
  // Applies only to manual checks while this page is open.
  var _beta = false;

  @override
  void initState() {
    super.initState();
    _version = AppVersion.installed();
  }

  Future<void> _openLink(Uri uri) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('无法打开链接，请稍后重试')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('无法打开链接，请检查设备上的浏览器')));
      }
    }
  }

  Future<void> _copyQqGroup() => OfficialQqGroup.copy(context);

  Future<void> _joinQqGroup() => OfficialQqGroup.join(context);

  Future<void> _showConstellation() async {
    var releaseLine = '1.1';
    try {
      final version = await _version;
      releaseLine = version.version.split('.').take(2).join('.');
    } catch (_) {
      // The hidden sequence remains available if package metadata is absent.
    }
    if (!mounted) return;
    await showGeneralDialog<void>(
      context: context,
      barrierColor: const Color(0xFF02050C),
      barrierDismissible: false,
      barrierLabel: '风灵音乐版本星图',
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (context, animation, secondaryAnimation) =>
          _VersionConstellationDialog(releaseLine: releaseLine),
      transitionBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }

  void _setChannel(bool beta) {
    if (_beta != beta) setState(() => _beta = beta);
  }

  Future<void> _checkForUpdates() => showDialog<void>(
    context: context,
    builder: (_) => AppUpdateDialog(
      onCheck: widget.onCheckForUpdates,
      mirror: widget.updateMirror,
      initialBeta: _beta,
      onChannelChanged: _setChannel,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final route = ModalRoute.of(context);
    final close = route is PageRoute && route.fullscreenDialog;
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: sylphyGradientAppBar(
        leading: route?.impliesAppBarDismissal == true
            ? SylphyHeaderAction(
                icon: close ? Icons.close : Icons.arrow_back,
                tooltip: close
                    ? MaterialLocalizations.of(context).closeButtonTooltip
                    : MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.maybePop(context),
              )
            : null,
        title: const Text('关于'),
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 32, 16, 32),
              children: [
                Column(
                  children: [
                    _AboutLogoEasterEgg(onUnlocked: _showConstellation),
                    const SizedBox(height: 18),
                    Semantics(
                      header: true,
                      child: Text(
                        '风灵音乐',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        FutureBuilder<AppVersion>(
                          future: _version,
                          builder: (_, snapshot) {
                            final version = snapshot.data;
                            return _AboutBadge(
                              label: version != null
                                  ? version.toString()
                                  : snapshot.hasError
                                  ? '版本未知'
                                  : '读取版本中…',
                              accent: true,
                            );
                          },
                        ),
                        const Tooltip(
                          key: ValueKey('about-license-badge'),
                          message: 'AGPL-3.0-only 或 MITNC-1.0',
                          child: _AboutBadge(label: 'AGPL / MITNC'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          '汇集本地与云端音乐，也可以和喜欢的角色交换关于音乐的信。',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.tonalIcon(
                      onPressed: _checkForUpdates,
                      style: FilledButton.styleFrom(
                        foregroundColor: colors.onSurface,
                        backgroundColor: colors.surfaceContainerHigh,
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        shape: const StadiumBorder(),
                      ),
                      icon: const SettingsIcon(Icons.refresh_rounded, size: 20),
                      label: const Text('检查更新'),
                    ),
                  ],
                ),
                const SizedBox(height: 36),
                _AboutGroup(
                  title: '更新',
                  children: [
                    _UpdateChannelTile(beta: _beta, onChanged: _setChannel),
                    _linkTile(
                      icon: Icons.download_outlined,
                      title: '版本发布与下载',
                      url: AppUpdates.releasePage,
                      subtitle: '查看发布记录与安装包',
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _AboutGroup(
                  title: '更多',
                  children: [
                    _linkTile(
                      icon: Icons.code_rounded,
                      title: 'GitHub 源码仓库',
                      url: 'https://github.com/ymltsh/SylphyMusic',
                      subtitle: 'github.com/ymltsh/SylphyMusic',
                    ),
                    _linkTile(
                      icon: Icons.public_rounded,
                      title: '官方网站',
                      url: 'https://sylphy.ymltsh.com',
                      subtitle: 'sylphy.ymltsh.com',
                    ),
                    ListTile(
                      leading: const _AboutLeadingIcon(Icons.groups_outlined),
                      title: const Text('QQ 交流群'),
                      subtitle: const Text('群号：${AboutPage.qqGroup}'),
                      trailing: IconButton(
                        tooltip: '复制 QQ 群号',
                        icon: const SettingsIcon(Icons.copy_rounded, size: 20),
                        onPressed: _copyQqGroup,
                      ),
                      onTap: _joinQqGroup,
                    ),
                    ListTile(
                      leading: const _AboutLeadingIcon(Icons.article_outlined),
                      title: const Text('软件许可证'),
                      subtitle: const Tooltip(
                        message: 'AGPL-3.0-only 或 MITNC-1.0',
                        child: Text('AGPL / MITNC'),
                      ),
                      trailing: const SettingsIcon(Icons.chevron_right_rounded),
                      onTap: () => showLicensePage(
                        context: context,
                        applicationName: '风灵音乐 · Sylphy Music',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Text(
                  'MADE WITH MUSIC & CURIOSITY',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant.withValues(alpha: .82),
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _linkTile({
    required IconData icon,
    required String title,
    required String url,
    required String subtitle,
  }) => ListTile(
    leading: _AboutLeadingIcon(icon),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: const SettingsIcon(Icons.open_in_new_rounded, size: 20),
    onTap: () => _openLink(Uri.parse(url)),
  );
}

class _AboutLogoEasterEgg extends StatefulWidget {
  const _AboutLogoEasterEgg({required this.onUnlocked});

  final Future<void> Function() onUnlocked;

  @override
  State<_AboutLogoEasterEgg> createState() => _AboutLogoEasterEggState();
}

class _AboutLogoEasterEggState extends State<_AboutLogoEasterEgg> {
  static const _requiredTaps = 7;

  Timer? _resetTimer;
  var _tapCount = 0;
  var _unlocked = false;

  Future<void> _handleTap() async {
    if (_unlocked) return;
    _resetTimer?.cancel();
    setState(() => _tapCount++);
    if (_tapCount >= _requiredTaps) {
      _unlocked = true;
      try {
        await widget.onUnlocked();
      } finally {
        if (mounted) {
          setState(() {
            _tapCount = 0;
            _unlocked = false;
          });
        }
      }
      return;
    }
    _resetTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _tapCount = 0);
    });
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: '风灵音乐图标，连续点击七次解锁隐藏星图',
      button: true,
      child: GestureDetector(
        key: const ValueKey('about-logo-easter-egg'),
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              key: ValueKey(_tapCount),
              duration: const Duration(milliseconds: 170),
              tween: Tween(begin: .88, end: 1),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Container(
                width: 96,
                height: 96,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Image.asset('assets/about.png', fit: BoxFit.contain),
              ),
            ),
            if (_tapCount > 0) ...[
              const SizedBox(height: 8),
              Text(
                '星图解锁 · $_tapCount / $_requiredTaps',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: scheme.primary, letterSpacing: 1),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _UpdateChannelTile extends StatelessWidget {
  const _UpdateChannelTile({required this.beta, required this.onChanged});

  final bool beta;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final media = MediaQuery.of(context);
    final width = math.min(
      media.size.width - 32,
      72 + media.textScaler.scale(16) * 6,
    );
    return MenuAnchor(
      crossAxisUnconstrained: false,
      style: MenuStyle(
        alignment: AlignmentDirectional.bottomEnd,
        fixedSize: WidgetStatePropertyAll(Size.fromWidth(width)),
        backgroundColor: WidgetStatePropertyAll(colors.surfaceContainerHighest),
        elevation: const WidgetStatePropertyAll(1),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      alignmentOffset: Offset(-width - 4, -4),
      menuChildren: [
        for (final channel in [false, true])
          Semantics(
            selected: beta == channel,
            child: MenuItemButton(
              onPressed: () => onChanged(channel),
              trailingIcon: beta == channel
                  ? const SettingsIcon(Icons.check_rounded, size: 18)
                  : null,
              child: Text(channel ? '测试版' : '正式版'),
            ),
          ),
      ],
      builder: (context, controller, _) => LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              constraints.maxWidth < 300 || media.textScaler.scale(16) > 21;
          final value = Text(
            beta ? '测试版' : '正式版',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          );
          const arrow = SettingsIcon(Icons.expand_more_rounded, size: 20);
          return ListTile(
            leading: const _AboutLeadingIcon(Icons.alt_route_rounded),
            title: const Text('更新渠道'),
            subtitle: stacked ? value : null,
            trailing: stacked
                ? arrow
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [value, const SizedBox(width: 4), arrow],
                  ),
            onTap: () =>
                controller.isOpen ? controller.close() : controller.open(),
          );
        },
      ),
    );
  }
}

class _AboutBadge extends StatelessWidget {
  const _AboutBadge({required this.label, this.accent = false});

  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: accent ? colors.primary : colors.surfaceContainerHigh,
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelMedium?.copyWith(
            color: accent ? colors.onPrimary : colors.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _AboutGroup extends StatelessWidget {
  const _AboutGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        Material(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: ListTileTheme.merge(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 2,
            ),
            horizontalTitleGap: 16,
            iconColor: colors.onSurfaceVariant,
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: .5,
                      indent: 72,
                      endIndent: 16,
                      color: colors.outlineVariant,
                    ),
                  children[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AboutLeadingIcon extends StatelessWidget {
  const _AboutLeadingIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(13),
      ),
      child: SettingsIcon(icon, size: 20, color: colors.onSurfaceVariant),
    );
  }
}

class _VersionConstellationDialog extends StatefulWidget {
  const _VersionConstellationDialog({required this.releaseLine});

  final String releaseLine;

  @override
  State<_VersionConstellationDialog> createState() =>
      _VersionConstellationDialogState();
}

class _VersionConstellationDialogState
    extends State<_VersionConstellationDialog>
    with TickerProviderStateMixin {
  late final AnimationController _revealController;
  late final AnimationController _ambientController;

  bool get _isCygnus => widget.releaseLine != '1.0';

  @override
  void initState() {
    super.initState();
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6200),
    )..forward();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 22),
    )..repeat();
  }

  double _reveal(double start, double end) => Interval(
    start,
    end,
    curve: Curves.easeOut,
  ).transform(_revealController.value);

  @override
  void dispose() {
    _revealController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF030712),
    child: AnimatedBuilder(
      animation: Listenable.merge([_revealController, _ambientController]),
      builder: (context, _) => Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _StarfieldPainter(
              revealProgress: _reveal(0, .28),
              ambientProgress: _ambientController.value,
            ),
          ),
          CustomPaint(
            painter: _VersionConstellationPainter(
              starProgress: _reveal(.24, .52),
              lineProgress: _reveal(.48, .76),
              isCygnus: _isCygnus,
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth > constraints.maxHeight;
                return Stack(
                  children: [
                    Align(
                      alignment: wide
                          ? Alignment.centerRight
                          : Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 64, 24, 28),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: wide ? constraints.maxWidth * .5 : 560,
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _FadeUp(
                                  progress: _reveal(.76, .84),
                                  child: Text(
                                    'VERSION CONSTELLATION  ·  ${widget.releaseLine}',
                                    style: const TextStyle(
                                      color: Color(0xFF8BD5FF),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 2.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _FadeUp(
                                  progress: _reveal(.81, .9),
                                  child: Column(
                                    children: [
                                      Text(
                                        _isCygnus ? 'CYGNUS' : 'LYRA',
                                        style: const TextStyle(
                                          color: Colors.white54,
                                          fontSize: 12,
                                          letterSpacing: 8,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _isCygnus ? '天鹅座' : '天琴座',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 40,
                                          fontWeight: FontWeight.w300,
                                          letterSpacing: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                _FadeUp(
                                  progress: _reveal(.87, .96),
                                  child: Text(
                                    _isCygnus
                                        ? '循着星光与风声，让旋律飞向更辽阔的夜空。'
                                        : '让每一段旋律，都拥有自己的星轨。',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Color(0xD9FFFFFF),
                                      fontSize: 15,
                                      height: 1.7,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                _FadeUp(
                                  progress: _reveal(.93, 1),
                                  child: const Text(
                                    'SYLPHY MUSIC  ·  SOUND & STARDUST',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white38,
                                      fontSize: 9,
                                      letterSpacing: 1.8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 12,
                      child: IconButton(
                        tooltip: '关闭星图',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                        color: Colors.white60,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}

class _StarfieldPainter extends CustomPainter {
  _StarfieldPainter({
    required this.revealProgress,
    required this.ambientProgress,
  });

  final double revealProgress;
  final double ambientProgress;

  static final _stars = _createStars();

  static List<_StarPoint> _createStars() {
    final random = math.Random(0x53594C50);
    return List.generate(
      180,
      (_) => _StarPoint(
        x: random.nextDouble(),
        y: random.nextDouble(),
        radius: .25 + random.nextDouble() * .95,
        phase: random.nextDouble() * math.pi * 2,
        alpha: .14 + random.nextDouble() * .42,
        depth: .3 + random.nextDouble() * .7,
      ),
      growable: false,
    );
  }

  double _wrap(double value, double limit) => ((value % limit) + limit) % limit;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF08172A), Color(0xFF030916), Color(0xFF02050D)],
        ).createShader(bounds),
    );

    final cycle = ambientProgress * math.pi * 2;
    for (final star in _stars) {
      final driftX = math.sin(cycle + star.phase) * 4 * star.depth;
      final driftY = math.cos(cycle * .7 + star.phase) * 3 * star.depth;
      final center = Offset(
        _wrap(star.x * size.width + driftX, size.width),
        _wrap(star.y * size.height + driftY, size.height),
      );
      final twinkle = .62 + .38 * ((math.sin(cycle * .7 + star.phase) + 1) / 2);
      final alpha = (revealProgress * star.alpha * twinkle)
          .clamp(0.0, 1.0)
          .toDouble();
      canvas.drawCircle(
        center,
        star.radius,
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarfieldPainter oldDelegate) =>
      revealProgress != oldDelegate.revealProgress ||
      ambientProgress != oldDelegate.ambientProgress;
}

class _StarPoint {
  const _StarPoint({
    required this.x,
    required this.y,
    required this.radius,
    required this.phase,
    required this.alpha,
    required this.depth,
  });

  final double x;
  final double y;
  final double radius;
  final double phase;
  final double alpha;
  final double depth;
}

class _VersionConstellationPainter extends CustomPainter {
  const _VersionConstellationPainter({
    required this.starProgress,
    required this.lineProgress,
    required this.isCygnus,
  });

  final double starProgress;
  final double lineProgress;
  final bool isCygnus;

  static const _lyraStars = <Offset>[
    Offset(.72, .07),
    Offset(.53, .25),
    Offset(.30, .36),
    Offset(.36, .62),
    Offset(.62, .59),
    Offset(.55, .35),
  ];

  static const _lyraLinks = <(int, int)>[
    (0, 1),
    (1, 2),
    (2, 3),
    (3, 4),
    (4, 5),
    (5, 1),
  ];

  // Stylized Northern Cross with the wings of Cygnus; not a sky chart.
  static const _cygnusStars = <Offset>[
    Offset(.50, .08),
    Offset(.48, .40),
    Offset(.46, .62),
    Offset(.43, .91),
    Offset(.24, .32),
    Offset(.07, .17),
    Offset(.72, .48),
    Offset(.93, .28),
    Offset(.84, .16),
  ];

  static const _cygnusLinks = <(int, int)>[
    (0, 1),
    (1, 2),
    (2, 3),
    (1, 4),
    (4, 5),
    (1, 6),
    (6, 7),
    (7, 8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final wide = size.width > size.height;
    final field = Rect.fromCenter(
      center: Offset(
        size.width * (wide ? .25 : .5),
        size.height * (wide ? .5 : .28),
      ),
      width: math.min(size.width * (wide ? .44 : .78), 560).toDouble(),
      height: math.min(size.height * (wide ? .78 : .35), 310).toDouble(),
    );
    final stars = isCygnus ? _cygnusStars : _lyraStars;
    final links = isCygnus ? _cygnusLinks : _lyraLinks;
    final points = stars
        .map(
          (star) => Offset(
            field.left + star.dx * field.width,
            field.top + star.dy * field.height,
          ),
        )
        .toList(growable: false);

    final scaledStars = starProgress * points.length;
    for (var i = 0; i < points.length; i++) {
      final opacity = (scaledStars - i).clamp(0.0, 1.0).toDouble();
      if (opacity == 0) continue;
      final point = points[i];
      canvas.drawCircle(
        point,
        i == 0 ? 15 : 11,
        Paint()
          ..color = const Color(0xFF8BD5FF).withValues(alpha: .22 * opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      canvas.drawCircle(
        point,
        (i == 0 ? 3.6 : 2.4) * opacity,
        Paint()..color = Colors.white.withValues(alpha: opacity),
      );
    }

    final scaledLines = lineProgress * links.length;
    final linePaint = Paint()
      ..color = const Color(0xCC8BD5FF)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < links.length; i++) {
      final progress = (scaledLines - i).clamp(0.0, 1.0).toDouble();
      if (progress == 0) continue;
      final (from, to) = links[i];
      canvas.drawLine(
        points[from],
        Offset.lerp(points[from], points[to], progress)!,
        linePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VersionConstellationPainter oldDelegate) =>
      isCygnus != oldDelegate.isCygnus ||
      starProgress != oldDelegate.starProgress ||
      lineProgress != oldDelegate.lineProgress;
}

class _FadeUp extends StatelessWidget {
  const _FadeUp({required this.progress, required this.child});

  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: progress,
    child: Transform.translate(
      offset: Offset(0, 12 * (1 - progress)),
      child: child,
    ),
  );
}
