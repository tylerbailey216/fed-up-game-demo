const {chromium}=require('./webqa/node_modules/playwright');
const fs=require('fs');
(async()=>{const results=[];
 for(const [width,height,touch] of [[390,680,true],[844,390,true],[768,1024,true],[1280,720,false]].filter(([w])=>!process.argv.includes('--phone-only')||w===390)){
  const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:['--enable-webgl']});
  try{
   const page=await browser.newPage({viewport:{width,height},hasTouch:touch});const errors=[];
   page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call/.test(m.text())){errors.push(m.text());console.log(m.text())}});page.on('pageerror',e=>errors.push(String(e)));
   await page.goto((process.argv.find(v=>v.startsWith('http'))||'http://127.0.0.1:8767/')+'?qa=seasonal');
   await page.waitForFunction(()=>window.fedupFleet&&window.fedupSeasonal,null,{timeout:120000});await page.locator('#loading').waitFor({state:'hidden'});
   const state=()=>page.evaluate(()=>window.fedupSeasonal);
   const tap=async xy=>{const q=await state();let p=[xy[0]*width/q.viewport[0],xy[1]*height/q.viewport[1]];if(touch)await page.touchscreen.tap(...p);else await page.mouse.click(...p);await page.waitForTimeout(650)};
   const cmd=async v=>{await page.evaluate(c=>window.fedupSeasonalCommand=c,v);await page.waitForTimeout(1500)};
   const inspect=async()=>{if(touch)await tap(await page.evaluate(badge=>badge?window.fedupCareer.action_badge:window.fedupCareer.inspect,process.argv.includes('--badge')));else await page.keyboard.press('x');await page.waitForTimeout(600)};
   const fit=q=>{if(q[1]<0||q[1]+q[3]>(stateViewport||height)+2)throw Error('Cropped panel '+q)};let stateViewport=(await state()).viewport[1];
   const fleet=await page.evaluate(()=>window.fedupFleet);if(fleet.garage)throw Error('Career opening still shows garage');
   await page.screenshot({path:`.cache/first-minutes-menu-${width}x${height}.png`});
   const start=fleet.buttons.find(b=>b.text==='START ASSIGNED VAN ROUTE');if(!start)throw Error('Missing assigned van start');const r=start.rect;await tap([r[0]+r[2]/2,r[1]+r[3]/2]);
   await cmd('offer');await inspect();await page.waitForFunction(()=>window.fedupSeasonal.prompt==='offer');fit((await state()).panel);
   await page.screenshot({path:`docs/turkey-trail-offer-${width}x${height}.png`});await tap((await state()).primary);
   await page.waitForFunction(()=>window.fedupSeasonal.borrowed&&window.fedupSeasonal.vehicle==='turkey'&&!window.fedupSeasonal.on_foot,null,{timeout:120000});await page.waitForTimeout(900);
   let guidance=await page.evaluate(()=>window.fedupGuidance);
   if(guidance.objective.text!=='DELIVER THE HARVEST'||!guidance.objective.detail.endsWith(' m'))throw Error('Unclear harvest task or missing distance');
   await page.screenshot({path:`docs/turkey-trail-ride-${width}x${height}.png`});
   await cmd('market');await inspect();await page.waitForFunction(()=>window.fedupSeasonal.prompt==='delivery');fit((await state()).panel);await tap((await state()).primary);
   await page.waitForFunction(()=>window.fedupSeasonal.completed&&window.fedupSeasonal.orbs===2&&window.fedupSeasonal.receipts===1);
   await page.waitForFunction(()=>window.fedupGuidance.feedback==='DELIVERED / +1 POWER ORB');

   const remount=await page.evaluate(()=>window.fedupGuidance.objective.text);
   if(!['RETURN TO YOUR TURKEY','ENTER YOUR TURKEY'].includes(remount))throw Error('Reward replaced the return/remount objective');
   if(remount==='RETURN TO YOUR TURKEY'){
    let cdp;
    if(touch){const q=await state();const x=q.stick[0]*width/q.viewport[0],y=q.stick[1]*height/q.viewport[1];cdp=await page.context().newCDPSession(page);await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x,y,id:0}]});await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{x,y:y-60*width/720,id:0}]});}
    else await page.keyboard.down('w');
    await page.waitForFunction(()=>window.fedupGuidance.objective.text==='ENTER YOUR TURKEY',null,{timeout:10000});
    if(touch)await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});else await page.keyboard.up('w');
   }
   await page.waitForFunction(()=>window.fedupSeasonal.vehicle_action==='ENTER TURKEY');
   await page.screenshot({path:`.cache/first-minutes-farm-remount-${width}x${height}.png`});
   await inspect();await page.waitForFunction(()=>!window.fedupSeasonal.on_foot);

   await page.waitForTimeout(3300);if((await page.evaluate(()=>window.fedupGuidance.feedback))!=='')throw Error('Feedback failed to expire');
   await cmd('duplicate');if((await state()).orbs!==2)throw Error('Duplicate reward');
   await cmd('inventory');await page.waitForFunction(()=>window.fedupSeasonal.inventory_prompt==='orb_inventory');fit((await state()).inventory_panel);
   await page.screenshot({path:`docs/turkey-trail-inventory-${width}x${height}.png`});await tap((await state()).inventory.cards[0]);await tap((await state()).inventory.primary);await tap((await state()).inventory.dismiss);
   await cmd('return');await inspect();await page.waitForFunction(()=>window.fedupSeasonal.prompt==='return');await tap((await state()).primary);
   await page.waitForFunction(()=>!window.fedupSeasonal.borrowed&&window.fedupSeasonal.completed&&window.fedupSeasonal.on_foot,null,{timeout:120000});
   // Card zero equips the original orb. Its story signal takes priority over the optional desk.
   await page.waitForFunction(()=>window.fedupGuidance?.objective?.text==='FOLLOW THE VIOLET SIGNAL' &&
     window.fedupGuidance?.action?.text==='JOB SUMMARY',null,{timeout:15000});
   if((await state()).orbs!==2||errors.length)throw Error(errors.join('\n')||'Reward lost on return');results.push({width,height,touch,passed:true});console.log(`PASS SEASONAL ${width}x${height}`);
  }catch(e){for(const p of browser.contexts().flatMap(c=>c.pages())){console.log(await p.evaluate(()=>window.fedupSeasonal));await p.screenshot({path:'.cache/farm-browser-error.png'})}throw e}finally{await browser.close()}
 }
 fs.writeFileSync('docs/seasonal-browser-smoke.json',JSON.stringify(results,null,2));
})().catch(e=>{console.error(e);process.exit(1)});
