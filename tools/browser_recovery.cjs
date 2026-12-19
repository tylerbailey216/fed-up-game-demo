const {chromium}=require(process.env.FEDUP_PLAYWRIGHT || './webqa/node_modules/playwright');
const fs=require('fs');
(async()=>{
 const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:['--enable-webgl']});
 const out='build/review/';
 fs.mkdirSync(out,{recursive:true});
 try{
  const page=await browser.newPage({viewport:{width:1280,height:720},hasTouch:true});
  page.setDefaultTimeout(90000);
  const errors=[];
  page.on('pageerror',e=>errors.push(String(e)));
  page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call/.test(m.text())&&errors.length<5){console.error(m.text());errors.push(m.text())}});
  const wait=ms=>page.waitForTimeout(ms);
  const shot=name=>page.screenshot({path:out+name+'.png'});
  const move=async name=>{await page.evaluate(c=>window.recoveryMove=c,name);await page.waitForFunction(()=>window.recoveryMove==='')};
  const state=()=>page.evaluate(()=>window.recoveryState);
  await page.goto('http://127.0.0.1:18768/?capture');
  await page.waitForFunction(()=>window.fedupRuntime?.menu);
  await page.locator('#loading').waitFor({state:'hidden'});
  await wait(900);await shot('menu');
  const {start:[x,y,w,h],viewport:[a,b]}=await page.evaluate(()=>window.fedupRuntime);
  await page.mouse.click((x+w/2)*1280/a,(y+h/2)*720/b);
  await page.waitForFunction(()=>window.recoveryState);
  await wait(900);await shot('search');
  await move('works');await wait(1600);await shot('works');
  await move('near');await wait(1200);await shot('parcel');
  await move('box');await page.waitForFunction(()=>window.recoveryState.count===1);
  await shot('pickup');
  await move('tower');await wait(3000);await shot('tower');
  if(!(await state()).cuts)throw Error('No obstruction fade');
  console.log('Tower',await state());
  await page.keyboard.press('g');await wait(1600);
  const cdp=await page.context().newCDPSession(page);
  for(const [width,height] of [[390,680],[844,390]]){
   await page.setViewportSize({width,height});await wait(1600);
   const drag=async(type,u)=>cdp.send('Input.dispatchTouchEvent',{type,touchPoints:type==='touchEnd'?[]:[{x:width*u,y:height*.44}]});
   await drag('touchStart',.35);
   for(let i=1;i<=8;i++){await drag('touchMove',.35+.03*i);await wait(55)}
   await drag('touchEnd');await wait(1400);
   const angle=(await state()).bearing;
   if(Math.abs(angle)<.35||Math.abs(angle)>2.1)throw Error('Touch drag bearing '+angle);
   await wait(800);
   if(Math.abs((await state()).bearing-angle)>.06)throw Error('Release drift');
   await shot('touch-'+width);console.log('Touch',width,angle);
   await page.keyboard.press('g');await wait(1500);
  }
  await page.setViewportSize({width:1280,height:720});await wait(1300);
  for(let i=2;i<=8;i++){await move('box');await page.waitForFunction(n=>window.recoveryState.count===n,i)}
  await wait(500);await shot('return');
  await page.keyboard.down('Space');await page.keyboard.down('ArrowRight');
  await move('dock');await page.waitForFunction(()=>window.recoveryState.hold>0);await shot('docking');
  await page.waitForFunction(()=>window.recoveryState.done);const parked=await state();
  await wait(1200);await page.keyboard.up('Space');await page.keyboard.up('ArrowRight');
  await wait(1000);await page.keyboard.press('Space');await page.keyboard.press('x');await wait(900);
  const held=await state();
  if(!held.done||held.secured!==8||held.loose!==0||!held.medal||held.count!==8||JSON.stringify(parked.pos)!==JSON.stringify(held.pos))throw Error('Dock unlocked or drifted');
  await shot('report');await page.keyboard.press('Enter');
  await page.waitForFunction(()=>window.recoveryState.story==='call');
  await wait(700);await shot('dispatch');
  await page.setViewportSize({width:390,height:844});await wait(1000);await shot('dispatch-phone');
  console.log('DOCK HOLD AND DISPATCH PASS',held.medal);
  // The second report follows the orb reveal. Exercise actual DOM input
  // through Godot's GUI instead of emitting the signals directly.
  for(const chapter of [1,2,3]){
    const mobile=chapter!==2;
    const size=mobile?{width:390,height:844}:{width:1280,height:720};
    await page.setViewportSize(size);await wait(900);
    const hit=async key=>{
      await page.waitForFunction(k=>window.recoveryState[k],key);
      await wait(450);
      const [x,y]=(await state())[key];
      await (mobile?page.touchscreen.tap(x*size.width,y*size.height):page.mouse.click(x*size.width,y*size.height));
    };
    if(chapter>1){
      for(let i=1;i<=8;i++){await move('box');await page.waitForFunction(n=>window.recoveryState.count===n,i)}
      await move('dock');await hit('replay');
    }
    await hit('skip');
    await page.waitForFunction(()=>window.recoveryState.story==='recall');
    await page.keyboard.down('Space');
    await move('recall');
    await page.waitForFunction(()=>window.recoveryState.locked);
    const signal=await state();
    await page.waitForFunction(()=>window.recoveryState.story==='hatching');
    await wait(450);
    await shot('orb-'+chapter);
    for(let n=0;n<(chapter===1?4:3);n++)await hit('next');
    await page.waitForFunction(()=>window.recoveryState.story==='revealed');
    if(!signal.locked || JSON.stringify(signal.pos)!==JSON.stringify((await state()).pos))throw Error('Recall drift');
    await page.keyboard.up('Space');
    await hit('next');
    await page.waitForFunction(()=>window.recoveryState.story==='report' && window.recoveryState.locked);
    await page.keyboard.down('Space');
    await page.waitForFunction(()=>!!window.recoveryState.replay);
    const logged=await state();
    if(logged.logs!==chapter||logged.orbs!==1)throw Error('Incorrect H-17 evidence or orb count');
    if(chapter===3){
      await page.keyboard.up('Space');
      await shot('evidence');
      await hit('replay');
      await page.waitForFunction(()=>window.recoveryState.story==='disciplinary');
      for(let i=0;i<4;i++){
        await page.waitForFunction(n=>window.recoveryState.line===n,i);
        await wait(550);await shot('review-'+i);await hit('next');
      }
      await page.waitForFunction(()=>window.recoveryState.story==='career_walk' && window.fedupRuntime.on_foot);
      await wait(600);await shot('independent');
      console.log('H-17 REVIEW AND ON-FOOT CAREER PASS');
      break;
    }
    await shot(mobile?'signal-phone':'signal-desktop');
    await hit('menu');
    await page.waitForFunction(()=>window.fedupRuntime.menu);
    await page.keyboard.up('Space');
    await wait(700);
    await shot(mobile?'continue-phone':'continue-desktop');
    await page.keyboard.press('ArrowDown');
    await wait(400);await shot(mobile?'new-phone':'new-desktop');
    await page.keyboard.press('Enter');
    await wait(500);await shot(mobile?'confirm-phone':'confirm-desktop');
    await page.keyboard.press('Escape');
    await wait(400);
    const {start:[mx,my,mw,mh],viewport:[vw,vh]}=await page.evaluate(()=>window.fedupRuntime);
    const coords=[(mx+mw/2)*size.width/vw,(my+mh/2)*size.height/vh];
    await (mobile?page.touchscreen.tap(...coords):page.mouse.click(...coords));
    await page.waitForFunction(()=>window.fedupRuntime.driving);
    await wait(1000);
    await hit('replay');
    await page.waitForFunction(()=>window.recoveryState.story==='delivery' && !window.recoveryState.locked && !window.recoveryState.done && window.recoveryState.count===0);
    console.log('SIGNAL LOGGED MENU AND NEXT SHIFT PASS',mobile?'touch':'mouse');
  }
  const desktop=await browser.newPage({viewport:{width:1280,height:720}});
  desktop.on('pageerror',e=>errors.push(String(e)));
  desktop.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call/.test(m.text()))errors.push(m.text())});
  await desktop.goto('http://127.0.0.1:18768/');
  await desktop.waitForFunction(()=>window.fedupRuntime?.menu,null,{timeout:90000});
  await desktop.locator('#loading').waitFor({state:'hidden'});
  const rt=await desktop.evaluate(()=>window.fedupRuntime);
  const [sx,sy,sw,sh]=rt.start;
  await desktop.mouse.click((sx+sw/2)*1280/rt.viewport[0],(sy+sh/2)*720/rt.viewport[1]);
  await desktop.waitForFunction(()=>window.fedupRuntime.driving);
  await desktop.waitForTimeout(1200);
  await desktop.screenshot({path:out+'desktop.png'});
  await desktop.keyboard.down('Space');await desktop.waitForTimeout(1400);await desktop.keyboard.up('Space');
  if(await desktop.evaluate(()=>!!window.recoveryState))throw Error("Capture mode active unexpectedly");
  await desktop.close();
  if(errors.length)throw Error(errors.join('\n'));
  console.log('RECOVERY WEB PASS');
 } finally {await browser.close()}
})().catch(e=>{console.error(e);process.exit(1)})
