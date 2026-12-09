const {chromium}=require('./webqa/node_modules/playwright');
const fs=require('fs');
(async()=>{
 const phase=process.argv[2]||'before';if(!['before','after','reference','optimized','desktop','parcel-before','parcel-after','parcel-frontage','parcel-close'].includes(phase))throw Error('Unknown review phase');
 const reports=[];
 const layouts=phase==='parcel-frontage'?[[1280,720,false],[390,680,true]]:process.argv.includes('--desktop')?[[1280,720,false],[1920,1080,false],[1920,800,false],[390,680,true]]:process.argv.includes('--tablet')?[[768,1024,true]]:[[1280,720,false],[390,680,true],[844,390,true],[768,1024,true]];
 for(const [width,height,touch] of layouts){
  const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:['--enable-webgl']});
  try{
   const page=await browser.newPage({viewport:{width,height},hasTouch:touch});const errors=[];
   page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call/.test(m.text()))errors.push(m.text());});page.on('pageerror',e=>errors.push(String(e)));
   const urlArg=process.argv.find(a=>a.startsWith('--url='));const base=urlArg?urlArg.slice(6):'http://127.0.0.1:8767/';
   await page.goto(`${base}?qa=winding&market=${phase}`);
   await page.waitForFunction(()=>window.fedupFleet?.garage&&window.fedupWinding,null,{timeout:120000});await page.locator('#loading').waitFor({state:'hidden'});
   const state=await page.evaluate(()=>({fleet:window.fedupFleet,world:window.fedupWinding}));const r=state.fleet.actions[1];
   const p={x:(r[0]+r[2]/2)*width/state.world.viewport[0],y:(r[1]+r[3]/2)*height/state.world.viewport[1]};
   if(touch)await page.touchscreen.tap(p.x,p.y);else await page.mouse.click(p.x,p.y);
   await page.evaluate(command=>window.fedupWindingCommand=command,phase==='parcel-frontage'?'parcel_frontage_review':phase.startsWith('parcel-')?'parcel_review':'market_review');await page.waitForTimeout(2000);
   const sampleCount=['reference','optimized'].includes(phase)?360:120;
   const samples=await page.evaluate(async count=>{const a=[];let last=performance.now();for(let i=0;i<count;i++){await new Promise(requestAnimationFrame);const now=performance.now();a.push(now-last);last=now;}return a;},sampleCount);
   const metrics=await page.evaluate(()=>window.fedupMarket);samples.sort((a,b)=>a-b);
   const report={width,height,touch,phase,frames:sampleCount,average_ms:samples.reduce((a,b)=>a+b,0)/sampleCount,p95_ms:samples[Math.ceil(sampleCount*.95)-1],metrics};reports.push(report);
   await page.screenshot({path:`docs/market-row-${phase}-${width}x${height}.png`});
   if(phase==='desktop'&&!touch){
    const clickControl=async key=>{const box=await page.evaluate(k=>window.fedupMarket.delivery_ui[k],key);if(!box)throw Error('Missing visible desktop control: '+key);const viewport=await page.evaluate(()=>window.fedupWinding.viewport);await page.mouse.click((box[0]+box[2]/2)*width/viewport[0],(box[1]+box[3]/2)*height/viewport[1]);};
    await clickControl('view');await page.waitForFunction(()=>window.fedupMarket.view_preset===1);await clickControl('view');await page.waitForFunction(()=>window.fedupMarket.view_preset===0);
    await page.locator('#canvas').focus();await page.keyboard.press('m');await page.waitForFunction(()=>window.fedupMarket.map_expanded);await page.waitForTimeout(200);await page.screenshot({path:`docs/market-row-desktop-map-${width}x${height}.png`});await page.keyboard.press('m');await page.waitForFunction(()=>!window.fedupMarket.map_expanded);
    await clickControl('gps');await page.waitForFunction(()=>window.fedupMarket.map_expanded);await clickControl('gps');await page.waitForFunction(()=>!window.fedupMarket.map_expanded);
    await page.evaluate(()=>window.fedupWindingCommand='market_review_foot');await page.waitForFunction(()=>window.fedupMarket.on_foot);await page.waitForTimeout(500);await page.screenshot({path:`docs/market-row-desktop-foot-${width}x${height}.png`});
    if(width===1280){await page.keyboard.press('f');await page.waitForFunction(()=>window.fedupMarket.delivery_ui.aiming);await page.waitForTimeout(300);await page.screenshot({path:'docs/market-row-desktop-aim-1280x720.png'});await page.keyboard.press('Escape');await page.waitForFunction(()=>!window.fedupMarket.delivery_ui.aiming);}
    await clickControl('aim');await page.waitForFunction(()=>window.fedupMarket.delivery_ui.aiming);await clickControl('cancel');await page.waitForFunction(()=>!window.fedupMarket.delivery_ui.aiming);
    await page.keyboard.press('x');await page.waitForFunction(()=>!window.fedupMarket.on_foot);
    await page.evaluate(()=>window.fedupWindingCommand='desktop_recovery');await page.waitForTimeout(300);await page.screenshot({path:`docs/market-row-desktop-recovery-${width}x${height}.png`});
   }
   if(errors.length)throw Error(errors.join('\n'));console.log('MARKET REVIEW',JSON.stringify(report));
  }finally{await browser.close();}
 }
 fs.writeFileSync(`docs/market-row-${phase}.json`,JSON.stringify(reports,null,2));
})().catch(e=>{console.error(e);process.exit(1)});
