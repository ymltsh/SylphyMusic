// API 0.2.0 / SylphyMusic 1.1.15+129 or later.
// The original source remains the fallback; this plugin never modifies it.
(function () {
  'use strict';
  const TASK = 'route.scan';
  const INTERVAL = 60000, TTL = 300000, HEARTBEAT = 15000;
  const KINDS = ['emby','jellyfin','plex','subsonic','webdav','fnMusic'];
  const call = (method, args = {}) => sylphy.call(method, args);
  const text = value => typeof value === 'string' ? value.trim() : '';
  // Conservative comparison only; always send the exact host-approved URL.
  const key = value => text(value).replace(/\/+$/, '');
  const same = (a,b) => key(a) === key(b);
  const last = new Map();
  let cursor = 0;
  let ready = false;
  let scanning = false;
  function eligible(source) { return !!source && source.enabled && KINDS.includes(source.kind); }
  function alternatives(source, grants) {
    const byKey = new Map();
    for (const grant of grants) {
      if (grant.sourceId !== source.id || grant.allowRouting !== true ||
          !text(grant.url) || same(grant.url,source.url)) continue;
      byKey.set(key(grant.url),grant.url);
    }
    return Array.from(byKey.values());
  }
  function reason(error) {
    const s = String(error && error.message || error || 'unknown');
    return /^[a-z][a-z0-9_]{0,79}$/.test(s) ? s : 'host_failed';
  }
  async function snapshot() {
    const [sources, grants, active] = await Promise.all([
      call('sources.list'),call('sources.endpoint.list'),call('sources.endpoint.active')
    ]);
    return {sources,grants,active};
  }
  async function release(sourceId) {
    // The host allows deactivation only of this exact session's own lease.
    try { await call('sources.endpoint.deactivate',{sourceId}); return true; }
    catch (_) { return false; }
  }
  async function fallback(id,message) {
    const ok = await release(id);
    return message + (ok ? '已恢复原地址' : '路由撤销失败');
  }
  async function check(source,snap) {
    const id = source.id;
    const options = alternatives(source,snap.grants);
    const fingerprint = JSON.stringify([source.url,options]);
    last.set(id,{at:Date.now(),fingerprint});
    if (!eligible(source)) return fallback(id,'音源未启用。');
    if (!options.length) return fallback(id,'请填写一个与原服务器不同的主地址。');
    if (options.length !== 1) return fallback(id,'有多个备用地址，请仅保留一个主地址。');
    const url = options[0];
    const existing = snap.active.find(r=>r.sourceId===id);
    const keep = existing && same(existing.url,url) && existing.remainingMs > 2*INTERVAL;
    let result;
    try {
      result = await call(keep?'sources.endpoint.probe':'sources.endpoint.activate',
        keep?{sourceId:id,url}:{sourceId:id,url,ttlMs:TTL});
    } catch(error) {
      return fallback(id,reason(error)==='route_owned'?'已有其他插件管理此音源。':'主地址检测失败。');
    }
    if (!result || result.ok !== true) return fallback(id,'主地址验证未通过。');
    return '主地址可用。';
  }
  async function tick(force=false,onlyId=null) {
    if (!ready || scanning) return;
    scanning = true;
    try {
      const snap = await snapshot();
      const live = new Set(snap.sources.map(s=>s.id));
      for (const id of last.keys()) if (!live.has(id)) last.delete(id);
      const ids = new Set(snap.grants.filter(g=>g.allowRouting===true).map(g=>g.sourceId));
      for (const route of snap.active) ids.add(route.sourceId);
      const sources = snap.sources.filter(s=>KINDS.includes(s.kind) && (ids.has(s.id) || s.id===onlyId));
      if (onlyId !== null) {
        const source=sources.find(s=>s.id===onlyId);
        if(source) return await check(source,snap);
        return;
      }
      // Only one potentially slow validation per dispatch; fair rotation.
      for(let i=0;i<sources.length;i++) {
        const index=(cursor+i)%sources.length, source=sources[index];
        const options=alternatives(source,snap.grants);
        const fingerprint=JSON.stringify([source.url,options]);
        const previous=last.get(source.id);
        const active=snap.active.find(r=>r.sourceId===source.id);
        if ((!eligible(source)||options.length!==1) && !active) continue;
        if (!force && previous && previous.fingerprint===fingerprint && Date.now()-previous.at<INTERVAL) continue;
        cursor=(index+1)%sources.length;
        return await check(source,snap);
      }
    } catch(error) {
      try { await call('log.write',{level:'warn',message:'route scan: '+reason(error)}); } catch (_) {}
    } finally { scanning = false; }
  }
  sylphy.on('app.started',async()=>{
    const api=await call('api.describe');
    const required=['sources.list','sources.endpoint.list','sources.endpoint.activate',
      'sources.endpoint.probe','sources.endpoint.active','sources.endpoint.deactivate','tasks.schedule'];
    if(!required.every(m=>api.methods.includes(m))) {
      await call('log.write',{level:'warn',message:'source editor routing API unavailable; upgrade host'});
      return;
    }
    await call('tasks.schedule',{id:TASK,delayMs:1000,intervalMs:HEARTBEAT});
    ready=true;
  });
  sylphy.on('task.fired',async e=>{if(e&&e.id===TASK)await tick();});
  sylphy.on('app.resumed',async()=>{await tick(true);});
  sylphy.on('sources.config.changed',async e=>{
    if(e&&typeof e.sourceId==='string') { last.delete(e.sourceId); await tick(true,e.sourceId); }
  });
  // Read-only status page: no probes, route changes or additional permissions.
  // active() exposes only this plugin's own leases, not other plugins' routes.
  sylphy.provider('ui.page.routes', async () => {
    const actions = {refresh:'刷新状态'};
    try {
      const snap = await snapshot();
      const sources = snap.sources.filter(s => KINDS.includes(s.kind));
      const blocks = [];
      for (const source of sources.slice(0,20)) {
        const options = alternatives(source,snap.grants);
        const route = snap.active.find(r => r.sourceId === source.id);
        let value, tone;
        if (!source.enabled) { value='已停用'; tone='neutral'; }
        else if (route) { value='主地址'; tone='success'; }
        else if (options.length > 1) { value='多个主地址，请重新配置'; tone='warning'; }
        else if (options.length === 1) { value='备用地址（本插件未切换）'; tone='warning'; }
        else { value='未配置主地址'; tone='neutral'; }
        blocks.push({type:'status',label:(text(source.name)||text(source.id)||'音源').slice(0,100),value,tone});
      }
      if (!sources.length) blocks.push({type:'notice',value:'暂无支持的原生音源。',tone:'neutral'});
      if (sources.length > 20) blocks.push({type:'notice',value:'仅显示前 20 个音源。',tone:'neutral'});
      blocks.push({type:'notice',value:'状态更新可能存在延迟',tone:'neutral'});
      return {blocks,actions};
    } catch (_) {
      return {blocks:[{type:'notice',value:'无法读取连接状态，请刷新重试。',tone:'error'}],actions};
    }
  });
})();
