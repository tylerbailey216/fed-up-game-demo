const {chromium}=require('./webqa/node_modules/playwright');
const fs=require('fs');
(async()=>{
 const phase=process.argv[2]||'before';if(!['before','after'].includes(phase))throw Error('Use before or after');
 const reports=[];
 for(const [width,height,touch] of [[1280,720,false],[390,680,true],[844,390,true],[768,1024,true]]){
  const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:['--enable-webgl']});
  try{
   const page=await browser.newPage({viewport:{width,height},hasTouch:touch});const errors=[];
   page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call/.test(m.text()))errors.push(m.text());});page.on('pageerror',e=>errors.push(String(e)));
   await page.goto(`http://127.0.0.1:8767/?qa=winding&market=${phase}`);
   await page.waitForFunction(()=>window.fedupFleet?.garage&&window.fedupWinding,null,{timeout:120000});await page.locator('#loading').waitFor({state:'hidden'});
   const state=await page.evaluate(()=>({fleet:window.fedupFleet,world:window.fedupWinding}));const r=state.fleet.actions[1];
   const p={x:(r[0]+r[2]/2)*width/state.world.viewport[0],y:(r[1]+r[3]/2)*height/state.world.viewport[1]};
   if(touch)await page.touchscreen.tap(p.x,p.y);else await page.mouse.click(p.x,p.y);
   await page.evaluate(()=>window.fedupWindingCommand='market_review');await page.waitForTimeout(2000);
   const samples=await page.evaluate(async()=>{const a=[];let last=performance.now();for(let i=0;i<120;i++){await new Promise(requestAnimationFrame);const now=performance.now();a.push(now-last);last=now;}return a;});
   const metrics=await page.evaluate(()=>window.fedupMarket);samples.sort((a,b)=>a-b);
   const report={width,height,touch,phase,frames:120,average_ms:samples.reduce((a,b)=>a+b,0)/120,p95_ms:samples[113],metrics};reports.push(report);
   await page.screenshot({path:`docs/market-row-${phase}-${width}x${height}.png`});
   if(errors.length)throw Error(errors.join('\n'));console.log('MARKET REVIEW',JSON.stringify(report));
  }finally{await browser.close();}
 }
 fs.writeFileSync(`docs/market-row-${phase}.json`,JSON.stringify(reports,null,2));
})().catch(e=>{console.error(e);process.exit(1)});
