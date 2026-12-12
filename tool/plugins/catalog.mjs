#!/usr/bin/env node
import { readFile, stat, writeFile } from 'node:fs/promises';
import { createHash } from 'node:crypto';
import { dirname, resolve, relative, sep, isAbsolute } from 'node:path';

const [name, output, ...paths] = process.argv.slice(2);
if (!name || name.length > 100 || !output || paths.length === 0 || paths.length > 128) {
  console.error('Usage: node catalog.mjs "Repository name" catalog.json package.sylphyplugin [...]');
  process.exit(1);
}
const root = dirname(resolve(output));
const releases = [];
const seen = new Set();
for (const path of paths) {
  const absolute = resolve(path);
  const rel = relative(root, absolute);
  if (!rel || isAbsolute(rel) || rel === '..' || rel.startsWith('..' + sep)) {
    throw new Error('Packages must be inside the catalog output directory: ' + path);
  }
  if ((await stat(absolute)).size > 2 * 1024 * 1024) throw new Error('Package too large');
  const bytes = await readFile(absolute);
  if (bytes.length > 2 * 1024 * 1024) throw new Error('Package too large');
  const pkg = JSON.parse(new TextDecoder('utf-8',{fatal:true}).decode(bytes));
  const m = pkg?.manifest;
  if (pkg?.format !== 'sylphy.plugin.v1' || !m ||
      typeof m.id !== 'string' || m.id.length > 96 ||
      !/^[a-z0-9][a-z0-9_-]*(\.[a-z0-9][a-z0-9_-]*)+$/.test(m.id) ||
      typeof m.name !== 'string' || !m.name.trim() || m.name.length > 80 ||
      typeof m.version !== 'string' || m.version.length > 40 ||
      !/^[0-9]+\.[0-9]+\.[0-9]+(?:[-+][A-Za-z0-9.-]+)?$/.test(m.version) ||
      m.apiVersion !== '0.1.0' || typeof pkg.script !== 'string') {
    throw new Error('Invalid package: ' + path);
  }
  const key = m.id + '@' + m.version;
  if (seen.has(key)) throw new Error('Duplicate release: ' + key);
  seen.add(key);
  releases.push({
    id:m.id,name:m.name,version:m.version,apiVersion:m.apiVersion,
    description:typeof m.description === 'string' ? m.description.slice(0,512) : '',
    url:'./' + rel.split(sep).map(encodeURIComponent).join('/'),
    sha256:createHash('sha256').update(bytes).digest('hex')
  });
}
const bytes = Buffer.from(JSON.stringify({format:'sylphy.catalog.v1',name,releases},null,2) + '\n');
if (bytes.length > 512 * 1024) throw new Error('Catalog too large');
await writeFile(output, bytes, {flag:'wx'});
console.log(output + ': ' + releases.length + ' release(s)');
