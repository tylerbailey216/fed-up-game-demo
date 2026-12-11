const {chromium}=require('./webqa/node_modules/playwright');
const fs=require('fs');
(async()=>{
 const results=[];
 for(const [width,height,touch] of [[390,680,true],[844,390,true],[768,1024,true],[1280,720,false]]){
  const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:['--enable-webgl']});
  try{
   const page=await browser.newPage({viewport:{width,height},hasTouch:touch});const errors=[];
   page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call/.test(m.text()))errors.push(m.text());});page.on('pageerror',e=>errors.push(String(e)));
   await page.goto((process.argv[2]||'http://127.0.0.1:8767/')+'?qa=career');
   await page.waitForFunction(()=>window.fedupFleet?.garage&&window.fedupCareer,null,{timeout:120000});await page.locator('#loading').waitFor({state:'hidden'});
   const state=()=>page.evaluate(()=>window.fedupCareer);
   const tap=async xy=>{const s=await state();const p=[xy[0]*width/s.viewport[0],xy[1]*height/s.viewport[1]];if(touch)await page.touchscreen.tap(...p);else await page.mouse.click(...p);await page.waitForTimeout(600);};
   const cmd=async c=>{await page.evaluate(v=>window.fedupCareerCommand=v,c);await page.waitForTimeout(600);};
   const fleet=await page.evaluate(()=>window.fedupFleet);const drive=fleet.actions[1];await tap([drive[0]+drive[2]/2,drive[1]+drive[3]/2]);
   await cmd('terminate');await page.waitForFunction(()=>window.fedupCareer.active&&window.fedupCareer.on_foot);await page.waitForTimeout(600);
   let s=await state();const deliveries=s.deliveries;if(touch&&!s.touch)throw Error('On-foot touch controls missing');
   await cmd('approach');
   s=await state();if(s.prompt!==''||s.action_hint?.button!=='exit')throw Error('Nearby dumpster does not advertise manual inspection');
   await page.screenshot({path:`docs/career-action-${width}x${height}.png`});
   if(touch)await tap(s.inspect);else await page.keyboard.press('x');
   await page.waitForFunction(()=>window.fedupCareer.prompt==='uniform');await page.waitForTimeout(600);s=await state();
   if(s.panel[1]<0||s.panel[1]+s.panel[3]>s.viewport[1]+2)throw Error('Uniform panel cropped');
   await page.screenshot({path:`docs/career-uniform-${width}x${height}.png`});await tap(s.primary);
   await page.waitForFunction(()=>window.fedupCareer.prompt==='egg'&&window.fedupCareer.outfit==='civilian');await page.waitForTimeout(600);s=await state();
   await page.screenshot({path:`docs/career-egg-${width}x${height}.png`});await tap(s.secondary);
   await page.waitForFunction(()=>window.fedupCareer.prompt==='');s=await state();if(s.egg!=='dumpster'||s.uniform!=='dumpster')throw Error('Leave choice lost objects');
   await page.keyboard.down('d');await page.waitForTimeout(700);await page.screenshot({path:`docs/career-civilian-${width}x${height}.png`});await page.keyboard.up('d');
   await cmd('approach');if(touch)await tap((await state()).inspect);else await page.keyboard.press('x');
   await page.waitForFunction(()=>window.fedupCareer.prompt==='egg');await page.waitForTimeout(600);await tap((await state()).primary);
   s=await state();if(s.egg!=='inventory'||s.uniform!=='dumpster'||!s.on_foot||s.deliveries!==deliveries)throw Error('Incorrect pickup or duplicate credit');
   await cmd('shop');await tap((await state()).action_badge);
   await page.waitForFunction(()=>window.fedupCareer.prompt==='civilian_job');await page.waitForTimeout(600);
   s=await state();if(s.panel[1]<0||s.panel[1]+s.panel[3]>s.viewport[1]+2)throw Error('Independent job panel cropped');
   await page.screenshot({path:`docs/career-job-${width}x${height}.png`});await tap(s.primary);
   await page.waitForFunction(()=>window.fedupCareer.contract==='accepted'&&window.fedupCareer.prompt==='');
   s=await state();if(s.guidance_target[0]!==10||s.guidance_target[1]!==44||!s.objective.includes('WALK OVER'))throw Error('Job guidance points at wrong destination');
   if((await page.evaluate(()=>window.fedupGuidance.objective.text))!=='COLLECT THE MARKET PARCEL')throw Error('Market task is not concise');
   await page.screenshot({path:`docs/career-guidance-${width}x${height}.png`});
   await cmd('parcel');await page.waitForFunction(()=>window.fedupCareer.contract==='carrying');
   await cmd('shop');if(touch)await tap((await state()).inspect);else await page.keyboard.press('x');
   await page.waitForFunction(()=>window.fedupCareer.prompt==='civilian_job');await page.waitForTimeout(600);await tap((await state()).primary);
   await page.waitForFunction(()=>window.fedupCareer.contract==='completed'&&window.fedupCareer.money===25);
   await page.waitForFunction(()=>window.fedupGuidance.feedback==='PAYMENT RECEIVED / +$25');
   if((await state()).deliveries!==deliveries)throw Error('Independent work credited company delivery');
   await cmd('inventory');await page.waitForFunction(()=>window.fedupCareer.prompt==='orb_inventory');await page.waitForTimeout(600);
   s=await state();if(s.panel[1]<0||s.panel[1]+s.panel[3]>s.viewport[1]+2)throw Error('Orb inventory panel cropped');
   await page.screenshot({path:`docs/orb-inventory-${width}x${height}.png`});await tap(s.primary);
   await page.waitForFunction(()=>window.fedupCareer.orb_equipped);await tap((await state()).dismiss);await page.waitForFunction(()=>window.fedupCareer.prompt==='');
   await cmd('source');if(touch)await tap((await state()).inspect);else await page.keyboard.press('x');
   await page.waitForFunction(()=>window.fedupCareer.prompt==='source');await page.waitForTimeout(600);
   await page.screenshot({path:`docs/orb-return-${width}x${height}.png`});await tap((await state()).primary);
   await page.waitForFunction(()=>window.fedupCareer.egg==='source'&&!window.fedupCareer.orb_equipped);
   if(errors.length)throw Error(errors.join('\n'));results.push({width,height,touch,passed:true});console.log(`PASS CAREER ${width}x${height}`);
  }catch(e){for(const p of browser.contexts().flatMap(c=>c.pages())){console.log(await p.evaluate(()=>window.fedupCareer));await p.screenshot({path:`docs/career-error-${width}x${height}.png`});}throw e;}finally{await browser.close();}
 }
 fs.writeFileSync('docs/career-browser-smoke.json',JSON.stringify(results,null,2));
})().catch(e=>{console.error(e);process.exit(1)});
