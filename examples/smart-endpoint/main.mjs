// Reference strategy only. SDK/QuickJS binding not implemented.
// The host must issue a single-use proof bound to session, source revision
// and an authorized candidate URL.
export async function selectEndpoint(ctx, sourceId, candidates) {
  for (const url of candidates) {
    if (ctx.signal?.aborted) return false;
    try {
      const result = await ctx.sources.probe(sourceId, url);
      if (!result.ok || ctx.signal?.aborted) continue;
      if (await ctx.sources.commitEndpoint(sourceId, result.proof)) return true;
    } catch (err) {
      if (ctx.signal?.aborted) return false;
      ctx.log?.warn?.('Endpoint candidate rejected');
    }
  }
  return false;
}
