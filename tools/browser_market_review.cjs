const {chromium}=require('./webqa/node_modules/playwright');
const fs=require('fs');
(async()=>{
 const phase=process.argv[2]||'before';if(!['before','after','reference','optimized'].includes(phase))throw Error('Use before, after, reference or optimized');
 const reports=[];
 const layouts=process.argv.includes('--tablet')?[[768,1024,true]]:[[1280,720,false],[390,680,true],[844,390,true],[768,1024,true]];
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
   await page.evaluate(()=>window.fedupWindingCommand='market_review');await page.waitForTimeout(2000);
   const sampleCount=['reference','optimized'].includes(phase)?360:120;
   const samples=await page.evaluate(async count=>{const a=[];let last=performance.now();for(let i=0;i<count;i++){await new Promise(requestAnimationFrame);const now=performance.now();a.push(now-last);last=now;}return a;},sampleCount);
   const metrics=await page.evaluate(()=>window.fedupMarket);samples.sort((a,b)=>a-b);
   const report={width,height,touch,phase,frames:sampleCount,average_ms:samples.reduce((a,b)=>a+b,0)/sampleCount,p95_ms:samples[Math.ceil(sampleCount*.95)-1],metrics};reports.push(report);
   await page.screenshot({path:`docs/market-row-${phase}-${width}x${height}.png`});
   if(errors.length)throw Error(errors.join('\n'));console.log('MARKET REVIEW',JSON.stringify(report));
  }finally{await browser.close();}
 }
 fs.writeFileSync(`docs/market-row-${phase}.json`,JSON.stringify(reports,null,2));
})().catch(e=>{console.error(e);process.exit(1)});
