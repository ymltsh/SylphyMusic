import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import '../../lib/core/models.dart';
import '../../lib/data/app_db.dart';
import '../../lib/data/library_catalog.dart';
import '../../lib/services/cloud_sync.dart';
import '../../lib/services/playback.dart';
import '../../lib/services/sources.dart';
import '../../lib/plugins/plugin_host.dart';
import '../../lib/plugins/plugin_music_api.dart';

// Data-only APIs must not touch the playback engine.
class _UnusedPlayback implements PlaybackCoordinator {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late AppDb db;
  late PlaylistSyncService cloud;
  late PluginHost host;
  const one = TrackRef('a','one'), two = TrackRef('a','two');
  Map<String,Object?> ref(TrackRef r) => {'sourceId':r.sourceId,'id':r.id};

  setUp(() async {
    root = await Directory.systemTemp.createTemp('sylphy-plugin-data-');
    db = AppDb(root);
    await db.open();
    await db.putSource(SourceProfile(id:'a',name:'A',kind:SourceKind.emby,url:'https://example.invalid',username:'a'));
    await db.putSource(SourceProfile(id:'b',name:'B',kind:SourceKind.emby,url:'https://example.invalid',username:'b'));
    Track track(TrackRef r) => Track(ref:r,title:r.id,artist:'Artist',album:'Album',year:2020,durationMs:1000);
    await db.replaceSourceTracks('a',[track(one),track(two)]);
    await db.replaceSourceTracks('b',[track(const TrackRef('b','hidden'))]);
    await db.putSource(SourceProfile(id:'b',name:'B',kind:SourceKind.emby,url:'https://example.invalid',username:'b',enabled:false));
    cloud = PlaylistSyncService(db,AdapterFactory(const AuthVault()));
    host = PluginHost();
    PluginMusicApi(db:db,catalog:LibraryCatalog(db),playback:_UnusedPlayback(),
      cloud:cloud,reload:() async {},playlists:()=>[]).register(host);
  });
  tearDown(() async {
    host.close();
    await cloud.shutdown();
    await db.close();
    await root.delete(recursive:true);
  });

  test('catalog group drilldown follows host visibility and permission', () async {
    final owner = host.open('test.library',{'library.read'});
    final denied = host.open('test.denied',{});
    await db.setBlocked(two,true);
    for (final kind in ['album','artist']) {
      final result = await host.invoke(owner,'library.groups',{'kind':kind}) as Map;
      final row = (result['items'] as List).single as Map;
      expect(row['trackCount'],1);
      final tracks = await host.invoke(owner,'library.search',{'group':{'kind':kind,'key':row['key']}}) as Map;
      expect((tracks['items'] as List).single['ref'],ref(one));
    }
    await expectLater(host.invoke(denied,'library.groups',{'kind':'album'}),throwsA(isA<PluginException>()));
    await expectLater(host.invoke(owner,'library.groups',{'kind':'folder'}),throwsA(isA<PluginException>()));
  });

  test('local playlist replacement, separate deletion grant and favorites pagination', () async {
    final editor = host.open('test.edit',{'playlists.edit'});
    final deleter = host.open('test.delete',{'playlists.delete'});
    final reader = host.open('test.favorites',{'favorites.read'});
    await db.putPlaylist(const PlaylistModel(id:'local',name:'Local',kind:PlaylistKind.local));
    await db.putPlaylist(const PlaylistModel(id:'cloud',name:'Cloud',kind:PlaylistKind.cloud,sourceId:'a'));
    await db.appendLocalPlaylistEntries('local',[one]);
    expect(await host.invoke(editor,'playlists.replace',{'id':'local','tracks':[ref(two),ref(one)]}),isTrue);
    expect(await db.playlistKeys('local'),[two.key,one.key]);
    await expectLater(host.invoke(editor,'playlists.delete',{'id':'local'}),throwsA(isA<PluginException>()));
    for (final id in ['cloud','favorites']) {
      await expectLater(host.invoke(editor,'playlists.replace',{'id':id,'tracks':[]}),throwsA(isA<PluginException>()));
      await expectLater(host.invoke(deleter,'playlists.delete',{'id':id}),throwsA(isA<PluginException>()));
    }
    expect(await host.invoke(deleter,'playlists.delete',{'id':'local'}),isTrue);
    expect(await db.playlist('local'),isNull);
    expect(await db.playlist('cloud'),isNotNull);
    await db.setLocalFavorite(one,true);
    await db.setLocalFavorite(two,true);
    final page = await host.invoke(reader,'favorites.listLocal',{'limit':1}) as Map;
    expect(page['items'],hasLength(1));
    expect(page['nextOffset'],1);
    final last = await host.invoke(reader,'favorites.listLocal',{'offset':1,'limit':1}) as Map;
    expect(last['items'],hasLength(1));
    expect(last['nextOffset'],isNull);
  });
}
