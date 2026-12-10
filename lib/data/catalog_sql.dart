// Keep the indexed expressions identical to the catalog query expressions.
String catalogArtistKey([String columnPrefix = '']) =>
    'lower(trim(${columnPrefix}artist))';

String catalogAlbumKey([String columnPrefix = '']) =>
    "lower(trim(CASE WHEN ${columnPrefix}album_artist='' "
    'THEN ${columnPrefix}artist ELSE ${columnPrefix}album_artist END))'
    " || '|' || lower(trim(${columnPrefix}album))";
