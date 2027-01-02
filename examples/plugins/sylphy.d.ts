// Experimental SylphyMusic API 0.2.0. Bundled classic JS script; no Node globals.
type SylphyJson = null | boolean | number | string | SylphyJson[] | {[key: string]: SylphyJson};
type SylphyRootType = "bool" | "int" | "double" | "String" | "argb32" |
  "TrackRef" | "CatalogQuery" | "milliseconds" | "LibraryViewPreferences" | "PlayerLayout" | string[] |
  {nullable:SylphyRootType} | {list:SylphyRootType} | {map:SylphyRootType};
type SylphyRootTrack = {ref:SylphyTrackRef|null; title:string; artist:string; album:string; durationMs:number; year:number; missing:boolean};
type SylphyRootQuery = {view?:0|1|2|3; search?:string; sourceId?:string|null; sort?:string; descending?:boolean; groupKind?:"album"|"artist"|"folder"|null; groupKey?:string|null; blocked?:boolean; namedAlbumsOnly?:boolean};
type SylphyRootPage = {total:number; rows:Array<{track:SylphyRootTrack; count:number; isFolder:boolean}>};
type SylphyHandler = (payload: SylphyJson) => SylphyJson | void | Promise<SylphyJson | void>;
interface SylphyHttpRequest {
  url: string;
  method?: string;
  headers?: Record<string, string>;
  body?: string;
  bodyBase64?: string;
  responseType?: "text" | "base64";
}
interface SylphyHttpResponse {
  status: number;
  headers: Record<string, string[]>;
  body?: string;
  bodyBase64?: string;
}
interface SylphySource {
  id: string;
  name: string;
  kind: string;
  enabled: boolean;
  url?: string;
}
interface SylphyEndpointGrant {
  sourceId: string;
  url: string;
  identity: "user_trusted" | "server_verified_required";
  allowRouting: boolean;
}
type SylphyProbeResult =
  | {ok: true; identity: "user_trusted" | "server_and_token_validated" | "server_and_account_validated"}
  | {ok: false; reason: string};
type SylphyConfigField =
  | {key: string; label: string; type: "text"; default: string}
  | {key: string; label: string; type: "boolean"; default: boolean}
  | {key: string; label: string; type: "integer"; default: number}
  | {key: string; label: string; type: "select"; default: string; options: Record<string,string>};
type SylphyPageEvent =
  | {event: "open"; values: Record<string, never>}
  | {event: "action"; action: string; value?:number|boolean; values: Record<string, string | number | boolean>};
type SylphyUiTone = "neutral" | "success" | "warning" | "error";
type SylphyUiBlock =
  | {type: "section"; label: string}
  | {type: "status"; label: string; value: string; tone?: SylphyUiTone}
  | {type: "notice"; value: string; tone?: SylphyUiTone}
  | {type: "keyValue"; label: string; value: string}
  | {type: "progress"; label: string; progress: number}
  | {type: "divider"};
type SylphyNativeAction = {type:'files.pick'}|{type:'files.save';id?:string}|{type:'player.target.select'}|{type:'player.target.local'}|{type:'player.play'|'player.pause'|'player.toggle'|'player.next'|'player.previous'}|{type:'player.seek'|'player.volume';value:number};
type SylphyUiNode = {flex?:number;anchor?:'topStart'|'topCenter'|'topEnd'|'centerStart'|'center'|'centerEnd'|'bottomStart'|'bottomCenter'|'bottomEnd'} & (
  | {type:'row'|'wrap';children:SylphyUiNode[];gap?:number;align?:'start'|'center'|'end'}
  | {type:'column';children:SylphyUiNode[];gap?:number;align?:'start'|'center'|'end'|'stretch'}
  | {type:'grid';children:SylphyUiNode[];columns?:number;gap?:number}
  | {type:'stack';children:SylphyUiNode[];height:number}
  | {type:'image';resource:string;label?:string;width:number;height:number;fit?:'contain'|'cover'}
  | {type:'box'|'card';children:[SylphyUiNode];padding?:number;radius?:number;width?:number;height?:number;tone?:'default'|'muted'|'accent'|'error'}
  | {type:'text';text:string;size?:number;weight?:'normal'|'medium'|'bold';tone?:'default'|'muted'|'accent'|'error';align?:'start'|'center'|'end'}
  | {type:'icon';icon:string;size?:number;tone?:'default'|'muted'|'accent'|'error'}
  | (({type:'button';label:string;enabled?:boolean}|{type:'iconButton';label:string;icon:string;enabled?:boolean;selected?:boolean}) & ({action:string;page?:never;presentation?:never;nativeAction?:never}|{page:string;action?:never;presentation?:'page'|'sheet'|'dialog';nativeAction?:never}|{nativeAction:SylphyNativeAction;action?:never;page?:never;presentation?:never}))
  | {type:'switch';label:string;action:string;value:boolean;enabled?:boolean}
  | {type:'slider';label:string;action:string;value:number;enabled?:boolean}
  | {type:'progress';value:number;label?:string}
  | {type:'field';field:string}|{type:'divider'}|{type:'spacer';size?:number});
