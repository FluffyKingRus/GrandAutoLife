const PREFIX='assets/engine017/environment/',ARCHIVE='GrandAutoLife-build017-environment.zip';
export const names=['textures/asphalt.webp','textures/asphalt_worn.webp','textures/asphalt_patched.webp','textures/paving.webp','textures/grass.webp','textures/grass_dirt.webp','textures/dirt.webp','textures/rocky_dirt.webp','textures/cliff.webp','textures/rock_surface.webp','textures/water_deep.webp','textures/water_shallow.webp','textures/water_foam.webp','textures/water_caustics.webp','textures/sky.webp','textures/mountains.webp','textures/clouds.webp','textures/lane_white.png','textures/lane_yellow.png',...['tree_01','tree_02','tree_03','tree_flower','tree_berries','pine_01','pine_02','pine_03','rock_01','rock_02','rock_03','rock_04','rock_05','bush_01','bush_02','bush_03','bush_04','bush_05','bush_06','grass_01','grass_02','flowers_01','flowers_02','fern'].map(n=>'sprites/'+n+'.webp')];
const required=new Set([PREFIX+'manifest.json',...names.map(n=>PREFIX+n)]),expected=required;
const png=b=>b.length>=24&&b[0]===137&&b[1]===80&&b[2]===78&&b[3]===71&&b[4]===13&&b[5]===10&&b[6]===26&&b[7]===10;
function fail(s){throw Error(s)}
async function inflate(bytes){const stream=new Blob([bytes]).stream().pipeThrough(new DecompressionStream('deflate-raw'));return new Uint8Array(await new Response(stream).arrayBuffer());}
const crcTable=Uint32Array.from({length:256},(_,i)=>{let c=i;for(let j=0;j<8;j++)c=c&1?0xedb88320^(c>>>1):c>>>1;return c>>>0;});
function crc32(b){let c=0xffffffff;for(let i=0;i<b.length;i++)c=crcTable[(c^b[i])&255]^(c>>>8);return (c^0xffffffff)>>>0;}
export async function unpack(blob){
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
  if(name.endsWith('.png')&&!png(data))fail('Некорректная PNG: '+name); if(name.endsWith('.webp')&&!(data.length>12&&String.fromCharCode(...data.slice(0,4))==='RIFF'&&String.fromCharCode(...data.slice(8,12))==='WEBP'))fail('Некорректная WebP: '+name);
  result.set(name,data);
 }
 const manifest=JSON.parse(decoder.decode(result.get(PREFIX+'manifest.json')||new Uint8Array()));
 if(manifest.build!=='017'||!Array.isArray(manifest.assets))fail('Неверная версия пакета.');
 for(const name of required)if(!result.has(name))fail('В архиве отсутствует '+name);
 const files=new Map();for(const name of required)if(name!==PREFIX+'manifest.json')files.set(name.slice(PREFIX.length),new Blob([result.get(name)],{type:name.endsWith('.png')?'image/png':'image/webp'}));
 return {files,manifest};
}

function db(){return new Promise((ok,no)=>{const r=indexedDB.open('gal-environment-017',1);r.onupgradeneeded=()=>r.result.createObjectStore('packs');r.onsuccess=()=>ok(r.result);r.onerror=()=>no(r.error);r.onblocked=()=>no(Error('Хранилище занято'));});}
async function cache(blob){const d=await db();try{return await new Promise((ok,no)=>{let t=d.transaction('packs',blob?'readwrite':'readonly'),r=blob?t.objectStore('packs').put(blob,'approved'):t.objectStore('packs').get('approved');t.oncomplete=()=>ok(r.result);t.onerror=()=>no(t.error);t.onabort=()=>no(t.error);});}finally{d.close();}}
export async function importPack(blob){const pack=await unpack(blob);let saved=false;try{await cache(blob);saved=true}catch{}return {...pack,source:'import',saved};}
export async function discover(){try{const r=await fetch('./environment/manifest.json',{cache:'no-cache'});if(r.ok){const manifest=await r.json();if(manifest.build==='017'){const files=new Map(await Promise.all(names.map(async n=>{const x=await fetch('./environment/'+n);if(!x.ok)throw Error(n);return [n,await x.blob()]})));return {files,manifest,source:'repository'};}}}catch{}try{const r=await fetch('../../'+ARCHIVE,{cache:'no-cache'});if(r.ok){const b=await r.blob();const p=await unpack(b);cache(b).catch(()=>{});return {...p,source:'repository-zip'};}}catch{}try{const b=await cache();if(b)return {...await unpack(b),source:'cache'};}catch{}return null;}
