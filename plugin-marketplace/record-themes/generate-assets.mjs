// Original procedural bitmap assets. No external assets or dependencies.
import {mkdir,writeFile} from 'node:fs/promises';
function crc32(bytes){let c=0xffffffff;for(const x of bytes){c^=x;for(let i=0;i<8;i++)c=(c>>>1)^((c&1)?0xedb88320:0);}return (c^0xffffffff)>>>0;}

function concat(parts){const out=new Uint8Array(parts.reduce((n,p)=>n+p.length,0));let i=0;for(const p of parts){out.set(p,i);i+=p.length;}return out;}

function utf8(s){let a=[];for(const c of s){let n=c.codePointAt(0);if(n<128)a.push(n);else if(n<2048)a.push(192|(n>>6),128|(n&63));else if(n<65536)a.push(224|(n>>12),128|((n>>6)&63),128|(n&63));else a.push(240|(n>>18),128|((n>>12)&63),128|((n>>6)&63),128|(n&63));}return Uint8Array.from(a);}

function be32(n){const a=new Uint8Array(4);new DataView(a.buffer).setUint32(0,n,false);return a;}

function chunk(type,bytes){const t=utf8(type);return concat([be32(bytes.length),t,bytes,be32(crc32(concat([t,bytes])))]);}

function zlibFixed(raw){
  // A single fixed-Huffman DEFLATE block, with bounded 32 KiB match distances.
  const out=[0x78,0x01];let pending=0,bits=0;
  const write=(v,n)=>{pending|=v<<bits;bits+=n;while(bits>=8){out.push(pending&255);pending>>>=8;bits-=8;}};
  const reverse=(v,n)=>{let r=0;for(let i=0;i<n;i++)r=(r<<1)|((v>>>i)&1);return r;};
  const sym=n=>{if(n<144)write(reverse(48+n,8),8);else if(n<256)write(reverse(400+n-144,9),9);else if(n<280)write(reverse(n-256,7),7);else write(reverse(192+n-280,8),8);};
  const lb=[3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258],le=[0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0];
  const db=[1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577],de=[0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13];
  write(1,1);write(1,2);
  const last=new Int32Array(65536);last.fill(-1);
  const key=i=>((raw[i]*251+raw[i+1])*251+raw[i+2])&65535;
  for(let i=0;i<raw.length;){
    let len=0,dist=0;if(i+2<raw.length){const k=key(i),prev=last[k];last[k]=i;if(prev>=0&&i-prev<=32768){const limit=Math.min(258,raw.length-i);while(len<limit&&raw[prev+len]===raw[i+len])len++;if(len>=3)dist=i-prev;}}
    if(len>=3){let l=28;while(lb[l]>len)l--;sym(257+l);if(le[l])write(len-lb[l],le[l]);let d=29;while(db[d]>dist)d--;write(reverse(d,5),5);if(de[d])write(dist-db[d],de[d]);for(let k=1;k<len&&i+k+2<raw.length;k++)last[key(i+k)]=i+k;i+=len;}
    else{sym(raw[i]);i++;}
  }
  sym(256);if(bits)out.push(pending&255);
  let a=1,b=0;for(const x of raw){a=(a+x)%65521;b=(b+a)%65521;}return concat([Uint8Array.from(out),be32((b<<16)|a)]);
}

function png(n,pixel){
  const clamp=(x)=>Math.max(0,Math.min(255,Math.round(x)));
  const raw=new Uint8Array(n*(1+n*4));
  for(let y=0;y<n;y++){const off=y*(1+n*4);raw[off]=1;let previous=[0,0,0,0];for(let x=0;x<n;x++){const color=pixel((x+.5)/n,(y+.5)/n).map(clamp);for(let c=0;c<4;c++){raw[off+1+4*x+c]=(color[c]-previous[c]+256)&255;previous[c]=color[c];}}}
  const header=concat([be32(n),be32(n),Uint8Array.from([8,6,0,0,0])]);
  return concat([Uint8Array.from([137,80,78,71,13,10,26,10]),chunk("IHDR",header),chunk("IDAT",zlibFixed(raw)),chunk("IEND",new Uint8Array())]);
}

