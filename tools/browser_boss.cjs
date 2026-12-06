const {chromium}=require('./webqa/node_modules/playwright');
const fs=require('fs');
(async()=>{
 const results=[];
 for(const [width,height,touch] of [[390,680,true],[844,390,true],[768,1024,true],[1280,720,false]]){
  const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:['--enable-webgl']});
  try{
   const page=await browser.newPage({viewport:{width,height},hasTouch:touch});const errors=[];
   page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call/.test(m.text()))errors.push(m.text());});page.on('pageerror',e=>errors.push(String(e)));
   await page.goto((process.argv[2]||'http://127.0.0.1:8767/')+'?qa=boss');
   await page.waitForFunction(()=>window.fedupFleet?.garage&&window.fedupBoss,null,{timeout:120000});await page.locator('#loading').waitFor({state:'hidden'});
   const state=()=>page.evaluate(()=>window.fedupBoss);
   const tap=async xy=>{const s=await state();const p=[xy[0]*width/s.viewport[0],xy[1]*height/s.viewport[1]];if(touch)await page.touchscreen.tap(...p);else await page.mouse.click(...p);await page.waitForTimeout(350);};
   const fleet=await page.evaluate(()=>window.fedupFleet);const drive=fleet.actions[1];await tap([drive[0]+drive[2]/2,drive[1]+drive[3]/2]);
   await page.evaluate(()=>window.fedupBossCommand='reveal');await page.waitForTimeout(700);
   await tap(await page.evaluate(()=>window.fedupBossGrowth));await page.waitForFunction(()=>window.fedupBoss.active&&!window.fedupBoss.growing);
   await page.waitForTimeout(500);let s=await state();const deliveries=s.deliveries;
   if(s.panel[1]<0||s.panel[1]+s.panel[3]>s.viewport[1]+2)throw Error('Encounter panel cropped');
   if(s.reticle[0]<0||s.reticle[0]>s.viewport[0]||s.reticle[1]<0||s.reticle[1]>s.panel[1])throw Error('Gem target obscured or outside scene');
   await page.screenshot({path:`docs/boss-start-${width}x${height}.png`});
   for(let hits=1;hits<=3;hits++){
    await tap((await state()).reticle);
    await page.waitForFunction(n=>window.fedupBoss.hits===n,hits,{timeout:10000});
   }
   s=await state();if(s.prestige!==1||s.deliveries!==deliveries)throw Error('Prestige or delivery accounting changed');
   await page.screenshot({path:`docs/boss-contained-${width}x${height}.png`});await tap(s.leave);
   await page.waitForFunction(()=>!window.fedupBoss.active&&window.fedupIncident.state==='report');
   if(errors.length)throw Error(errors.join('\n'));results.push({width,height,touch,passed:true});console.log(`PASS BOSS ${width}x${height}`);
  }finally{await browser.close();}
 }
 fs.writeFileSync('docs/boss-browser-smoke.json',JSON.stringify(results,null,2));
})().catch(e=>{console.error(e);process.exit(1)});
