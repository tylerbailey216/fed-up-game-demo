const {chromium}=require('./webqa/node_modules/playwright');
(async()=>{for(const [width,height,touch] of [[390,680,true],[844,390,true],[768,1024,true],[1280,720,false]]){
const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:['--enable-webgl']});
try{const page=await browser.newPage({viewport:{width,height},hasTouch:touch});const errors=[];page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call/.test(m.text()))errors.push(m.text())});page.on('pageerror',e=>errors.push(String(e)));
await page.addInitScript(()=>{window.reviewPad=null;Object.defineProperty(navigator,'getGamepads',{value:()=>window.reviewPad?[window.reviewPad]:[]})});
await page.goto((process.argv[2]||'http://127.0.0.1:8767/')+'?qa=winding');await page.waitForFunction(()=>window.fedupFleet?.garage&&window.fedupWinding,null,{timeout:120000});await page.locator('#loading').waitFor({state:'hidden'});
const fleet=await page.evaluate(()=>window.fedupFleet),v=await page.evaluate(()=>window.fedupWinding.viewport),r=fleet.actions[1];const x=(r[0]+r[2]/2)*width/v[0],y=(r[1]+r[3]/2)*height/v[1];if(touch)await page.touchscreen.tap(x,y);else await page.mouse.click(x,y);
await page.waitForTimeout(600);await page.evaluate(()=>{window.reviewPad={id:'Review standard controller',index:0,connected:true,mapping:'standard',axes:[0,0,0,0],buttons:Array.from({length:17},()=>({pressed:false,touched:false,value:0}))};Object.defineProperty(window.reviewPad,'timestamp',{get:()=>performance.now()});const e=new Event('gamepadconnected');e.gamepad=window.reviewPad;window.dispatchEvent(e)});
await page.waitForFunction(()=>window.fedupMarket.delivery_ui.controllers>0,null,{timeout:10000});
const before=await page.evaluate(()=>window.fedupMarket.delivery_ui.bearing);
await page.evaluate(()=>window.reviewPad.buttons[4]={pressed:true,touched:true,value:1});await page.waitForTimeout(450);await page.evaluate(()=>window.reviewPad.buttons[4]={pressed:false,touched:false,value:0});await page.waitForTimeout(100);
if(Math.abs(await page.evaluate(()=>window.fedupMarket.delivery_ui.bearing)-before)<.1)throw Error('Browser L1 rotation failed');
await page.evaluate(()=>window.fedupWindingCommand='feedback_review');await page.waitForFunction(()=>window.fedupMarket.delivery_ui.feedback==='CHECKPOINT CLEARED');await page.waitForTimeout(200);
const state=await page.evaluate(()=>({ui:window.fedupMarket.delivery_ui,viewport:window.fedupWinding.viewport}));const b=state.ui.feedback_rect;if(b[0]<0||b[1]<0||b[0]+b[2]>state.viewport[0]||b[1]+b[3]>state.viewport[1])throw Error('Notification outside viewport');
await page.screenshot({path:`.cache/feedback-controller-${width}x${height}.png`});if(errors.length)throw Error(errors.join('\n'));console.log(`PASS CAMERA + HUD FEEDBACK ${width}x${height}`);
}finally{await browser.close()}}})().catch(e=>{console.error(e);process.exit(1)});