function vinyl(x,y){
  const dx=(x-.5)*2,dy=(y-.5)*2,r=Math.hypot(dx,dy),a=Math.atan2(dy,dx);
  const smooth=(v)=>Math.max(0,Math.min(1,v));
  const alpha=smooth((1-r)*240)*smooth((r-.628)*145);
  if(alpha<=0)return [0,0,0,0];
  const ring=Math.sin(r*1550+.8*Math.sin(a*2.0)),fine=Math.sin(r*2330+.34*Math.sin(a*3.0));
  const lobe=Math.pow(Math.abs(Math.cos(a+.75)),23),soft=Math.pow(Math.abs(Math.cos(a-1.0)),4);
  const bands=(.5+.5*Math.sin(r*61))*.4;
  const shine=10+9*ring+4*fine+54*lobe*(.65+.35*ring)+12*soft+7*bands;
  const edge=Math.exp(-Math.pow((r-.982)*95,2))*22;
  const grain=(Math.sin(x*1720+y*2497)*Math.sin(x*3211-y*531))*2;
  const v=20+shine+edge+grain;
  return [v*.95,v,v*1.08,alpha*(150+52*lobe)];
}

function arm(x,y){
  let r=0,g=0,b=0,a=0;
  const sat=v=>Math.max(0,Math.min(1,v));
  function paint(color,coverage){let ca=sat(coverage)*(color[3]??255)/255;if(ca<=0)return;let na=ca+a*(1-ca);r=(color[0]*ca+r*a*(1-ca))/na;g=(color[1]*ca+g*a*(1-ca))/na;b=(color[2]*ca+b*a*(1-ca))/na;a=na;}
  function disk(cx,cy,rad,color){const d=Math.hypot(x-cx,y-cy);paint(typeof color==="function"?color(d/rad):color,sat((rad-d)*512+0.5));}
  function tube(ax,ay,bx,by,rad,material="steel"){
    const vx=bx-ax,vy=by-ay,len=Math.hypot(vx,vy),u=((x-ax)*vx+(y-ay)*vy)/(len*len),t=sat(u),dx=x-ax-t*vx,dy=y-ay-t*vy,d=Math.hypot(dx,dy),edge=sat((rad-d)*512+.5);
    if(edge<=0)return;
    const cross=((x-ax)*(-vy)+(y-ay)*vx)/(len*rad);let v=128+103*Math.exp(-Math.pow((cross+.40)*3.4,2))-57*Math.max(0,cross)+12*Math.sin((cross+1)*4.2);
    if(material==="black")v=23+53*Math.exp(-Math.pow((cross+.3)*3,2));
    if(material==="gold"){paint([210,167,94],edge);return;}
    paint([v*.98,v,v*1.05],edge);
  }
  // Cast shadow beneath the metallic arm; transparent canvas so the pivot is exact.
  tube(.823,.156,.783,.318,.020,"black");tube(.783,.318,.652,.441,.019,"black");tube(.652,.441,.603,.497,.023,"black");
  disk(.82,.15,.045,d=>{const v=69+135*Math.exp(-Math.pow((d-.70)*5,2));return [v,v,v*1.06]});
  tube(.82,.15,.785,.310,.0145);tube(.785,.310,.650,.433,.0135);
  disk(.785,.310,.017,d=>{const v=95+128*(1-d);return [v,v,v*1.04]});
  tube(.65,.433,.615,.471,.020,"black");tube(.65,.433,.615,.471,.013,"steel");
  tube(.615,.471,.599,.491,.022,"black");
  tube(.608,.483,.595,.499,.007,"gold");disk(.592,.503,.004,[232,203,141]);
  disk(.82,.15,.023,d=>{const v=125+113*(1-d);return [v,v,v*1.03]});
  return a>0?[r,g,b,a*255]:[0,0,0,0];
}
await mkdir(new URL('assets/',import.meta.url),{recursive:true});
await writeFile(new URL('assets/vinyl-texture.png',import.meta.url),png(512,vinyl));
await writeFile(new URL('assets/tonearm.png',import.meta.url),png(512,arm));
