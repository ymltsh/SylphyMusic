import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../data/app_db.dart';
import '../data/library_catalog.dart';
import '../services/app_updates.dart';
import '../services/system_notifications.dart';
import '../services/api_settings.dart';
import '../services/cache.dart';
import '../services/cache_jobs.dart';
import '../services/cloud_sync.dart';
import '../services/diagnostic_logs.dart';
import '../services/media_proxy.dart';
import '../services/playback.dart';
import '../plugins/plugin_playback_target.dart';
import '../services/android_media3_playback.dart';
import '../services/playlist_json.dart';
import '../services/playback_sleep_timer.dart';
import '../services/sources.dart';
import '../services/desktop.dart';
import '../services/local_library.dart';
import '../services/android_local_folders.dart';
import '../services/artwork.dart';
import '../services/media_assets.dart';
import '../services/lrc_api.dart';
import '../services/lyrics_store.dart';
import '../services/lyrics.dart';
import '../services/desktop_lyrics.dart';
import '../services/webdav_tags.dart';
import '../services/sync_foreground.dart';
import '../services/webdav_metadata_enricher.dart';
import '../services/library_sync.dart';
import '../services/source_connections.dart';
import '../plugins/plugin_manager.dart';
import '../plugins/plugin_music_api.dart';
import '../plugins/plugin_listening_api.dart';
import '../plugins/plugin_extension_points.dart';
import '../plugins/plugin_media_api.dart';
import '../plugins/plugin_music_events.dart';
import '../plugins/plugin_library_sort.dart';
import '../plugins/plugin_service.dart';
import 'models.dart';
import '../../test/support/page_adapter.dart';
import 'recommendation_models.dart';
import 'penpal_song_reference.dart';
import 'appearance.dart';
import 'local_playlist_actions.dart';
import '../plugins/plugin_root_generated.dart';
import 'desktop_preferences.dart';
import 'listening_history.dart';
import 'search_history.dart';
import '../data/recommendation_repository.dart';
import '../data/listening_report_repository.dart';
import '../data/penpal_memory_repository.dart';
import '../data/penpal_chat_repository.dart';
import '../data/rp_repository.dart';
import '../services/rp_runtime.dart';
import '../data/rp_journal_repository.dart';
import '../data/rp_user_profile_repository.dart';
import '../services/rp_journal_service.dart';
import '../data/penpal_mailbox_repository.dart';
import '../services/penpal_chat.dart';
import '../services/penpal_memory.dart';
import '../services/listening_analytics.dart';
import '../services/recommendation_service.dart';
import '../services/llm_recommendations.dart';
import 'player_layout_store.dart';

enum RefreshDomain { sources, catalog, playlists, blacklist, recommendations }

