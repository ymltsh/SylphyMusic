#!/usr/bin/env node
import { readFile, stat, writeFile } from 'node:fs/promises';
import { createHash } from 'node:crypto';
import { Script } from 'node:vm';

const [manifestPath, scriptPath, output] = process.argv.slice(2);
if (!manifestPath || !scriptPath || !output || process.argv.length !== 5) {
  console.error('Usage: node pack.mjs manifest.json main.js output.sylphyplugin');
  process.exit(1);
}
const read = async (path, limit) => {
  if ((await stat(path)).size > limit) throw new Error('Input too large: ' + path);
  const bytes = await readFile(path);
  if (bytes.length > limit) throw new Error('Input too large: ' + path);
  return new TextDecoder('utf-8', { fatal: true }).decode(bytes);
};
const manifest = JSON.parse(await read(manifestPath, 1024 * 1024));
if (!manifest || typeof manifest !== 'object' ||
    typeof manifest.id !== 'string' || manifest.id.length > 96 ||
    !/^[a-z0-9][a-z0-9_-]*(\.[a-z0-9][a-z0-9_-]*)+$/.test(manifest.id) ||
    typeof manifest.name !== 'string' || !manifest.name.trim() || manifest.name.length > 80 ||
    typeof manifest.version !== 'string' || manifest.version.length > 40 ||
    !/^[0-9]+\.[0-9]+\.[0-9]+(?:[-+][A-Za-z0-9.-]+)?$/.test(manifest.version) ||
    manifest.apiVersion !== '0.1.0' || !Array.isArray(manifest.permissions) ||
    manifest.permissions.length > 32 || manifest.permissions.some(p => typeof p !== 'string')) {
  throw new Error('Invalid manifest or incompatible API version');
}
const script = await read(scriptPath, 1024 * 1024);
if (!script.trim()) throw new Error('Empty script');
new Script(script, { filename: scriptPath }); // Parse only; never execute guest code.
const bytes = Buffer.from(JSON.stringify({format:'sylphy.plugin.v1',manifest,script}) + '\n');
if (bytes.length > 2 * 1024 * 1024) throw new Error('Package too large');
await writeFile(output, bytes, {flag:'wx'});
console.log(output + '\nsha256: ' + createHash('sha256').update(bytes).digest('hex'));
