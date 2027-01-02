import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'design_system/material_popup_menu.dart';

import 'design_system/iconography.dart';
import 'package:flutter_miuix/miuix.dart';

import '../core/app_controller.dart';
import '../core/appearance.dart';
import '../core/models.dart';
import '../core/player_layout.dart';
import 'cache_tasks.dart';
import 'cache_storage.dart';
import 'playlist_page.dart';
import 'playlist_reorder_grid.dart';
import 'player_bar.dart';
import 'playing_song_tile.dart';
import 'route_player_bar.dart';
import 'playback_notice.dart';
import 'capsule_toggle.dart';
import 'cover_art.dart';
import 'cover_flow.dart';
import 'library_browser.dart';
import 'track_actions.dart';
import 'batch_selection.dart';
import 'home_page.dart';
import 'empty_music_library.dart';
import 'search_page.dart';
import 'app_identity.dart';
import 'player_cover.dart';
import 'settings_page.dart';
import 'music_sources_panel.dart';
import 'music_space_card.dart';
import 'listening_report_page.dart';
import 'wide_card_ratio.dart';
import 'landscape_navigation_rail.dart';
import 'music_source_connection_page.dart';
import 'plugin_source_forms.dart';
import 'plugin_tools_page.dart';
import 'quick_start_wizard.dart';
import '../data/library_catalog.dart';
import 'design_system/adaptive_collapsing_chrome.dart';
import 'design_system/glass_surface.dart';
import 'design_system/ui_style_availability.dart';
import 'design_system/sync_progress_ring.dart';
import 'design_system/miuix_adaptive.dart';
import 'miuix/miuix_ambient_background.dart';
import 'miuix/miuix_dock_navigation.dart';

class SylphyShell extends StatefulWidget {
  const SylphyShell({super.key, required this.app});
  final SylphyApp app;
  @override
  State<SylphyShell> createState() => _SylphyShellState();
}

class _SylphyShellState extends State<SylphyShell> with WidgetsBindingObserver {
  int tab = 0;
  final BatchSelection _librarySelection = BatchSelection();
  final _pageBodyKey = GlobalKey();
  final _mainContentKey = GlobalKey();
  final _tabContentKey = GlobalKey();
  static const double _floatingPlayerInset = 12;
  final MiuixLayerBackdrop _dockBackdrop = MiuixLayerBackdrop();
  int libraryView = 0;
  bool get albumCoverFlow => app.appearance.albumCoverFlow;
  bool get playlistCoverFlow => app.appearance.playlistCoverFlow;
  bool playerCollapsed = false;
  late bool _defaultPlayerFab;
  bool? onboarding;
  bool descending = false;
  String sort = 'name';
  bool _songsByAdded = false;
  bool _addedDescending = true;
  bool get _usingAddedSort => libraryView == 0 && _songsByAdded;
  String get _librarySort => _usingAddedSort ? 'added' : sort;
  bool get _libraryDescending =>
      _usingAddedSort ? _addedDescending : descending;

  List<(String, String)> get _librarySortOptions => [
    ('name', '名称'),
    ('artist', '艺术家'),
    ('album', '专辑'),
    ('duration', '时长'),
    ('year', '年份'),
    if (libraryView == 0) ('added', '添加时间'),
  ];

  static const _artistLayoutOptions = [
    (ArtistLibraryLayout.list, '列表', Icons.view_list_rounded),
    (ArtistLibraryLayout.grid, '网格', Icons.grid_view_rounded),
    (ArtistLibraryLayout.compact, '紧凑网格', Icons.apps_rounded),
  ];

  void _saveLibraryView() {
    final preferences = LibraryViewPreferences(
      view: libraryView,
      sort: sort,
      descending: descending,
      songsByAdded: _songsByAdded,
      addedDescending: _addedDescending,
    );
    unawaited(_act(() => app.appearance.saveLibraryView(preferences)));
  }

  void _setLibraryView(int value, {bool resetToolbar = false}) {
    if (!app.appearance.libraryCategories.contains(value)) return;
    _librarySelection.clear();
    setState(() {
      libraryView = value;
      if (resetToolbar) _resetToolbar();
    });
    _saveLibraryView();
  }

  void _setLibrarySort(String value, {bool resetToolbar = false}) {
    _librarySelection.clear();
    setState(() {
      if (libraryView == 0) _songsByAdded = value == 'added';
      if (value != 'added') sort = value;
      if (resetToolbar) _resetToolbar();
    });
    _saveLibraryView();
  }

  void _reverseLibrarySort({bool resetToolbar = false}) {
    _librarySelection.clear();
    setState(() {
      if (_usingAddedSort) {
        _addedDescending = !_addedDescending;
      } else {
        descending = !descending;
      }
      if (resetToolbar) _resetToolbar();
    });
    _saveLibraryView();
  }

  void _setArtistLayout(ArtistLibraryLayout layout) {
    unawaited(_act(() => app.appearance.setArtistLibraryLayout(layout)));
  }

  final SylphyToolbarScrollTracker _toolbarScroll =
      SylphyToolbarScrollTracker();
  final ValueNotifier<LibraryCollapsedActions?> _libraryToolbarActions =
      ValueNotifier<LibraryCollapsedActions?>(null);
  late ToolbarFoldMode _toolbarFoldMode;
  bool _autoToolbarFolded = false;
  bool get _toolsCollapsed => switch (_toolbarFoldMode) {
    ToolbarFoldMode.always => true,
    ToolbarFoldMode.automatic => _autoToolbarFolded,
    ToolbarFoldMode.never => false,
  };
  bool? _queuedFold;
  int? _queuedFoldTab;
  static const labels = ['首页', '音乐库', '歌单', '我的'];
  static const icons = [
    Icons.home_outlined,
    Icons.library_music_outlined,
    Icons.queue_music_outlined,
    Icons.person_outline,
  ];
  SylphyApp get app => widget.app;

