import 'root_contract.dart';
import '../data/app_db.dart';
import '../services/cloud_sync.dart';
import 'models.dart';

/// The local-only operations shared by the picker, library and playlist UI.
/// Remote synchronization and account selection remain with the caller.
@rootModule
class LocalPlaylistActions {
  LocalPlaylistActions(this.db, this.cloud, this.reload);
  final AppDb db;
  final PlaylistSyncService cloud;
  final Future<void> Function() reload;

  Future<PlaylistModel> create(String name, {List<TrackRef>? tracks}) async {
    if (name.trim().isEmpty) throw ArgumentError('歌单名称不能为空');
    final model = await cloud.newLocal(
      name,
      keys: [for (final t in tracks ?? const <TrackRef>[]) t.key],
    );
    await reload();
    return model;
  }

  Future<void> rename(String id, String name) async {
    if ((await db.playlist(id))?.kind != PlaylistKind.local) {
      throw StateError('本地歌单不存在');
    }
    await cloud.renameLocal(id, name);
    await reload();
  }

  Future<void> append(String id, List<TrackRef> tracks) async {
    await db.appendLocalPlaylistEntries(id, tracks);
    await reload();
  }

  Future<void> toggleFavorite(TrackRef ref) async {
    await cloud.toggleFavorite(ref, cloud: false);
    await reload();
  }
}
