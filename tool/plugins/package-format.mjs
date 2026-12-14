// Stored ZIP entries, matching lib/plugins/plugin_package_archive.dart.
import {readdir, readFile, lstat} from 'node:fs/promises';
import {join} from 'node:path';
export const packageLimit = 16 * 1024 * 1024;
export const assetLimit = 8 * 1024 * 1024;
export const apiVersion = '0.2.0';
const decoder = new TextDecoder('utf-8', {fatal:true});
const validAsset = p => p.startsWith('assets/') && p.length <= 1024 &&
  !/[\x00-\x1f\x7f\\:]/.test(p) &&
  p.split('/').every(x=>x && x!=='.' && x!=='..');
const table = Array.from({length:256}, (_,i)=>{
  for(let bit=0;bit<8;bit++) i=(i>>>1)^((i&1)?0xedb88320:0);
  return i>>>0;
});
const crc32 = bytes => {
  let crc=0xffffffff;
  for(const byte of bytes) crc=(crc>>>8)^table[(crc^byte)&255];
  return (crc^0xffffffff)>>>0;
};
const validName = n => n==='manifest.json'||n==='main.js'||validAsset(n);
export function makePackage(entries) {
  const local=[], central=[];
  let offset=0, size=0;
  for (const [name, raw] of entries) {
    const bytes=Buffer.from(raw), n=Buffer.from(name,'utf8');
    if(!validName(name)||n.length>65535||bytes.length>assetLimit) throw Error('Invalid package entry: '+name);
    const crc=crc32(bytes), l=Buffer.alloc(30), c=Buffer.alloc(46);
    l.writeUInt32LE(0x04034b50);l.writeUInt16LE(20,4);l.writeUInt16LE(0x800,6);
    l.writeUInt32LE(crc,14);l.writeUInt32LE(bytes.length,18);l.writeUInt32LE(bytes.length,22);
    l.writeUInt16LE(n.length,26);
    c.writeUInt32LE(0x02014b50);c.writeUInt16LE(20,4);c.writeUInt16LE(20,6);c.writeUInt16LE(0x800,8);
    c.writeUInt32LE(crc,16);c.writeUInt32LE(bytes.length,20);c.writeUInt32LE(bytes.length,24);
    c.writeUInt16LE(n.length,28);c.writeUInt32LE(offset,42);
    local.push(l,n,bytes);central.push(c,n);
    offset+=l.length+n.length+bytes.length;size+=c.length+n.length;
    if(offset+size+22>packageLimit||entries.size>65535) throw Error('Package too large');
  }
  const end=Buffer.alloc(22);end.writeUInt32LE(0x06054b50);
  end.writeUInt16LE(entries.size,8);end.writeUInt16LE(entries.size,10);
  end.writeUInt32LE(size,12);end.writeUInt32LE(offset,16);
  return Buffer.concat([...local,...central,end]);
}
export function readPackage(bytes) {
  const fail=()=>{throw Error('Invalid stored ZIP package');};
  if(bytes.length<22||bytes.length>packageLimit)fail();
  const u16=i=>bytes.readUInt16LE(i),u32=i=>bytes.readUInt32LE(i);
  const end=bytes.length-22;
  if(u32(end)!==0x06054b50||u16(end+4)||u16(end+6)||u16(end+8)!==u16(end+10)||u16(end+20))fail();
  const count=u16(end+10), start=u32(end+16);
  if(start+u32(end+12)!==end||start>end)fail();
  const entries=new Map(), ranges=[];
  let cursor=start;
  for(let i=0;i<count;i++){
    if(cursor+46>end||u32(cursor)!==0x02014b50)fail();
    const flags=u16(cursor+8),crc=u32(cursor+16),size=u32(cursor+24),
      len=u16(cursor+28), local=u32(cursor+42),
      next=cursor+46+len+u16(cursor+30)+u16(cursor+32),
      mode=(u32(cursor+38)>>>16)&0xf000;
    if(flags&~0x800||u16(cursor+10)||u32(cursor+20)!==size||u16(cursor+34)||
      next>end||size>assetLimit||(mode&&mode!==0x8000)||local+30>start||u32(local)!==0x04034b50)fail();
    const name=decoder.decode(bytes.subarray(cursor+46,cursor+46+len));
    if(!validName(name)||entries.has(name))fail();
    const nameLen=u16(local+26),data=local+30+nameLen+u16(local+28);
    if(u16(local+6)!==flags||u16(local+8)||u32(local+14)!==crc||
      u32(local+18)!==size||u32(local+22)!==size||nameLen!==len||
      data+size>start||decoder.decode(bytes.subarray(local+30,local+30+nameLen))!==name)fail();
    const content=bytes.subarray(data,data+size);
    if(crc32(content)!==crc)fail();
    entries.set(name,content);ranges.push([local,data+size]);cursor=next;
  }
  if(cursor!==end||!entries.has('manifest.json')||!entries.has('main.js'))fail();
  let boundary=0;
  for(const [a,b] of ranges.sort((a,b)=>a[0]-b[0])){
    if(a!==boundary)fail();boundary=b;
  }
  if(boundary!==start)fail();
  const manifest=entries.get('manifest.json'),script=entries.get('main.js');
  if(manifest.length>1024*1024||!script.length||script.length>1024*1024)fail();
  return {manifest:JSON.parse(decoder.decode(manifest)),script:decoder.decode(script)};
}
export async function appendAssets(entries, root, prefix='assets') {
  const rootStat=await lstat(root);
  if(!rootStat.isDirectory()||rootStat.isSymbolicLink())throw Error('Assets must be a directory');
  let total=[...entries.values()].reduce((n,b)=>n+b.length,0);
  async function visit(dir, name){
    for(const item of (await readdir(dir,{withFileTypes:true})).sort((a,b)=>a.name.localeCompare(b.name))){
      const full=join(dir,item.name), rel=name+'/'+item.name;
      if(!validAsset(rel)||item.isSymbolicLink())throw Error('Invalid asset: '+rel);
      if(item.isDirectory()){await visit(full,rel);continue;}
      if(!item.isFile()||(await lstat(full)).size>assetLimit)throw Error('Invalid asset: '+rel);
      const bytes=await readFile(full);
      total+=bytes.length;
      if(bytes.length>assetLimit||total>packageLimit)throw Error('Package too large');
      entries.set(rel,bytes);
    }
  }
  await visit(root,prefix);
}
