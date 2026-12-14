const {chromium}=require('./webqa/node_modules/playwright');
(async()=>{for(const [width,height,touch] of [[390,680,true],[844,390,true],[768,1024,true],[1280,720,false]]){
 const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:['--enable-webgl']});
 try{const page=await browser.newPage({viewport:{width,height},hasTouch:touch});const errors=[];page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call/.test(m.text()))errors.push(m.text())});page.on('pageerror',e=>errors.push(String(e)));
 await page.goto('http://127.0.0.1:8767/?qa=winding');await page.waitForFunction(()=>window.fedupFleet?.garage&&window.fedupWinding,null,{timeout:120000});await page.locator('#loading').waitFor({state:'hidden'});
 const click=async rect=>{const v=await page.evaluate(()=>window.fedupWinding.viewport);const x=(rect[0]+rect[2]/2)*width/v[0],y=(rect[1]+rect[3]/2)*height/v[1];if(touch)await page.touchscreen.tap(x,y);else await page.mouse.click(x,y)};
 await click(await page.evaluate(()=>window.fedupFleet.actions[1]));await page.waitForTimeout(500);
 const command=async c=>page.evaluate(c=>window.fedupWindingCommand=c,c);
 await command('spill_review');await page.waitForFunction(()=>window.fedupMarket.delivery_ui.wrecked);
 const first=await page.evaluate(()=>window.fedupMarket.delivery_ui.spawned);
 await command('recover_review');await page.waitForFunction(()=>window.fedupMarket.delivery_ui.load_restored&&!window.fedupMarket.delivery_ui.wrecked,null,{timeout:15000});
 await command('repeat_wreck_review');await page.waitForFunction(()=>window.fedupMarket.delivery_ui.repairable,null,{timeout:10000});
 const before=await page.evaluate(()=>window.fedupMarket.delivery_ui);if(before.spawned!==first||before.damage!==100)throw Error('Repeat damage or quota failed');
 await page.screenshot({path:`.cache/repair-${width}x${height}.png`});
 if(touch){const data=await page.evaluate(()=>({v:window.fedupWinding.viewport,p:window.fedupWinding.regions.exit}));await page.touchscreen.tap(data.p[0]*width/data.v[0],data.p[1]*height/data.v[1]);}else await page.keyboard.press('x');
 await page.waitForFunction(()=>!window.fedupMarket.delivery_ui.wrecked&&window.fedupMarket.delivery_ui.damage===0,null,{timeout:10000});if(errors.length)throw Error(errors.join('\n'));console.log(`PASS REPEAT DAMAGE + REPAIR ${width}x${height}`);
 }finally{await browser.close()}}
})().catch(e=>{console.error(e);process.exit(1)});
