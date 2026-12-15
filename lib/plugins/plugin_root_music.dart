import '../core/models.dart';
import '../data/library_catalog.dart';
import 'plugin_host.dart';
import 'plugin_root_value.dart';

abstract final class RootMusic {
  static final ref = RootValue<TrackRef>('TrackRef', (v) {
    if (v is! Map || v.length != 2) throw const FormatException();
    final source = v['sourceId'] as String, id = v['id'] as String;
    if (source.isEmpty || id.isEmpty) throw const FormatException();
    return TrackRef(source, id);
  }, (v) => {'sourceId': v.sourceId, 'id': v.id});

  static final duration = RootValue<Duration>('milliseconds', (v) {
    if (v is! int || v < 0 || v > 9223372036854775)
      throw const FormatException();
    return Duration(milliseconds: v);
  }, (v) => v.inMilliseconds);

  static final query = RootValue<CatalogQuery>(
    'CatalogQuery',
    (v) {
      if (v is! Map ||
          !const {
            'view',
            'search',
            'sourceId',
            'sort',
            'descending',
            'groupKind',
            'groupKey',
            'blocked',
            'namedAlbumsOnly',
          }.containsAll(v.keys)) {
        throw const FormatException();
      }
      final view = v['view'] ?? 0;
      final group = v['groupKind'];
      final sort = v['sort'] ?? 'name';
      if (view is! int ||
          view < 0 ||
          view > 3 ||
          !const {null, 'album', 'artist', 'folder'}.contains(group) ||
          !const {
            'name',
            'added',
            'track_number',
            'artist',
            'album',
            'year',
            'duration',
          }.contains(sort)) {
        throw const FormatException();
      }
      return CatalogQuery(
        view: view,
        search: v['search'] as String? ?? '',
        sourceId: v['sourceId'] as String?,
        sort: sort as String,
        descending: v['descending'] as bool? ?? false,
        groupKind: group as String?,
        groupKey: v['groupKey'] as String?,
        blocked: v['blocked'] as bool? ?? false,
        namedAlbumsOnly: v['namedAlbumsOnly'] as bool? ?? false,
      );
    },
    (q) => {
      'view': q.view,
      'search': q.search,
      'sourceId': q.sourceId,
      'sort': q.sort,
      'descending': q.descending,
      'groupKind': q.groupKind,
      'groupKey': q.groupKey,
      'blocked': q.blocked,
      'namedAlbumsOnly': q.namedAlbumsOnly,
    },
  );

  static Map<String, Object?> track(Track t) => {
    'ref': t.libraryRef == null ? null : ref.encode(t.libraryRef!),
    'title': t.title,
    'artist': t.artist,
    'album': t.album,
    'durationMs': t.durationMs,
    'year': t.year,
    'missing': t.missing,
  };

  // Never pass a domain object, raw source metadata or sync state to JS.
  static Object? project(Object? value) {
    if (value is Track) return track(value);
    if (value is PlaylistModel)
      return {'id': value.id, 'name': value.name, 'kind': value.kind.name};
    if (value is CatalogPage)
      return {
        'total': value.total,
        'rows': [
          for (final row in value.rows)
            {
              'track': track(row.track),
              'count': row.count,
              'isFolder': row.isFolder,
            },
        ],
      };
    return value;
  }

  static CatalogPage reorder(CatalogPage page, Object? order) {
    if (order is! List ||
        order.length != page.rows.length ||
        order.any((i) => i is! int || i < 0 || i >= page.rows.length) ||
        order.toSet().length != order.length)
      throw const PluginException('invalid_argument');
    return CatalogPage([
      for (final index in order) page.rows[index as int],
    ], page.total);
  }
}
