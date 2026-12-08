const {chromium} = require('playwright');
(async () => {
  const browser = await chromium.launch({headless:true,args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  try {
    const page=await browser.newPage({viewport:{width:1152,height:648}});
    const errors=[];
    page.on('pageerror', e=>errors.push(String(e)));
    page.on('console', m=>{ if(m.type()==='error') errors.push(m.text()); });
    const pack=page.waitForResponse(r=>r.url().endsWith('.pck')&&r.ok(),{timeout:90000});
    await page.goto('http://127.0.0.1:8765/index.html',{waitUntil:'domcontentloaded'});
    await pack;
    await page.waitForFunction(()=>{const c=document.querySelector('canvas'),s=document.querySelector('#status');return c&&c.width>0&&c.height>0&&(!s||getComputedStyle(s).display==='none'||s.hidden);},{timeout:90000});
    await page.waitForTimeout(3000);
    if(errors.length) throw Error(errors.join('\n'));
    console.log('WEB_SMOKE_OK');
  } finally {await browser.close();}
})().catch(e=>{console.error(e);process.exit(1);});