type SylphyPageModel = {
  tree?:SylphyUiNode;
  text?: string[];
  blocks?: SylphyUiBlock[];
  fields?: SylphyConfigField[];
  actions?: Record<string, string>;
};
interface SylphyPortableTrackRef { version: 1; sourceKey: string; trackId: string }
interface SylphyTrack {
  ref: SylphyTrackRef; title: string; artist: string; album: string;
  albumArtist: string; durationMs: number; year: number;
  disc: number; number: number; missing: boolean;
}
interface SylphyPage<T> { items: T[]; offset: number; nextOffset: number | null }
interface SylphyPlayerState {
  current: SylphyTrack | null; playing: boolean; buffering: boolean;
  positionMs: number; durationMs: number; volume: number; speed: number;
  index: number; queueLength: number; shuffle: boolean; repeat: string;
  hasError: boolean;
}
interface SylphyPlaylist {
  id: string; name: string; kind: "local" | "favorites" | "cloud";
  sourceId: string | null; status: string;
}
interface SylphyLyricsContext { ref: SylphyTrackRef; title: string; artist: string; album: string; durationMs: number }
type SylphySourceConfig = Record<string, string | number | boolean>;
type SylphySourceRequest = {sourceId: string; configuration: SylphySourceConfig} & (
  {operation: "validate"} |
  {operation: "library"; cursor: string | null; limit: number} |
  {operation: "media" | "lyrics" | "cover"; id: string}
);
interface SylphySourceTrack {
  id: string; title: string; artist?: string; album?: string; albumArtist?: string;
  durationMs?: number; year?: number; disc?: number; number?: number;
  size?: number; revision?: string; contentType?: string; coverId?: string;
}
type SylphySourceResponse = {identity: string} & (
  {items: SylphySourceTrack[]; nextCursor: string | null} |
  {url: string | null; headers?: Record<string, string>} |
  {text: string | null} | {items?: never; url?: never; text?: never}
);
interface SylphyMediaDescription {
  id:string;title?:string;artist?:string;album?:string;durationMs?:number;
  ref?:SylphyTrackRef;artworkResource?:string;lyrics?:string;
}
type SylphyTargetState = {
  index: number; positionMs: number; durationMs: number;
  playing: boolean; buffering: boolean; volume: number; speed: number;
  mode: 'listLoop' | 'singleLoop' | 'shuffle';
  validForMs?:number|null;media?:SylphyMediaDescription;
} & ({tracks:SylphyTrackRef[];queueLength?:number;queueRevision?:never}|{tracks?:never;queueLength:number;queueRevision?:string});
type SylphyTargetRequest = {operation: 'activate'} | {operation: 'command'; action: string; args: Record<string, SylphyJson>} | {operation:'queue';offset:number;limit:number;revision:string};
interface SylphyWebSocketOpen { url: string; headers?: Record<string,string>; protocols?: string[] }
type SylphyWebSocketMessage = {id:string; text:string; base64?:never} | {id:string; text?:never; base64:string};
interface SylphyLibraryGroup {key:string; kind:'album'|'artist'; name:string; artist?:string; trackCount:number; sourceCount:number; representative:SylphyTrackRef}
interface SylphyListeningReport {
  period:'day'|'week'|'month'|'year'; startDay:string; endDayExclusive:string;
  trackCount:number; playCount:number; listenedMs:number;
  buckets:{label:string;listenedMs:number}[];
  tracks:{title:string;artist:string;playCount:number;listenedMs:number;playable:boolean;ref:SylphyTrackRef|null}[];
  artists:{name:string;playCount:number;listenedMs:number}[];
}
interface SylphyResource {id:string;name:string;mimeType:string;kind:string;bytes:number;sealed:boolean;totalBytes?:number}
interface SylphyApi {
  call(method: "services.list", args:{pluginId:string}):Promise<string[]>;
  call(method: "services.request", args:{pluginId:string;service:string;payload?:SylphyJson}):Promise<{id:string}>;
  call(method: "services.cancel", args:{id:string}):Promise<boolean>;
  provider(name: `service.${string}`, handler:(input:{caller:string;payload:SylphyJson})=>SylphyJson|Promise<SylphyJson>):void;
  on(name: "services.result", handler:(result:{id:string;status:'ok'|'failed'|'unavailable'|'timeout'|'cancelled';value?:SylphyJson})=>SylphyJson|void|Promise<SylphyJson|void>):void;
  call(method: "ui.prompt", args:{title:string;message?:string;fields?:SylphyConfigField[]}):Promise<{id:string}>;
  call(method: "ui.prompt.cancel", args:{id:string}):Promise<boolean>;
  on(name: "ui.prompt.result", handler:(result:{id:string;status:'accepted'|'dismissed'|'cancelled'|'expired';values?:Record<string,SylphyJson>})=>SylphyJson|void|Promise<SylphyJson|void>):void;
  on(name: "files.imported", handler:(resource:SylphyResource)=>SylphyJson|void|Promise<SylphyJson|void>):void;
  call(method: "resource.create", args:{name:string;mimeType?:string}):Promise<SylphyResource>;
  call(method: "resource.list", args?:Record<string,never>):Promise<SylphyResource[]>;
  call(method: "resource.read", args:{id:string;offset?:number;limit?:number}):Promise<{base64:string;bytes:number;offset:number;nextOffset:number|null}>;
  call(method: "resource.readNext", args:{id:string;limit?:number}):Promise<{base64:string;bytes:number;done:boolean}>;
  call(method: "resource.append", args:{id:string;base64:string}):Promise<SylphyResource>;
  call(method: "resource.seal", args:{id:string}):Promise<SylphyResource>;
  call(method: "resource.close", args:{id:string}):Promise<boolean>;
  call(method: "library.groups", args: {kind:'album'|'artist';query?:string;sourceId?:string;offset?:number;limit?:number;descending?:boolean}): Promise<SylphyPage<SylphyLibraryGroup> & {total:number}>;
  call(method: "history.recent", args?: {offset?:number;limit?:number}): Promise<SylphyPage<SylphyTrackRef> & {total:number}>;
  call(method: "listening.report", args: {period:'day'|'week'|'month'|'year';day:string}): Promise<SylphyListeningReport>;
  call(method: "favorites.listLocal", args?: {offset?:number;limit?:number}): Promise<SylphyPage<SylphyTrackRef>>;
  call(method: "playlists.replace", args: {id:string;tracks:SylphyTrackRef[]}): Promise<boolean>;
  call(method: "playlists.delete", args: {id:string}): Promise<boolean>;
  on(name: "player.boundary", handler: (payload:{ref:SylphyTrackRef;kind:'completed'|'manualSkip'|'replaced'|'repeatOne'|'stopped'}) => SylphyJson | void | Promise<SylphyJson | void>): void;
  on(name: "history.changed" | "sources.changed" | "favorites.invalidated", handler: (payload:{revision:number}) => SylphyJson | void | Promise<SylphyJson | void>): void;
  /** Coalesced refresh hint for a declared surface of this plugin. */
  call(method: "ui.invalidate", args: {kind: "page" | "component"; id: string}): Promise<boolean>;
  call(method: "socket.watch", args:{id:string;enabled?:boolean}):Promise<boolean>;
  on(name: "socket.ready",handler:(payload:{id:string;kind:"tcp"|"listener"|"udp";state:"readable"|"accept"|"eof"})=>SylphyJson|void|Promise<SylphyJson|void>):void;
  on(name: "socket.closed",handler:(payload:{id:string;kind:"tcp"|"listener"|"udp"})=>SylphyJson|void|Promise<SylphyJson|void>):void;
  on(name: "player.seeked",handler:(payload:{ref:SylphyTrackRef;positionMs:number})=>SylphyJson|void|Promise<SylphyJson|void>):void;
  call(method: "tcp.connect", args:{host:string;port:number}):Promise<{id:string;address:string;port:number;remoteAddress:string;remotePort:number}>;
  call(method: "tcp.listen", args:{address?:string;port:number;shared?:boolean}):Promise<{id:string;address:string;port:number}>;
  call(method: "tcp.accept", args:{id:string;waitMs?:number}):Promise<{id:string;address:string;port:number;remoteAddress:string;remotePort:number}|null>;
  call(method: "tcp.read", args:{id:string;limit?:number;waitMs?:number}):Promise<{base64:string;bytes:number;done:boolean;idle:boolean}>;
  call(method: "tcp.write", args:{id:string;base64:string}):Promise<number>;
  call(method: "tcp.close" | "tcp.stopListen" | "tcp.shutdownWrite", args:{id:string}):Promise<boolean>;
  call(method: "udp.bind", args:{address?:string;port:number;broadcast?:boolean;reuseAddress?:boolean;reusePort?:boolean}):Promise<{id:string;address:string;port:number}>;
  call(method: "udp.send", args:{id:string;address:string;port:number;base64:string}):Promise<number>;
  call(method: "udp.receive", args:{id:string;waitMs?:number}):Promise<{address:string;port:number;base64:string;bytes:number}|null>;
  call(method: "udp.joinMulticast" | "udp.leaveMulticast", args:{id:string;group:string}):Promise<boolean>;
  call(method: "udp.close", args:{id:string}):Promise<boolean>;
  call(method: "network.websocket.open", args: SylphyWebSocketOpen): Promise<{id:string; protocol:string|null}>;
  call(method: "network.websocket.send", args: SylphyWebSocketMessage): Promise<boolean>;
  call(method: "network.websocket.close", args: {id:string}): Promise<boolean>;
  on(name: "network.websocket.message", handler: (payload: SylphyWebSocketMessage) => SylphyJson | void | Promise<SylphyJson | void>): void;
  on(name: "network.websocket.closed", handler: (payload: {id:string; reason:string}) => SylphyJson | void | Promise<SylphyJson | void>): void;
  call(method:"player.target.status",args?:Record<string,never>):Promise<{selected:boolean;available:boolean}>;
  call(method: "player.target.publishState", args: SylphyTargetState): Promise<boolean>;
  call(method: "player.target.unavailable", args?: {release?:boolean}): Promise<boolean>;
  on(name:"player.target.changed",handler:(payload:{selected:boolean})=>SylphyJson|void|Promise<SylphyJson|void>):void;
  call(method:"player.target.commandTracks",args:{id:string;offset?:number;limit?:number}):Promise<{items:SylphyTrackRef[];total:number;nextOffset:number|null}>;
  provider(name: "player.target", handler: (request: SylphyTargetRequest) => boolean | SylphyMediaDescription[] | Promise<boolean|SylphyMediaDescription[]>): void;
  call(method: "sources.config.get", args: {sourceId: string}): Promise<SylphySourceConfig | null>;
  on(name: "sources.config.changed", handler: (payload: {sourceId: string}) => SylphyJson | void | Promise<SylphyJson | void>): void;
  provider(name: "ui.source.action", handler: (input: {sourceId: string; action: string; values: SylphySourceConfig}) => string | null | Promise<string | null>): void;
  call(method: "sources.endpoint.activate", args: {sourceId: string; url: string; ttlMs: number}): Promise<SylphyProbeResult>;
  call(method: "sources.endpoint.deactivate", args: {sourceId: string}): Promise<boolean>;
  call(method: "sources.endpoint.active", args?: Record<string, never>): Promise<{sourceId: string; url: string; remainingMs: number}[]>;
  call(method: "library.search", args?: {query?: string; sourceId?: string; group?: {kind:'album'|'artist';key:string}; offset?: number; limit?: number; sort?: "name" | "artist" | "album" | "year" | "duration"; descending?: boolean}): Promise<SylphyPage<SylphyTrack> & {total: number}>;
  call(method: "library.get", args: {ref: SylphyTrackRef}): Promise<SylphyTrack | null>;
  call(method: "library.getTracks", args: {refs: SylphyTrackRef[]}): Promise<(SylphyTrack | null)[]>;
  call(method: "library.exportRef", args: {ref: SylphyTrackRef}): Promise<SylphyPortableTrackRef | null>;
  call(method: "library.resolveRef", args: {reference: SylphyPortableTrackRef}): Promise<SylphyTrackRef | null>;
  call(method: "player.state", args?: Record<string, never>): Promise<SylphyPlayerState>;
  call(method: "player.queue", args?: {offset?: number; limit?: number}): Promise<SylphyPage<SylphyTrackRef> & {total: number}>;
  call(method: "player.play" | "player.pause" | "player.next" | "player.previous", args?: Record<string, never>): Promise<boolean>;
  call(method: "player.seek", args: {positionMs: number}): Promise<boolean>;
  call(method: "player.volume" | "player.speed", args: {value: number}): Promise<boolean>;
  call(method: "player.jumpTo" | "player.removeAt", args: {index: number}): Promise<boolean>;
  call(method: "player.clearQueue", args?: Record<string, never>): Promise<boolean>;
  call(method: "player.mode", args: {mode: "listLoop" | "singleLoop" | "shuffle"}): Promise<boolean>;
  call(method: "player.setQueue", args: {tracks: SylphyTrackRef[]; start?: number; autoplay?: boolean}): Promise<boolean>;
  call(method: "player.enqueue" | "player.enqueueNext", args: {tracks: SylphyTrackRef[]}): Promise<boolean>;
  call(method: "playlists.list", args?: {offset?: number; limit?: number}): Promise<SylphyPage<SylphyPlaylist> & {total: number}>;
  call(method: "playlists.entries", args: {id: string; offset?: number; limit?: number}): Promise<SylphyPage<{entryId: string; ref: SylphyTrackRef}>>;
  call(method: "playlists.create", args: {name: string; tracks?: SylphyTrackRef[]}): Promise<SylphyPlaylist>;
  call(method: "playlists.rename", args: {id: string; name: string}): Promise<boolean>;
  call(method: "playlists.append", args: {id: string; tracks: SylphyTrackRef[]}): Promise<string[]>;
  call(method: "playlists.removeEntry", args: {id: string; entryId: string}): Promise<boolean>;
  call(method: "favorites.containsLocal", args: {ref: SylphyTrackRef}): Promise<boolean>;
  call(method: "favorites.setLocal", args: {ref: SylphyTrackRef; selected: boolean}): Promise<boolean>;
  call(method: "media.openCached",args:{ref:SylphyTrackRef}):Promise<SylphyResource|null>;
  call(method: "lyrics.set", args:{ref:SylphyTrackRef;text:string}):Promise<boolean>;
  call(method: "lyrics.get", args: {ref: SylphyTrackRef}): Promise<{text: string; timed: boolean} | null>;
  call(method: "artwork.cached", args: {ref: SylphyTrackRef}): Promise<{base64: string; bytes: number; mimeType: string} | null>;
  /** Current user-approved declared configuration, not private storage. */
  call(method: "config.get", args?: Record<string, never>): Promise<Record<string, string | number | boolean>>;
  on(name: "player.queueChanged", handler: (payload: {index: number; queueLength: number; shuffle: boolean; repeat: string}) => SylphyJson | void | Promise<SylphyJson | void>): void;
  on(name: "player.parametersChanged", handler: (payload: {volume: number; speed: number}) => SylphyJson | void | Promise<SylphyJson | void>): void;
  on(name: "app.started" | "app.resumed" | "app.backgrounded" | "config.changed", handler: (payload:null) => SylphyJson|void|Promise<SylphyJson|void>):void;
  on(name: "task.fired", handler: (payload:{id:string;payload:SylphyJson}) => SylphyJson|void|Promise<SylphyJson|void>):void;
  on(name: "player.trackChanged", handler:(payload:{previous:SylphyTrackRef|null;current:SylphyTrackRef|null})=>SylphyJson|void|Promise<SylphyJson|void>):void;
  on(name: "player.stateChanged", handler:(payload:{current:SylphyTrackRef|null;playing:boolean;buffering:boolean;hasError:boolean})=>SylphyJson|void|Promise<SylphyJson|void>):void;
  on(name: "library.changed" | "playlists.invalidated", handler:(payload:{revision:number})=>SylphyJson|void|Promise<SylphyJson|void>):void;
  on(name: string, handler: SylphyHandler): void;
  /** Native menu commands receive {location, track?, playlistId?}; tool commands receive null. */
  command(name: string, handler: SylphyHandler): void;
  /** Optional transform hook. Registration does not guarantee a host point exists. */
  hook(name: "recommendations.order", handler:(input:{kind:'tracks'|'albums';items:SylphyLyricsContext[]})=>number[]|null|Promise<number[]|null>):void;
  hook(name: "lyrics.display.transform", handler: (input: {value: string; context: SylphyLyricsContext}) => string | null | Promise<string | null>): void;
  hook(name: string, handler: SylphyHandler): void;
  /** Provider contracts are defined by the host extension point. */
  provider(name: `source.provider.${string}`, handler: (input: SylphySourceRequest) => SylphySourceResponse | Promise<SylphySourceResponse>): void;
  provider(name: `player.component.${string}`, handler: (input: SylphyComponentRequest) => SylphyComponentResult | Promise<SylphyComponentResult>): void;
  provider(name: `ui.page.${string}`, handler: (event: SylphyPageEvent) => SylphyPageModel | Promise<SylphyPageModel>): void;
  /** Deterministic sort keys, one per input name in input order. */
  provider(name: "library.sortKey", handler:(input:{names:string[]})=>string[]|null|Promise<string[]|null>):void;
  provider(name: "recommendations.candidates", handler:(input:{kind:"tracks";limit:number})=>SylphyTrackRef[]|null|Promise<SylphyTrackRef[]|null>):void;
  provider(name: "search.results", handler:(input:{query:string;sourceId:string|null;offset:number;limit:number})=>SylphyTrackRef[]|null|Promise<SylphyTrackRef[]|null>):void;
  provider(name: "artwork.missing", handler:(input:SylphyLyricsContext & {kind:"cover"|"artist"})=>string|null|Promise<string|null>):void;
  provider(name: "lyrics.missing", handler: (input: SylphyLyricsContext) => string | null | Promise<string | null>): void;
  provider(name: string, handler: SylphyHandler): void;
  /** Own sort provider status; discover support using api.describe. */
  call(method: "library.sort.status", args?: Record<string, never>): Promise<{selected:boolean;active:boolean;status:"idle"|"preparing"|"ready"|"failed";completed:number;total:number|null}>;
  call(method: "log.write", args: {level: "info" | "warn" | "error"; message: string}): Promise<boolean>;
  /** Experimental, requires host.root approval for this package. Restored after app.started. */
  call(method: "root.discover", args?: Record<string, never>): Promise<{
    methods: Record<string, {parameters: Record<string, SylphyRootType>; optional: Record<string,SylphyJson>; returns: string}>;
    state: Record<string, string|null>;
    stateTypes: Record<string, SylphyRootType>;
  }>;
  call(method: "root.open", args: {id:string; index?:number}): Promise<string>;
  call(method: "root.snapshot", args: {handle:string}): Promise<SylphyJson>;
  call(method: "root.release", args: {handle:string}): Promise<boolean>;
  call(method: "root.original", args: {token:string}): Promise<SylphyJson>;
  call<K extends keyof SylphyRootMethods>(method: "root.invoke", args: {id:K; args:SylphyRootMethods[K]["args"]}): Promise<SylphyRootMethods[K]["result"]>;
  call<K extends keyof SylphyRootStates>(method: "root.get"|"root.watch", args:{id:K}):Promise<SylphyRootStates[K]>;
  call(method: "root.invoke", args: {id: string; args?: Record<string, SylphyJson>}): Promise<SylphyJson>;
  call(method: "root.get"|"root.watch", args: {id: string}): Promise<SylphyJson>;
  call(method: "root.set", args: {id: string; value: SylphyJson}): Promise<null>;
  call(method: "root.unwatch", args: {id: string}): Promise<null>;
  hook(name: "root.changed", handler: (input: {id:string; value:SylphyJson}) => void|Promise<void>): void;
  hook(name: `root.${"before"|"replace"|"after"}.${string}`, handler: (input: {
    id:string; args: Record<string,SylphyJson>; value?:SylphyJson; token?:string
  }) => SylphyJson|void|Promise<SylphyJson|void>): void;
  call(method: "api.describe", args?: Record<string, never>): Promise<{version: string; methods: string[]; networkOrigins?: string[] | null; events: string[]; extensions: {name: string; kind: "hook" | "provider"}[]}>;
  call(method: "tasks.schedule", args: {id: string; delayMs: number; intervalMs?: number; payload?: SylphyJson}): Promise<boolean>;
  call(method: "tasks.cancel", args: {id: string}): Promise<boolean>;
  call(method: "tasks.list", args?: Record<string, never>): Promise<{id: string; delayMs: number; intervalMs: number | null; running: boolean}[]>;
  call(method: "sources.list", args?: Record<string, never>): Promise<SylphySource[]>;
  call(method: "storage.get", args: {key: string}): Promise<SylphyJson>;
  call(method: "storage.set", args: {key: string; value: SylphyJson}): Promise<boolean>;
  call(method: "storage.remove", args: {key: string}): Promise<boolean>;
  call(method: "storage.keys", args?: {offset?:number;limit?:number}): Promise<string[]>;
  call(method: "storage.clear", args?: Record<string, never>): Promise<boolean>;
  call(method: "network.request", args: SylphyHttpRequest): Promise<SylphyHttpResponse>;
  call(method: "network.openStream", args: (Omit<SylphyHttpRequest,'responseType'> & {bodyResourceId?:string})): Promise<{status:number;headers:Record<string,string[]>;resource:SylphyResource}>;
  call(method: "network.requestResource", args: (Omit<SylphyHttpRequest,'responseType'> & {bodyResourceId?:string})): Promise<{status:number;headers:Record<string,string[]>;resource:SylphyResource}>;
  call(method: "sources.endpoint.list", args?: Record<string, never>): Promise<SylphyEndpointGrant[]>;
  call(method: "sources.endpoint.probe", args: {sourceId: string; url: string}): Promise<SylphyProbeResult>;
}
declare global {
  const sylphy: SylphyApi;
}


