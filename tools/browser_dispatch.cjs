const {chromium}=require('./webqa/node_modules/playwright');
const fs=require('fs');
(async()=>{
 const results=[];
 for(const [width,height,touch] of [[390,680,true],[844,390,true],[768,1024,true],[1280,720,false]]){
  const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:['--enable-webgl']});
  try{
   const page=await browser.newPage({viewport:{width,height},hasTouch:touch});const errors=[];
   page.on('pageerror',e=>errors.push(String(e)));page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call/.test(m.text()))errors.push(m.text());});
   await page.goto((process.argv[2]||'http://127.0.0.1:8767/')+'?qa=dispatch');
   await page.waitForFunction(()=>window.fedupFleet?.garage,null,{timeout:120000});await page.locator('#loading').waitFor({state:'hidden'});
   const state=()=>page.evaluate(()=>window.fedupIncident);
   const tap=async p=>{const s=await page.evaluate(()=>window.fedupFleet);const xy=[p[0]*width/s.viewport[0],p[1]*height/s.viewport[1]];if(touch)await page.touchscreen.tap(...xy);else await page.mouse.click(...xy);await page.waitForTimeout(400);};
   let fleet=await page.evaluate(()=>window.fedupFleet);const drive=fleet.actions[1];await tap([drive[0]+drive[2]/2,drive[1]+drive[3]/2]);
   await page.waitForFunction(()=>window.fedupIncident?.state==='delivery');
   const command=async c=>{await page.evaluate(v=>window.fedupIncidentCommand=v,c);await page.waitForTimeout(300);};
   await command('quiet');await command('finish_delivery');await page.waitForFunction(()=>window.fedupIncident.state==='call');await page.waitForTimeout(500);
   let s=await state();const before=s.deliveries;
   if(s.panel[0]<0||s.panel[1]<0||s.panel[0]+s.panel[2]>s.viewport[0]+2||s.panel[1]+s.panel[3]>s.viewport[1]+2)throw Error('Cropped dispatch panel');
   await page.screenshot({path:`docs/dispatch-call-${width}x${height}.png`});await tap(s.ignore);
   await page.waitForFunction(()=>window.fedupIncident.state==='assignment');s=await state();
   if(s.ignores!==1||s.attempt!==1||s.people!==20||s.cars!==12||s.deliveries!==before||!s.active)throw Error('Incorrect ignored assignment');
   await page.screenshot({path:`docs/dispatch-assignment-${width}x${height}.png`});
   await command('fail_review');await command('finish_delivery');await page.waitForFunction(()=>window.fedupIncident.state==='assignment_failed');
   s=await state();if(s.deliveries!==before)throw Error('Failed review awarded credit');
   await page.screenshot({path:`docs/dispatch-retry-${width}x${height}.png`});await tap(s.next);
   await page.waitForFunction(()=>window.fedupIncident.state==='assignment');
   s=await state();if(s.attempt!==2||s.ignores!==1)throw Error('Retry consumed ignore');
   await command('quiet');await command('finish_delivery');await page.waitForFunction(()=>window.fedupIncident.state==='call');
   await page.waitForTimeout(600);
   s=await state();if(s.deliveries!==before+1||s.ignores!==1)throw Error('Assignment receipt count');
   for(const stage of [2,3]){
    await tap(s.ignore);await page.waitForFunction(()=>window.fedupIncident.state==='assignment');s=await state();
    if(s.ignores!==stage||s.people!==16+stage*4||s.cars!==10+stage*2)throw Error('Escalation population/count');
    await command('quiet');await command('finish_delivery');
    await page.waitForFunction(expected=>window.fedupIncident.state===expected,stage===3?'disciplinary':'call');await page.waitForTimeout(600);s=await state();
    if(s.deliveries!==before+stage)throw Error('Escalation duplicate/missing credit');
    await page.screenshot({path:`docs/dispatch-stage-${stage}-${width}x${height}.png`});
    if(s.panel[1]<0||s.panel[1]+s.panel[3]>s.viewport[1]+2)throw Error('Escalation panel cropped');
   }
   await tap(s.skip);await page.waitForTimeout(400);s=await state();
   if(s.state!=='disciplinary'||s.ignores!==3)throw Error('Final review was bypassed');
   await tap(s.next);await page.waitForFunction(()=>window.fedupIncident.state==='report');
   if(errors.length)throw Error(errors.join('\n'));results.push({width,height,touch,passed:true});console.log(`PASS DISPATCH ${width}x${height}`);
  }catch(error){for(const p of browser.contexts().flatMap(c=>c.pages())){console.log(await p.evaluate(()=>({s:window.fedupIncident,f:window.fedupFleet?.driving})));await p.screenshot({path:`docs/dispatch-error-${width}x${height}.png`});}throw error;}finally{await browser.close();}
 }
 fs.writeFileSync('docs/dispatch-browser-smoke.json',JSON.stringify(results,null,2));
})().catch(e=>{console.error(e);process.exit(1)});
