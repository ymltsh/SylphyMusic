/// Public events and their required permissions. Targeted events are not
/// broadcast by the manager. Keep this list in sync with the SDK.
const pluginEvents = <String, String?>{
  'app.started': null,
  'app.resumed': null,
  'config.changed': null,
  'sources.config.changed': 'sources.configure',
  'task.fired': 'tasks.schedule',
  'files.imported': 'files.import',
  'network.websocket.message': 'network.websocket',
  'network.websocket.closed': 'network.websocket',
  'lan.connected': 'lan.connect',
  'lan.message': 'lan.connect',
  'lan.disconnected': 'lan.connect',
  'player.boundary': 'player.read',
  'history.changed': 'history.read',
  'sources.changed': 'sources.read',
  'favorites.invalidated': 'favorites.read',
  'player.trackChanged': 'player.read',
  'player.stateChanged': 'player.read',
  'player.queueChanged': 'player.read',
  'player.parametersChanged': 'player.read',
  'library.changed': 'library.read',
  'playlists.invalidated': 'playlists.read',
};

const broadcastPluginEvents = {
  'app.resumed',
  'player.boundary',
  'history.changed',
  'sources.changed',
  'favorites.invalidated',
  'player.trackChanged',
  'player.stateChanged',
  'player.queueChanged',
  'player.parametersChanged',
  'library.changed',
  'playlists.invalidated',
};