/** Provider result must match the declared surface and visual data schema. */
export type SylphyVisualScalar = string | number | boolean | null;
export type SylphyVisualSnapshot = Record<string,SylphyVisualScalar|Record<string,SylphyVisualScalar>[]>;
export type SylphyComponentRequest = {instanceId:string} & (
  | {surface:'visual';event:'open'|'refresh'|'trackChanged';parameters?:Record<string,string|number|boolean>}
  | {surface?:'shortcut';event:'open'|'refresh'|'trackChanged'|'action';action?:string;value?:number|boolean});
export type SylphyComponentResult = string | SylphyPageModel | SylphyVisualSnapshot | null;

/** Static manifest visual contributions (API 0.2.0). */
export type SylphyVisualColor = number | "primary" | "secondary" | "surface" |
  "onSurface" | "primaryContainer" | "secondaryContainer" | "onPrimary" | "transparent";
export interface SylphyTextVisual {
  color?:SylphyVisualColor; opacity?:number; fontSize?:number; lineHeight?:number;
  letterSpacing?:number; wordSpacing?:number; shadowColor?:SylphyVisualColor;
  shadowBlur?:number; shadowOffsetX?:number; shadowOffsetY?:number;
  fontWeight?:number; italic?:boolean; decoration?:"none"|"underline"|"lineThrough"|"overline";
  decorationColor?:SylphyVisualColor; decorationThickness?:number;
  gradientColors?:SylphyVisualColor[]; gradientAngle?:number;
  outlineColor?:SylphyVisualColor; outlineWidth?:number;
}
export type SylphyTextStateVisual = SylphyTextVisual & {transitionMs?:number} & {
  [K in keyof SylphyTextVisual as K extends string
    ? `${"active"|"past"|"future"}${Capitalize<K>}` : never]?:SylphyTextVisual[K];
};
export type SylphyPathCommand =
  ["M"|"L",number,number] | ["Q",number,number,number,number] |
  ["C",number,number,number,number,number,number] |
  ["A",number,number,number,0|1,0|1,number,number] | ["Z"];
