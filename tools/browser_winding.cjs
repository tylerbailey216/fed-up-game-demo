const {chromium}=require('./webqa/node_modules/playwright');const fs=require('fs');
(async()=>{const results=[];for(const [width,height,touch] of [[390,680,true],[844,390,true],[768,1024,true],[1280,720,false]]){
 const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:['--enable-webgl']});
 try{const page=await browser.newPage({viewport:{width,height},hasTouch:touch});const errors=[];page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call/.test(m.text()))errors.push(m.text());});page.on('pageerror',e=>errors.push(String(e)));
 await page.goto((process.argv[2]||'http://127.0.0.1:8767/')+'?qa=winding');await page.waitForFunction(()=>window.fedupFleet?.garage&&window.fedupWinding,null,{timeout:120000});await page.locator('#loading').waitFor({state:'hidden'});
 const state=()=>page.evaluate(()=>window.fedupWinding);const xy=async p=>{const s=await state();return{x:p[0]*width/s.viewport[0],y:p[1]*height/s.viewport[1]};};
 const fleet=await page.evaluate(()=>window.fedupFleet);const drive=fleet.actions[1];const p=await xy([drive[0]+drive[2]/2,drive[1]+drive[3]/2]);if(touch)await page.touchscreen.tap(p.x,p.y);else await page.mouse.click(p.x,p.y);await page.waitForTimeout(500);
 let s=await state();if(s.targets!==2||s.pedestrians<20||s.cars<12)throw Error('District delivery or population missing');
 if(touch){const cdp=await page.context().newCDPSession(page);const gas=await xy(s.regions.gas),brake=await xy(s.regions.brake);await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{...gas,id:0}]});await page.waitForTimeout(1500);if((await state()).speed<4)throw Error('Gas pedal does not accelerate');await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{...gas,id:0},{...brake,id:1}]});await page.waitForFunction(()=>window.fedupWinding.speed<.3,null,{timeout:8000});await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});}
 else{await page.keyboard.down('d');await page.waitForTimeout(500);if((await state()).speed>.1)throw Error('Direction alone accelerates');await page.keyboard.down('Space');await page.waitForTimeout(1500);if((await state()).speed<4)throw Error('Keyboard gas fails');await page.keyboard.down('Shift');await page.waitForFunction(()=>window.fedupWinding.speed<.3,null,{timeout:8000});await page.keyboard.up('Shift');await page.keyboard.up('Space');await page.keyboard.up('d');}
 await page.evaluate(()=>window.fedupWindingCommand='ramp');await page.waitForTimeout(500);
 const rampSession=touch?await page.context().newCDPSession(page):null;
 if(touch){const gas=await xy((await state()).regions.gas);await rampSession.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{...gas,id:0}]});}
 else await page.keyboard.down('Space');
 await page.waitForFunction(()=>window.fedupWinding.jump&&window.fedupWinding.air>.1,null,{timeout:20000});
 await page.screenshot({path:`docs/ramp-air-${width}x${height}.png`});
 await page.waitForFunction(()=>window.fedupWinding.air>1.0,null,{timeout:12000});
 if((await state()).jump_audio<1)throw Error('Ramp comic audio not requested');
 if(touch){await rampSession.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});}else await page.keyboard.up('Space');
 await page.evaluate(()=>window.fedupWindingCommand='arrival_101');await page.waitForTimeout(700);await page.evaluate(()=>window.fedupWindingCommand='route_after_gate');await page.waitForTimeout(500);if((await state()).route_hint)throw Error('Competing checkpoint arrow during delivery arrival');await page.screenshot({path:`docs/winding-${width}x${height}.png`});await page.evaluate(()=>window.fedupWindingCommand="dispatch");await page.waitForTimeout(600);if(!(await state()).notice.urgent)throw Error("Dispatch lacks urgent next-action ribbon: "+JSON.stringify(await state())+" ERRORS "+errors.join(" | "));await page.screenshot({path:`docs/objective-browser-${width}x${height}.png`});if(errors.length)throw Error(errors.join('\n'));results.push({width,height,touch,passed:true});console.log(`PASS WINDING ${width}x${height}`);
 }finally{await browser.close();}}
 fs.writeFileSync('docs/winding-browser-smoke.json',JSON.stringify(results,null,2));})().catch(e=>{console.error(e);process.exit(1)});
