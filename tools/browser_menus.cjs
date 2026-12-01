// Real taps, small finger movement, sliders, modal isolation and keyboard navigation.
const {chromium}=require('./webqa/node_modules/playwright');
const fs=require('fs');
(async()=>{const results=[];for(const [width,height,dpr,touch] of [[390,680,3,true],[844,390,3,true],[768,1024,2,true],[1280,720,1,false]].filter(([w,h])=>!process.argv.includes("--landscape-only")||w===844)){
const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:['--enable-webgl']});try{
const page=await browser.newPage({viewport:{width,height},hasTouch:touch,deviceScaleFactor:dpr});const errors=[];page.on('pageerror',e=>errors.push(e.message));page.on('console',m=>{if(m.type()==='error')errors.push(m.text())});
await page.goto((process.argv.find(a=>a.startsWith('http'))||'http://127.0.0.1:8767/')+'?qa=fleet');await page.waitForFunction(()=>window.fedupFleet?.garage,null,{timeout:120000});await page.locator('#loading').waitFor({state:'hidden'});await page.waitForTimeout(300);
const state=()=>page.evaluate(()=>window.fedupFleet);const cdp=await page.context().newCDPSession(page);
const assert=(v,msg)=>{if(!v)throw Error(`${width}x${height}: ${msg}`)};
const tap=async(point,jitter=false)=>{let q=await state(),x=point[0]*width/q.viewport[0],y=point[1]*height/q.viewport[1];if(touch&&jitter){await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{id:1,x,y}]});await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{id:1,x:x+2,y:y+3}]});await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});}else if(touch)await page.touchscreen.tap(x,y);else await page.mouse.click(x,y);await page.waitForTimeout(300)};
const center=r=>[r[0]+r[2]/2,r[1]+r[3]/2];
const reveal=async text=>{for(let attempt=0;attempt<8;attempt++){
 let q=await state(),b=q.buttons.find(b=>b.text===text);assert(b,`Missing ${text}`);let p=center(b.rect),r=b.clip;
 if(p[1]>r[1]+8&&p[1]<r[1]+r[3]-8)return b;
 let x=(r[0]+4)*width/q.viewport[0],y=(r[1]+r[3]*.5)*height/q.viewport[1],dy=Math.min(100,r[3]*height/q.viewport[1]*.3)*(p[1]>r[1]+r[3]?-1:1);
 if(touch){await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{id:8,x,y}]});for(let i=1;i<=8;i++){await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{id:8,x,y:y+dy*i/8}]});await page.waitForTimeout(25)}await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});}else{await page.mouse.move(x,y);await page.mouse.wheel(0,-dy*2)}await page.waitForTimeout(700);
 }await page.screenshot({path:'docs/menu-scroll-failure.png'});throw Error('Cannot scroll to '+text+' '+JSON.stringify((await state()).buttons))};
const button=async(text,jitter=false)=>{const b=await reveal(text);await tap(center(b.rect),jitter)};
let q=await state();assert(q.confirm_text.startsWith('START ROUTE /'),'Route start wording is unclear');await tap(center(q.actions.at(-1)),true);q=await state();assert(!q.garage&&q.menu&&!q.driving&&q.start_text==='Start Route','Main Menu must show a stopped menu, not gameplay');
await button('Start Route',true);await page.waitForFunction(()=>window.fedupFleet.driving&&!window.fedupFleet.garage&&!window.fedupFleet.menu);await page.evaluate(()=>window.fedupFleetCommand='garage');await page.waitForFunction(()=>window.fedupFleet.garage);await page.keyboard.press('Escape');await page.waitForTimeout(300);q=await state();assert(q.menu&&!q.driving&&!q.garage,'Escape from garage must return to stopped main menu');
await button('Dashboard / Audio [Tab]',true);assert((await state()).options,'Settings requires another tap');
for(const [text,field] of [['GPS navigation','show_gps'],['Live rear-view mirror','show_mirror'],['Show extended controls','show_controls']]){let before=(await state()).checks[field];for(let i=0;i<4;i++){await button(text,true);let q=await state();assert(q.checks[field]!==before,`${text} failed single tap ${i}`);before=q.checks[field];assert(q.buttons.find(b=>b.text===text).rect[3]*height/q.viewport[1]>=44,`${text} tiny target`)}}
// Blank area outside settings cannot activate the underlying main menu.
q=await state();assert(q.tab_sizes.every(r=>r[1]*height/q.viewport[1]>=44),'Tabs too small');await tap([4,q.viewport[1]/2]);assert((await state()).options&&!(await state()).driving,'Modal allowed click through');
await tap((await state()).tabs[1]);assert((await state()).tab===1,'Vehicle tab failed');
q=await state();let lights=q.buttons.find(b=>b.text.startsWith('Headlights'));let before=q.headlights;await button(lights.text,true);assert((await state()).headlights!==before,'Vehicle toggle failed');assert((await state()).buttons.find(b=>b.text.startsWith('Headlights')).pressed!==before,'Vehicle toggle feedback stale');
await tap((await state()).tabs[2]);assert((await state()).tab===2,'Audio tab failed');
for(let i=0;i<4;i++){let before=(await state()).muted;await button('Mute all sound',true);q=await state();assert(q.muted!==before&&((q.volume===0)===q.muted),'Mute single tap failed')}
let slider=await reveal('HSlider');await tap([slider.rect[0]+slider.rect[2]*.35,slider.rect[1]+slider.rect[3]/2]);assert(Math.abs((await state()).volume-.35)<.08,'Slider tap failed');
await page.screenshot({path:`docs/menu-audio-${width}x${height}.png`});
await button('Close / Resume [Tab or Esc]',true);assert(!(await state()).options,'Close requires another tap');
await button('Dashboard / Audio [Tab]');await button('Return to main menu');assert(!(await state()).options&&(await state()).menu,'Return to menu failed');
await button('Vehicle garage',true);assert((await state()).garage,'Garage open failed');q=await state();await tap([q.cards[2].x,q.cards[2].y],true);assert((await state()).disabled,'Locked ride did not respond');q=await state();await tap([q.cards[0].x,q.cards[0].y],true);assert(!(await state()).disabled,'Unlocked ride did not respond');await tap((await state()).confirm,true);await page.waitForFunction(()=>window.fedupFleet.driving&&!window.fedupFleet.garage,null,{timeout:20000});
if(touch){await tap((await state()).touch_regions.options);assert((await state()).options,'Gameplay options failed');}else{await page.keyboard.press('Tab');await page.waitForTimeout(300);assert((await state()).options,'Keyboard Tab failed');}
await page.keyboard.press('Escape');await page.waitForTimeout(300);assert(!(await state()).options,'Escape failed');await page.keyboard.press('Escape');await page.waitForTimeout(300);assert((await state()).menu,'Pause failed');await button('Resume drive',true);assert(!(await state()).menu,'Resume failed');
await page.evaluate(()=>window.fedupFleetCommand='overlay_garage');await page.waitForFunction(()=>window.fedupFleet.garage);q=await state();await tap(center(q.actions.at(-1)),true);q=await state();assert(q.menu&&!q.driving&&!q.garage,'Back to Main Menu exposed live gameplay');await button('Resume drive',true);await page.waitForFunction(()=>window.fedupFleet.driving&&!window.fedupFleet.menu&&!window.fedupFleet.garage);
assert(!errors.length,errors.join('\n'));results.push({width,height,dpr,touch,passed:true});console.log('PASS MENU',width,height);
}finally{await browser.close()}}
fs.writeFileSync('docs/menu-smoke.json',JSON.stringify(results,null,2));})().catch(e=>{console.error(e);process.exit(1)});