export type SylphyVisualSource = "playback.progress"|"playback.positionMs"|"playback.durationMs"|
  "playback.speed"|"playback.volume"|"playback.playing"|"playback.hasDuration"|"layout.width"|"layout.height"|"queue.index"|"queue.length"|
  "repeat.index"|"repeat.count"|"repeat.fraction"|`state.${string}`|`params.${string}`|`data.${string}`|`repeat.item.${string}`|"gesture.x"|"gesture.y"|"gesture.dx"|"gesture.dy"|"gesture.velocityX"|"gesture.velocityY"|"interaction.dragging"|"interaction.x"|"interaction.y"|"interaction.dx"|"interaction.dy"|"interaction.value"|"interaction.progress"|"interaction.volume";
export type SylphyVisualExpression = number | boolean | {bind:SylphyVisualSource} |
  {op:"abs"|"neg"|"not"|"clamp"|"lerp"|"if"|"add"|"sub"|"mul"|"div"|"mod"|
      "min"|"max"|"lt"|"lte"|"gt"|"gte"|"eq"|"and"|"or";args:SylphyVisualExpression[]};
export type SylphyAnimatedProperty = "opacity"|"rotation"|"scaleX"|"scaleY"|"translateX"|"translateY"|"progress";
export interface SylphyVisualAnimation {
  durationMs:number; curve?:"linear"|"easeIn"|"easeOut"|"easeInOut";
  repeat?:"once"|"loop"|"pingPong"; trigger?:"playing"|"visible";
  tracks:Partial<Record<SylphyAnimatedProperty,{at:number;value:number}[]>>;
}
export interface SylphyVisualTransition {
  id?:string;
  durationMs:number; curve?:"linear"|"easeIn"|"easeOut"|"easeInOut"|"easeInCubic"|"easeOutCubic"|"easeInOutCubic";
  onStart?:SylphyVisualStateAction; onComplete?:SylphyVisualStateAction; onCancel?:SylphyVisualStateAction;
}
export type SylphyVisualStateAction={label:string} & (
  {set:string;value:SylphyVisualExpression} |
  {when:SylphyVisualExpression;then:SylphyVisualStateAction;otherwise?:SylphyVisualStateAction});
