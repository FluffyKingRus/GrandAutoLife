const {chromium}=require('playwright');
(async()=>{
 const browser=await chromium.launch({headless:true,args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
 try{
  const page=await browser.newPage({viewport:{width:1152,height:648}}),errors=[],seen=new Set();
  page.on('pageerror',e=>errors.push(String(e)));
  page.on('console',m=>{if(m.type()==='error')errors.push(m.text()); for(const k of ['HUD_READY tabs=6','PLAYER_READY age=18 rubles=0 vossens=20','RAILWAY_READY cars=3','DISTRICTS_READY count=4','ISLAND_LV5_READY bays=3 parking=4 tire=1','MAINLAND_READY coast=1 exits=2','GAL_GARAGE_READY meshes=89','ORIGINAL_BUILDINGS_READY count=2','ORIGINAL_TRAFFIC_READY cars=12 types=6'])if(m.text().includes(k))seen.add(k);});
  const pack=page.waitForResponse(r=>r.url().endsWith('.pck')&&r.ok(),{timeout:90000});
  await page.goto('http://127.0.0.1:8765/index.html',{waitUntil:'domcontentloaded'});
  await pack;
  await page.waitForFunction(()=>{const c=document.querySelector('canvas'),s=document.querySelector('#status');return c&&c.width>0&&c.height>0&&(!s||getComputedStyle(s).display==='none'||s.hidden);},{timeout:90000});
  for(let i=0;i<120&&seen.size<9;i++)await page.waitForTimeout(500);
  if(seen.size!==9)throw Error('Missing startup markers: '+[...seen]);
  if(await page.locator('#gal-file').count())throw Error('Legacy ZIP picker present');
  await page.waitForTimeout(1000);
  if(errors.length)throw Error(errors.join('\n'));
  await page.screenshot({path:'browser-original-preview.png'});
  console.log('WEB_ORIGINAL_ASSETS_OK', [...seen]);
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exit(1);});
