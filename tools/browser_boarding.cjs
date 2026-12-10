const {chromium}=require('./webqa/node_modules/playwright');
(async()=>{
 const layouts=[[390,680,true],[844,390,true],[768,1024,true],[1280,720,false]];
 const requested=process.argv.find(a=>a.startsWith('--layout='))?.slice(9);
 for(const [width,height,touch] of layouts.filter(([w,h])=>(!requested||requested===`${w}x${h}`)&&(!process.argv.includes('--skip-phone')||w!==390))){
  const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:['--enable-webgl']});
  try{
   const page=await browser.newPage({viewport:{width,height},hasTouch:touch});const errors=[];
   page.on('pageerror',e=>errors.push(String(e)));page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call/.test(m.text()))errors.push(m.text())});
   await page.goto((process.argv.find(a=>a.startsWith('http'))||'http://127.0.0.1:8767/')+'?qa=winding');
   await page.waitForFunction(()=>window.fedupWinding&&window.fedupFleet?.garage,null,{timeout:120000});await page.locator('#loading').waitFor({state:'hidden'});
   const state=()=>page.evaluate(()=>window.fedupWinding);
   const tap=async p=>{const s=await state();const x=p[0]*width/s.viewport[0],y=p[1]*height/s.viewport[1];if(x<0||y<0||x>width||y>height)throw Error('Clipped control');if(touch)await page.touchscreen.tap(x,y);else await page.mouse.click(x,y);await page.waitForTimeout(500)};
   const button=async name=>{const r=await page.evaluate(n=>window.fedupMarket.delivery_ui[n],name);if(!r)throw Error('Missing '+name);await tap([r[0]+r[2]/2,r[1]+r[3]/2])};
   const fleet=await page.evaluate(()=>window.fedupFleet);const r=fleet.actions[1];await tap([r[0]+r[2]/2,r[1]+r[3]/2]);
   await page.evaluate(()=>window.fedupWindingCommand='arrival_101');await page.waitForTimeout(1500);
   let s=await state();if(s.route_index!==0||s.notice.text!=='EXIT YOUR VAN')throw Error('Arrival does not teach exit: '+JSON.stringify(s.notice));
   if(s.route_hint)throw Error('Competing checkpoint guidance during arrival');
   if(!(s.notice.detail.includes('EXIT VAN')))throw Error('Missing exact exit instruction');
   await page.screenshot({path:`.cache/boarding-${width}x${height}-exit.png`});
   if(touch)await tap(s.regions.exit);else await page.keyboard.press('x');
   await page.waitForFunction(()=>window.fedupWinding.on_foot&&window.fedupWinding.notice.text==='TAKE THE PARCEL & AIM');
   if((await page.evaluate(()=>window.fedupMarket.delivery_ui.vehicle_action))!=='ENTER VAN')throw Error('Top action is not explicit');
   await page.screenshot({path:`.cache/boarding-${width}x${height}-take.png`});
   if(touch)await button('aim');else await page.keyboard.press('f');
   await page.waitForFunction(()=>window.fedupMarket.delivery_ui.aiming);
   if((await state()).notice.text!=='AIM, THEN THROW THE PARCEL')throw Error('Missing throw instruction');
   if(touch)await button('throw');else await page.keyboard.press('Enter');
   await page.waitForFunction(()=>window.fedupMarket.delivery_ui.delivered,null,{timeout:10000});
   await page.waitForFunction(()=>window.fedupWinding.notice.text==='ENTER YOUR VAN');
   await page.screenshot({path:`.cache/boarding-${width}x${height}-enter.png`});
   if(touch)await tap((await state()).regions.exit);else await page.keyboard.press('x');
   await page.waitForFunction(()=>!window.fedupWinding.on_foot);
   s=await state();if(s.route_index!==0||s.notice.text!=='DRIVE THROUGH PURPLE CHECKPOINT'||!s.route_hint)throw Error('Route guidance did not resume after re-entry');

   const readable=async()=>{
    const q=await page.evaluate(()=>window.fedupMarket.delivery_ui.objective_layout);
    const scale=q.compact?width/720:Math.min(width/1280,height/720);
    if(q.lines.length>2||q.px*scale<13)throw Error('Objective is too small or overflows: '+JSON.stringify(q));
   };
   await readable();
   await page.evaluate(()=>window.fedupWindingCommand='arrival_202');await page.waitForTimeout(1200);
   if((await state()).notice.text!=='EXIT YOUR VAN')throw Error('Second address lacks exit instruction');await readable();
   if(touch)await tap((await state()).regions.exit);else await page.keyboard.press('x');
   await page.waitForFunction(()=>window.fedupWinding.notice.text==='TAKE THE PARCEL & AIM');await readable();
   if(touch)await button('aim');else await page.keyboard.press('f');
   await page.waitForFunction(()=>window.fedupMarket.delivery_ui.aiming);await readable();
   if(touch)await button('throw');else await page.keyboard.press('Enter');
   await page.waitForFunction(()=>window.fedupMarket.delivery_ui.delivered_count===2,null,{timeout:10000});
   await page.waitForFunction(()=>window.fedupWinding.notice.text==='ENTER YOUR VAN');await readable();
   await page.screenshot({path:`.cache/first-minutes-two-deliveries-${width}x${height}.png`});
   if(touch)await tap((await state()).regions.exit);else await page.keyboard.press('x');
   await page.waitForFunction(()=>!window.fedupWinding.on_foot);
   const before=await page.evaluate(()=>window.fedupMarket.camera_rotation);
   if(touch){const cdp=await page.context().newCDPSession(page);await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:width*.55,y:height*.48,id:0}]});await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{x:width*.78,y:height*.48,id:0}]});await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});}
   else{await page.mouse.move(width*.55,height*.48);await page.mouse.down({button:'right'});await page.mouse.move(width*.78,height*.48,{steps:12});await page.mouse.up({button:'right'});}
   await page.waitForTimeout(400);const after=await page.evaluate(()=>window.fedupMarket.camera_rotation);
   if(Math.abs(after[1]-before[1])<.15)throw Error('Scene drag did not rotate camera');
   if(touch){const q=await state();const c=q.regions.camera;const x=c[0]*width/q.viewport[0],y=c[1]*height/q.viewport[1];const cdp=await page.context().newCDPSession(page);await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x,y,id:0}]});await page.waitForTimeout(800);await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});}else await page.keyboard.press('g');
   await page.waitForTimeout(300);const reset=await page.evaluate(()=>window.fedupMarket.camera_rotation);
   if(Math.abs(reset[1]-before[1])>.05)throw Error('Camera reset did not restore bearing');

   if(errors.length)throw Error(errors.join('\n'));console.log(`PASS BOARDING ${width}x${height}`);
  }catch(e){for(const p of browser.contexts().flatMap(c=>c.pages())){console.log(await p.evaluate(()=>window.fedupWinding));await p.screenshot({path:'.cache/boarding-error.png'})}throw e}finally{await browser.close()}
 }
})().catch(e=>{console.error(e);process.exit(1)});