export type SylphyVisualMediaSource={index:SylphyVisualExpression}|{offset:SylphyVisualExpression};
export type SylphyVisualDeferredAction = {transition:string} & (
  {nativeAction:Exclude<Extract<SylphyNativeAction,{type:`player.${string}`}>,{type:'player.target.select'|'player.target.local'}>} |
  {nativeAction:{type:'player.seek'|'player.volume'};value:SylphyVisualExpression});
export type SylphyVisualGesture = {label:string} & (
  {set:string;value:SylphyVisualExpression;after?:SylphyVisualDeferredAction} |
  {nativeAction:SylphyNativeAction} |
  {nativeAction:{type:'player.seek'|'player.volume'};value:SylphyVisualExpression} |
  {when:SylphyVisualExpression;then:SylphyVisualGesture;otherwise?:SylphyVisualGesture});
export interface SylphyVisualBase {
  x?:number; y?:number; width?:number; height?:number;
  colors?:SylphyVisualColor[]; opacity?:number; radius?:number;
  stroke?:number; angle?:number; rotation?:number; radial?:boolean; circular?:boolean;
  motion?:"none"|"rotate"|"pulse"; period?:number;
  anchorX?:number; anchorY?:number; scaleX?:number; scaleY?:number;
  translateX?:number; translateY?:number;
  bindings?:Partial<Record<"visible"|SylphyAnimatedProperty,SylphyVisualExpression>>;
  animation?:SylphyVisualAnimation;
  transitions?:Partial<Record<SylphyAnimatedProperty,SylphyVisualTransition>>;
  onTap?:SylphyVisualGesture; onLongPress?:SylphyVisualGesture;
  onDrag?:SylphyVisualGesture; dragAxis?:"horizontal"|"vertical";
}
export type SylphyVisualLayer = SylphyVisualBase & (
  | {kind:"rect"|"ellipse"}
  | {kind:"artwork";media?:SylphyVisualMediaSource}
  | {kind:"ring";progress?:number}
  | {kind:"image";asset:`assets/${string}`;fit?:"contain"|"cover"|"fill"}
  | {kind:"path";path:SylphyPathCommand[];pathPaint?:"fill"|"stroke"|"both";strokeColor?:SylphyVisualColor}
  | {kind:"group";children:SylphyVisualLayer[];repeat?:({count:SylphyVisualExpression}|{source:`data.${string}`}) & {limit:number}}
  | ({kind:"text";media?:SylphyVisualMediaSource;textStyle?:SylphyTextVisual;textAlign?:"left"|"right"|"center"|"start"|"end";maxLines?:number} &
      ({text:string;bind?:never}|{bind:"track.title"|"track.artist"|"track.album"|"playback.positionText"|"playback.durationText"|`params.${string}`|`data.${string}`|`repeat.item.${string}`;text?:never})));
