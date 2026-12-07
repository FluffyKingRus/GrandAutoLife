import assert from 'node:assert/strict';
import {chromium} from 'playwright';
import {createServer} from 'node:http';
import {readFile,mkdir} from 'node:fs/promises';
import {existsSync} from 'node:fs';
import {resolve,extname,sep} from 'node:path';
const root=resolve(process.argv[2]||'.'),types={'.html':'text/html; charset=utf-8','.js':'text/javascript','.mjs':'text/javascript','.json':'application/json','.webp':'image/webp','.glb':'model/gltf-binary','.png':'image/png','.md':'text/plain; charset=utf-8'};
const server=createServer(async(req,res)=>{try{let pathname=decodeURIComponent(new URL(req.url,'http://localhost').pathname);let p=resolve(root,'.'+(pathname==='/'?'/index.html':pathname));if(p!==root&&!p.startsWith(root+sep)){res.writeHead(403).end();return;}const data=await readFile(p);res.writeHead(200,{'Content-Type':types[extname(p)]||'application/octet-stream'});res.end(data);}catch(e){res.writeHead(404).end();}});
await new Promise(r=>server.listen(0,'127.0.0.1',r));const url='http://127.0.0.1:'+server.address().port+'/assets/engine016/index.html';
let browser;
try{
const chrome=['/usr/bin/google-chrome','/usr/bin/chromium','/usr/bin/chromium-browser'].find(existsSync);
browser=await chromium.launch({headless:true,...(chrome?{executablePath:chrome}:{}),args:['--no-sandbox','--disable-dev-shm-usage','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const page=await browser.newPage({viewport:{width:844,height:390},deviceScaleFactor:1});
let errors=[];page.on('pageerror',e=>{errors.push(e.message);console.error('PAGE ERROR:',e.message);});page.on('console',m=>{if(m.type()==='error')console.log('BROWSER:',m.text());});page.on('requestfailed',r=>console.log('REQUEST FAILED',r.url(),r.failure()));
await page.goto(url,{waitUntil:'domcontentloaded'});
try{await page.waitForFunction(()=>window.__GAL016?.ready,null,{timeout:60000});}catch(e){console.error('Loading status:',await page.locator('#load-text').textContent());throw e;}
await page.waitForFunction(()=>window.__GAL016.snapshot.triangles>0,null,{timeout:20000});
const snap=()=>page.evaluate(()=>window.__GAL016.snapshot);
const first=await snap();assert.equal(first.roads,8);assert.equal(first.islands,3);assert.equal(first.surfaces,3);assert(first.triangles>0,'Expected rendered geometry');assert(await page.locator('#viewport canvas').isVisible(),'WebGL canvas must be visible');console.log('016 initial render',JSON.stringify(first));
await mkdir('qa-016',{recursive:true});await page.screenshot({path:'qa-016/landscape.png'});
await page.locator('#guides').click();assert((await snap()).guides);await page.screenshot({path:'qa-016/axes.png'});
await page.locator('#plus').click();assert((await snap()).span<first.span);
await page.setViewportSize({width:393,height:760});await page.waitForFunction(()=>window.__GAL016.snapshot.aspect<.6);await page.screenshot({path:'qa-016/portrait.png'});
assert.equal(errors.length,0,errors.join('; '));console.log('016 WebGL PASS',JSON.stringify(await snap()));
}finally{await browser?.close();server.close();}