class SylphyApp extends ChangeNotifier {
  SylphyApp._(
    this.root,
    this.db,
    this.factory,
    this.vault,
    this.cache,
    this.proxy,
    this.playback,
    this.cloud,
    this.jobs,
    this.diagnostics,
  );
  final Directory root;
  final AppDb db;
  final AdapterFactory factory;
  final AuthVault vault;
  final _pluginManager = PluginManager();
  PluginMusicEvents? _pluginMusicEvents;
  late final plugins = PluginService(
    db, Directory(p.join(root.path, 'plugins')), _pluginManager, vault,
    githubMirror: () => apiSettings.githubMirror,
  );
  final CacheManager cache;
  final DiagnosticLogs diagnostics;
  final MediaProxy proxy;
  final PlaybackCoordinator playback;
  late final PluginPlaybackTarget playbackTarget = RootPluginPlaybackTarget(plugins.rootAccess, playback, db, _pluginManager, plugins);
  late final sleepTimer = PlaybackSleepTimer(onStop: playback.pause);
  AppLifecycleListener? _sleepLifecycle;
  final PlaylistSyncService cloud;
  final CacheJobs jobs;
  List<SourceProfile> sources = [];
  int catalogRevision = 0;
  // WebDAV metadata updates must not rebuild the entire app shell.
  final ValueNotifier<int> catalogListenable = ValueNotifier<int>(0);
  // Playlist data changes, unlike operation progress, require database reads.
  final ValueNotifier<int> playlistDataListenable = ValueNotifier<int>(0);
  Future<void>? _reloadTask;
  Future<void>? _disposeTask;
  final Set<RefreshDomain> _reloadDomains = {};
  final ValueNotifier<int> recommendationListenable = ValueNotifier<int>(0);
  Future<void>? _backgroundResumeTask;
  late final LibraryCatalog catalog = RootLibraryCatalog(plugins.rootAccess, db);
  late final LocalPlaylistActions localPlaylists = RootLocalPlaylistActions(
    plugins.rootAccess, db, cloud, () => reload(domains: {
      RefreshDomain.playlists, RefreshDomain.recommendations,
    }),
  );
  late final _librarySortKeys = PluginLibrarySort(
    catalog: catalog,
    plugins: plugins,
    onChanged: () {
      if (!_disposed) catalogListenable.value = ++catalogRevision;
    },
  );
  late final Appearance appearance = RootAppearance(plugins.rootAccess, db);
  late final DesktopPreferences desktopPreferences = RootDesktopPreferences(plugins.rootAccess, db);
  late final desktopLyrics = DesktopLyrics(
    playback: playback,
    appearance: appearance,
    loadLyrics: loadLyrics,
  );
  late final apiSettings = ApiSettings(db, vault: vault);
  late final userProfile = RpUserProfileRepository(db);
  late final lrcApi = LrcApiClient(apiSettings, vault);
  late final PlayerLayoutStore playerLayouts = RootPlayerLayoutStore(plugins.rootAccess, db);
  late final history = ListeningHistory(db, playback);
  late final SearchHistory searchHistory = RootSearchHistory(plugins.rootAccess, db);
  late final rpRuntime = RpRuntime(RpRepository(db));
  late final rpJournal = RpJournalService(
    RpJournalRepository(db),
    apiSettings,
    vault,
    diagnostics: diagnostics,
  );
  late final recommendationRepository = RecommendationRepository(db);
  late final listeningReports = ListeningReportRepository(db);
  late final penpalMailbox = PenpalMailboxRepository(db);
  late final penpalMemory = PenpalMemory(
    PenpalMemoryRepository(db),
    apiSettings,
    rpRuntime: rpRuntime,
    journal: rpJournal,
  );
  late final penpalChat = PenpalChatService(
    apiSettings,
    vault,
    penpalMemory,
    PenpalChatRepository(db),
    rpRuntime: rpRuntime,
    journal: rpJournal,
    userProfile: userProfile,
  );
  late final listeningAnalytics = ListeningAnalytics(
    playback,
    recommendationRepository,
  );
  late final RecommendationService recommendations = RootRecommendationService(
    plugins.rootAccess,
    db,
    recommendationRepository,
    diagnostics: diagnostics,
    memory: penpalMemory,
    rpRuntime: rpRuntime,
    journal: rpJournal,
    mailbox: penpalMailbox,
    orderResults: _orderRecommendations,
    provideCandidates: _provideRecommendationCandidates,
    llm: LlmRecommendationClient(
      apiSettings,
      vault,
      diagnostics: diagnostics,
      userProfile: userProfile,
    ),
  );
  List<PlaylistModel> playlists = [];
  Set<String> blacklist = {};
  bool cloudFavoritesByDefault = false;
  int autoSyncMinutes = 360;
  bool autoSyncNotice = false;
  bool _appForeground = true;
  bool _autoSyncRunning = false;
  final _lastAutoSyncAttempt = <String, int>{};
  Future<void>? _autoSyncTask;
  Timer? _autoSyncTimer;
  final Set<String> _sourceChanges = {};
  final Map<String, Future<void>> _sourceSyncs = {};
  final Set<String> _cancelledSourceSyncs = {};
  final Map<String, String> sourceSyncMessages = {};
  bool sourceChanging(String id) => _sourceChanges.contains(id);
  bool sourceSyncing(String id) =>
      _sourceSyncs.containsKey(id) || index.progress[id]?.active == true;
  int _busyOperations = 0;
  Timer? _catalogRefreshTimer;
  bool _foregroundSyncRunning = false;
  Future<void>? _foregroundSyncTask;
  bool _foregroundSyncCancelled = false;
  String? _foregroundSourceId;
  late final syncForeground = SyncForeground(_pauseForegroundSync);
  bool get busy => _busyOperations > 0 || _foregroundSyncRunning;
  bool _disposed = false;
  String? message;
  DesktopControls? desktop;
  late final assets = MediaAssetStore(db, root, quota: cache.quota, diagnostics: diagnostics);
  late final webDavTags = WebDavTags(
    factory,
    cache: cache,
    diagnostics: diagnostics,
    onTags: (track, tags) async {
      if (await db.putWebDavTags(track, tags)) _scheduleCatalogRefresh();
    },
  );
  late final metadataEnricher = WebDavMetadataEnricher(db, webDavTags);
  late final artwork = ArtworkStore(
    db,
    factory,
    root,
    assets: assets,
    tags: webDavTags,
    provideMissing: _provideArtwork,
  );
  late final lyrics = LyricsStore(
    db,
    factory,
    assets,
    cache,
    root,
    lrcApi: lrcApi,
    tags: webDavTags,
  );
  late final index = LibrarySync(
    db,
    factory,
    deferFnMusicWork: () => playback.buffering,
  );
  late final connections = SourceConnections(
    db,
    factory,
    onDisabled: _suspendSource,
    onEnabled: (source) async {
      if (_disposed) return;
      if (source.kind != SourceKind.local) {
        // Connection validation finishes independently from the full index.
        unawaited(syncSource(source).catchError((Object _) {}));
      } else if (source.url != 'file:///') {
        await rescanLocal(source);
      }
    },
  );
  static Future<SylphyApp> bootstrap({
    Directory? dataRoot,
    AuthVault? credentialVault,
    bool resumeBackground = true,
    bool platformIntegration = true,
  }) async {
    final root =
        dataRoot ??
        Directory(
          p.join((await getApplicationSupportDirectory()).path, 'sylphy_music'),
        );
    final db = AppDb(root);
    await db.open();
    final diagnostics = DiagnosticLogs(
      Directory(p.join(root.path, 'diagnostics')),
    );
    await diagnostics.initialize(
      enabled: await db.setting('diagnostic_logs_enabled') == 'true',
    );
    diagnostics.record('app', 'bootstrap_started');
    final vault = credentialVault ?? const AuthVault();
    final factory = AdapterFactory(vault);
    final cache = CacheManager(
      db,
      factory,
      Directory(p.join(root.path, 'audio')),
    );
    await cache.initialize();
    final proxy = MediaProxy(db, cache, factory, diagnostics: diagnostics);
    await proxy.start();
    final PlaybackCoordinator playback = Platform.isAndroid
        ? AndroidMedia3Playback(db, proxy, cache, diagnostics: diagnostics)
        : PlaybackCoordinator(db, proxy, cache, diagnostics: diagnostics);
    await playback.initialize();
    final cloud = PlaylistSyncService(db, factory);
    final jobs = CacheJobs(db, cache);
    final app = SylphyApp._(
      root,
      db,
      factory,
      vault,
      cache,
      proxy,
      playback,
      cloud,
      jobs,
      diagnostics,
    );
    factory.readRoute = app.plugins.routedRead;
    factory.pluginAdapter = app.plugins.createSourceAdapter;
    app.plugins.onPluginSourceEdited = () => app.reload();
    app.plugins.onPluginSourceAdded = (source) async {
      await app.reload();
      if (!app._disposed) await app.syncSourceForeground(source);
    };
    await app.assets.initialize();
    app.index.addListener(app._indexChanged);
    app._sleepLifecycle = AppLifecycleListener(
      onResume: () {
        app._appForeground = true;
        app.plugins.emit('app.resumed');
        unawaited(app.sleepTimer.checkDue());
      },
      onPause: app._pluginBackgrounded,
      onHide: app._pluginBackgrounded,
    );
    await app.appearance.initialize();
    await app.userProfile.loadPreferredName();
    await app.desktopPreferences.initialize();
    app.apiSettings.addListener(app._apiChanged);
    await app.apiSettings.initialize();
    await app.playerLayouts.initialize();
    await app.history.initialize();
    await app.searchHistory.initialize();
    await app.listeningAnalytics.initialize();
    app.history.addListener(app._indexChanged);
    // Session checkpoints are pruned on startup; cumulative stats are retained.
    await app.recommendationRepository
        .pruneSessions(DateTime.now())
        .catchError((Object _) {});
    app.cloudFavoritesByDefault =
        await db.setting('favorite_location') == 'cloud';
    app.autoSyncMinutes =
        int.tryParse(await db.setting('auto_sync_minutes') ?? '') ?? 360;
    app.autoSyncNotice = await db.setting('auto_sync_notice') == 'true';
    await app.reload();
    app.plugins.rootAccess.musicDb = db;
    app.plugins.rootAccess.target = app.playbackTarget;
    app.playbackTarget.register(app._pluginManager.host);
    PluginMusicApi(
      db: app.db,
      catalog: app.catalog,
      playback: app.playback,
      cloud: app.cloud,
      reload: () => app.reload(domains: {
        RefreshDomain.playlists,
        RefreshDomain.recommendations,
      }),
      playlists: () => app.playlists,
    ).register(app._pluginManager.host);
    PluginListeningApi(recent: () => app.history.refs,
      loadReport: app.listeningReports.load).register(app._pluginManager.host);
    PluginMediaApi(
      db: app.db,
      lyrics: () => app.lyrics,
      artwork: () => app.artwork,
      cache:app.cache,resources:app.plugins.resources,
    ).register(app._pluginManager.host);
    app._pluginManager.host.register(
      'sources.list',
      (call, arguments) async {
        call.checkActive();
        return [
          for (final source in app.sources)
            {
              'id': source.id,
              'name': source.name,
              'kind': source.kind.name,
              'enabled': source.enabled,
              if (source.kind != SourceKind.local) 'url': source.url,
            },
        ];
      },
      permission: 'sources.read',
    );
    app._autoSyncTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => unawaited(app.refreshIfStale().catchError((Object _) {})),
    );
    app.playback.setLyricsLoader((track) => app.loadLyrics(track));
    app.playback.setArtworkLoader((track) => app.artwork.load(track));
    app.jobs.attachMediaLoaders(
      cover: (track) => app.artwork.load(track),
      lyrics: (track) => app.loadLyrics(track),
    );
    if (platformIntegration) await app.desktopLyrics.initialize();
    if (platformIntegration) {
      // Open the restored track paused before exposing media controls. This
      // also starts the existing look-ahead prefetch without auto-playing.
      await playback.prepareRestoredQueue();
      if (Platform.isAndroid) {
        playback.attachNotificationArtwork(app.artwork);
      }
      await playback.attachHandler();
      app.desktop = DesktopControls(playback, app.disposeAsync);
      await app.desktop!.initialize();
    }
    app._pluginMusicEvents = PluginMusicEvents(
      service: app.plugins, playback: app.playback, catalog: app.catalogListenable,
      history: app.history,
    );
    app._librarySortKeys.start();
    // Read the opt-in switch and activate plugins independently of playback.
    app.localPlaylists;
    app.recommendations; // Bind the generated query adapter before discovery.
    unawaited(app.plugins.startup());
    if (resumeBackground) {
      app._backgroundResumeTask = app._backgroundResume();
      unawaited(app._backgroundResumeTask!);
    }
    diagnostics.record('app', 'bootstrap_completed');
    if (app.sources.isEmpty) {
      const fixture = SourceProfile(id: 'sample', name: 'Sample', kind: SourceKind.local, url: 'file:///', username: '');
      Stream<List<Track>> pages() async* {
        for (var page = 0; page < 8; page++) {
          yield List.generate(250, (i) => Track(
            ref: TrackRef(fixture.id, '${page * 250 + i}'),
            title: 'Track ${(page * 250 + i).toString().padLeft(5, '0')}',
            artist: 'Sample Artist $i', album: 'Album $page'));
        }
      }
      await app.appearance.setUiStyle(UiStyle.miuix);
      await app.db.putSource(fixture);
      await LibrarySync(app.db, PageFactory(PageAdapter(fixture, pages))).sync(fixture);
      await app.reload();
    }
    return app;
  }

  Future<void> _backgroundResume() async {
    try {
      unawaited(jobs.run());
      final interrupted = await index.interruptedSources();
      for (final source in [...sources]) {
        if (_disposed) return;
        if (source.kind != SourceKind.local &&
            plugins.sourceProviderAvailable(source) &&
            source.enabled &&
            (interrupted.contains(source.id) ||
                (autoSyncMinutes > 0 &&
                    DateTime.now().millisecondsSinceEpoch - source.lastSync >
                        autoSyncMinutes * 60 * 1000))) {
          try {
            await syncSource(source);
          } catch (_) {}
        }
      }
      if (_disposed) return;
      await cloud.syncAll(isCancelled: () => _disposed);
      if (_disposed) return;
      await reload();
      if (_disposed) return;
      for (final source in sources) {
        if (source.enabled && source.kind == SourceKind.webdav) {
          metadataEnricher.start(source);
        }
      }
    } catch (_) {}
  }

  Future<void> refreshIfStale() {
    if (_autoSyncTask != null) return _autoSyncTask!;
    final task = _refreshIfStale();
    _autoSyncTask = task;
    return task.whenComplete(() {
      if (identical(_autoSyncTask, task)) _autoSyncTask = null;
    });
  }

  Future<void> _refreshIfStale() async {
    if (_disposed ||
        !_appForeground ||
        busy ||
        _autoSyncRunning ||
        autoSyncMinutes <= 0) {
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final stale = sources
        .where(
          (source) =>
              source.kind != SourceKind.local &&
              plugins.sourceProviderAvailable(source) &&
              source.enabled &&
              !sourceChanging(source.id) &&
              !sourceSyncing(source.id) &&
              now - source.lastSync > autoSyncMinutes * 60 * 1000 &&
              now - (_lastAutoSyncAttempt[source.id] ?? 0) >
                  autoSyncMinutes * 60 * 1000,
        )
        .toList();
    if (stale.isEmpty) return;
    _autoSyncRunning = true;
    var failed = 0;
    try {
      for (final source in stale) {
        if (_disposed || !_appForeground) break;
        _lastAutoSyncAttempt[source.id] = DateTime.now().millisecondsSinceEpoch;
        try {
          await syncSource(source);
        } catch (_) {
          failed++;
        }
      }
      if (!_disposed) {
        await cloud.syncAll(isCancelled: () => _disposed);
        await reload();
        if (autoSyncNotice) {
          final message = failed == 0
              ? '自动同步完成（${stale.length} 个音乐源）'
              : '自动同步完成，$failed 个音乐源失败';
          await SystemNotifications.syncCompleted(message);
        }
      }
    } finally {
      _autoSyncRunning = false;
    }
  }

  Future<void> setAutoSyncMinutes(int minutes) async {
    if (!const [0, 5, 15, 30, 60, 360, 1440].contains(minutes)) {
      throw ArgumentError.value(minutes, 'minutes');
    }
    await db.setSetting('auto_sync_minutes', '$minutes');
    autoSyncMinutes = minutes;
    notifyListeners();
  }

  Future<void> setAutoSyncNotice(bool enabled) async {
    if (enabled) await SystemNotifications.requestPermission();
    await db.setSetting('auto_sync_notice', '$enabled');
    autoSyncNotice = enabled;
    notifyListeners();
  }

  Future<void> setCloudFavoritesByDefault(bool enabled) async {
    await db.setSetting('favorite_location', enabled ? 'cloud' : 'local');
    cloudFavoritesByDefault = enabled;
    notifyListeners();
  }

  void _scheduleCatalogRefresh() {
    if (_disposed || _catalogRefreshTimer != null) return;
    _catalogRefreshTimer = Timer(const Duration(seconds: 2), () {
      _catalogRefreshTimer = null;
      if (_disposed) return;
      catalogRevision++;
      _librarySortKeys.refresh(notify: false);
      // Only catalog consumers need to react to background tag enrichment.
      catalogListenable.value = catalogRevision;
      playlistDataListenable.value++;
      recommendationListenable.value++;
    });
  }

  Future<void> reload({Set<RefreshDomain>? domains}) {
    if (_disposed) return Future<void>.value();
    _reloadDomains.addAll(domains ?? RefreshDomain.values);
    return _reloadTask ??= Future<void>.microtask(_drainReloads);
  }

  Future<void> _drainReloads() async {
    try {
      while (_reloadDomains.isNotEmpty && !_disposed) {
        final domains = Set<RefreshDomain>.of(_reloadDomains);
        _reloadDomains.clear();
        final sourceChanged = domains.contains(RefreshDomain.sources);
        final playlistsChanged = domains.contains(RefreshDomain.playlists);
        final blacklistChanged = domains.contains(RefreshDomain.blacklist);
        final catalogChanged = sourceChanged || blacklistChanged ||
            domains.contains(RefreshDomain.catalog);
        // If reading fails, keep the dirty domains for the next request.
        final snapshot = await db.readAppSnapshot(
          includeSources: sourceChanged,
          includePlaylists: playlistsChanged,
          includeBlacklist: blacklistChanged,
        ).catchError((Object error, StackTrace stack) {
          _reloadDomains.addAll(domains);
          Error.throwWithStackTrace(error, stack);
        });
        if (_disposed) return;
        sources = snapshot.sources ?? sources;
        playlists = snapshot.playlists ?? playlists;
        blacklist = snapshot.blacklist ?? blacklist;
        if (catalogChanged) {
          _librarySortKeys.refresh(notify: false);
          catalogRevision++;
          catalogListenable.value = catalogRevision;
        }
        if (playlistsChanged || catalogChanged) {
          playlistDataListenable.value++;
        }
        if (catalogChanged || domains.contains(RefreshDomain.recommendations)) {
          recommendationListenable.value++;
        }
        if (playlistsChanged) {
          _pluginMusicEvents?.playlistsInvalidated(playlistDataListenable.value);
        }
        if (sourceChanged) _pluginMusicEvents?.sourcesInvalidated(catalogRevision);
        notifyListeners();
      }
    } finally {
      _reloadTask = null;
    }
  }

  void _indexChanged() {
    if (_foregroundSyncRunning && _foregroundSourceId != null) {
      final progress = index.progress[_foregroundSourceId];
      if (progress != null && progress.active) {
        unawaited(
          syncForeground.update(
            '风灵音乐 · 同步索引',
            progress.message,
            done: progress.count,
          ),
        );
      }
    }
    if (!_disposed) notifyListeners();
  }

  Future<T> busyRun<T>(Future<T> Function() callback) async {
    _busyOperations++;
    message = null;
    notifyListeners();
    try {
      return await callback();
    } catch (e) {
      message = e.toString();
      rethrow;
    } finally {
      _busyOperations--;
      if (!_disposed) await reload();
    }
  }

  Future<void> addSource({
    required SourceKind kind,
    required String name,
    required String url,
    required String username,
    required String password,
    String webdavBasePath = '',
    int webdavMaxDepth = -1,
  }) async {
    final source = SourceProfile(
      id: const Uuid().v4(),
      name: name,
      kind: kind,
      url: url,
      username: username,
      webdavBasePath: webdavBasePath,
      webdavMaxDepth: webdavMaxDepth,
    );
    final adapter = factory.create(source);
    try {
      await adapter.login(password);
      await db.putSource(source);
    } catch (_) {
      await vault.delete(source.id);
      rethrow;
    } finally {
      adapter.close();
    }
    await reload();
    // Connection creation is an explicit user action: protect the first index.
    await syncSourceForeground(source);
  }

  Future<List<WebDavDirectory>> browseWebDavDirectories(
    String url,
    String username,
    String password,
    String path,
    String? sourceId,
  ) async {
    if (sourceId != null) {
      final saved = await db.source(sourceId);
      if (saved == null || saved.kind != SourceKind.webdav ||
          saved.url != url || saved.username != username) {
        throw StateError('现有登录只用于原 WebDAV 地址和账号');
      }
    }
    final profile = SourceProfile(
      id: sourceId ?? 'webdav-directory-preview',
      name: '',
      kind: SourceKind.webdav,
      url: url,
      username: username,
    );
    final adapter = WebDavAdapter(profile, vault);
    try {
      return await adapter.listDirectories(
        path,
        password: sourceId != null && password.isEmpty ? null : password,
      );
    } finally {
      adapter.close();
    }
  }

  void _interruptForegroundSync() {
    _foregroundSyncCancelled = true;
    final id = _foregroundSourceId;
    if (id != null) {
      index.cancel(id);
      metadataEnricher.cancel(id);
      _cancelledSourceSyncs.add(id);
      cloud.cancelRefresh(id);
    }
  }

  Future<void> _pauseForegroundSync() async {
    final id = _foregroundSourceId;
    final task = _foregroundSyncTask;
    _interruptForegroundSync();
    try {
      if (id != null) {
        await Future.wait([
          index.cancelAndWait(id),
          metadataEnricher.cancelAndWait(id),
        ]);
      }
    } finally {
      await task?.catchError((Object _) {});
    }
  }

  void cancelActiveSync(String sourceId) {
    _cancelledSourceSyncs.add(sourceId);
    _lastAutoSyncAttempt[sourceId] = DateTime.now().millisecondsSinceEpoch;
    sourceSyncMessages[sourceId] = '已取消同步';
    cloud.cancelRefresh(sourceId);
    metadataEnricher.cancel(sourceId);
    if (_foregroundSourceId == sourceId) {
      _interruptForegroundSync();
    } else {
      index.cancel(sourceId);
    }
  }

  Future<void> _runForegroundSync(
    List<SourceProfile> selected, {
    bool rescanDirectories = true,
    bool includeCloud = false,
  }) {
    if (_disposed) return Future.error(StateError('应用已关闭'));
    if (_foregroundSyncRunning) return Future.error(StateError('已有前台同步任务正在运行'));
    final task = _performForegroundSync(
      selected,
      rescanDirectories: rescanDirectories,
      includeCloud: includeCloud,
    );
    _foregroundSyncTask = task;
    return task;
  }

  Future<void> _performForegroundSync(
    List<SourceProfile> selected, {
    bool rescanDirectories = true,
    bool includeCloud = false,
  }) async {
    if (_foregroundSyncRunning) throw StateError('已有前台同步任务正在运行');
    if (selected.isEmpty) return;
    _foregroundSyncRunning = true;
    _foregroundSyncCancelled = false;
    notifyListeners();
    try {
      // Must start from a visible, explicit user action; Android 12+ forbids
      // background-initiated FGS starts. Never silently fall back on failure.
      await syncForeground.start();
      for (final source in selected) {
        if (_foregroundSyncCancelled || _disposed) break;
        if (!source.enabled || source.kind == SourceKind.local) continue;
        final current = await db.source(source.id);
        if (current == null || !current.enabled || sourceChanging(source.id)) {
          continue;
        }
        _foregroundSourceId = source.id;
        await syncForeground.update(
          '风灵音乐 · 同步索引',
          '正在读取 ${source.name}',
          force: true,
        );
        if (rescanDirectories) await syncSource(source);
        if (_foregroundSyncCancelled || _disposed) break;
        if (source.kind == SourceKind.webdav &&
            (!rescanDirectories ||
                index.progress[source.id]?.state == 'completed')) {
          await syncForeground.update(
            '风灵音乐 · 补全标签',
            '${source.name}：准备读取标签',
            force: true,
          );
          await metadataEnricher.complete(
            source,
            onStats: (stats) {
              if (_foregroundSyncCancelled || _disposed) return;
              unawaited(
                syncForeground.update(
                  '风灵音乐 · 补全标签',
                  '${source.name} · ${stats.processed} / ${stats.total} 首'
                      '（成功 ${stats.succeeded}，失败 ${stats.failed}，已缓存 ${stats.skipped}）',
                  done: stats.processed,
                  total: stats.total,
                ),
              );
            },
          );
        }
      }
      if (includeCloud && !_foregroundSyncCancelled && !_disposed) {
        _foregroundSourceId = null;
        await syncForeground.update('风灵音乐 · 同步歌单', '正在同步远程歌单', force: true);
        await cloud.syncAll(isCancelled: () => _foregroundSyncCancelled || _disposed);
      }
    } finally {
      try {
        final interruptedSource = _foregroundSourceId;
        if (_foregroundSyncCancelled && interruptedSource != null) {
          await metadataEnricher.cancelAndWait(interruptedSource);
        }
      } finally {
        _foregroundSourceId = null;
        try {
          if (!_disposed) await reload();
        } finally {
          try {
            await syncForeground.stop();
          } finally {
            _foregroundSyncRunning = false;
            if (!_disposed) notifyListeners();
          }
        }
      }
    }
  }

  Future<void> syncSourceForeground(SourceProfile source) =>
      _runForegroundSync([source]);

  Future<void> enrichSourceForeground(SourceProfile source) {
    if (source.kind != SourceKind.webdav) {
      throw StateError('仅支持 WebDAV 标签补全');
    }
    return _runForegroundSync([source], rescanDirectories: false);
  }

  Future<void> syncAllForeground() =>
      _runForegroundSync([...sources], includeCloud: true);

  Future<void> syncSource(SourceProfile source) {
    if (_disposed || sourceChanging(source.id) && !source.enabled) {
      return Future.value();
    }
    final existing = _sourceSyncs[source.id];
    if (existing != null) return existing;
    _cancelledSourceSyncs.remove(source.id);
    sourceSyncMessages.remove(source.id);
    final task = _syncSource(source);
    _sourceSyncs[source.id] = task;
    notifyListeners();
    return task.whenComplete(() {
      if (identical(_sourceSyncs[source.id], task)) {
        _sourceSyncs.remove(source.id);
      }
      if (!_disposed) notifyListeners();
    });
  }

  Future<bool> _sourceCanSync(SourceProfile source) async {
    if (_disposed || _cancelledSourceSyncs.contains(source.id)) return false;
    final current = await db.source(source.id);
    return !_disposed &&
        !_cancelledSourceSyncs.contains(source.id) &&
        current != null &&
        current.enabled &&
        current.kind == source.kind &&
        current.url == source.url &&
        current.username == source.username;
  }

  Future<void> _syncSource(SourceProfile source) async {
    try {
      if (!await _sourceCanSync(source)) return;
      await index.sync(source);
      if (!await _sourceCanSync(source) ||
          index.progress[source.id]?.state != 'completed') {
        return;
      }
      artwork.invalidate();
      sourceSyncMessages[source.id] = '正在同步歌单与收藏';
      notifyListeners();
      await cloud.refreshCloudForSource(source);
      if (!await _sourceCanSync(source)) return;
      await cloud.refreshStarredForSource(source);
      if (!await _sourceCanSync(source)) return;
      sourceSyncMessages.remove(source.id);
      if (source.kind == SourceKind.webdav) metadataEnricher.start(source);
    } catch (_) {
      if (!await _sourceCanSync(source)) return;
      sourceSyncMessages[source.id] = '同步未完成，保留原数据；可重试';
      rethrow;
    } finally {
      if (!_disposed) await reload();
    }
  }

  Future<void> updateConnection(
    SourceProfile source, {
    required String name,
    required String url,
    required String password,
    bool keepLogin = false,
    String? webdavBasePath,
    int? webdavMaxDepth,
  }) async {
    if (source.kind == SourceKind.plugin) throw StateError('插件音源请通过插件管理配置');
    final target = url.trim();
    final basePath = webdavBasePath ?? source.webdavBasePath;
    final maxDepth = webdavMaxDepth ?? source.webdavMaxDepth;
    final scopeChanged =
        source.kind == SourceKind.webdav &&
        (basePath != source.webdavBasePath ||
            maxDepth != source.webdavMaxDepth);
    if ((source.kind == SourceKind.subsonic ||
            source.kind == SourceKind.webdav) &&
        target != source.url) {
      throw StateError('此协议无法核对服务器稳定身份。更换地址请添加新来源，以隔离旧缓存和歌单');
    }
    if (keepLogin) {
      if (password.isNotEmpty) {
        throw ArgumentError('沿用现有登录时不能同时提交新凭据');
      }
      var changingScope = false;
      try {
        final changed = await connections.saveWithCurrentLogin(
          source,
          name: name,
          url: target,
          basePath: basePath,
          maxDepth: maxDepth,
          beforeScopeChange: () async {
            await index.cancelAndWait(source.id);
            await metadataEnricher.cancelAndWait(source.id);
            if (playback.currentRef?.sourceId == source.id) {
              await playback.pause();
            }
            playback.invalidateSource(source.id);
            plugins.beginSourceChange(source.id);
            changingScope = true;
          },
        );
        if (changed) artwork.invalidate();
        await reload(domains: {RefreshDomain.sources});
        if (changed) {
          final updated = await db.source(source.id);
          if (updated != null && updated.enabled) {
            await syncSourceForeground(updated);
          }
        }
      } finally {
        if (changingScope) plugins.endSourceChange(source.id);
      }
      return;
    }
    // Authenticate in a fresh namespace: old tokens never reach a new endpoint.
    final candidate = SourceProfile(
      id: const Uuid().v4(),
      name: name.trim(),
      kind: source.kind,
      url: target,
      username: source.username,
      webdavBasePath: basePath,
      webdavMaxDepth: maxDepth,
    );
    // Emby can restrict logins to devices it already recognizes.
    final adapter = source.kind == SourceKind.emby
        ? EmbyAdapter(candidate, vault, deviceId: source.id)
        : factory.create(candidate);
    try {
      if (source.kind == SourceKind.plex &&
          password.trim().isNotEmpty &&
          password.trim() != await vault.read(source.id, 'token')) {
        throw StateError('Plex 令牌可能对应其他账号；更换令牌请添加新来源');
      }
      // Explicit sign-in always uses exactly the submitted credential. In
      // particular, an empty password is not consent to forward a saved one.
      try {
        await adapter.login(password);
      } on HttpFailure catch (error) {
        if (source.kind == SourceKind.emby && error.status == 401) {
          throw const HttpFailure(401, 'Emby 登录验证失败，请核对地址、端口和原账号密码');
        }
        rethrow;
      }
      if (source.kind == SourceKind.emby ||
          source.kind == SourceKind.jellyfin ||
          source.kind == SourceKind.plex ||
          source.kind == SourceKind.fnMusic) {
        final oldServer = await vault.read(source.id, 'serverId');
        final newServer = await vault.read(candidate.id, 'serverId');
        final oldUser = await vault.read(source.id, 'userId');
        final newUser = await vault.read(candidate.id, 'userId');
        if ((oldServer != null && oldServer != newServer) ||
            (oldUser != null && oldUser != newUser) ||
            (target != source.url &&
                (oldServer == null || newServer == null))) {
          throw StateError('无法确认是原服务器和原账号，已保留原连接；请添加独立来源');
        }
      }
      if (scopeChanged || source.kind == SourceKind.fnMusic) {
        // fnOS scans hold a token snapshot. Drain the old scan before replacing
        // credentials or endpoint, not just when the source is disabled.
        await index.cancelAndWait(source.id);
      }
      if (scopeChanged) await metadataEnricher.cancelAndWait(source.id);
      if (playback.currentRef?.sourceId == source.id) await playback.pause();
      playback.invalidateSource(source.id);
      plugins.beginSourceChange(source.id);
      for (final key in ['token', 'password', 'userId', 'serverId']) {
        final value = await vault.read(candidate.id, key);
        if (value != null) await vault.write(source.id, key, value);
      }
      await db.putSource(
        SourceProfile(
          id: source.id,
          name: name.trim(),
          kind: source.kind,
          url: target,
          username: source.username,
          remoteUserId: source.remoteUserId,
          enabled: source.enabled,
          lastSync: source.lastSync,
          webdavBasePath: basePath,
          webdavMaxDepth: maxDepth,
        ),
      );
      artwork.invalidate();
      await reload();
      if (scopeChanged && source.enabled) {
        final updated = await db.source(source.id);
        if (updated != null) await syncSourceForeground(updated);
      }
    } finally {
      plugins.endSourceChange(source.id);
      adapter.close();
      await vault.delete(candidate.id);
    }
  }

  Future<void> syncAll() async {
    var failed = 0;
    for (final s in [...sources]) {
      if (!s.enabled || s.kind == SourceKind.local) continue;
      try {
        await syncSource(s);
      } catch (_) {
        failed++;
      }
    }
    await cloud.syncAll();
    await reload();
    if (failed > 0) throw StateError('$failed 个来源未能完成同步，原索引已保留');
  }

  Future<void> toggleSource(SourceProfile source) async {
    if (_disposed || !_sourceChanges.add(source.id)) return;
    _lastAutoSyncAttempt[source.id] = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
    try {
      await connections.toggle(source.id);
    } finally {
      _sourceChanges.remove(source.id);
      await reload();
    }
  }

  Future<void> _suspendSource(SourceProfile source) async {
    plugins.invalidateSourceRoute(source.id);
    if (_foregroundSourceId == source.id) _interruptForegroundSync();
    _cancelledSourceSyncs.add(source.id);
    cloud.cancelRefresh(source.id);
    sourceSyncMessages.remove(source.id);
    metadataEnricher.cancel(source.id);
    playback.invalidateSource(source.id);
    if (playback.currentRef?.sourceId == source.id) await playback.pause();
    index.cancel(source.id);
    proxy.revokeSource(source.id);
    artwork.suspendSource(source.id);
    lyrics.suspendSource(source.id);
    await jobs.sourceUnavailable(source.id);
    await cache.cancelSource(source.id);
    await index.cancelAndWait(source.id);
    await metadataEnricher.cancelAndWait(source.id);
    await _sourceSyncs[source.id]?.catchError((Object _) {});
    await cloud.drainSource(source.id);
  }

  Future<void> deleteSource(SourceProfile source) async {
    await db.db.update(
      'sources',
      {'enabled': 0},
      where: 'id=?',
      whereArgs: [source.id],
    );
    await _suspendSource(source);
    if (playback.currentRef?.sourceId == source.id) {
      await playback.pause();
      await playback.stopCurrentOutput(sourceId: source.id);
    }
    await jobs.cancelAffected(sourceId: source.id);
    await cache.clear(sourceId: source.id);
    await listeningAnalytics.forgetSource(source.id);
    await history.forgetSource(source.id);
    await cloud.removeSourceData(source.id);
    await artwork.clearSource(source.id);
    await lyrics.clearSource(source.id);
    await vault.delete(source.id);
    await reload();
    if (Platform.isAndroid && source.url.startsWith('content://')) {
      // Only managed SAF copies may be removed. Never touch the user's folder.
      try {
        final managed = Directory(p.join(root.path, 'saf', source.id));
        if (await managed.exists()) await managed.delete(recursive: true);
        if (!sources.any((other) => other.url == source.url)) {
          await AndroidLocalFolders.release(Uri.parse(source.url));
        }
      } catch (_) {
        diagnostics.record(
          'local_library',
          'cleanup_failed',
          details: {'reason': 'filesystem_error'},
        );
      }
    }
  }

  Future<void> toggleBlacklist(Track ref) async {
    if(ref.displayOnly)throw StateError('此媒体未关联曲库');
    await db.setBlocked(ref.ref, !await db.blocked(ref.ref));
    await reload(domains: {RefreshDomain.blacklist});
  }

  String favoritePlaylistId(Track track) {
    final source = sources.where((s) => s.id == track.ref.sourceId).firstOrNull;
    return cloudFavoritesByDefault && source?.kind.cloudFavorites == true
        ? PlaylistSyncService.cloudFavoriteId(source!.id)
        : 'favorites';
  }

  Future<void> toggleFavorite(Track track) async {
    if(track.displayOnly)throw StateError('此媒体未关联曲库');
    final id = favoritePlaylistId(track);
    if (id == 'favorites') return localPlaylists.toggleFavorite(track.ref);
    await cloud.toggleFavorite(track.ref, cloud: true);
    await reload(domains: {
      RefreshDomain.playlists,
      RefreshDomain.recommendations,
    });
  }

  Future<void> movePlaylistDisplay(String id, String targetId) async {
    await db.movePlaylistDisplay(id, targetId);
    await reload(domains: {RefreshDomain.playlists});
  }

  Future<void> addPlaylist(String name, {SourceProfile? cloudSource}) async {
    if (cloudSource == null) {
      await localPlaylists.create(name);
      return;
    } else {
      await cloud.createCloud(cloudSource, name);
    }
    await reload(domains: {RefreshDomain.playlists});
  }

  Future<int> importPlaylistJson(Stream<List<int>> bytes) async {
    final playlist = await PlaylistJson.read(bytes);
    if (_disposed) throw StateError('应用正在关闭');
    await cloud.newLocal(
      playlist.name,
      keys: [for (final track in playlist.tracks) track.key],
    );
    await reload(domains: {RefreshDomain.playlists});
    return playlist.tracks.length;
  }

  Future<PlaylistJson> exportPlaylistJson(String id) async {
    final snapshot = await db.playlistExportSnapshot(id);
    if (snapshot == null) throw StateError('歌单已移除');
    final name = snapshot.name.trim();
    return PlaylistJson(
      name.isEmpty ? '未命名歌单' : name,
      snapshot.keys.map(TrackRef.parse).toList(),
    );
  }

  Future<void> setPlaylistKeys(
    PlaylistModel playlist,
    List<String> keys,
  ) async {
    await cloud.editLocal(playlist.id, keys);
    await reload(domains: {
      RefreshDomain.playlists,
      if (playlist.kind == PlaylistKind.favorites) RefreshDomain.recommendations,
    });
    if (playlist.kind == PlaylistKind.cloud) {
      await cloud.syncOne(playlist.id);
      await reload(domains: {RefreshDomain.playlists});
    }
  }

  Future<void> removePlaylistEntry(
    PlaylistModel playlist,
    String entryId,
  ) async {
    await cloud.removeEntry(playlist.id, entryId);
    await reload(domains: {
      RefreshDomain.playlists,
      if (playlist.kind == PlaylistKind.favorites) RefreshDomain.recommendations,
    });
    if (playlist.kind == PlaylistKind.cloud) {
      await cloud.syncOne(playlist.id);
      await reload(domains: {RefreshDomain.playlists});
    }
  }

  Future<void> syncPlaylist(PlaylistModel playlist) async {
    await cloud.syncOne(playlist.id);
    await reload(domains: {RefreshDomain.playlists});
  }

  Future<void> copyPlaylist(
    PlaylistModel playlist, {
    SourceProfile? target,
  }) async {
    if (target == null) {
      await cloud.copyToLocal(playlist, '${playlist.name} · 本地副本');
    } else {
      await cloud.copyToCloud(playlist, target, '${playlist.name} · 云端副本');
    }
    await reload(domains: {RefreshDomain.playlists});
  }

  Future<void> deletePlaylist(
    PlaylistModel playlist, {
    bool remote = false,
  }) async {
    if (remote) {
      await cloud.deleteRemoteOnline(playlist);
    } else {
      await cloud.deleteLocal(playlist.id);
    }
    await reload(domains: {RefreshDomain.playlists});
  }

  Future<int> enqueuePlaylist(PlaylistModel playlist) async {
    final refs = (await db.playlistKeys(playlist.id))
        .map(TrackRef.parse)
        .toList();
    await playbackTarget.enqueueAll(refs);
    return refs.length;
  }

  Future<void> cachePlaylist(PlaylistModel playlist) async {
    final refs = (await db.playlistKeys(playlist.id))
        .map(TrackRef.parse)
        .where(
          (r) => sources.any(
            (s) => s.id == r.sourceId && s.kind != SourceKind.local,
          ),
        )
        .toList();
    await jobs.schedule(playlist.name, refs);
    notifyListeners();
  }

  void _pluginBackgrounded() {
    if (!_appForeground) return;
    _appForeground = false;
    plugins.emit('app.backgrounded');
  }

  Future<List<TrackCandidate>?> _provideRecommendationCandidates(bool personal,int limit) async {
    const point=PluginExtensionPoint.recommendationCandidates;
    if(_disposed || !plugins.hasActiveExtension(point))return null;
    final revision=plugins.extensionRevision.value;
    final raw=await plugins.invokeSelectedExtension(point,{'kind':'tracks','limit':limit});
    if(raw is! List || raw.length>limit || _disposed || plugins.extensionRevision.value!=revision)return null;
    final refs=<TrackRef>{for(final item in raw)TrackRef(item['sourceId'] as String,item['id'] as String)};
    final result=await recommendationRepository.candidatesForRefs(refs.toList(),personal:personal);
    return !_disposed && plugins.extensionRevision.value==revision?result:null;
  }

  /// Explicitly selected search provider, independently paged; the original
  /// catalog search and its queue stay intact.
  Future<({List<Track> tracks,bool more})?> pluginSearch(String query,String? sourceId,int offset)async{
    const point=PluginExtensionPoint.searchResults;
    if(_disposed || !plugins.hasActiveExtension(point))return null;
    final revision=plugins.extensionRevision.value;
    const limit=100;
    final raw=await plugins.invokeSelectedExtension(point,{'query':query,'sourceId':sourceId,'offset':offset,'limit':limit});
    if(raw is! List || raw.length>limit)return null;
    bool current()=>!_disposed && plugins.extensionRevision.value==revision;
    final refs=<TrackRef>{};
    final tracks=<Track>[];
    for(final item in raw){
      if(!current())return null;
      final ref=TrackRef(item['sourceId'] as String,item['id'] as String);
      if((sourceId!=null && ref.sourceId!=sourceId)||!refs.add(ref))continue;
      final track=await db.track(ref);
      if(track!=null && !track.missing && (await db.source(ref.sourceId))?.enabled==true && !await db.blocked(ref)){
        tracks.add(track);
      }
    }
    return current()?(tracks:tracks,more:raw.length==limit):null;
  }

  Future<List<int>?> _provideArtwork(Track track,bool artist)async{
    const point=PluginExtensionPoint.artworkProvider;
    if(_disposed || !plugins.hasActiveExtension(point))return null;
    final revision=plugins.extensionRevision.value;
    final raw=await plugins.invokeSelectedExtension(point,{
      'ref':{'sourceId':track.ref.sourceId,'id':track.ref.id},
      'title':track.title,'artist':track.artist,'album':track.album,'durationMs':track.durationMs,
      'kind':artist?'artist':'cover',
    });
    if(raw is! String || _disposed || plugins.extensionRevision.value!=revision ||
        (await db.source(track.ref.sourceId))?.enabled!=true)return null;
    if(_disposed || plugins.extensionRevision.value!=revision)return null;
    try{return base64Decode(raw);}on FormatException{return null;}
  }

  Future<Object?> _orderRecommendations(String kind,List<Track> tracks) async {
    const point=PluginExtensionPoint.recommendationOrder;
    if(_disposed || !plugins.hasActiveExtension(point))return null;
    final revision=plugins.extensionRevision.value;
    bool current()=>!_disposed && plugins.enabled && plugins.extensionRevision.value==revision;
    Future<bool> visible() async {
      for(final id in tracks.map((t)=>t.ref.sourceId).toSet()) {
        final source=await db.source(id);
        if(!current() || source==null || !source.enabled)return false;
      }
      return current();
    }
    if(!await visible())return null;
    final result=await plugins.invokeSelectedExtension(point,{
      'kind':kind,
      'items':[for(final t in tracks){'ref':{'sourceId':t.ref.sourceId,'id':t.ref.id},
        'title':t.title,'artist':t.artist,'album':t.album,'durationMs':t.durationMs}],
    });
    return await visible()?result:null;
  }

  Future<String?> loadLyrics(Track track, {bool forceRefresh = false}) =>
      lyrics.load(track, forceRefresh: forceRefresh);

  /// Display only. Never persist plugin output or send it to song-reference
  /// consumers; raw lyrics and manual imports keep their existing precedence.
  Future<String?> loadDisplayLyrics(Track track, {bool forceRefresh = false}) async {
    if(track.displayOnly)return track.displayLyrics;
    final revision = plugins.extensionRevision.value;
    final original = await loadLyrics(track, forceRefresh: forceRefresh);
    bool current() => plugins.enabled && !_disposed &&
        plugins.extensionRevision.value == revision;
    if (!current()) return original;
    final missing = original == null || original.trim().isEmpty;
    final provide = missing && plugins.hasActiveExtension(PluginExtensionPoint.lyricsProvider);
    final transform = plugins.hasActiveExtension(PluginExtensionPoint.lyricsTransform);
    if (!provide && !transform) return original;
    // Unlike raw cached lyrics, sending metadata to a third party extension
    // requires a still enabled source at each dispatch.
    Future<bool> sourceAvailable() async {
      if (!current()) return false;
      final source = await db.source(track.ref.sourceId);
      return current() && source != null && source.enabled;
    }
    try {
      if (!await sourceAvailable()) return original;
      final context = {
        'ref': {'sourceId': track.ref.sourceId, 'id': track.ref.id},
        'title': track.title, 'artist': track.artist, 'album': track.album,
        'durationMs': track.durationMs,
      };
      var displayed = original;
      if (provide) {
        final provided = await plugins.invokeSelectedExtension(
          PluginExtensionPoint.lyricsProvider, context,
        );
        if (provided is String) displayed = provided;
      }
      if (!current()) return original;
      if (transform && PluginExtensionPoint.lyricsTransform.accepts(displayed)) {
        if (provide && !await sourceAvailable()) return original;
        final transformed = await plugins.invokeSelectedExtension(
          PluginExtensionPoint.lyricsTransform,
          {'value': displayed, 'context': context},
        );
        if (transformed is String) displayed = transformed;
      }
      return await sourceAvailable() ? displayed : original;
    } catch (_) {
      // Optional extensions never replace a valid native result with an error.
      return original;
    }
  }

  Future<PenpalSongReference> referencePenpalSong(Track track) async {
    if(track.displayOnly)throw StateError('此媒体未关联曲库');
    var text = '';
    try {
      final source = await loadLyrics(track);
      if (source != null) text = lyricsForSongReference(source);
    } catch (_) {
      // A song can still be shared when its source cannot provide lyrics.
    }
    return PenpalSongReference(
      ref: track.ref,
      title: track.title.trim().isEmpty ? '未命名歌曲' : track.title,
      artist: track.artist,
      album: track.album,
      durationMs: track.durationMs,
      lyrics: text,
    );
  }

  Future<void> attachLyrics(Track track) async {
    if(track.displayOnly)throw StateError('此媒体未关联曲库');
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['lrc', 'txt'],
    );
    if (picked?.path == null) return;
    await importLyricsFile(track, File(picked!.path!));
  }

  Future<void> importLyricsFile(Track track, File original) async {
    await lyrics.importFile(track, original);
    notifyListeners();
  }

  Future<void> cacheTrack(Track track) async {
    final source = await db.source(track.ref.sourceId);
    if (source != null) await jobs.schedule(track.title, [track.ref]);
  }

  Future<UpdateCheck> checkForUpdates({bool beta = false}) =>
      AppUpdates(mirror: apiSettings.githubMirror).check(beta: beta);

  void _apiChanged() {
    if (!_disposed) notifyListeners();
  }

  Future<void> clearCache({String? sourceId, Set<String>? keys}) async {
    await jobs.cancelAffected(sourceId: sourceId, trackKeys: keys);
    await cache.clear(sourceId: sourceId, keys: keys);
    if (keys != null) {
      await assets.clearTracks(keys);
    } else {
      await assets.clear(sourceId: sourceId);
    }
    notifyListeners();
  }

  Future<void> importLocalFiles() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'flac', 'ogg', 'opus', 'wav', 'm4a', 'aac'],
    );
    if (picked.isEmpty) return;
    var local = sources
        .where((s) => s.kind == SourceKind.local && s.url == 'file:///')
        .firstOrNull;
    local ??= const SourceProfile(
      id: 'local',
      name: '本地音乐',
      kind: SourceKind.local,
      url: 'file:///',
      username: '',
    );
    await db.putSource(local);
    final old = await db.tracks(sourceId: local.id, includeMissing: true);
    final entries = {for (final t in old) t.ref.id: t};
    for (final item in picked) {
      final path = item.path;
      if (path == null) continue;
      var f = File(path);
      if (!await f.exists()) continue;
      final scanner = LocalLibrary(root);
      f = await scanner.ownAndroidImport(f);
      final track = await scanner.read(f, local.id);
      entries[track.ref.id] = track;
    }
    await db.replaceSourceTracks(local.id, entries.values.toList());
    await reload();
  }

  Future<void> importLocalFolder() async {
    diagnostics.record('local_library', 'folder_picker_started');
    if (Platform.isAndroid) {
      try {
        final folder = await AndroidLocalFolders.pick();
        if (folder == null) {
          diagnostics.record('local_library', 'folder_picker_cancelled');
          return;
        }
        final id = const Uuid().v4();
        final source = SourceProfile(
          id: id,
          name: folder.name,
          kind: SourceKind.local,
          url: folder.uri.toString(),
          username: '',
        );
        diagnostics.record(
          'local_library',
          'folder_selected',
          details: {'stage': 'saf'},
        );
        try {
          await busyRun(() async {
            diagnostics.record(
              'local_library',
              'scan_started',
              details: {'stage': 'saf'},
            );
            final scan = await AndroidLocalFolders.scan(
              uri: folder.uri,
              sourceId: id,
              root: root,
            );
            diagnostics.record(
              'local_library',
              'scan_completed',
              details: {
                'stage': 'saf',
                'result_count': scan.files.length,
                'visited_count': scan.visitedCount,
                'copied_count': scan.copiedCount,
                'reused_count': scan.reusedCount,
              },
            );
            if (scan.files.isEmpty) {
              throw StateError('所选文件夹没有识别到支持的音频文件；未添加空音乐源');
            }
            final tracks = await scan.buildTracks(LocalLibrary(root), id, []);
            await db.putSource(source);
            try {
              await db.replaceSourceTracks(id, tracks);
            } catch (_) {
              await db.removeSourceData(id);
              rethrow;
            }
          });
        } catch (_) {
          final staged = Directory(p.join(root.path, 'saf', id));
          if (await staged.exists()) {
            try {
              await staged.delete(recursive: true);
            } catch (_) {}
          }
          if (!sources.any((entry) => entry.url == folder.uri.toString())) {
            try {
              await AndroidLocalFolders.release(folder.uri);
            } catch (_) {}
          }
          rethrow;
        }
      } catch (error) {
        _logLocalFolderError(error, 'import');
        rethrow;
      }
      return;
    }

    // Windows/Linux keep direct filesystem browsing; no Android SAF URI here.
    try {
      final path = await FilePicker.getDirectoryPath();
      if (path == null) {
        diagnostics.record('local_library', 'folder_picker_cancelled');
        return;
      }
      final folder = Directory(path);
      diagnostics.record(
        'local_library',
        'folder_selected',
        details: {'directory_exists': await folder.exists()},
      );
      final id = const Uuid().v4();
      final source = SourceProfile(
        id: id,
        name: p.basename(path),
        kind: SourceKind.local,
        url: folder.uri.toString(),
        username: '',
      );
      await busyRun(() async {
        diagnostics.record('local_library', 'scan_started');
        final tracks = await LocalLibrary(root).scan(folder, id, []);
        diagnostics.record(
          'local_library',
          'scan_completed',
          details: {'result_count': tracks.length},
        );
        if (tracks.isEmpty) {
          throw StateError('该文件夹没有可识别的音频文件');
        }
        await db.putSource(source);
        await db.replaceSourceTracks(id, tracks);
      });
    } catch (error) {
      _logLocalFolderError(error, 'import');
      rethrow;
    }
  }

  Future<void> rescanLocal(SourceProfile source) async {
    if (source.url == 'file:///') return;
    if (Platform.isAndroid && source.url.startsWith('content://')) {
      try {
        await busyRun(() async {
          diagnostics.record(
            'local_library',
            'rescan_started',
            details: {'stage': 'saf'},
          );
          final old = await db.tracks(
            sourceId: source.id,
            includeMissing: true,
          );
          final scan = await AndroidLocalFolders.scan(
            uri: Uri.parse(source.url),
            sourceId: source.id,
            root: root,
          );
          diagnostics.record(
            'local_library',
            'scan_completed',
            details: {
              'stage': 'saf',
              'result_count': scan.files.length,
              'visited_count': scan.visitedCount,
              'copied_count': scan.copiedCount,
              'reused_count': scan.reusedCount,
            },
          );
          if (scan.files.isEmpty) {
            throw StateError('文件夹扫描得到 0 首，原曲库已保留；请检查目录访问权限和文件');
          }
          final tracks = await scan.buildTracks(
            LocalLibrary(root),
            source.id,
            old,
          );
          await db.replaceSourceTracks(source.id, tracks);
        });
      } catch (error) {
        _logLocalFolderError(error, 'rescan');
        rethrow;
      }
      return;
    }
    // Existing file:// sources, including desktop folders, are unchanged.
    diagnostics.record('local_library', 'rescan_started');
    try {
      await busyRun(() async {
        final old = await db.tracks(sourceId: source.id, includeMissing: true);
        final folder = Directory.fromUri(Uri.parse(source.url));
        diagnostics.record(
          'local_library',
          'folder_selected',
          details: {'directory_exists': await folder.exists()},
        );
        final tracks = await LocalLibrary(root).scan(folder, source.id, old);
        diagnostics.record(
          'local_library',
          'scan_completed',
          details: {'result_count': tracks.length},
        );
        if (tracks.isEmpty && old.isNotEmpty) {
          throw StateError('文件夹扫描得到 0 首，已保留原有音乐库');
        }
        await db.replaceSourceTracks(source.id, tracks);
      });
    } catch (error) {
      _logLocalFolderError(error, 'rescan');
      rethrow;
    }
  }

  void _logLocalFolderError(Object error, String stage) {
    final reason = error is PlatformException
        ? switch (error.code) {
            'permission_denied' => 'permission_denied',
            'file_missing' => 'file_missing',
            'io_error' => 'filesystem_error',
            _ => 'provider_error',
          }
        : error is FileSystemException
        ? (error.osError?.errorCode == 13
              ? 'permission_denied'
              : 'filesystem_error')
        : 'scan_error';
    final code = error is FileSystemException ? error.osError?.errorCode : null;
    diagnostics.record(
      'local_library',
      'scan_failed',
      details: {
        'stage': stage,
        'reason': reason,
        if (code != null && code >= 0) 'os_error_code': code,
      },
    );
  }

  Future<void> setDiagnosticLogging(bool value) async {
    if (_disposed) return;
    await db.setSetting('diagnostic_logs_enabled', value.toString());
    await diagnostics.setEnabled(value);
    await playback.setNativeDiagnostics(value);
    notifyListeners();
  }

  Future<void> clearDiagnosticLogs() async {
    await diagnostics.clear();
    notifyListeners();
  }

  Future<void> disposeAsync() {
    final existing = _disposeTask;
    if (existing != null) return existing;
    _disposed = true;
    return _disposeTask = Future<void>.microtask(_disposeAsync);
  }

  Future<void> _disposeAsync() async {
    _autoSyncTimer?.cancel();
    _catalogRefreshTimer?.cancel();
    // Revoke guest access and drain host operations before closing services.
    _pluginMusicEvents?.dispose();
    _pluginMusicEvents = null;
    _interruptForegroundSync();
    final cloudStopped = cloud.shutdown();
    playbackTarget.dispose();
    await _librarySortKeys.shutdown();
    await plugins.shutdown().catchError((Object _) {});
    final metadataStopped = metadataEnricher.shutdown();
    _sleepLifecycle?.dispose();
    await sleepTimer.shutdown();
    desktop?.dispose();
    history.removeListener(_indexChanged);
    apiSettings.removeListener(_apiChanged);
    lrcApi.dispose();
    await penpalChat.shutdown();
    await rpJournal.shutdown();
    await apiSettings.cards.shutdown();
    apiSettings.dispose();
    userProfile.dispose();
    await listeningAnalytics.shutdown();
    await recommendations.shutdown();
    await penpalMemory.shutdown();
    await history.shutdown();
    await searchHistory.shutdown();
    index.removeListener(_indexChanged);
    await index.shutdown();
    for (final id in _sourceSyncs.keys.toList()) {
      cloud.cancelRefresh(id);
    }
    await Future.wait(
      _sourceSyncs.values.toList().map(
        (task) => task.catchError((Object _) {}),
      ),
    );
    await _backgroundResumeTask?.catchError((Object _) {});
    await _foregroundSyncTask?.catchError((Object _) {});
    await _autoSyncTask?.catchError((Object _) {});
    await _reloadTask?.catchError((Object _) {});
    await cloudStopped;
    await connections.shutdown();
    await jobs.shutdown();
    await desktopLyrics.shutdown();
    await playback.shutdown();
    await proxy.dispose();
    await cache.shutdown();
    await webDavTags.shutdown();
    await metadataStopped;
    await artwork.shutdown();
    await lyrics.shutdown();
    await assets.shutdown();
    await desktopPreferences.shutdown();
    await appearance.shutdown();
    await playerLayouts.shutdown();
    await diagnostics.shutdown();
    await db.close();
    await syncForeground.stop();
    syncForeground.dispose();
    catalogListenable.dispose();
    playlistDataListenable.dispose();
    recommendationListenable.dispose();
  }
}