export type SylphyPlayerComponent = {label:string;aspectRatio?:number} & (
  | {visual:{layers:SylphyVisualLayer[];editable?:Record<string,string>;state?:Record<string,number|boolean>;parameters?:SylphyConfigField[];data?:{fields?:Record<string,'number'|'boolean'|'string'>;collections?:Record<string,Record<string,'number'|'boolean'|'string'>>}};canvas?:true;refreshOnTrackChange?:boolean;quickIcon?:never}
  | {visual?:never;canvas?:boolean;refreshOnTrackChange?:boolean;quickIcon?:string});
export type SylphyPlayerStyle = {editable?:Record<string,string>} & (
  | {label:string;target:"cover"|"background"|"decoration";layers:SylphyVisualLayer[];parameters?:SylphyConfigField[]}
  | {label:string;target:"text";options?:SylphyTextStateVisual}
  | {label:string;target:"progress";options?:{
    track?:"classic"|"wave"|"segmented"|"one"|"hyper";activeColor?:SylphyVisualColor;
    inactiveColor?:SylphyVisualColor;thumbColor?:SylphyVisualColor;thickness?:number;
    thumbRadius?:number;amplitude?:number;wavelength?:number;segmentLength?:number;segmentGap?:number}}
  | {label:string;target:"controls";options?:{fill?:SylphyVisualColor;foreground?:SylphyVisualColor;
    radius?:number;iconScale?:number;icons?:"rounded"|"outlined"|"sharp"}});

