// Record themes: optional Root hotfix; visuals remain declarative.
(function install(sylphy) {
  // Root is optional. Ordinary visual themes never depend on authorization.
  const prefix = 'PluginPlaybackTarget.';
  const taskId = 'record-skip-resume';
  let serial = 0;
  let outstanding = 0;
  let candidate = null;
  let ticket = null;
  function invalidate() { serial++; candidate = null; ticket = null; }
  function refKey(state) {
    const ref = state && state.current && state.current.ref;
    return ref && typeof ref.sourceId === 'string' && typeof ref.id === 'string'
      ? JSON.stringify([ref.sourceId, ref.id]) : null;
  }
  function paused(state) {
    return state && state.playing === false && state.buffering === false &&
      state.hasError === false && refKey(state) !== null &&
      Number.isInteger(state.index) && state.index >= 0 &&
      Number.isInteger(state.queueLength) && state.index < state.queueLength;
  }
  async function local() {
    return await sylphy.call('root.get', {id: prefix + 'remote'}) === false;
  }
  for (const action of ['next', 'previous']) {
    sylphy.hook('root.before.' + prefix + action, async () => {
      invalidate();
      outstanding++;
      const generation = serial;
      // Without a call ID in the current Root ABI, overlapping skips are
      // deliberately ignored rather than pairing the wrong before/after.
      if (outstanding !== 1) return null;
      try {
        if (!await local()) return null;
        const state = await sylphy.call('player.state');
        if (paused(state) && serial === generation && outstanding === 1) {
          candidate = {generation, action, state, started: Date.now()};
        }
      } catch (_) {}
      return null;
    });
    sylphy.hook('root.after.' + prefix + action, async () => {
      if (outstanding === 0) return null;
      outstanding--;
      const before = candidate;
      candidate = null;
      if (outstanding !== 0 || !before || before.action !== action ||
          before.generation !== serial || Date.now() - before.started > 15000) return null;
      try {
        if (!await local()) return null;
        const state = await sylphy.call('player.state');
        if (!paused(state) || state.queueLength !== before.state.queueLength ||
            state.index === before.state.index || serial !== before.generation) return null;
        // Keep slow playback outside the synchronous Root hook budget.
        // Only one short, non-repeating task; replacement cancels old work.
        const next = {generation: serial, index: state.index, length: state.queueLength,
          ref: refKey(state), created: Date.now()};
        ticket = next;
        await sylphy.call('tasks.cancel', {id: taskId});
        await sylphy.call('tasks.schedule', {id: taskId, delayMs: 50,
          payload: {generation: next.generation}});
      } catch (_) { ticket = null; }
      return null;
    });
  }
  for (const action of ['play', 'pause', 'toggle', 'seek', 'setQueue',
    'jumpTo', 'clearQueue', 'removeAt', 'enqueue', 'enqueueAll',
    'enqueueNextAll', 'setPlaybackMode', 'cyclePlaybackMode']) {
    sylphy.hook('root.before.' + prefix + action, () => { invalidate(); return null; });
  }
  sylphy.on('app.backgrounded', () => { invalidate(); });
  sylphy.on('task.fired', async ({id, payload}) => {
    const next = ticket;
    if (id !== taskId || !next || !payload || payload.generation !== next.generation) return;
    ticket = null;
    if (next.generation !== serial || Date.now() - next.created > 2000) return;
    try {
      if (!await local()) return;
      const state = await sylphy.call('player.state');
      if (!paused(state) || state.index !== next.index || state.queueLength !== next.length ||
          refKey(state) !== next.ref || next.generation !== serial) return;
      // The ordinary player API addresses the local coordinator only; it
      // cannot route a delayed command to a newly selected remote target.
      // Recheck Root authorization and local selection just before dispatch.
      if (!await local() || next.generation !== serial) return;
      await sylphy.call('player.play');
    } catch (_) {}
  });
})(sylphy);
