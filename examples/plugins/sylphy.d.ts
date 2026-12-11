// Experimental SylphyMusic API 0.1.0. Bundled classic JS script; no Node globals.
type SylphyJson = null | boolean | number | string | SylphyJson[] | {[key: string]: SylphyJson};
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
  | {event: "action"; action: string; values: Record<string, string | number | boolean>};
type SylphyPageModel = {
  text?: string[];
  fields?: SylphyConfigField[];
  actions?: Record<string, string>;
};
interface SylphyApi {
  /** Current user-approved declared configuration, not private storage. */
  call(method: "config.get", args?: Record<string, never>): Promise<Record<string, string | number | boolean>>;
  on(name: string, handler: SylphyHandler): void;
  command(name: string, handler: SylphyHandler): void;
  /** Optional transform hook. Registration does not guarantee a host point exists. */
  hook(name: string, handler: SylphyHandler): void;
  /** Provider contracts are defined by the host extension point. */
  provider(name: `ui.page.${string}`, handler: (event: SylphyPageEvent) => SylphyPageModel | Promise<SylphyPageModel>): void;
  provider(name: string, handler: SylphyHandler): void;
  call(method: "log.write", args: {level: "info" | "warn" | "error"; message: string}): Promise<boolean>;
  call(method: "api.describe", args?: Record<string, never>): Promise<{version: string; methods: string[]}>;
  call(method: "sources.list", args?: Record<string, never>): Promise<SylphySource[]>;
  call(method: "storage.get", args: {key: string}): Promise<SylphyJson>;
  call(method: "storage.set", args: {key: string; value: SylphyJson}): Promise<boolean>;
  call(method: "storage.remove", args: {key: string}): Promise<boolean>;
  call(method: "storage.keys", args?: Record<string, never>): Promise<string[]>;
  call(method: "storage.clear", args?: Record<string, never>): Promise<boolean>;
  call(method: "network.request", args: SylphyHttpRequest): Promise<SylphyHttpResponse>;
  call(method: "sources.endpoint.list", args?: Record<string, never>): Promise<SylphyEndpointGrant[]>;
  call(method: "sources.endpoint.probe", args: {sourceId: string; url: string}): Promise<SylphyProbeResult>;
}
declare const sylphy: SylphyApi;
