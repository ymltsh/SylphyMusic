import { readFile } from 'node:fs/promises';
import test from 'node:test';

async function verify(script) {
  function assert(ok, message) { if (!ok) throw new Error(message); }
  const reference = {version:1,sourceKey:'a'.repeat(64),trackId:'track'};
  function device(sourceId) {
    const ref = {sourceId,id:'track'};
    const calls = [], out = [], events = {}, providers = {}, commands = {};
    const state = {current:{ref,title:'Song',artist:'Artist'}, playing:true,buffering:false,
      positionMs:100,durationMs:1000,volume:80,speed:1,index:0,queueLength:1,shuffle:false,repeat:'all'};
    const api = {
      on:(name,handler)=>events[name]=handler,
      provider:(name,handler)=>providers[name]=handler,
      command:(name,handler)=>commands[name]=handler,
      call: async (method,args={})=>{
        calls.push({method,args});
        switch(method) {
          case 'lan.advertise': return {port:12345,name:'B'};
          case 'lan.connect': return {id:'c',state:'connecting'};
          case 'lan.connections': return [];
          case 'lan.send': out.push(args.data); return true;
          case 'library.exportRef':
            assert(args.ref.sourceId===sourceId,'a foreign local UUID was exported');
            return reference;
          case 'library.resolveRef':
            assert(args.reference.trackId==='track','invalid portable reference');
            return ref;
          case 'player.state': return state;
          case 'player.queue': return {items:[ref],total:1,offset:0,nextOffset:null};
          case 'player.target.publishState':
          case 'player.target.unavailable':
          case 'player.setQueue':
          case 'player.enqueueNext':
          case 'player.pause': return true;
          default: throw new Error('Unexpected host method '+method);
        }
      },
    };
    new Function('sylphy',script)(api);
    return {ref,calls,out,events,providers,commands};
  }
  const a=device('source-a'), b=device('source-b');
  const action=(name)=>({event:'action',action:name,values:{address:'192.168.1.2',port:12345,position:0,volume:80}});
  await b.providers['ui.page.remote'](action('receive'));
  await a.providers['ui.page.remote'](action('connect'));
  await a.events['lan.connected']({id:'c',incoming:false});
  await b.events['lan.connected']({id:'c',incoming:true});
  const remoteState=b.out.find(m=>m.type==='state');
  assert(remoteState && remoteState.tracks[0].sourceKey===reference.sourceKey,'B did not publish portable queue');
  assert(!JSON.stringify(remoteState).includes('source-b'),'B local UUID leaked into wire state');
  await a.events['lan.message']({id:'c',data:remoteState});
  const published=a.calls.find(c=>c.method==='player.target.publishState');
  assert(published && published.args.tracks[0].sourceId==='source-a','A failed to resolve remote queue');
  assert(await a.providers['player.target']({operation:'activate'})===true,'target did not activate');
  assert(await a.providers['player.target']({operation:'command',action:'setQueue',args:{tracks:[a.ref],start:0,autoplay:true}})===true,'command not accepted');
  const queue=a.out.find(m=>m.type==='command'&&m.action==='setQueue');
  assert(queue && queue.tracks[0].trackId==='track','queue not converted for wire');
  assert(!JSON.stringify(queue).includes('source-a'),'A local UUID leaked into command');
  await b.events['lan.message']({id:'c',data:queue});
  const applied=b.calls.find(c=>c.method==='player.setQueue');
  assert(applied && applied.args.tracks[0].sourceId==='source-b','B did not play its own resolved track');
  assert(!a.calls.some(c=>['player.setQueue','player.play','player.pause'].includes(c.method)),'A invoked local audio');
  assert(await a.providers['player.target']({operation:'command',action:'pause',args:{}})===true,'pause not sent');
  const pause=a.out.find(m=>m.type==='command'&&m.action==='pause');
  await b.events['lan.message']({id:'c',data:pause});
  assert(b.calls.some(c=>c.method==='player.pause'),'B did not pause');
  await a.events['lan.disconnected']({id:'c'});
  assert(a.calls.some(c=>c.method==='player.target.unavailable'),'disconnect did not invalidate target');
  assert(await a.providers['player.target']({operation:'command',action:'pause',args:{}})===false,'disconnected target accepted command');
}

test('two-device remote provider maps tracks, routes commands and invalidates on disconnect', async () => {
  const pkg = JSON.parse(await readFile(new URL('../../examples/plugins/remote-control-demo.sylphyplugin', import.meta.url), 'utf8'));
  await verify(pkg.script);
});
