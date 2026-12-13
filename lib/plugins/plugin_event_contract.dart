/// Public events and their required permissions. Targeted events are not
/// broadcast by the manager. Keep this list in sync with the SDK.
const pluginEvents = <String, String?>{
  'app.started': null,
  'app.resumed': null,
  'config.changed': null,
  'sources.config.changed': 'sources.configure',
  'task.fired': 'tasks.schedule',
  'network.websocket.message': 'network.websocket',
  'network.websocket.closed': 'network.websocket',
  'lan.connected': 'lan.connect',
  'lan.message': 'lan.connect',
  'lan.disconnected': 'lan.connect',
  'player.trackChanged': 'player.read',
  'player.stateChanged': 'player.read',
  'player.queueChanged': 'player.read',
  'player.parametersChanged': 'player.read',
  'library.changed': 'library.read',
  'playlists.invalidated': 'playlists.read',
};

const broadcastPluginEvents = {
  'app.resumed',
  'player.trackChanged',
  'player.stateChanged',
  'player.queueChanged',
  'player.parametersChanged',
  'library.changed',
  'playlists.invalidated',
};