// Generated Root index. Do not edit below this line.
type SylphyRootView = { view: number; sort: string; descending: boolean; songsByAdded: boolean; addedDescending: boolean };
interface SylphyTrackRef { sourceId: string; id: string }
interface SylphyRootMethods {
  'Appearance.saveLibraryView': {args: {preferences: SylphyRootView}; result: null};
  'Appearance.setLibraryCategory': {args: {index: number; enabled: boolean}; result: null};
  'Appearance.setIconFamily': {args: {next: 'material'|'cupertino'|'pui'|'miui'}; result: null};
  'Appearance.setUiStyle': {args: {next: 'material3'|'miuix'}; result: null};
  'Appearance.setMiuixLiquidGlass': {args: {enabled: boolean}; result: null};
  'Appearance.setSurfaceMaterial': {args: {material: 'standard'|'liquidGlass'|'hyperGlass'|'softGlass'}; result: null};
  'Appearance.setOverflowDirection': {args: {direction: 'horizontal'|'vertical'}; result: null};
  'Appearance.setMiuixDockWidth': {args: {width: 'short'|'long'}; result: null};
  'Appearance.setDownsampleHeaderBlur': {args: {enabled: boolean}; result: null};
  'Appearance.setStatusBarMode': {args: {mode: 'visible'|'hidden'|'nowPlaying'|'landscape'}; result: null};
  'Appearance.setToolbarFoldMode': {args: {mode: 'always'|'automatic'|'never'}; result: null};
  'Appearance.setArtistLibraryLayout': {args: {layout: 'list'|'grid'|'compact'}; result: null};
  'Appearance.toggleCoverFlow': {args: {playlist: boolean}; result: null};
  'Appearance.update': {args: {theme?: 'system'|'light'|'dark' | null; color?: number | null; visibility?: number | null; background?: boolean | null; frost?: boolean | null; solid?: boolean | null; playerFab?: boolean | null; miniPlayerBarStyle?: 'automatic'|'pc'|'standard' | null; lyricFont?: number | null; lyricPageWeight?: 'light'|'regular'|'standard'|'bold'|'heavy' | null; lyricSkyline?: boolean | null; lyricTheme?: 'classic'|'mist'|'ocean'|'sunset'|'neon'|'starlight'|'skyline' | null; miniLyricFont?: number | null; lyricPageColorMode?: 'album'|'system'|'fixed' | null; lyricPageFixedColor?: number | null; desktopLyricColorMode?: 'album'|'system'|'fixed' | null; desktopLyricFixedColor?: number | null; desktopLyricFontSize?: number | null}; result: null};
  'DesktopPreferences.update': {args: {shortcuts?: boolean | null; volume?: boolean | null; extraControls?: boolean | null; compactCards?: boolean | null}; result: null};
  'LocalPlaylistActions.create': {args: {name: string; tracks?: Array<SylphyTrackRef> | null}; result: {id:string; name:string; kind:"local"}};
  'LocalPlaylistActions.rename': {args: {id: string; name: string}; result: null};
  'LocalPlaylistActions.append': {args: {id: string; tracks: Array<SylphyTrackRef>}; result: null};
  'LocalPlaylistActions.toggleFavorite': {args: {ref: SylphyTrackRef}; result: null};
  'PlayerLayoutStore.save': {args: {layout: Record<string,SylphyJson>; asNew?: boolean}; result: null};
  'PlayerLayoutStore.select': {args: {id: string | null}; result: null};
  'SearchHistory.remember': {args: {value: string}; result: null};
  'SearchHistory.remove': {args: {query: string}; result: null};
  'SearchHistory.clear': {args: {}; result: null};
  'LibraryCatalog.page': {args: {query: SylphyRootQuery; offset?: number; limit?: number}; result: SylphyRootPage};
  'PluginPlaybackTarget.queueEntry': {args: {index: number}; result: SylphyRootTrack | null};
  'PluginPlaybackTarget.play': {args: {}; result: null};
  'PluginPlaybackTarget.pause': {args: {}; result: null};
  'PluginPlaybackTarget.toggle': {args: {}; result: null};
  'PluginPlaybackTarget.next': {args: {}; result: null};
  'PluginPlaybackTarget.previous': {args: {}; result: null};
  'PluginPlaybackTarget.seek': {args: {target: number}; result: null};
  'PluginPlaybackTarget.setSpeed': {args: {value: number}; result: null};
  'PluginPlaybackTarget.setVolume': {args: {value: number}; result: null};
  'PluginPlaybackTarget.toggleMute': {args: {}; result: null};
  'PluginPlaybackTarget.setPlaybackMode': {args: {mode: 'listLoop'|'singleLoop'|'shuffle'}; result: null};
  'PluginPlaybackTarget.cyclePlaybackMode': {args: {}; result: null};
  'PluginPlaybackTarget.setQueue': {args: {refs: Array<SylphyTrackRef>; start?: number; autoplay?: boolean}; result: null};
  'PluginPlaybackTarget.enqueueAll': {args: {refs: Array<SylphyTrackRef>}; result: null};
  'PluginPlaybackTarget.enqueueNextAll': {args: {refs: Array<SylphyTrackRef>}; result: null};
  'PluginPlaybackTarget.enqueue': {args: {ref: SylphyTrackRef; next?: boolean}; result: null};
  'PluginPlaybackTarget.jumpTo': {args: {index: number}; result: null};
  'PluginPlaybackTarget.removeAt': {args: {index: number}; result: null};
  'PluginPlaybackTarget.clearQueue': {args: {}; result: null};
  'RecommendationService.dailyRefreshCount': {args: {}; result: number};
}
interface SylphyRootStates {
  'Appearance.mode': 'system'|'light'|'dark';
  'Appearance.uiStyle': 'material3'|'miuix';
  'Appearance.seed': number;
  'Appearance.lyricPageColorMode': 'album'|'system'|'fixed';
  'Appearance.lyricPageFixedColor': number;
  'Appearance.desktopLyricColorMode': 'album'|'system'|'fixed';
  'Appearance.desktopLyricFixedColor': number;
  'Appearance.desktopLyricFontSize': number;
  'Appearance.backgroundVisibility': number;
  'Appearance.albumCoverFlow': boolean;
  'Appearance.playlistCoverFlow': boolean;
  'Appearance.ambient': boolean;
  'Appearance.glass': boolean;
  'Appearance.solidBackground': boolean;
  'Appearance.playerFab': boolean;
  'Appearance.miniPlayerBarStyle': 'automatic'|'pc'|'standard';
  'Appearance.lyricFontSize': number;
  'Appearance.lyricPageWeight': 'light'|'regular'|'standard'|'bold'|'heavy';
  'Appearance.lyricTheme': 'classic'|'mist'|'ocean'|'sunset'|'neon'|'starlight'|'skyline';
  'Appearance.miniLyricFontSize': number;
  'Appearance.iconFamily': 'material'|'cupertino'|'pui'|'miui';
  'Appearance.libraryViewPreferences': SylphyRootView;
  'Appearance.surfaceMaterial': 'standard'|'liquidGlass'|'hyperGlass'|'softGlass';
  'Appearance.miuixLiquidGlass': boolean;
  'Appearance.overflowDirection': 'horizontal'|'vertical';
  'Appearance.miuixDockWidth': 'short'|'long';
  'Appearance.downsampleHeaderBlur': boolean;
  'Appearance.statusBarMode': 'visible'|'hidden'|'nowPlaying'|'landscape';
  'Appearance.toolbarFoldMode': 'always'|'automatic'|'never';
  'Appearance.artistLibraryLayout': 'list'|'grid'|'compact';
  'Appearance.seedHex': string;
  'Appearance.libraryCategories': Array<number>;
  'Appearance.lyricSkylineEnabled': boolean;
  'DesktopPreferences.shortcutsEnabled': boolean;
  'DesktopPreferences.showVolume': boolean;
  'DesktopPreferences.showExtraControls': boolean;
  'DesktopPreferences.compactPageCards': boolean;
  'PlayerLayoutStore.loadFailed': boolean;
  'PlayerLayoutStore.templates': Array<Record<string,SylphyJson>>;
  'PlayerLayoutStore.active': Record<string,SylphyJson> | null;
  'SearchHistory.entries': Array<string>;
  'PluginPlaybackTarget.playbackMode': 'listLoop'|'singleLoop'|'shuffle';
  'PluginPlaybackTarget.queueLength': number;
  'PluginPlaybackTarget.hasMediaOrQueue': boolean;
  'PluginPlaybackTarget.currentLibraryRef': SylphyTrackRef | null;
  'PluginPlaybackTarget.remote': boolean;
  'PluginPlaybackTarget.switching': boolean;
  'PluginPlaybackTarget.available': boolean;
  'PluginPlaybackTarget.playing': boolean;
  'PluginPlaybackTarget.buffering': boolean;
  'PluginPlaybackTarget.duration': number;
  'PluginPlaybackTarget.speed': number;
  'PluginPlaybackTarget.volume': number;
}
