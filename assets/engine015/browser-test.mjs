import assert from 'node:assert/strict';
import {chromium} from 'playwright';
import {createServer} from 'node:http';
import {readFile,mkdir} from 'node:fs/promises';
import {existsSync} from 'node:fs';
import {resolve,extname,sep} from 'node:path';
const root=resolve(process.argv[2]||'.'),types={'.html':'text/html; charset=utf-8','.js':'text/javascript','.mjs':'text/javascript','.json':'application/json','.webp':'image/webp','.glb':'model/gltf-binary','.png':'image/png','.md':'text/plain; charset=utf-8'};
const server=createServer(async(req,res)=>{try{let pathname=decodeURIComponent(new URL(req.url,'http://localhost').pathname);let p=resolve(root,'.'+(pathname==='/'?'/index.html':pathname));if(p!==root&&!p.startsWith(root+sep)){res.writeHead(403).end();return;}const data=await readFile(p);res.writeHead(200,{'Content-Type':types[extname(p)]||'application/octet-stream'});res.end(data);}catch(e){res.writeHead(404).end();}});
await new Promise(r=>server.listen(0,'127.0.0.1',r));const url='http://127.0.0.1:'+server.address().port+'/assets/engine015/index.html';
let browser;
try{
const chrome=['/usr/bin/google-chrome','/usr/bin/chromium','/usr/bin/chromium-browser'].find(existsSync);
browser=await chromium.launch({headless:true,...(chrome?{executablePath:chrome}:{}),args:['--no-sandbox','--disable-dev-shm-usage','--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
const page=await browser.newPage({viewport:{width:844,height:390},deviceScaleFactor:1});
let errors=[];page.on('pageerror',e=>{errors.push(e.message);console.error('PAGE ERROR:',e.message);});page.on('console',m=>{if(m.type()==='error')console.log('BROWSER:',m.text());});page.on('requestfailed',r=>console.log('REQUEST FAILED',r.url(),r.failure()));
await page.goto(url,{waitUntil:'domcontentloaded'});
try{await page.waitForFunction(()=>window.__GAL015?.ready,null,{timeout:60000});}catch(e){console.error('Loading status:',await page.locator('#load-text').textContent());throw e;}
await page.waitForFunction(()=>window.__GAL015.snapshot.triangles>1000,null,{timeout:20000});
const snap=()=>page.evaluate(()=>window.__GAL015.snapshot);
const initial=await snap();assert.equal(initial.roads,5);assert(initial.triangles>1000);assert(initial.objects>40);
await mkdir('qa-015',{recursive:true});await page.screenshot({path:'qa-015/landscape.png'});
for(const id of ['engine','wheels','seat']){
 await page.locator('#part-'+id).click();await page.waitForFunction(id=>window.__GAL015.snapshot.state.held===id,id,{timeout:45000});
 await page.locator('#assembly').click();await page.waitForFunction(id=>window.__GAL015.snapshot.state.installed.includes(id),id,{timeout:45000});
 console.log('015 part installed:',id);
}
await page.locator('#drive').click();assert((await snap()).driving);
await page.keyboard.down('w');await page.waitForTimeout(1200);await page.keyboard.up('w');const after=await snap();assert(after.state.temperature>25,'temperature must rise without radiator');assert(after.state.installed.length===3);
await page.locator('#drive').click();await page.setViewportSize({width:393,height:760});await page.locator('#zoom').click();await page.screenshot({path:'qa-015/portrait.png'});
await page.locator('#center').click();await page.screenshot({path:'qa-015/closeup.png'});await page.reload();await page.waitForFunction(()=>window.__GAL015?.ready,null,{timeout:60000});assert.equal((await snap()).state.installed.length,3);assert.equal(errors.length,0,errors.join('; '));console.log('Build 015 browser PASS',JSON.stringify(await snap()));
}finally{await browser?.close();server.close();}
