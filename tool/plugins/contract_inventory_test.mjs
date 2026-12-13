import {readFile} from 'node:fs/promises';
import assert from 'node:assert/strict';
import test from 'node:test';
const read = p => readFile(new URL('../../'+p,import.meta.url),'utf8');
test('public event names, permission labels and extension names are present in SDK/UI',async()=>{
  const [events,store,ui,sdk,points]=await Promise.all([
    read('lib/plugins/plugin_event_contract.dart'),read('lib/plugins/plugin_store.dart'),
    read('lib/ui/plugin_settings_page.dart'),read('examples/plugins/sylphy.d.ts'),
    read('lib/plugins/plugin_extension_points.dart')]);
  const names=Array.from(events.split('const broadcastPluginEvents')[0].matchAll(/'([^']+)':/g),m=>m[1]);
  assert.ok(names.length>10);
  for(const name of names)assert.ok(sdk.includes('"'+name+'"'), 'Missing event: '+name);
  const permissions=Array.from(store.match(/const supportedPluginPermissions = \{([\s\S]*?)\};/)[1].matchAll(/'([^']+)'/g),m=>m[1]);
  for(const name of permissions)assert.ok(ui.includes("'"+name+"' =>"), 'Missing permission label: '+name);
  for(const m of points.matchAll(/\w+\(\s*'([^']+)'\s*,\s*'(hook|provider)'/g)){
    assert.ok(sdk.includes('"'+m[1]+'"'),'Missing extension: '+m[1]);
  }
});
