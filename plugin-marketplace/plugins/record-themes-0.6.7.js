// Record themes: direct Root skip-and-play; no scheduled tasks.
(function install(sylphy) {
  // Native next/previous remains responsible for queue order and track loading.
  const prefix = 'PluginPlaybackTarget.';
  let pending = null;
  let sequence = 0;
  let beforeCount = 0, afterCount = 0, playCount = 0;
  let last = {stage:'waiting', detail:'尚未收到手动切歌 Hook'};
  const record = (stage, detail) => { last = {stage, detail}; };
  const failure = error => String(error && error.message || error).slice(0, 160);
  const key = state => {
    const ref = state && state.current && state.current.ref;
    return ref ? JSON.stringify([ref.sourceId, ref.id]) : null;
  };
  const get = id => sylphy.call('root.get', {id:prefix+id});
  const read = () => sylphy.call('player.state');
  async function log(level, message) {
    try { await sylphy.call('log.write', {level, message:'唱片热修复: '+message}); }
    catch (error) { record('log_error', message+'；日志写入失败：'+failure(error)); }
  }
  for (const action of ['next','previous']) {
    sylphy.hook('root.before.'+prefix+action, async () => {
      beforeCount++;
      const generation = ++sequence;
      // Do not pair overlapping skips with an unrelated completion. A stale
      // incomplete hook must not disable all subsequent gestures.
      const overlapping = pending && Date.now()-pending.started < 30000;
      const entry = {action, generation, started:Date.now(), state:null};
      pending = entry;
      if (overlapping) {
        record('overlap','连续切歌，本次交给原生播放器');
        return null;
      }
      try {
        if (await get('remote') !== false) {
          record('remote','远程播放目标不参与热修复');
          return null;
        }
        const state = await read();
        if (pending === entry && state && key(state)) {
          entry.state = state;
          record('before',action+'：已记录切歌前状态');
        } else record('before_no_track','没有当前歌曲或切歌已变化');
      } catch (error) {
        record('before_error',failure(error));
      }
      return null;
    });
    sylphy.hook('root.after.'+prefix+action, async () => {
      afterCount++;
      const entry = pending;
      pending = null;
      if (!entry || entry.action !== action || !entry.state || entry.generation !== sequence) {
        record('after_no_match','没有对应的切歌前状态，未发送播放');
        return null;
      }
      try {
        if (await get('remote') !== false) {
          record('remote','播放目标已改变');
          return null;
        }
        const state = await read();
        if (!state || !key(state) || state.hasError === true) {
          record('track_error','当前歌曲不可用或加载失败');
          return null;
        }
        // A completed manual skip while paused is a fresh play intent.
        // The current API can report the same index/ref at both hook points.
        // Do not veto Play on that basis (0.6.5 device diagnostic: unchanged).
        // Keep the old no-change check for an already-playing origin only.
        const unchanged = state.index === entry.state.index && key(state) === key(entry.state);
        if (unchanged && entry.state.playing !== false) {
          record('unchanged','切歌前正在播放，且曲目未变化');
          return null;
        }
        if (entry.generation !== sequence) {
          record('cancelled','收到新的播放控制');
          return null;
        }
        // A paused A -> B is an explicit play intent. Do NOT require B to
        // report paused, non-buffering, or the same queue length. If A and B
        // both already report playing, native continuation is sufficient.
        if (entry.state.playing === true && state.playing === true) {
          record('already_playing','已正常播放新歌曲');
          return null;
        }
        playCount++;
        record('play_requested','手动切歌请求完成，立即调用 player.play');
        await sylphy.call('player.play');
        const result = await read();
        record('play_returned',result && result.playing === true
          ? '播放请求返回，播放器报告正在播放'
          : '播放请求返回，播放器仍未报告正在播放');
        await log(result && result.playing === true ? 'info':'warn', last.detail);
      } catch (error) {
        record('play_error',failure(error));
        await log('error',last.detail);
      }
      return null;
    });
  }
  // Native controls remain the authority; never start a delayed retry.
  for (const action of ['play','pause','toggle','setQueue','jumpTo','clearQueue','removeAt']) {
    sylphy.hook('root.before.'+prefix+action, () => {
      sequence++;
      pending = null;
      record('cancelled','新的原生控制：'+action);
      return null;
    });
  }
  sylphy.command('record.resume.status', async () => {
    let authorized = false, rootError = null, state = null;
    try { await get('remote'); authorized = true; }
    catch (error) { rootError = failure(error); }
    try { state = await read(); }
    catch (error) { return {root:authorized, rootError, beforeCount, afterCount, playCount, last, stateError:failure(error)}; }
    return {root:authorized, rootError, beforeCount, afterCount, playCount, last,
      playing:state.playing, buffering:state.buffering, hasError:state.hasError};
  });
  sylphy.command('record.resume.test', async () => {
    // Explicit user request, using only the existing ordinary playback API.
    try {
      const before = await read();
      if (!key(before)) return {result:'没有当前歌曲'};
      await sylphy.call('player.play');
      const after = await read();
      return {result:'已调用 player.play', before:before.playing, after:after.playing,
        buffering:after.buffering, hasError:after.hasError};
    } catch (error) { return {result:'播放调用失败', error:failure(error)}; }
  });
})(sylphy);
