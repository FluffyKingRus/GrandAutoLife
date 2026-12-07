/* GrandAutoLife build 006 — local/repository sprite pack loader. */
(function(){
'use strict';
const ROOT='assets/', ARCHIVE='GrandAutoLife-runtime-assets.zip';
const env=['apartment','bench','bush','car-market','dealership','dumpster','gas-station','kiosk','repair-shop','scrapyard','tires','tree'];
const npc=['businessman','dealer','mechanic','police','racer','street-racer'];
const cars=['cn-crossover','de-sport-sedan','jp-sport-coupe','ru-hatchback','ru-offroad','us-muscle'];
const entries=[
 {key:'player-sheet',path:ROOT+'characters/player/walk-sheet.png',sheet:true},
 {key:'grandma-sheet',path:ROOT+'characters/npc/grandma/walk-sheet.png',sheet:true},
 ...npc.map(id=>({key:'npc-'+id,path:ROOT+'characters/npc/'+id+'/idle.png'})),
 ...env.map(id=>({key:'env-'+id,path:ROOT+'environment/'+id+'.png'})),
 ...cars.flatMap(id=>['top','side','garage'].map(view=>({key:'car-'+id+'-'+view,path:ROOT+'vehicles/'+id+'/'+view+'.png'}))),
 ...['wreck','rough','repaired','restored'].flatMap(id=>['top','side-left','side-right','garage'].map(view=>({key:'wreck-'+id+'-'+view,path:ROOT+'vehicles/wreck-001/'+id+'/'+view+'.png'})))
];
const cityEntries=[
 ...['straight-ew','straight-ns','curve-ne','curve-nw','tee-s','tee-n','tee-w','tee-e','cross','dead-end','access','parking','service-pad','dirt','gravel','sidewalk','curb','crosswalk','median','driveway','fence-road'].map(id=>({key:'road-'+id,path:ROOT+'city/roads/'+id+'.png'})),
 ...['scrapyard-gate','guardhouse','garage-row','repair-shop','gas-station','car-market','apartment','kiosk','dealership','warehouse'].map(id=>({key:'city-'+id,path:ROOT+'city/buildings/'+id+'.png'})),
 ...['asphalt','paving','gravel','dirt'].map(id=>({key:'surface-'+id,path:ROOT+'city/surfaces/'+id+'.png'}))
];
const allEntries=[...entries,...cityEntries],required=new Set(entries.map(e=>e.path));required.add(ROOT+'manifest.json');
const expected=new Set(allEntries.map(e=>e.path));expected.add(ROOT+'manifest.json');
const png=b=>b.length>=24&&b[0]===137&&b[1]===80&&b[2]===78&&b[3]===71&&b[4]===13&&b[5]===10&&b[6]===26&&b[7]===10;
function fail(msg){throw Error(msg)}
let current=null;
function dispose(){if(current?.urls)for(const u of current.urls.values())if(u.startsWith('blob:'))URL.revokeObjectURL(u);current=null;}
function db(){return new Promise((ok,no)=>{if(!window.indexedDB)return no(Error('IndexedDB недоступна'));const r=indexedDB.open('gal-runtime-assets',1);r.onupgradeneeded=()=>r.result.createObjectStore('packs');r.onsuccess=()=>ok(r.result);r.onerror=()=>no(r.error);r.onblocked=()=>no(Error('Хранилище занято'));});}
async function stored(){const d=await db();try{return await new Promise((ok,no)=>{const t=d.transaction('packs','readonly'),r=t.objectStore('packs').get('pack-v1');r.onsuccess=()=>ok(r.result);r.onerror=()=>no(r.error);});}finally{d.close();}}
async function persist(blob){const d=await db();try{await new Promise((ok,no)=>{const t=d.transaction('packs','readwrite');t.objectStore('packs').put(blob,'pack-v1');t.oncomplete=ok;t.onerror=()=>no(t.error);t.onabort=()=>no(t.error);});}finally{d.close();}}
let inflateLib=null;
async function inflate(bytes){
 try{const stream=new Blob([bytes]).stream().pipeThrough(new DecompressionStream('deflate-raw'));return new Uint8Array(await new Response(stream).arrayBuffer());}catch(e){}
 if(!inflateLib)inflateLib=new Promise((ok,no)=>{if(window.fflate?.inflateSync)return ok(window.fflate);const s=document.createElement('script');s.src='https://cdn.jsdelivr.net/npm/fflate@0.8.2/umd/index.js';s.onload=()=>window.fflate?.inflateSync?ok(window.fflate):no(Error('Не удалось загрузить распаковщик'));s.onerror=()=>no(Error('Распаковщик недоступен. Проверь интернет.'));document.head.appendChild(s);});
 const lib=await inflateLib;return lib.inflateSync(bytes);
}
const crcTable=Uint32Array.from({length:256},(_,i)=>{let c=i;for(let j=0;j<8;j++)c=c&1?0xedb88320^(c>>>1):c>>>1;return c>>>0;});
function crc32(b){let c=0xffffffff;for(let i=0;i<b.length;i++)c=crcTable[(c^b[i])&255]^(c>>>8);return (c^0xffffffff)>>>0;}
async function unpack(blob){
 if(!blob||blob.size>25*1024*1024||blob.size<22)fail('Выбери игровой ZIP-архив до 25 МБ.');
 const b=new Uint8Array(await blob.arrayBuffer()),d=new DataView(b.buffer),u16=o=>d.getUint16(o,true),u32=o=>d.getUint32(o,true);
 let end=-1;for(let o=b.length-22;o>=Math.max(0,b.length-65557);o--)if(u32(o)===0x06054b50&&o+22+u16(o+20)===b.length){end=o;break;}
 if(end<0||u16(end+4)||u16(end+6))fail('Неподдерживаемый ZIP.');
 const count=u16(end+10),cdsize=u32(end+12),cd=u32(end+16);if(count>300||cd+cdsize>end)fail('Повреждён каталог ZIP.');
 const result=new Map(),decoder=new TextDecoder();let p=cd,total=0;
 for(let i=0;i<count;i++){
  if(p+46>cd+cdsize||u32(p)!==0x02014b50)fail('Повреждён каталог ZIP.');
  const flags=u16(p+8),method=u16(p+10),crc=u32(p+16),compressed=u32(p+20),size=u32(p+24),nameLen=u16(p+28),extra=u16(p+30),comment=u16(p+32),local=u32(p+42);
  if(p+46+nameLen+extra+comment>cd+cdsize)fail('Повреждён путь ZIP.');
  const name=decoder.decode(b.subarray(p+46,p+46+nameLen));p+=46+nameLen+extra+comment;
  if(!expected.has(name))continue;
  if(result.has(name)||(flags&1)||![0,8].includes(method)||size>4*1024*1024||(total+=size)>24*1024*1024)fail('Неподдерживаемый файл в архиве: '+name);
  if(local+30>cd||u32(local)!==0x04034b50)fail('Повреждён заголовок файла.');
  const start=local+30+u16(local+26)+u16(local+28);
  if(start+compressed>cd)fail('Повреждён файл ZIP.');
  const data=method===0?b.slice(start,start+compressed):await inflate(b.slice(start,start+compressed));
  if(data.length!==size||crc32(data)!==crc)fail('Контрольная сумма не совпала: '+name);
  if(name.endsWith('.png')&&!png(data))fail('Некорректная PNG: '+name);
  result.set(name,data);
 }
 for(const name of required)if(!result.has(name))fail('В архиве отсутствует '+name+'. Выбери GrandAutoLife-runtime-assets.zip.');
 const manifest=JSON.parse(decoder.decode(result.get(ROOT+'manifest.json')));
 if(manifest.schemaVersion!==1||manifest.characters?.player?.frameWidth!==128||manifest.characters?.player?.frameHeight!==160)fail('Неподдерживаемая версия каталога.');
 const urls=new Map();for(const e of allEntries)if(result.has(e.path))urls.set(e.path,URL.createObjectURL(new Blob([result.get(e.path)],{type:'image/png'})));
 return {urls,manifest,source:'archive',count:urls.size};
}
let diagnostics=[];
async function fetchFile(path,ms=20000){
 const c=new AbortController(),t=setTimeout(()=>c.abort(),ms);
 try{const r=await fetch(path,{signal:c.signal,cache:'no-cache'});if(!r.ok)throw Error('HTTP '+r.status);return await r.blob();}finally{clearTimeout(t);}
}
async function discover(){
 if(current)return current;
 diagnostics=[];
 const raw='https://raw.githubusercontent.com/FluffyKingRus/GrandAutoLife/main/';
 const upgraded='GrandAutoLife-city-assets.zip';
 const urls=[['city-zip','./'+upgraded+'?v=008'],['city-github',raw+upgraded+'?v=008']];
 for(const [source,path] of urls){try{const blob=await fetchFile(path);const p=await unpack(blob);if(p.count<=entries.length)throw Error('Не содержит новый город');p.source=source;current=p;persist(blob).catch(()=>{});return p;}catch(e){diagnostics.push(source+': '+e.message);}}
 let cached=null;
 try{const blob=await stored();if(blob){cached=await unpack(blob);cached.source='cache';if(cached.count>entries.length)return current=cached;}}catch(e){diagnostics.push('cache: '+e.message);}
 if(cached)return current=cached;
 for(const [source,path] of [['repository-zip','./'+ARCHIVE+'?v=008'],['github-raw',raw+ARCHIVE+'?v=008']]){
  try{const blob=await fetchFile(path);const pack=await unpack(blob);pack.source=source;current=pack;persist(blob).catch(()=>{});return current;}catch(e){diagnostics.push(source+': '+e.message);}
 }
 try{const b=await fetchFile('./'+ROOT+'manifest.json',5000),m=JSON.parse(await b.text());if(m.schemaVersion===1){const chosen=m.cityPackVersion?allEntries:entries;const urls=new Map(chosen.map(e=>[e.path,'./'+e.path]));return current={urls,manifest:m,source:'repository',count:urls.size};}}catch(e){diagnostics.push('manifest: '+e.message);}
 return null;
}
async function importPack(blob){const pack=await unpack(blob);let saved=false;try{await persist(blob);saved=true;}catch(e){}dispose();current=pack;return {pack,saved};}
window.GALAssets={entries:allEntries,discover,importPack,unpack,get current(){return current;},get diagnostics(){return diagnostics.slice();},url(key){const e=allEntries.find(x=>x.key===key);return e&&current?.urls.get(e.path);}};
})();