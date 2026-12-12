import test from 'node:test';
import assert from 'node:assert/strict';
import { selectEndpoint } from './main.mjs';
test('failed candidate falls through; successful candidate commits once', async () => {
  const calls = [];
  const ctx = { sources: {
    probe: async (_, url) => { calls.push(url); return url === 'lan' ? {ok:false} : {ok:true, proof:'p'}; },
    commitEndpoint: async (_, proof) => { calls.push(proof); return true; }
  }};
  assert.equal(await selectEndpoint(ctx, 's', ['lan','wan','unused']), true);
  assert.deepEqual(calls, ['lan','wan','p']);
});
test('no candidate works: never commits', async () => {
  let commits = 0;
  const ctx = { sources: {probe: async () => ({ok:false}), commitEndpoint: async () => {commits++; return true;}}};
  assert.equal(await selectEndpoint(ctx, 's', ['lan','wan']), false);
  assert.equal(commits, 0);
});
test('cancellation between probe and commit suppresses change', async () => {
  const controller = new AbortController();
  let commits = 0;
  const ctx = {signal:controller.signal, sources:{probe:async()=>{controller.abort();return {ok:true,proof:'p'};},commitEndpoint:async()=>{commits++;return true;}}};
  assert.equal(await selectEndpoint(ctx, 's', ['lan']), false);
  assert.equal(commits, 0);
});
