import { readFile } from 'node:fs/promises';
import { createHash } from 'node:crypto';
import {readPackage, packageLimit, apiVersion} from './package-format.mjs';
const bytes = await readFile('plugin-marketplace/catalog.json');
const catalog = JSON.parse(new TextDecoder('utf-8', {fatal:true}).decode(bytes));
if (bytes.length > 512*1024 || catalog.format !== 'sylphy.catalog.v1' ||
    typeof catalog.name !== 'string' || !catalog.name || catalog.name.length > 100 ||
    !Array.isArray(catalog.releases) || catalog.releases.length > 128) throw Error('Invalid catalog');
const seen = new Set();
for (const r of catalog.releases) {
  if (!/^[a-z0-9][a-z0-9_-]*(\.[a-z0-9][a-z0-9_-]*)+$/.test(r.id) ||
      !/^[0-9]+\.[0-9]+\.[0-9]+(?:[-+][A-Za-z0-9.-]+)?$/.test(r.version) ||
      !/^[a-f0-9]{64}$/.test(r.sha256) || typeof r.name !== 'string' ||
      r.name.length > 80 || r.id.length > 96 || r.version.length > 40 ||
      !['0.1.0',apiVersion].includes(r.apiVersion)) throw Error('Invalid release');
  const key = r.id + '@' + r.version;
  if (seen.has(key)) throw Error('Duplicate release: ' + key);
  seen.add(key);
  const url = new URL(r.url);
  if (url.protocol !== 'https:' || url.username || url.password || url.hash || url.search || url.port ||
      !(url.hostname === 'github.com' && /^\/[^/]+\/[^/]+\/releases\/download\/[^/]+\/[^/]+$/.test(url.pathname) &&
        !url.pathname.includes('/latest/') ||
        url.hostname === 'raw.githubusercontent.com' && /^\/[^/]+\/[^/]+\/[a-f0-9]{40}\/.+/.test(url.pathname))) {
    throw Error('Use a fixed GitHub release or commit URL');
  }
  // Follow only public GitHub asset hosts, never arbitrary contributor redirects.
  let current = url, response;
  for (let i=0; i<=5; i++) {
    response = await fetch(current, {redirect:'manual', signal:AbortSignal.timeout(30000)});
    if (![301,302,303,307,308].includes(response.status)) break;
    const next = new URL(response.headers.get('location'), current);
    await response.body?.cancel();
    if (next.protocol !== 'https:' || next.username || next.password || next.port ||
        !['github.com','raw.githubusercontent.com','release-assets.githubusercontent.com','objects.githubusercontent.com'].includes(next.hostname)) throw Error('Unexpected redirect');
    current = next;
  }
  if (!response.ok) throw Error('Download failed: ' + key);
  const chunks = []; let count = 0;
  for await (const chunk of response.body) {
    count += chunk.length;
    if (count > (r.apiVersion === apiVersion ? packageLimit : 2*1024*1024)) throw Error('Package too large');
    chunks.push(chunk);
  }
  const pkgBytes = Buffer.concat(chunks);
  if (createHash('sha256').update(pkgBytes).digest('hex') !== r.sha256) throw Error('Digest mismatch: ' + key);
  // Historical published releases remain verifiable but cannot be installed by API 0.2.0 hosts.
  const pkg = r.apiVersion === apiVersion ? readPackage(pkgBytes)
    : JSON.parse(new TextDecoder('utf-8', {fatal:true}).decode(pkgBytes));
  if ((r.apiVersion !== apiVersion && pkg.format !== 'sylphy.plugin.v1') || typeof pkg.script !== 'string' ||
      !['id','name','version','apiVersion'].every(k => pkg.manifest?.[k] === r[k])) throw Error('Manifest mismatch: ' + key);
  console.log('Verified ' + key);
}
