// Regenerate the bundled dictionary from pinned upstream inputs.
import { readFile, writeFile } from 'node:fs/promises';
const pin = '056e333e26926c3f532519264ec32a6c71aafed2';
const root = 'https://raw.githubusercontent.com/mozillazg/pinyin-data/' + pin + '/';
const get = async name => {
  const response = await fetch(root + name);
  if (!response.ok) throw new Error('Unable to fetch ' + name);
  return response.text();
};
const [data, over] = await Promise.all([get('kMandarin.txt'), get('kMandarin_overwrite.txt')]);
const notice = await readFile(new URL('NOTICE.txt', import.meta.url), 'utf8');
function makeGroups(data,over){
 const readings=new Map();
 for(const line of (data+"\n"+over).split(/\r?\n/)){
  const m=line.match(/^U\+([0-9A-Fa-f]+):\s*([^,\s#]+)/);
  if(!m)continue;
  const pinyin=m[2].toLowerCase().normalize("NFD").replace(/u\u0308/g,"v").replace(/[\u0300-\u036f]/g,"");
  if(/^[a-z]+$/.test(pinyin))readings.set(parseInt(m[1],16),pinyin);
 }
 readings.set(0x3007,"ling");
 const g=Object.create(null);
 for(const [cp,py] of [...readings].sort((a,b)=>a[0]-b[0]))g[py]=(g[py]||"")+String.fromCodePoint(cp);
 return {groups:Object.fromEntries(Object.entries(g).sort((a,b)=>a[0]<b[0]?-1:a[0]>b[0]?1:0)),readings};
}
const {groups, readings} = makeGroups(data, over);
if (readings.size < 40000) throw new Error('Incomplete dictionary');
const algorithm = "const readings = Object.create(null);\nfor (const [syllable, chars] of Object.entries(groups)) {\n  for (const char of chars) readings[char] = syllable;\n}\n\nfunction sortKey(name) {\n  let key = '';\n  for (const char of name.normalize('NFKC').toLowerCase()) {\n    key += readings[char] || char;\n  }\n  return key;\n}\n\n// Local counters are a compatibility fallback, not the host's committed progress.\nlet generated = 0;\nlet batches = 0;\nlet lastBatch = 0;\n\nsylphy.provider('library.sortKey', ({names}) => {\n  const keys = names.map(sortKey);\n  generated += keys.length;\n  batches += 1;\n  lastBatch = keys.length;\n  return keys;\n});\n\nsylphy.provider('ui.page.status', async () => {\n  const blocks = [];\n  const describe = await sylphy.call('api.describe', {});\n  if (describe.methods.includes('library.sort.status')) {\n    const state = await sylphy.call('library.sort.status', {});\n    const labels = {\n      idle: '等待处理',\n      preparing: state.total === null ? '正在统计名称' : '正在处理',\n      ready: '已生效',\n      failed: '处理失败，暂用默认排序'\n    };\n    const value = !state.selected ? '未选择此排序规则'\n      : !state.active ? '当前不可用，使用默认排序' : labels[state.status];\n    blocks.push({type:'status', label:'排序状态', value,\n      tone: state.active && state.status === 'ready' ? 'success'\n        : state.active && state.status === 'failed' ? 'error' : 'neutral'});\n    if (state.active && state.total !== null) {\n      blocks.push({type:'keyValue', label:'已处理名称', value:state.completed + ' / ' + state.total});\n      if (state.status === 'preparing') {\n        blocks.push({type:'progress', label:'处理进度',\n          progress:state.total === 0 ? 1 : Math.min(1, state.completed / state.total)});\n      }\n    }\n    if (!state.selected) {\n      blocks.push({type:'notice', value:'请在插件设置的「曲库名称排序」中选择本插件。'});\n    }\n  } else {\n    blocks.push({type:'status', label:'排序请求',\n      value:batches ? '本次运行已收到排序请求' : '本次运行尚未收到排序请求'});\n    blocks.push({type:'notice', value:'当前客户端未开放全库处理进度接口。请在插件设置确认已选择本插件及生效状态；缓存命中时可能没有新的排序请求。'});\n  }\n  blocks.push(\n    {type:'keyValue', label:'本次运行已生成排序键', value:String(generated)},\n    {type:'keyValue', label:'处理批次', value:String(batches)},\n    {type:'keyValue', label:'最近一批名称', value:String(lastBatch)},\n    {type:'keyValue', label:'排序方式', value:'离线全拼 · 简繁体 · 中英文混排'}\n  );\n  return {blocks, actions:{refresh:'刷新状态'}};\n});\n";
const js = '/*\n' + notice.replaceAll('*/', '* /') + '*/\n\'use strict\';\n\nconst groups = ' + JSON.stringify(groups) + ';\n\n' + algorithm;
await writeFile(new URL('main.js', import.meta.url), js);
