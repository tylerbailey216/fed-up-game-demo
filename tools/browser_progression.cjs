const {chromium}=require('./webqa/node_modules/playwright');
const fs=require('fs');
(async()=>{
 const results=[];
 for(const [width,height,touch] of [[390,844,true],[844,390,true],[768,1024,true],[1280,720,false]]){
  const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:['--enable-webgl']});
  try{
   const page=await browser.newPage({viewport:{width,height},hasTouch:touch});const errors=[];
   page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call/.test(m.text()))errors.push(m.text());});
   await page.goto((process.argv[2]||'http://127.0.0.1:8767/')+'?qa=progression');
   await page.waitForFunction(()=>window.fedupFleet?.garage,{timeout:120000});await page.locator('#loading').waitFor({state:'hidden'});
   const state=()=>page.evaluate(()=>window.fedupFleet);
   const cmd=async c=>{await page.evaluate(v=>window.fedupFleetCommand=v,c);await page.waitForTimeout(500);};
   const tap=async xy=>{const s=await state();const x=xy[0]*width/s.viewport[0],y=xy[1]*height/s.viewport[1];if(x<0||x>width||y<0||y>height)throw Error('Clipped action '+x+','+y);if(touch)await page.touchscreen.tap(x,y);else await page.mouse.click(x,y);await page.waitForTimeout(400);};
   if((await state()).access!=='undiscovered')throw Error('Fresh career state');
   await cmd('discover');await page.waitForFunction(()=>window.fedupFleet.access==='discovered');
   let s=await state();if(!s.disabled||s.owned)throw Error('Count granted semi ownership');
   for(const key of ['contract_button_rect','trial_button_rect']){const r=s[key];if(r[1]+r[3]>s.viewport[1]||r[3]*height/s.viewport[1]<43)throw Error('Contract action bounds');}
   await page.screenshot({path:`docs/progression-discovered-${width}x${height}.png`});
   await tap(s.trial_button);await page.waitForFunction(()=>window.fedupFleet.vehicle==='semi'&&window.fedupFleet.driving&&window.fedupFleet.trial==='freight_orientation',{timeout:30000});
   if((await state()).owned)throw Error('Trial granted ownership');
   await page.waitForTimeout(1000);await cmd('complete');
   await page.waitForFunction(()=>window.fedupFleet.trial===''&&!window.fedupFleet.owned);
   await cmd('garage');await page.waitForFunction(()=>window.fedupFleet.garage);
   s=await state();await tap([s.cards[1].x,s.cards[1].y]);
   if((await state()).owned||!(await state()).disabled)throw Error('Trial escaped into garage ownership');
   await tap((await state()).contract_button);await page.waitForFunction(()=>window.fedupFleet.contract==='heavy_freight'&&window.fedupFleet.driving&&window.fedupFleet.vehicle==='truck',null,{timeout:30000});
   await page.waitForFunction(()=>window.fedupPackage,{timeout:30000});
   if(errors.length)throw Error(errors.join('\n'));
   results.push({width,height,touch,passed:true});console.log('PASS PROGRESSION',width,height);
  }finally{await browser.close();}
 }
 fs.writeFileSync('docs/progression-browser-smoke.json',JSON.stringify(results,null,2));
})().catch(e=>{console.error(e);process.exit(1);});
