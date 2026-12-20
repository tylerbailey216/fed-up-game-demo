const {chromium}=require(process.env.FEDUP_PLAYWRIGHT||'./webqa/node_modules/playwright');
const fs=require('fs');
(async()=>{const results=[];
for(const [width,height,touch] of [[390,680,true],[844,390,true],[768,1024,true],[1280,720,false]].filter(([w,h])=>!process.argv.some(a=>a.startsWith("--layout="))||process.argv.includes(`--layout=${w}x${h}`))){
const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:['--enable-webgl']});
try{const page=await browser.newPage({viewport:{width,height},hasTouch:touch});let errors=[];page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call/.test(m.text()))errors.push(m.text())});page.on('pageerror',e=>errors.push(String(e)));
if(!touch)await page.addInitScript(()=>{window.reviewPad=null;Object.defineProperty(navigator,'getGamepads',{value:()=>window.reviewPad?[window.reviewPad]:[]})});
await page.goto('http://127.0.0.1:8767/?qa=seasonal');await page.waitForFunction(()=>window.fedupFleet&&window.fedupSeasonal,null,{timeout:120000});await page.locator('#loading').waitFor({state:'hidden'});
const state=()=>page.evaluate(()=>window.fedupSeasonal);
const tap=async xy=>{let s=await state();let p=[xy[0]*width/s.viewport[0],xy[1]*height/s.viewport[1]];if(touch)await page.touchscreen.tap(...p);else await page.mouse.click(...p);await page.waitForTimeout(350)};
let f=await page.evaluate(()=>window.fedupFleet);let start=f.buttons.find(b=>b.text==='START ASSIGNED VAN ROUTE').rect;await tap([start[0]+start[2]/2,start[1]+start[3]/2]);
if(touch)await tap((await state()).inventory.access);else await page.keyboard.press('i');
await page.waitForFunction(()=>window.fedupSeasonal.inventory_prompt==='orb_inventory');await page.waitForTimeout(500);
await page.screenshot({path:`docs/inventory-empty-${width}x${height}.png`});
if(touch)await tap((await state()).inventory.dismiss);else await page.keyboard.press('i');
await page.waitForFunction(()=>window.fedupSeasonal.inventory_prompt==='');
await page.evaluate(()=>window.fedupSeasonalCommand='inventory_review');await page.waitForFunction(()=>window.fedupSeasonal.inventory.cards.length===2);await page.waitForTimeout(500);
let s=await state();const fit=()=>{let r=s.inventory_panel;if(r[0]<0||r[1]<0||r[0]+r[2]>s.viewport[0]+2||r[1]+r[3]>s.viewport[1]+2)throw Error('Cropped inventory '+r)};fit();
await page.screenshot({path:`docs/inventory-v1-${width}x${height}.png`});
if(process.argv.includes('--capture-only')){await tap(s.inventory.secondary);await page.screenshot({path:`docs/inventory-confirm-${width}x${height}.png`});console.log(`CAPTURE INVENTORY ${width}x${height}`);continue;}
if(!touch){
 const key=async code=>{await page.keyboard.press(code);await page.waitForTimeout(350)};
 await key('Enter');
 if(!(await state()).inventory.equipped)throw Error('Desktop Enter failed to equip');
 await key('Enter');
 if((await state()).inventory.equipped)throw Error('Desktop Enter failed to store');
 await key('ArrowRight');await key('Enter');
 if(!(await state()).inventory.confirming)throw Error('Desktop forfeit focus failed');
 await key('Escape');
 if((await state()).inventory.confirming||(await state()).orbs!==2)throw Error('Desktop cancel failed');
 const initial=(await state()).inventory.selected;
 await key('ArrowUp');await key('ArrowRight');await key('Enter');
 if((await state()).inventory.selected===initial)throw Error('Desktop card navigation failed');
 if(initial.includes('harvest')){await key('ArrowLeft');await key('Enter')}
 await key('ArrowDown');await key('Enter');
 s=await state();
}else{await tap(s.inventory.cards[1]);await tap((await state()).inventory.primary);s=await state();}let bonus=s.inventory.equipped;if(!bonus.includes('harvest'))throw Error('Bonus not equipped');
await tap(s.inventory.cards[0]);s=await state();if(s.inventory.equipped!==bonus)throw Error('Browsing changed effects');
const before=await page.evaluate(()=>[window.fedupCareer.position,window.fedupSeasonal.inventory.vehicle_position]);await page.keyboard.down('w');await page.keyboard.down('Space');await page.waitForTimeout(600);await page.keyboard.up('w');await page.keyboard.up('Space');if(JSON.stringify(before)!==JSON.stringify(await page.evaluate(()=>[window.fedupCareer.position,window.fedupSeasonal.inventory.vehicle_position])))throw Error('Inventory drove worker');
await tap(s.inventory.secondary);s=await state();if(!s.inventory.confirming||s.orbs!==2)throw Error('Missing confirmation');fit();await page.screenshot({path:`docs/inventory-confirm-${width}x${height}.png`});
await tap(s.inventory.primary);s=await state();if(s.inventory.confirming||s.orbs!==2)throw Error('Cancel failed');
await tap(s.inventory.cards[1]);await tap((await state()).inventory.primary);if((await state()).inventory.equipped!=='')throw Error('Store failed');
await tap((await state()).inventory.secondary);await tap((await state()).inventory.secondary);s=await state();if(s.orbs!==1)throw Error('Confirmed forfeit failed');
if(!touch){
 await page.evaluate(()=>{window.reviewPad={id:'Standard review pad',index:0,connected:true,mapping:'standard',axes:[0,0,0,0],buttons:Array.from({length:17},()=>({pressed:false,touched:false,value:0}))};Object.defineProperty(window.reviewPad,'timestamp',{get:()=>performance.now()});const e=new Event('gamepadconnected');e.gamepad=window.reviewPad;window.dispatchEvent(e)});
 await page.waitForFunction(()=>window.fedupRuntime.controllers>0);
 const press=async index=>{
   for(const down of [true,false]){
     await page.evaluate(([i,on])=>window.reviewPad.buttons[i]={pressed:on,touched:on,value:Number(on)},[index,down]);
     await page.waitForTimeout(350);
   }
 };
 await press(0);
 if(!(await state()).inventory.equipped)throw Error('Pad equip failed');
 await press(0);
 if((await state()).inventory.equipped)throw Error('Pad store failed');
 await press(15);await press(0);
 if(!(await state()).inventory.confirming)throw Error('Pad navigation failed');
 await press(1);
 if((await state()).inventory.confirming||(await state()).orbs!==1)throw Error('Pad cancel failed');
}
await page.evaluate(()=>window.fedupSeasonalCommand='duplicate');await page.waitForTimeout(300);if((await state()).orbs!==1)throw Error('Duplicate reward after forfeit');
await tap((await state()).inventory.secondary);await tap((await state()).inventory.secondary);if((await state()).orbs!==0)throw Error('Empty inventory failed');
if(touch)await tap((await state()).inventory.dismiss);else await page.keyboard.press('Escape');await page.waitForFunction(()=>window.fedupSeasonal.inventory_prompt==='');
if(errors.length)throw Error(errors.join('\n'));results.push({width,height,touch,passed:true});console.log(`PASS INVENTORY ${width}x${height}`);
}catch(e){console.log(await pageDebug(browser));throw e}finally{await browser.close()}
}
if(!process.argv.includes('--capture-only'))fs.writeFileSync('docs/inventory-browser-smoke.json',JSON.stringify(results,null,2));
})().catch(e=>{console.error(e);process.exit(1)});
async function pageDebug(browser){let p=browser.contexts()[0]?.pages()[0];if(p){await p.screenshot({path:'.cache/inventory-error.png'});return p.evaluate(()=>window.fedupSeasonal)}}
