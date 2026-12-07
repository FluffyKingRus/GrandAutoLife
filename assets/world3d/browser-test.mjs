import assert from 'node:assert/strict';
import {chromium} from 'playwright';
import {createServer} from 'node:http';
import {readFile,mkdir} from 'node:fs/promises';
import {existsSync} from 'node:fs';
import {resolve,extname,sep} from 'node:path';
const root=resolve(process.argv[2]||'.'),types={'.html':'text/html; charset=utf-8','.js':'text/javascript','.mjs':'text/javascript','.json':'application/json','.webp':'image/webp','.glb':'model/gltf-binary','.png':'image/png','.md':'text/plain; charset=utf-8'};
const server=createServer(async(req,res)=>{try{let pathname=decodeURIComponent(new URL(req.url,'http://localhost').pathname);let p=resolve(root,'.'+(pathname==='/'?'/index.html':pathname));if(p!==root&&!p.startsWith(root+sep)){res.writeHead(403).end();return;}const data=await readFile(p);res.writeHead(200,{'Content-Type':types[extname(p)]||'application/octet-stream'});res.end(data);}catch(e){res.writeHead(404).end();}});
await new Promise(r=>server.listen(0,'127.0.0.1',r));const url='http://127.0.0.1:'+server.address().port+'/';
let browser;
try{
const chrome=['/usr/bin/google-chrome','/usr/bin/chromium','/usr/bin/chromium-browser'].find(existsSync);
browser=await chromium.launch({headless:true,...(chrome?{executablePath:chrome}:{}),args:['--no-sandbox','--disable-dev-shm-usage','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const page=await browser.newPage({viewport:{width:844,height:390},deviceScaleFactor:1});
let errors=[];page.on('pageerror',e=>{errors.push(e.message);console.error('PAGE ERROR:',e.message);});page.on('console',m=>{if(m.type()==='error')console.log('BROWSER:',m.text());});page.on('requestfailed',r=>console.log('REQUEST FAILED',r.url(),r.failure()));
await page.goto(url,{waitUntil:'domcontentloaded'});
try{await page.waitForFunction(()=>window.__GAL014?.ready,null,{timeout:60000});}catch(e){console.error('Loading status:',await page.locator('#load-text').textContent());throw e;}
await page.waitForFunction(()=>window.__GAL014.snapshot.triangles>1000,null,{timeout:20000});
const snap=()=>page.evaluate(()=>window.__GAL014.snapshot);
const initial=await snap();assert.equal(initial.loadedCount,11);assert(initial.triangles>1000);assert(initial.propsCount>15);assert(initial.canvas.width>=844);
await mkdir('qa-014',{recursive:true});await page.screenshot({path:'qa-014/landscape.png'});
const actions=[['#tire',s=>s.state.held==='tire'],['#assembly',s=>s.state.installed.tire],['#rim',s=>s.state.held==='rim'],['#assembly',s=>s.state.installed.rim]];
for(const [id,predicate] of actions){await page.locator(id).click();await page.waitForFunction(fn=>new Function('s','return ('+fn+')(s)')(window.__GAL014.snapshot),predicate.toString(),{timeout:60000});console.log('Action',id,JSON.stringify((await snap()).state));}
let after=await snap();assert(after.visible.tire&&after.visible.rim);assert(!after.state.held);assert.equal(await page.locator('#progress').textContent(),'2 / 2');assert(Math.hypot(initial.dog.x-after.dog.x,initial.dog.z-after.dog.z)>.1,'dog must move');
await page.setViewportSize({width:393,height:760});await page.waitForFunction(()=>window.__GAL014.snapshot.canvas.height>=760,null,{timeout:10000});await page.locator('#center').click();await page.locator('#plus').click();await page.screenshot({path:'qa-014/portrait.png'});
await page.reload();await page.waitForFunction(()=>window.__GAL014?.ready,null,{timeout:60000});after=await snap();assert(after.state.installed.tire&&after.state.installed.rim);assert.equal(errors.length,0,errors.join('; '));console.log('WebGL actual render + 11 GLB + 4 player actions + dog movement + portrait/landscape + persisted progress PASS',JSON.stringify(after));
}finally{await browser?.close();server.close();}
