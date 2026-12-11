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
interface SylphyApi {
  on(name: string, handler: SylphyHandler): void;
  command(name: string, handler: SylphyHandler): void;
  hook(name: string, handler: SylphyHandler): void;
  call(method: "sources.list", args?: Record<string, never>): Promise<SylphySource[]>;
  call(method: "storage.get", args: {key: string}): Promise<SylphyJson>;
  call(method: "storage.set", args: {key: string; value: SylphyJson}): Promise<boolean>;
  call(method: "storage.remove", args: {key: string}): Promise<boolean>;
  call(method: "storage.keys", args?: Record<string, never>): Promise<string[]>;
  call(method: "storage.clear", args?: Record<string, never>): Promise<boolean>;
  call(method: "network.request", args: SylphyHttpRequest): Promise<SylphyHttpResponse>;
}
declare const sylphy: SylphyApi;
