const {chromium} = require('playwright');
(async () => {
  const browser = await chromium.launch({headless:true,args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  try {
    const page=await browser.newPage({viewport:{width:1152,height:648}});
    const errors=[];
    let garageReady=false, trafficReady=false, referenceReady=false;
    page.on('pageerror', e=>errors.push(String(e)));
    page.on('console', m=>{ if(m.type()==='error') errors.push(m.text()); if(m.text().includes('GAL_GARAGE_READY meshes=89')) garageReady=true; if(m.text().includes('TRAFFIC_READY cars=12 routes=2 local_bodies=0')) trafficReady=true; if(m.text().includes('BROWSER_REFERENCE_READY static=21 cars=12')) referenceReady=true; });
    const pack=page.waitForResponse(r=>r.url().endsWith('.pck')&&r.ok(),{timeout:90000});
    await page.goto('http://127.0.0.1:8765/index.html',{waitUntil:'domcontentloaded'});
    await pack;
    await page.waitForFunction(()=>{const c=document.querySelector('canvas'),s=document.querySelector('#status');return c&&c.width>0&&c.height>0&&(!s||getComputedStyle(s).display==='none'||s.hidden);},{timeout:90000});
    for(let i=0;i<60&&!(garageReady&&trafficReady);i++) await page.waitForTimeout(500);
    if(!garageReady) throw Error('Garage scene startup marker missing');
    if(!trafficReady) throw Error('Traffic startup marker missing');
    if(errors.length) throw Error(errors.join('\n'));
    console.log('WEB_SMOKE_OK');
    await page.locator('#gal-file').setInputFiles('GAL_local_mesh_trial.zip');
    for(let i=0;i<120&&!referenceReady;i++) await page.waitForTimeout(500);
    if(!referenceReady) throw Error('Local ZIP import failed: '+await page.locator('#gal-status').innerText());
    if(errors.length) throw Error(errors.join('\n'));
    await page.waitForTimeout(700);
    await page.screenshot({path:'browser-reference-preview.png'});
    console.log('WEB_REFERENCE_OK');
  } finally {await browser.close();}
})().catch(e=>{console.error(e);process.exit(1);});