  bool _usesDockedPlayer(BuildContext context) {
    final sideNavigation =
        MediaQuery.sizeOf(context).width > 750 ||
        (Theme.of(context).platform == TargetPlatform.android &&
            MediaQuery.orientationOf(context) == Orientation.landscape);
    return sideNavigation &&
        app.appearance.miniPlayerBarStyle != MiniPlayerBarStyle.standard;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    app.addListener(_update);
    app.playbackTarget.viewState.addListener(_update);
    final preferences = app.appearance.libraryViewPreferences;
    libraryView = app.appearance.libraryCategories.contains(preferences.view)
        ? preferences.view
        : app.appearance.libraryCategories.first;
    sort = preferences.sort;
    descending = preferences.descending;
    _songsByAdded = preferences.songsByAdded;
    _addedDescending = preferences.addedDescending;
    playerCollapsed = _defaultPlayerFab = app.appearance.playerFab;
    _toolbarFoldMode = app.appearance.toolbarFoldMode;
    app.appearance.addListener(_appearanceChanged);
    unawaited(_loadWelcome());
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    app.diagnostics.record('app', 'lifecycle', details: {'state': state.name});
    if (state == AppLifecycleState.resumed) {
      unawaited(app.refreshIfStale());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    app.removeListener(_update);
    app.playbackTarget.viewState.removeListener(_update);
    app.appearance.removeListener(_appearanceChanged);
    _libraryToolbarActions.dispose();
    _librarySelection.dispose();
    _dockBackdrop.dispose();
    super.dispose();
  }

  void _appearanceChanged() {
    if (!app.appearance.libraryCategories.contains(libraryView)) {
      _librarySelection.clear();
      libraryView = app.appearance.libraryCategories.first;
      _saveLibraryView();
    }
    if (_defaultPlayerFab != app.appearance.playerFab) {
      playerCollapsed = _defaultPlayerFab = app.appearance.playerFab;
    }
    if (_toolbarFoldMode != app.appearance.toolbarFoldMode) {
      _toolbarFoldMode = app.appearance.toolbarFoldMode;
      _resetToolbar();
    }
    _update();
  }

  void _update() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _act(Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), duration: const Duration(seconds: 6)),
        );
      }
    }
  }

  Future<void> _loadWelcome() async {
    final done = await app.db.setting('ui_onboarded') == 'true';
    final firstRun = !done && app.sources.isEmpty;
    // Existing users, including imported preferences, keep their own style.
    if (firstRun && UiStyleAvailability.miuixAvailable &&
        await app.db.setting('ui_style') == null) {
      await app.appearance.setUiStyle(UiStyle.miuix);
    }
    if (mounted) setState(() => onboarding = firstRun);
  }

  Future<void> _finishWelcome() async {
    await _act(() async {
      await app.db.setSetting('ui_onboarded', 'true');
      if (mounted) setState(() => onboarding = false);
    });
  }

  void _open(String title, Widget Function() page, {bool showPlayer = true}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AnimatedBuilder(
          animation: Listenable.merge([
            app,
            app.appearance,
            if (showPlayer) app.playbackTarget.viewState,
          ]),
          builder: (context, _) => Scaffold(
            appBar: sylphyGradientAppBar(title: Text(title)),
            extendBody: showPlayer,
            body: SafeArea(top: false, bottom: !showPlayer, child: page()),
            bottomNavigationBar: showPlayer ? RoutePlayerBar(app: app) : null,
          ),
        ),
      ),
    );
  }

  void _library([int view = 0]) {
    _librarySelection.clear();
    setState(() {
      tab = 1;
      _resetToolbar();
      libraryView = app.appearance.libraryCategories.contains(view)
          ? view
          : app.appearance.libraryCategories.first;
    });
    _saveLibraryView();
  }

  void _favorites() {
    final favorite = app.playlists
        .where((p) => p.id == 'favorites')
        .firstOrNull;
    if (favorite != null) _playlistDetails(favorite);
  }

  void _downloads() => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => CacheTasksPage(app: app)),
  );

  void _openSearch() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchPage(app: app, onAction: _trackAction),
      ),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SettingsPage(app: app, onSources: _openSources),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app.desktopPreferences,
      builder: (context, _) => PlaybackNotice(
        playback: app.playbackTarget.viewState,
        readError: () => app.playbackTarget.error,
        child: _buildContent(context),
      ),
    );
  }

  void _resetToolbar() {
    _autoToolbarFolded = false;
    _queuedFold = null;
    _toolbarScroll.reset();
  }

  // Scroll notifications arrive during layout; delay UI changes until the
  // next frame so a gesture cannot call setState during build.
  bool _onToolScroll(ScrollNotification notification) {
    if (_toolbarFoldMode != ToolbarFoldMode.automatic ||
        (tab != 1 && tab != 2) ||
        notification.depth != 0 ||
        notification.metrics.axis != Axis.vertical) {
      return false;
    }
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _toolbarScroll.reset();
    }
    if (notification is! ScrollUpdateNotification) return false;

    final offset = notification.metrics.pixels;
    final delta = notification.scrollDelta ?? 0;
    if (offset <= 12 ? delta >= 0 : notification.dragDetails == null) {
      return false;
    }
    final next = _toolbarScroll.observe(
      folded: _queuedFold ?? _autoToolbarFolded,
      scrollOffset: offset,
      scrollDelta: delta,
    );
    if (next != null) _queueToolFold(next);
    return false;
  }

  void _queueToolFold(bool next) {
    if (_queuedFoldTab == null && next == _autoToolbarFolded) return;
    _queuedFold = next;
    if (_queuedFoldTab != null) return;
    _queuedFoldTab = tab;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _queuedFold;
      final targetTab = _queuedFoldTab;
      _queuedFold = null;
      _queuedFoldTab = null;
      if (mounted &&
          _toolbarFoldMode == ToolbarFoldMode.automatic &&
          targetTab == tab &&
          target != null &&
          target != _autoToolbarFolded) {
        setState(() => _autoToolbarFolded = target);
      }
    });
  }

  bool get _showSourceActions =>
      tab == 0 &&
      app.sources.isEmpty &&
      app.playbackTarget.current == null;

  Widget _emptyHome(double dockReserve) => EmptyMusicLibrary(
    footer: HomePluginContent(app: app),
    busy: app.busy,
    bottomInset: dockReserve,
    onConnect: () => _addSource(),
    onFiles: () => _act(app.importLocalFiles),
    onFolder: () => _act(app.importLocalFolder),
  );

  Widget _scrollAwarePage(double dockReserve, bool compactLayout) {
    if (_showSourceActions) return _emptyHome(dockReserve);
    final pageTab = tab;
    final page = _page(
      dockReserve,
      toolbarFolded: compactLayout && _toolsCollapsed,
      drawBehindHeader: compactLayout,
    );
    if (pageTab != 1 && pageTab != 2) return page;
    return NotificationListener<ScrollNotification>(
      onNotification: compactLayout
          ? (notification) => tab == pageTab && _onToolScroll(notification)
          : null,
      child: page,
    );
  }

  double _navigationBarHeight(BuildContext context) {
    // NavigationBar.height excludes the bottom system inset. Keep icons and
    // labels comfortable while adapting to accessibility text scaling.
    final labelHeight = MediaQuery.textScalerOf(context).scale(12);
    final extra = ((labelHeight - 12) * 2).clamp(0.0, 32.0).toDouble();
    final shortScreen = MediaQuery.sizeOf(context).height < 600;
    // Same compact baseline as the Miuix dock; preserve extra space for
    // accessibility text sizes and let NavigationBar own the system inset.
    return (64.0 + extra - (shortScreen ? 4.0 : 0.0))
        .clamp(60.0, 96.0)
        .toDouble();
  }

  Widget _buildContent(BuildContext context) {
    if (onboarding == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (onboarding!) return _welcome();
    // Do not waste vertical space on a second header in Android landscape.
    // Desktop and portrait layouts retain their existing app bars.
    final androidLandscape =
        Theme.of(context).platform == TargetPlatform.android &&
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final wide = androidLandscape || MediaQuery.sizeOf(context).width > 750;
    // Only the visual chrome changes. The existing tab/page/action/queue tree
    // remains intact in both modes, as in the original Sylphy layout.
    final miuixPortrait =
        !wide &&
        UiStyleAvailability.effective(app.appearance.uiStyle) == UiStyle.miuix;
    final glassEnabled = UiStyleAvailability.miuixAvailable &&
        app.appearance.miuixLiquidGlass &&
        !MediaQuery.highContrastOf(context);
    final glassBackdrop = glassEnabled ? _dockBackdrop : null;
    final extendNavigation = miuixPortrait || (!wide && glassEnabled);
    final dockReserve = miuixPortrait
        ? MiuixDockNavigation.reserveHeight(context)
        : extendNavigation
        ? _navigationBarHeight(context) + MediaQuery.viewPaddingOf(context).bottom
        : 0.0;
    final dockPlayer = _usesDockedPlayer(context);
    final playerAnimation = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 260);
    final tabPage = _TabPageSlide(
      tab: tab,
      reduceMotion: MediaQuery.disableAnimationsOf(context),
      retainedTab: libraryView == 3 ? 1 : null,
      child: _scrollAwarePage(dockReserve, !wide),
    );
    // Capture content only. Mini player, FAB, header and dock sample the
    // same backdrop from outside this subtree to avoid feedback.
    final retainedPage = KeyedSubtree(key: _tabContentKey, child: tabPage);
    final content = glassBackdrop == null
        ? retainedPage
        : MiuixLayerBackdropCapture(
            backdrop: glassBackdrop,
            // Include the page base in the snapshot, not transparent holes
            // between album covers or rows. Glass remains outside capture.
            child: MiuixAmbientBackground(
              appearance: app.appearance,
              enabled: miuixPortrait,
              child: retainedPage,
            ),
          );
    final main = Column(
      key: _mainContentKey,
      children: [
        Expanded(
          // Navigation width does not force the user's normal floating bar
          // into the dedicated PC footer.
          child: dockPlayer
              ? content
              : Stack(
                  children: [
                    Positioned.fill(child: content),
                    Positioned(
                      left: _floatingPlayerInset,
                      right: _floatingPlayerInset,
                      bottom: dockReserve + 8,
                      child: IgnorePointer(
                        ignoring: playerCollapsed,
                        child: AnimatedSlide(
                          offset: playerCollapsed
                              ? const Offset(0, 1.4)
                              : Offset.zero,
                          duration: playerAnimation,
                          curve: Curves.easeOutCubic,
                          child: AnimatedOpacity(
                            opacity: playerCollapsed ? 0 : 1,
                            duration: playerAnimation,
                            curve: Curves.easeOutCubic,
                            child: SafeArea(
                              top: false,
                              bottom: !extendNavigation,
                              child: _playerBar(backdrop: glassBackdrop),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
    final solidBackground = app.appearance.solidBackground;
    final customBackground =
        app.appearance.backgroundFile != null && !solidBackground;
    final scheme = Theme.of(context).colorScheme;
    final railDestinations = List.generate(
      labels.length,
      (i) => NavigationRailDestination(
        icon: SylphyIcon(icons[i]),
        label: Text(labels[i]),
      ),
    );
    void selectDestination(int value) {
      if (value != 1) {
        _librarySelection.clear();
        _libraryToolbarActions.value = null;
      }
      setState(() {
        tab = value;
        _resetToolbar();
      });
    }

    final foldedHeader = !wide && _toolsCollapsed && (tab == 1 || tab == 2);
    // Only compact app bars extend over scrolling content and paint the
    // progressive header blur. Keep the existing standard outline on wide
    // layouts, but do not change their independent glass rendering.
    final reuseHeaderBackdrop =
        !wide ||
        SylphyIconScope.materialOf(context) == UiSurfaceMaterial.standard;
    return MiuixAmbientBackground(
      appearance: app.appearance,
      enabled: miuixPortrait,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        // Make the content visible through the pill's transparent margins.
        // The same SylphyShell still owns every tab and playback action.
        extendBody: extendNavigation,
        extendBodyBehindAppBar: !wide,
        appBar: androidLandscape
            ? null
            : AppBar(
                forceMaterialTransparency: !wide,
                backgroundColor: !wide || solidBackground
                    ? Colors.transparent
                    : customBackground
                    ? scheme.surface.withValues(alpha: .90)
                    : null,
                surfaceTintColor: !wide || solidBackground
                    ? Colors.transparent
                    : null,
                flexibleSpace: !wide || (!solidBackground && !customBackground)
                    ? SylphyGradientHeader(solidBackground: solidBackground, contentBehind: !wide)
                    : null,
                title: _headerTitle(showCount: foldedHeader),
                actionsPadding: const EdgeInsetsDirectional.only(end: 16),
                actions: [
                  PluginNavigationMenu(service:app.plugins),
                  SylphyHeaderActionCapsule(
                    onSearch: _openSearch,
                    onSettings: _openSettings,
                    backdrop: glassBackdrop,
                    reuseHeaderBackdrop: reuseHeaderBackdrop,
                  ),
                  SylphyFoldedHeaderSlot(
                    visible: foldedHeader,
                    child: tab == 1
                        ? ValueListenableBuilder<LibraryCollapsedActions?>(
                            valueListenable: _libraryToolbarActions,
                            builder: (context, actions, _) =>
                                SylphyFoldedMoreMenu(
                                  tooltip: '音乐库更多操作',
                                  backdrop: glassBackdrop,
                                  reuseHeaderBackdrop: reuseHeaderBackdrop,
                                  items: _libraryMenuItems(actions),
                                ),
                          )
                        : SylphyFoldedMoreMenu(
                            tooltip: '歌单更多操作',
                            backdrop: glassBackdrop,
                            reuseHeaderBackdrop: reuseHeaderBackdrop,
                            items: _playlistMenuItems(),
                          ),
                  ),
                ],
              ),
        // Scaffold changes its body wrapper when extendBody changes.
        body: KeyedSubtree(
          key: _pageBodyKey,
          child: wide
              ? SafeArea(
                  // With no AppBar, reserve only the real system cutout/status
                  // insets. The background still paints behind the status bar.
                  top: androidLandscape,
                  left: androidLandscape,
                  right: androidLandscape,
                  bottom: false,
                  child: Row(
                    children: [
                      if (androidLandscape)
                        LandscapeNavigationRail(
                          showSyncProgress: app.busy && tab != 1,
                          backgroundColor: solidBackground
                              ? Colors.transparent
                              : null,
                          selectedIndex: tab,
                          onDestinationSelected: selectDestination,
                          destinations: railDestinations,
                          onSearch: _openSearch,
                          onSettings: _openSettings,
                        )
                      else
                        NavigationRail(
                          extended: MediaQuery.sizeOf(context).width > 1050,
                          minExtendedWidth: 208,
                          minWidth: 72,
                          backgroundColor: solidBackground
                              ? Colors.transparent
                              : null,
                          selectedIndex: tab,
                          onDestinationSelected: selectDestination,
                          destinations: railDestinations,
                        ),
                      const VerticalDivider(width: 1),
                      Expanded(child: main),
                    ],
                  ),
                )
              : main,
        ),
        floatingActionButton: playerCollapsed && !_showSourceActions
            ? _collapsedPlayerFab(backdrop: glassBackdrop)
            : null,
        bottomNavigationBar: wide
            ? (dockPlayer && !playerCollapsed ? _desktopPlayerBar() : null)
            : miuixPortrait
            ? MiuixDockNavigation(
                selectedIndex: tab,
                labels: labels,
                icons: icons,
                backdrop: glassBackdrop,
                plainGlass: app.appearance.glass,
                fullWidthInset:
                    app.appearance.miuixDockWidth == MiuixDockWidth.long
                    ? _floatingPlayerInset
                    : null,
                onSelected: selectDestination,
              )
            : Stack(
                clipBehavior: Clip.none,
                children: [
                  SylphyGlassSurface(
                    enabled: glassEnabled,
                    backdrop: glassBackdrop,
                    radius: 0,
                    panel: true,
                    color: scheme.surface,
                    child: NavigationBar(
                      elevation: 0,
                      backgroundColor: glassEnabled
                          ? Colors.transparent
                          : scheme.surface.withValues(
                              alpha: customBackground ? .94 : 1,
                            ),
                      surfaceTintColor: Colors.transparent,
                      height: _navigationBarHeight(context),
                      maintainBottomViewPadding: true,
                      selectedIndex: tab,
                      onDestinationSelected: selectDestination,
                      destinations: List.generate(
                        labels.length,
                        (i) => NavigationDestination(
                          icon: SylphyIcon(icons[i]),
                          label: labels[i],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: scheme.outlineVariant.withValues(alpha: .35),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _libraryFilterBar() => ListenableBuilder(
    listenable: _librarySelection,
    builder: (context, _) => Align(
      key: const ValueKey('library-filter-bar'),
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Row(
          children: [
            Expanded(
              child: CapsuleToggle<int>(
                keyPrefix: 'library-filter',
                selected: libraryView,
                onChanged: _setLibraryView,
                options: [
                  for (final category in app.appearance.libraryCategories)
                    CapsuleOption(
                      value: category,
                      label: Appearance.libraryCategoryNames[category],
                      icon: Appearance.libraryCategoryIcons[category],
                    ),
                ],
              ),
            ),
            if (_librarySelection.active)
              IconButton(
                key: const ValueKey('library-batch-more'),
                tooltip: '多选的更多操作',
                icon: const SylphyIcon(Icons.more_vert),
                onPressed: _librarySelection.count == 0
                    ? null
                    : () => unawaited(_libraryBatchActions()),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _sortControls() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (libraryView == 1 && !_librarySelection.active)
        SizedBox.square(
          dimension: 48,
          child: IconButton(
            key: const ValueKey('album-cover-flow-toggle'),
            tooltip: albumCoverFlow ? '切换到列表' : '切换到 Cover Flow',
            isSelected: albumCoverFlow,
            onPressed: () =>
                _act(() => app.appearance.toggleCoverFlow(playlist: false)),
            icon: const SylphyIcon(Icons.view_carousel_outlined),
            selectedIcon: const SylphyIcon(Icons.view_list_rounded),
          ),
        ),
      if (libraryView == 2 && !_librarySelection.active)
        SizedBox.square(
          dimension: 48,
          child: SylphyPopupMenuButton<ArtistLibraryLayout>(
            key: const ValueKey('library-artist-layout'),
            tooltip: '艺术家布局',
            icon: SylphyIcon(
              _artistLayoutOptions
                  .firstWhere(
                    (entry) => entry.$1 == app.appearance.artistLibraryLayout,
                  )
                  .$3,
            ),
            onSelected: _setArtistLayout,
            itemBuilder: (_) => [
              for (final (layout, label, _) in _artistLayoutOptions)
                CheckedPopupMenuItem(
                  value: layout,
                  checked: app.appearance.artistLibraryLayout == layout,
                  child: Text(label),
                ),
            ],
          ),
        ),
      SizedBox.square(
        dimension: 48,
        child: SylphyPopupMenuButton<String>(
          tooltip: '排序',
          icon: const SylphyIcon(Icons.sort),
          onSelected: (v) => _setLibrarySort(v),
          itemBuilder: (_) => [
            for (final (value, label) in _librarySortOptions)
              CheckedPopupMenuItem(
                value: value,
                checked: _librarySort == value,
                child: Text(label),
              ),
          ],
        ),
      ),
      SizedBox.square(
        dimension: 48,
        child: IconButton(
          tooltip: '升序 / 降序',
          onPressed: _reverseLibrarySort,
          icon: SylphyIcon(
            _libraryDescending ? Icons.arrow_downward : Icons.arrow_upward,
          ),
        ),
      ),
    ],
  );

  Widget _headerTitle({required bool showCount}) {
    final title = tab == 0 ? appDisplayName() : labels[tab];
    final style = TextStyle(
      fontWeight: SylphyMiuixStyle.enabled(context)
          ? FontWeight.w700
          : FontWeight.w600,
    );
    final titleOnly = Text(title, style: style);
    // The expanded library toolbar already has a dedicated count position.
    if (app.busy && (tab != 1 || showCount)) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              title,
              style: style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          const SyncProgressRing(),
        ],
      );
    }
    if (!showCount) return titleOnly;

    final theme = Theme.of(context);
    final countColor = SylphyMiuixStyle.enabled(context)
        ? MiuixTheme.of(context).colors.onSurfaceVariantSummary
        : theme.colorScheme.onSurfaceVariant;
    Widget withCount(String summary) => Text.rich(
      TextSpan(
        text: title,
        children: [
          TextSpan(
            text: '\u00a0\u00a0$summary',
            style: theme.textTheme.labelLarge?.copyWith(color: countColor),
          ),
        ],
      ),
      style: style,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    if (tab == 2) return withCount('${app.playlists.length} 个歌单');

    return ValueListenableBuilder<LibraryCollapsedActions?>(
      valueListenable: _libraryToolbarActions,
      builder: (context, actions, _) {
        if (actions == null) return titleOnly;
        return withCount(
          actions.batchActive
              ? '已选 ${actions.selectionCount} ${actions.countUnit}'
              : '${actions.total ?? '—'} ${actions.countUnit}',
        );
      },
    );
  }

  List<Widget> _libraryMenuItems(LibraryCollapsedActions? actions) {
    if (actions == null) {
      return [const MenuItemButton(onPressed: null, child: Text('正在加载…'))];
    }
    final batchActive = actions.batchActive;
    return [
      if (batchActive) ...[
        MenuItemButton(
          leadingIcon: const SylphyIcon(Icons.close_rounded),
          onPressed: actions.exitSelection,
          child: const Text('退出多选'),
        ),
        MenuItemButton(
          leadingIcon: const SylphyIcon(Icons.select_all_rounded),
          onPressed: actions.toggleSelectAll,
          child: Text(actions.allSelected ? '取消全选' : '全选'),
        ),
        MenuItemButton(
          leadingIcon: const SylphyIcon(Icons.more_horiz_rounded),
          onPressed: actions.selectionCount == 0
              ? null
              : () => unawaited(_libraryBatchActions()),
          child: const Text('多选操作'),
        ),
        const Divider(height: 1),
      ] else ...[
        MenuItemButton(
          leadingIcon: const SylphyIcon(Icons.play_circle_rounded),
          onPressed: actions.playAll,
          child: const Text('播放全部'),
        ),
        if (libraryView == 0)
          MenuItemButton(
            leadingIcon: const SylphyIcon(Icons.gps_fixed_rounded),
            onPressed: actions.locateCurrent,
            child: const Text('定位当前播放歌曲'),
          ),
        const Divider(height: 1),
      ],
      SubmenuButton(
        animated: !MediaQuery.disableAnimationsOf(context),
        leadingIcon: const SylphyIcon(Icons.library_music_rounded),
        menuChildren: [
          for (final category in app.appearance.libraryCategories)
            MenuItemButton(
              leadingIcon: SylphyIcon(Appearance.libraryCategoryIcons[category]),
              trailingIcon: category == libraryView
                  ? const SylphyIcon(Icons.check_rounded)
                  : null,
              onPressed: () =>
                  _setLibraryView(category, resetToolbar: true),
              child: Text(Appearance.libraryCategoryNames[category]),
            ),
        ],
        child: const Text('分类'),
      ),
      SubmenuButton(
        animated: !MediaQuery.disableAnimationsOf(context),
        leadingIcon: const SylphyIcon(Icons.sort_rounded),
        menuChildren: [
          for (final (value, label) in _librarySortOptions)
            MenuItemButton(
              trailingIcon: _librarySort == value
                  ? const SylphyIcon(Icons.check_rounded)
                  : null,
              onPressed: () => _setLibrarySort(value, resetToolbar: true),
              child: Text(label),
            ),
        ],
        child: const Text('排序'),
      ),
      MenuItemButton(
        leadingIcon: SylphyIcon(
          _libraryDescending
              ? Icons.arrow_downward_rounded
              : Icons.arrow_upward_rounded,
        ),
        onPressed: () => _reverseLibrarySort(resetToolbar: true),
        child: Text(_libraryDescending ? '改为升序' : '改为降序'),
      ),
      if (libraryView == 2 && !batchActive)
        SubmenuButton(
          animated: !MediaQuery.disableAnimationsOf(context),
          leadingIcon: const SylphyIcon(Icons.grid_view_rounded),
          menuChildren: [
            for (final (layout, label, icon) in _artistLayoutOptions)
              MenuItemButton(
                leadingIcon: SylphyIcon(icon),
                trailingIcon: app.appearance.artistLibraryLayout == layout
                    ? const SylphyIcon(Icons.check_rounded)
                    : null,
                onPressed: () => _setArtistLayout(layout),
                child: Text(label),
              ),
          ],
          child: const Text('艺术家布局'),
        ),
      if (libraryView == 1 && !batchActive)
        MenuItemButton(
          leadingIcon: const SylphyIcon(Icons.view_carousel_rounded),
          onPressed: () {
            setState(_resetToolbar);
            unawaited(
              _act(() => app.appearance.toggleCoverFlow(playlist: false)),
            );
          },
          child: Text(albumCoverFlow ? '切换到列表' : '切换到 Cover Flow'),
        ),
    ];
  }

  void _updateLibraryToolbarActions(LibraryCollapsedActions actions) {
    if (tab == 1) _libraryToolbarActions.value = actions;
  }

  Widget _page(
    double dockReserve, {
    required bool toolbarFolded,
    required bool drawBehindHeader,
  }) {
    switch (tab) {
      case 0:
        return HomePage(
          app: app,
          emptyHome: _emptyHome(dockReserve),
          drawBehindHeader: drawBehindHeader,
          bottomOverlayPadding: dockReserve,
          onLibrary: _library,
          onSources: () => _openSources(),
          onAction: _trackAction,
        );
      case 1:
        return ListenableBuilder(
          listenable: _librarySelection,
          builder: (context, _) => LibraryBrowser(
            app: app,
            query: CatalogQuery(
              view: libraryView,
              sort: _librarySort,
              descending: _libraryDescending,
            ),
            onAction: _trackAction,
            onOpenSources: _openSources,
            batchSelection: _librarySelection,
            drawBehindHeader: drawBehindHeader,
            bottomOverlayPadding: dockReserve,
            bottomPadding: libraryView == 3
                ? (_usesDockedPlayer(context) ||
                          playerCollapsed ||
                          app.playbackTarget.current == null
                      ? 12
                      : 96)
                : null,
            coverFlow:
                libraryView == 1 && albumCoverFlow && !_librarySelection.active,
            artistLayout: app.appearance.artistLibraryLayout,
            viewControls: _libraryFilterBar(),
            songActions: _sortControls(),
            compactToolbar: toolbarFolded,
            showSyncProgress: app.busy,
            onToolbarActionsChanged: _updateLibraryToolbarActions,
          ),
        );
      case 2:
        return Builder(
          builder: (context) {
            final headerPadding = drawBehindHeader
                ? MediaQuery.paddingOf(context).top
                : 0.0;
            final gridBehindHeader =
                toolbarFolded && !playlistCoverFlow && app.playlists.isNotEmpty;
            return Padding(
              padding: EdgeInsets.only(
                top: gridBehindHeader ? 0 : headerPadding,
              ),
              child: _playlists(
                dockReserve,
                toolbarFolded: toolbarFolded,
                topOverlayPadding: gridBehindHeader ? headerPadding : 0,
              ),
            );
          },
        );
      default:
        return Builder(
          builder: (context) {
            final headerPadding = drawBehindHeader
                ? MediaQuery.paddingOf(context).top
                : 0.0;
            return MediaQuery.removePadding(
              context: context,
              removeTop: drawBehindHeader,
              child: _personal(dockReserve, headerPadding: headerPadding),
            );
          },
        );
    }
  }

  Widget _welcome() => QuickStartWizard(
    app: app,
    onConnect: (kind) => _addSource(initialKind: kind),
    onImportFiles: () => _act(app.importLocalFiles),
    onImportFolder: () => _act(app.importLocalFolder),
    onFinish: _finishWelcome,
  );

  Widget _personalShortcut(IconData icon, String title, VoidCallback onTap) {
    final scheme = Theme.of(context).colorScheme;
    final compact = useWideCardRatio(
      context,
      app.desktopPreferences.compactPageCards,
    );
    final radius = SylphyMiuixStyle.enabled(context) ? 24.0 : 20.0;
    return SylphyAdaptiveCard(
      cornerRadius: radius,
      materialFilled: true,
      child: SylphyAdaptivePressable(
        onTap: onTap,
        cornerRadius: radius,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 18,
            vertical: compact ? 12.0 : 16.0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SylphyAdaptiveQuickIcon(
                icon: icon,
                compact: compact,
                materialIcon: Container(
                  width: compact ? 34 : 42,
                  height: compact ? 34 : 42,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: SylphyIcon(
                      icon,
                      highlighted: true,
                      size: compact ? 20 : 23,
                    ),
                  ),
                ),
              ),
              SizedBox(height: compact ? 6 : 12),
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _personalHeading(String title) => Padding(
    padding: useWideCardRatio(context, app.desktopPreferences.compactPageCards)
        ? const EdgeInsets.fromLTRB(4, 14, 4, 8)
        : const EdgeInsets.fromLTRB(4, 24, 4, 12),
    child: Text(
      title,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w600),
    ),
  );

  Widget _personal(double dockReserve, {required double headerPadding}) {
    final compact = useWideCardRatio(
      context,
      app.desktopPreferences.compactPageCards,
    );
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            16 + headerPadding,
            16,
            (_usesDockedPlayer(context) || playerCollapsed ? 32 : 116) +
                dockReserve,
          ),
          children: [
            MusicSpaceCard(
              preferredName: app.userProfile.preferredName,
              compact: compact,
              sources: app.sources,
              playlistCount: app.playlists.length,
              onTap: () => _openSources(),
            ),
            _personalHeading('我的音乐'),
            LayoutBuilder(
              builder: (context, size) {
                final dense = compact && size.maxWidth >= 620;
                final columns = dense
                    ? 4
                    : size.maxWidth >= 760
                    ? 4
                    : 2;
                final textScale =
                    MediaQuery.textScalerOf(context).scale(14) / 14;
                return GridView.count(
                  // The outer list reserves room for the floating dock.
                  padding: dockReserve > 0 ? EdgeInsets.zero : null,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: columns,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: dense
                      ? 92.0 + (textScale - 1).clamp(0.0, 3.0).toDouble() * 64
                      : null,
                  childAspectRatio:
                      size.maxWidth /
                      columns /
                      ((SylphyMiuixStyle.enabled(context) ? 126 : 118) +
                          (textScale - 1).clamp(0.0, 3.0) * 65),
                  children: [
                    _personalShortcut(
                      Icons.history_rounded,
                      '最近播放',
                      () => _open('最近播放', () => ListeningHistoryPage(app: app)),
                    ),
                    _personalShortcut(
                      Icons.favorite_outline,
                      '我的收藏',
                      _favorites,
                    ),
                    _personalShortcut(
                      Icons.library_music_outlined,
                      '全部音乐',
                      () => _library(0),
                    ),
                    _personalShortcut(
                      Icons.download_outlined,
                      '本地下载',
                      _downloads,
                    ),
                  ],
                );
              },
            ),
            _personalHeading('音乐管理'),
            SylphyAdaptiveCard(
              cornerRadius: SylphyMiuixStyle.enabled(context) ? 24 : 20,
              materialFilled: true,
              child: Column(
                children: [
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 6,
                    ),
                    leading: const SylphyIcon(Icons.insights_rounded, highlighted: true),
                    title: const Text('听歌报告'),
                    trailing: const SylphyIcon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ListeningReportPage(app: app),
                      ),
                    ),
                  ),
                  const Divider(height: 1, indent: 62, endIndent: 18),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 6,
                    ),
                    leading: const SylphyIcon(Icons.storage_outlined, highlighted: true),
                    title: const Text('缓存与存储'),
                    trailing: const SylphyIcon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CacheStoragePage(app: app),
                      ),
                    ),
                  ),
                  const Divider(height: 1, indent: 62, endIndent: 18),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 6,
                    ),
                    leading: const SylphyIcon(Icons.block_outlined, highlighted: true),
                    title: const Text('歌曲黑名单'),
                    trailing: const SylphyIcon(Icons.chevron_right),
                    onTap: _showBlacklist,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tracks(
    List<Track> tracks, {
    bool showPlayAll = true,
    Future<void> Function(int)? onRemove,
    bool favorites = false,
    List<String>? entryIds,
    BatchSelection? batchSelection,
    double? itemExtent,
  }) {
    if (tracks.isEmpty) {
      return const Center(
        child: Text('暂无音乐。可以先添加 Emby、Navidrome 或 WebDAV 来源。'),
      );
    }
    return ListView.builder(
      itemExtent: itemExtent,
      itemCount: tracks.length + (showPlayAll ? 1 : 0),
      itemBuilder: (ctx, i) {
        if (showPlayAll && i == 0) {
          return ListTile(
            leading: IconButton(
              tooltip: '播放全部',
              icon: const SylphyIcon(Icons.play_circle),
              onPressed: () => _act(
                () => app.playbackTarget.setQueue(tracks.map((t) => t.ref).toList()),
              ),
            ),
            title: Text('${tracks.length}'),
          );
        }
        final track = tracks[i - (showPlayAll ? 1 : 0)];
        final entryKey = entryIds == null
            ? track.ref.key
            : entryIds[i - (showPlayAll ? 1 : 0)];
        final selecting = batchSelection?.active == true;
        return PlayingSongTile(
          app: app,
          track: track,
          title: track.title,
          subtitle:
              '${track.artist} · ${track.album} · ${_sourceName(track.ref.sourceId)}',
          selectedInBatch: selecting && batchSelection!.contains(entryKey),
          onLongPress: batchSelection == null
              ? null
              : () => batchSelection.begin(entryKey),
          onTap: selecting
              ? () => batchSelection!.toggle(entryKey)
              : () => _act(
                  () => app.playbackTarget.setQueue(
                    tracks.map((t) => t.ref).toList(),
                    start: i - (showPlayAll ? 1 : 0),
                  ),
                ),
          trailing: selecting
              ? SizedBox.square(
                  dimension: 48,
                  child: Checkbox(
                    value: batchSelection!.contains(entryKey),
                    onChanged: (_) => batchSelection.toggle(entryKey),
                  ),
                )
              : SylphyPopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'multi_select' && batchSelection != null) {
                      batchSelection.begin(entryKey);
                    } else if (v == 'remove_entry' && onRemove != null) {
                      unawaited(
                        _act(() => onRemove(i - (showPlayAll ? 1 : 0))),
                      );
                    } else {
                      unawaited(_trackAction(v, track));
                    }
                  },
                  itemBuilder: (ctx) => [
                    if (batchSelection != null)
                      const PopupMenuItem(
                        value: 'multi_select',
                        child: Text('多选'),
                      ),
                    PopupMenuItem(value: 'favorite', child: Text('收藏 / 取消收藏')),
                    const PopupMenuItem(
                      value: 'playlist',
                      child: Text('添加到歌单'),
                    ),
                    const PopupMenuItem(value: 'next', child: Text('下一首播放')),
                    const PopupMenuItem(
                      value: 'enqueue',
                      child: Text('添加到播放队列'),
                    ),
                    const PopupMenuItem(value: 'cache', child: Text('缓存整首歌曲')),
                    if (onRemove != null)
                      PopupMenuItem(
                        value: 'remove_entry',
                        child: Text(favorites ? '从收藏移除' : '从此歌单移除'),
                      ),
                    PopupMenuItem(
                      value: 'block',
                      child: Text(
                        app.blacklist.contains(track.ref.key)
                            ? '取消屏蔽'
                            : '加入黑名单',
                      ),
                    ),
                     ...pluginTrackMenuItems(app),
                  ],
                ),
        );
      },
    );
  }

  String _sourceName(String sourceId) {
    for (final s in app.sources) {
      if (s.id == sourceId) return s.name;
    }
    return sourceId;
  }

  Future<void> _trackAction(String action, Track track) =>
      _act(() => performTrackAction(context, app, action, track));

  Future<void> _libraryBatchActions() async {
    final selection = _librarySelection;
    final query = CatalogQuery(
      view: libraryView,
      sort: _librarySort,
      descending: _libraryDescending,
    );
    final all = selection.all;
    final chosen = selection.selectedKeys;
    final excluded = selection.excludedKeys;
    final count = selection.count;
    final success = await showBatchTrackActions(
      context,
      app,
      count: count,
      countUnit: query.countUnit,
      resolve: () async {
        if (query.view == 0) {
          final refs = await app.catalog.queue(query.songs);
          return [
            for (final ref in refs)
              if (all ? !excluded.contains(ref.key) : chosen.contains(ref.key))
                ref,
          ];
        }
        final kind = query.groupType;
        if (all) {
          final refs = await app.catalog.queue(query.songs);
          final omitted = <String>{};
          for (final key in excluded) {
            final group = await app.catalog.queue(query.songsIn(kind, key));
            omitted.addAll(group.map((ref) => ref.key));
          }
          return [
            for (final ref in refs)
              if (!omitted.contains(ref.key)) ref,
          ];
        }
        final seen = <String>{};
        final refs = <TrackRef>[];
        for (final key in chosen) {
          final group = await app.catalog.queue(query.songsIn(kind, key));
          for (final ref in group) {
            if (seen.add(ref.key)) refs.add(ref);
          }
        }
        return refs;
      },
    );
    if (success) selection.clear();
  }

  List<Widget> _newPlaylistMenuItems() => [
    MenuItemButton(
      leadingIcon: const SylphyIcon(Icons.add_rounded),
      onPressed: _newPlaylist,
      child: const Text('创建歌单'),
    ),
    MenuItemButton(
      leadingIcon: const SylphyIcon(Icons.file_open_outlined),
      onPressed: _importPlaylist,
      child: const Text('导入歌单（JSON）'),
    ),
  ];

  List<Widget> _playlistMenuItems() => [
    SubmenuButton(
      animated: !MediaQuery.disableAnimationsOf(context),
      leadingIcon: const SylphyIcon(Icons.add_rounded),
      menuChildren: _newPlaylistMenuItems(),
      child: const Text('新建歌单'),
    ),
    MenuItemButton(
      leadingIcon: SylphyIcon(
        playlistCoverFlow
            ? Icons.grid_view_rounded
            : Icons.view_carousel_rounded,
      ),
      onPressed: () {
        setState(_resetToolbar);
        unawaited(_act(() => app.appearance.toggleCoverFlow(playlist: true)));
      },
      child: Text(playlistCoverFlow ? '切换到歌单网格' : '切换到 Cover Flow'),
    ),
    MenuItemButton(
      leadingIcon: const SylphyIcon(Icons.cloud_sync_rounded),
      onPressed: app.busy
          ? null
          : () => unawaited(
              _act(() async {
                await app.cloud.syncAll();
                await app.reload(domains: {RefreshDomain.playlists});
              }),
            ),
      child: const Text('同步云歌单'),
    ),
  ];

  Widget _playlists(
    double dockReserve, {
    required bool toolbarFolded,
    required double topOverlayPadding,
  }) => Column(
    children: [
      SylphyAnimatedToolbar(
        collapsed: toolbarFolded,
        compact: const SizedBox(width: double.infinity, height: 0),
        expanded: Padding(
          key: const ValueKey('playlist-expanded-controls'),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              MenuAnchor(
                animated: !MediaQuery.disableAnimationsOf(context),
                menuChildren: _newPlaylistMenuItems(),
                builder: (context, controller, _) => FilledButton.icon(
                  key: const ValueKey('new-playlist'),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => controller.isOpen
                      ? controller.close()
                      : controller.open(),
                  icon: const SylphyIcon(Icons.add),
                  label: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('新建歌单'),
                      SylphyIcon(Icons.arrow_drop_down_rounded),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: playlistCoverFlow ? '切换到歌单网格' : '切换到歌单 Cover Flow',
                isSelected: playlistCoverFlow,
                onPressed: () =>
                    _act(() => app.appearance.toggleCoverFlow(playlist: true)),
                icon: const SylphyIcon(Icons.view_carousel_outlined),
                selectedIcon: const SylphyIcon(Icons.grid_view_rounded),
              ),
              IconButton(
                tooltip: '同步云歌单',
                onPressed: app.busy
                    ? null
                    : () => _act(() async {
                        await app.cloud.syncAll();
                        await app.reload(domains: {RefreshDomain.playlists});
                      }),
                icon: const SylphyIcon(Icons.cloud_sync_outlined),
              ),
            ],
          ),
        ),
      ),
      Expanded(
        child: app.playlists.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SylphyIcon(
                      Icons.queue_music_rounded,
                      size: 56,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    const Text('还没有歌单'),
                    const SizedBox(height: 4),
                    const Text('创建一个歌单，收纳喜欢的音乐。'),
                  ],
                ),
              )
            : playlistCoverFlow
            ? CoverFlowView(
                key: const ValueKey('playlist-cover-flow'),
                itemCount: app.playlists.length,
                coverBuilder: (context, index, size) => PlaylistCoverFlowArt(
                  app: app,
                  playlist: app.playlists[index],
                  size: size,
                ),
                titleBuilder: (index) => app.playlists[index].name,
                subtitleBuilder: (index) {
                  final playlist = app.playlists[index];
                  return switch (playlist.kind) {
                    PlaylistKind.favorites => '我的收藏',
                    PlaylistKind.local => '本地歌单',
                    PlaylistKind.cloud =>
                      '云端 · ${_sourceName(playlist.sourceId ?? '')}',
                  };
                },
                onActivate: (index) => _playlistDetails(app.playlists[index]),
                bottomPadding: 84 + dockReserve,
                emptyMessage: '还没有歌单',
              )
            : PlaylistReorderGrid(
                topOverlayPadding: topOverlayPadding,
                bottomOverlayPadding: dockReserve,
                compact: useWideCardRatio(
                  context,
                  app.desktopPreferences.compactPageCards,
                ),
                playlists: app.playlists,
                onMove: app.movePlaylistDisplay,
                cardBuilder: (context, playlist) => PlaylistGridCard(
                  key: ValueKey('playlist/${playlist.id}'),
                  app: app,
                  playlist: playlist,
                  sourceName: _sourceName(playlist.sourceId ?? ''),
                  onOpen: () => _playlistDetails(playlist),
                  onAction: (value) => _playlistAction(value, playlist),
                ),
              ),
      ),
    ],
  );
  Future<void> _newPlaylist() async {
    var name = '';
    String id = 'local';
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('新建歌单'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                onChanged: (value) => name = value,
                decoration: const InputDecoration(labelText: '歌单名称'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: id,
                decoration: const InputDecoration(labelText: '保存位置'),
                items: [
                  const DropdownMenuItem(value: 'local', child: Text('本地歌单')),
                  ...app.sources
                      .where((s) => s.enabled && s.kind.cloudPlaylistWritable)
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.id,
                          child: Text('云端 · ${s.name}'),
                        ),
                      ),
                ],
                onChanged: (v) => setDialog(() => id = v ?? 'local'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('创建'),
            ),
          ],
        ),
      ),
    );
    final title = name.trim();
    if (!mounted || result != true || title.isEmpty) return;
    final source = id == 'local'
        ? null
        : app.sources.where((s) => s.id == id).firstOrNull;
    await _act(() => app.addPlaylist(title, cloudSource: source));
  }

  Future<void> _importPlaylist() => _act(() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (file == null || !mounted) return;
    final count = await app.importPlaylistJson(file.readAsByteStream());
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('已导入歌单，共 $count 个条目')));
  });

  Future<void> _playlistDetails(PlaylistModel playlist) async {
    PlaylistModel latest() =>
        app.playlists.where((p) => p.id == playlist.id).firstOrNull ?? playlist;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlaylistPage(
          app: app,
          id: playlist.id,
          buildTracks: (tracks) => _tracks(tracks, showPlayAll: false),
          buildEntryTracks: (tracks, entryIds, selection, extent) => _tracks(
            tracks,
            showPlayAll: false,
            itemExtent: extent,
            entryIds: entryIds,
            batchSelection: selection,
            favorites: latest().kind == PlaylistKind.favorites,
            onRemove:
                (latest().kind == PlaylistKind.favorites ||
                    playlistCanEdit(app, latest()))
                ? (index) => app.removePlaylistEntry(latest(), entryIds[index])
                : null,
          ),
          onAction: (action) => _playlistAction(action, latest()),
          onCache: () => _act(() => app.cachePlaylist(latest())),
        ),
      ),
    );
  }

  Future<void> _playlistAction(String action, PlaylistModel p) async {
    if (action.startsWith('plugin:')) {
      try {
        await app.plugins.runContribution('playlist.context',action,playlistId:p.id);
      } catch (_) {
        if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('操作失败，请重试。')));
      }
      return;
    }
    if (action == 'export_json') {
      await _act(() async {
        final playlist = await app.exportPlaylistJson(p.id);
        if (!mounted) return;
        final saved = await FilePicker.saveFile(
          dialogTitle: '导出歌单',
          fileName: playlist.fileName,
          bytes: playlist.encode(),
          mimeType: 'application/json',
        );
        if (saved != null && mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('歌单已导出')));
        }
      });
      return;
    }
    if (action == 'enqueue') {
      await _act(() async {
        final count = await app.enqueuePlaylist(p);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(count == 0 ? '歌单为空，未添加歌曲' : '已将 $count 首歌曲添加到播放队列'),
          ),
        );
      });
      return;
    }
    if (action == 'rename') {
      final name = TextEditingController(text: p.name);
      final accepted = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('重命名歌单'),
          content: TextField(controller: name, autofocus: true, maxLength: 120),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('保存'),
            ),
          ],
        ),
      );
      if (accepted == true) {
        await _act(() async {
          if (p.kind == PlaylistKind.local) {
            await app.localPlaylists.rename(p.id, name.text);
            return;
          }
          await app.cloud.renameLocal(p.id, name.text);
          await app.reload(domains: {RefreshDomain.playlists});
        });
      }
      name.dispose();
      return;
    }
    if (action == 'cache') {
      await _act(() => app.cachePlaylist(p));
      return;
    }
    if (action == 'sync') {
      await _act(() => app.syncPlaylist(p));
      return;
    }
    if (action == 'resolve') {
      await _resolveConflict(p);
      return;
    }
    if (action == 'copy_local') {
      await _act(() => app.copyPlaylist(p));
      return;
    }
    if (action == 'copy_cloud') {
      final source = await showDialog<SourceProfile>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: const Text('选择云歌单目标来源'),
          children: app.sources
              .where((s) => s.enabled && s.kind.cloudPlaylistWritable)
              .map(
                (s) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, s),
                  child: Text(s.name),
                ),
              )
              .toList(),
        ),
      );
      if (source != null) await _act(() => app.copyPlaylist(p, target: source));
      return;
    }
    if (action == 'remove' || action == 'delete_remote') {
      final allow = await _confirm(
        action == 'delete_remote'
            ? '确定从服务器删除歌单「${p.name}」？'
            : '仅从此设备移除「${p.name}」？',
      );
      if (allow) {
        await _act(
          () => app.deletePlaylist(p, remote: action == 'delete_remote'),
        );
      }
    }
  }

  Future<void> _resolveConflict(PlaylistModel p) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('歌单同步冲突'),
        content: Text('${p.name}：${p.message}\n不会静默丢弃任一版本。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('稍后处理'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'server'),
            child: const Text('保留云端，另存本地草稿'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'local'),
            child: const Text('保留本地，备份云端'),
          ),
        ],
      ),
    );
    if (choice != null) {
      await _act(() async {
        await app.cloud.resolveConflict(p.id, useLocal: choice == 'local');
        await app.reload(domains: {RefreshDomain.playlists});
      });
    }
  }

  void _openSources() => Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => _sources()),
  );

  Widget _sources() => MusicSourcesPanel(
    app: app,
    onAdd: () => _addSource(),
    onSyncAll: () => _act(app.syncAllForeground),
    onImportFiles: () => _act(app.importLocalFiles),
    onImportFolder: () => _act(app.importLocalFolder),
    onSelect: (source) {
      setState(() {
        tab = 1;
        _resetToolbar();
      });
      // Sources can be opened above nested settings routes. Reveal the shell's
      // library rather than just exposing the previous settings page.
      Navigator.of(context).popUntil((route) => route.isFirst);
    },
    onAction: _handleSourceAction,
  );

  Future<void> _handleSourceAction(SourceProfile source, String action) async {
    if (action == 'cancel_sync') {
      app.cancelActiveSync(source.id);
    } else if (action == 'sync') {
      await _act(() => app.syncSourceForeground(source));
    } else if (action == 'tags') {
      await _act(() => app.enrichSourceForeground(source));
    } else if (action == 'edit') {
      await _editSource(source);
    } else if (action == 'scan') {
      await _act(() => app.rescanLocal(source));
    } else if (action == 'toggle') {
      await _act(() => app.toggleSource(source));
    } else if (action == 'cache') {
      await _act(() => app.clearCache(sourceId: source.id));
    } else if (action == 'delete' &&
        await _confirm('删除 ${source.name} 及本机管理的相关数据？不会删除服务器上的音乐。')) {
      await _act(() => app.deleteSource(source));
    }
  }

  Future<void> _addSource({SourceKind initialKind = SourceKind.emby}) async {
    final draft = await Navigator.of(context).push<MusicSourceConnectionDraft>(
      MaterialPageRoute(
        builder: (_) => MusicSourceConnectionPage(
          initialKind: initialKind,
          plugins: app.plugins,
          browseWebDavDirectories: app.browseWebDavDirectories,
        ),
      ),
    );
    if (!mounted || draft == null) return;
    await _act(
      () => app.addSource(
        kind: draft.kind,
        name: draft.name,
        url: draft.url,
        username: draft.username,
        password: draft.password,
        webdavBasePath: draft.webdavBasePath,
        webdavMaxDepth: draft.webdavMaxDepth,
      ),
    );
  }

  Future<void> _editSource(SourceProfile source) async {
    if (source.kind == SourceKind.plugin) {
      if (source.enabled) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请先停用插件音源，再编辑连接')));
        return;
      }
      final option = app.plugins.sourceProviderOptions.where((item) =>
          app.plugins.matchesProviderSource(item.plugin,item.id,source)).firstOrNull;
      if (option == null) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请先启用对应的音源插件')));
        return;
      }
      await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => PluginProviderConnectionPage(
        service: app.plugins, plugin: option.plugin, providerId: option.id, label: option.label, source: source,
      )));
      return;
    }
    Future<void> save(MusicSourceConnectionDraft draft) => app.updateConnection(
      source,
      name: draft.name,
      url: draft.url,
      password: draft.password,
      keepLogin: draft.keepLogin,
      webdavBasePath: draft.webdavBasePath,
      webdavMaxDepth: draft.webdavMaxDepth,
    );

    await Navigator.of(context).push<MusicSourceConnectionDraft>(
      MaterialPageRoute(
        builder: (_) => MusicSourceConnectionPage(
          source: source,
          plugins: app.plugins,
          browseWebDavDirectories: app.browseWebDavDirectories,
          onSave: save,
        ),
      ),
    );
  }

  Future<bool> _confirm(String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('请确认'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('确认'),
            ),
          ],
        ),
      ) ??
      false;
  void _showBlacklist() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('歌曲黑名单'),
        content: SizedBox(
          width: 450,
          height: 350,
          child: LibraryBrowser(
            app: app,
            query: const CatalogQuery(blocked: true),
            onAction: _trackAction,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  Widget _playerBar({MiuixBackdrop? backdrop}) => ListenableBuilder(
    listenable: app.appearance,
    builder: (context, _) => PlayerBar(
      app: app,
      compact: true,
      glassBackdrop: backdrop,
      onCollapse: () => setState(() => playerCollapsed = true),
    ),
  );

  Widget _desktopPlayerBar() => ListenableBuilder(
    listenable: app.appearance,
    builder: (context, _) => PlayerBar(
      app: app,
      compact: true,
      docked: true,
      onCollapse: () => setState(() => playerCollapsed = true),
    ),
  );

  Widget _collapsedPlayerFab({MiuixBackdrop? backdrop}) {
    final player = app.playbackTarget, track = player.current;
    final button = FloatingActionButton(
      key: const ValueKey('collapsed-player-fab'),
      heroTag: 'collapsed-player-fab',
      tooltip: '展开播放器',
      backgroundColor: backdrop != null
          ? Colors.transparent
          : Theme.of(context).colorScheme.surfaceContainerHigh,
      foregroundColor: Theme.of(context).colorScheme.onSurface,
      elevation: backdrop != null ? 0 : 4,
      shape: const CircleBorder(),
      onPressed: () => setState(() => playerCollapsed = false),
      child: track == null
          ? const SylphyIcon(Icons.headphones_rounded, size: 22)
          : PlayerCover(
              app: app,
              track: track,
              size: 48,
              style: PlayerCoverStyle.vinyl,
              rotate: true,
              playing: player.playing,
            ),
    );
    if (backdrop == null) return button;
    return SylphyGlassSurface(
      enabled: true,
      backdrop: backdrop,
      radius: 999,
      child: button,
    );
  }
}

class _TabPageSlide extends StatefulWidget {
  const _TabPageSlide({
    required this.tab,
    required this.reduceMotion,
    required this.retainedTab,
    required this.child,
  });

  final int tab;
  final bool reduceMotion;
  final int? retainedTab;
  final Widget child;

  @override
  State<_TabPageSlide> createState() => _TabPageSlideState();
}

class _TabPageSlideState extends State<_TabPageSlide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  late final Animation<double> _progress;
  Widget? _departingPage;
  int? _departingTab;
  Widget? _retainedPage;
  double _direction = 1;
  double _incomingStart = 1;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: 1,
    )..addStatusListener(_onAnimationStatus);
    _progress = _motion.drive(CurveTween(curve: Curves.easeInOutCubic));
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _departingPage == null) return;
    setState(_clearDepartingPage);
  }

  void _clearDepartingPage() {
    _departingPage = null;
    _departingTab = null;
  }

  @override
  void didUpdateWidget(covariant _TabPageSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Keep the folder browser's bounded SQL pages and scroll controller alive.
    if (oldWidget.retainedTab != widget.retainedTab ||
        widget.tab == widget.retainedTab) {
      _retainedPage = null;
    } else if (oldWidget.tab == widget.retainedTab) {
      _retainedPage = oldWidget.child;
    }

    if (widget.reduceMotion) {
      _clearDepartingPage();
      _motion.value = 1;
    } else if (oldWidget.tab != widget.tab) {
      final nextDirection = widget.tab > oldWidget.tab ? 1.0 : -1.0;
      // A quick return starts from the departing page's current position.
      _incomingStart = _departingTab == widget.tab
          ? _incomingStart * (1 - _progress.value) - _direction
          : nextDirection;
      _direction = nextDirection;
      _departingPage = oldWidget.child;
      _departingTab = oldWidget.tab;
      _motion.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  Widget _panel(
    int tab,
    Widget page, {
    required bool active,
    bool hidden = false,
  }) {
    final direction = active ? 0.0 : _direction;
    return Offstage(
      key: ValueKey(tab),
      offstage: hidden,
      child: TickerMode(
        enabled: !hidden,
        child: SlideTransition(
          textDirection: Directionality.of(context),
          position: Tween<Offset>(
            begin: Offset(_incomingStart - direction, 0),
            end: Offset(-direction, 0),
          ).animate(_progress),
          // Clip with the moving panel so transformed covers cannot paint
          // into the neighboring tab during the slide.
          child: ClipRect(
            child: IgnorePointer(
              ignoring: !active,
              child: ExcludeFocus(
                excluding: !active,
                child: ExcludeSemantics(excluding: !active, child: page),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ClipRect(
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (_retainedPage case final page?
            when _departingTab != widget.retainedTab)
          _panel(widget.retainedTab!, page, active: false, hidden: true),
        if (_departingPage case final page?)
          _panel(_departingTab!, page, active: false),
        _panel(widget.tab, widget.child, active: true),
      ],
    ),
  );
}
