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
const algorithm = "const readings = Object.create(null);\nfor (const [syllable, chars] of Object.entries(groups)) {\n  for (const char of chars) readings[char] = syllable;\n}\n\nfunction sortKey(name) {\n  let key = '';\n  for (const char of name.normalize('NFKC').toLowerCase()) {\n    key += readings[char] || char;\n  }\n  return key;\n}\n\nsylphy.provider('library.sortKey', ({names}) => names.map(sortKey));\n";
const js = '/*\n' + notice.replaceAll('*/', '* /') + '*/\n\'use strict\';\n\nconst groups = ' + JSON.stringify(groups) + ';\n\n' + algorithm;
await writeFile(new URL('main.js', import.meta.url), js);
