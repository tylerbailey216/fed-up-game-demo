const {chromium}=require('./webqa/node_modules/playwright');
const fs=require('fs');
(async()=>{
 const requested=process.argv.find(a=>a.startsWith('--layout='))?.slice(9);const results=[];
 for(const [width,height,touch] of [[390,680,true],[844,390,true],[768,1024,true],[1280,720,false]].filter(([w,h])=>!requested||requested===`${w}x${h}`)){
  const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:['--enable-webgl']});
  try{
   const page=await browser.newPage({viewport:{width,height},hasTouch:touch});const errors=[];
   page.on('pageerror',e=>errors.push(String(e)));page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call/.test(m.text()))errors.push(m.text());});
   await page.goto((process.argv[2]||'http://127.0.0.1:8766/')+'?qa=incident');
   await page.waitForFunction(()=>window.fedupFleet?.garage,null,{timeout:120000});await page.locator('#loading').waitFor({state:'hidden'});
   const fleet=await page.evaluate(()=>window.fedupFleet);
   const tap=async point=>{const size=await page.evaluate(()=>window.fedupFleet.viewport);const at=[point[0]*width/size[0],point[1]*height/size[1]];if(touch)await page.touchscreen.tap(...at);else await page.mouse.click(...at);await page.waitForTimeout(350);};
   const back=fleet.actions.at(-1);await tap([back[0]+back[2]/2,back[1]+back[3]/2]);
   let menu=await page.evaluate(()=>window.fedupFleet);if(!menu.menu||menu.driving||menu.garage)throw Error('Main Menu exposed gameplay');
   const start=menu.buttons.find(b=>b.text==='Start Route');if(!start)throw Error('Missing explicit Start Route');await tap([start.rect[0]+start.rect[2]/2,start.rect[1]+start.rect[3]/2]);await page.waitForFunction(()=>window.fedupIncident?.state==='delivery');
   await page.keyboard.press('Escape');await page.waitForTimeout(350);menu=await page.evaluate(()=>window.fedupFleet);
   const lockedGarage=menu.buttons.find(b=>b.text==='Vehicle garage / finish route first');if(!lockedGarage)throw Error('Garage restriction is not explained');await tap([lockedGarage.rect[0]+lockedGarage.rect[2]/2,lockedGarage.rect[1]+lockedGarage.rect[3]/2]);if(!(await page.evaluate(()=>window.fedupFleet.menu)))throw Error('Garage action unexpectedly resumed gameplay');
   const resume=menu.buttons.find(b=>b.text==='Resume drive');await tap([resume.rect[0]+resume.rect[2]/2,resume.rect[1]+resume.rect[3]/2]);
   const command=async value=>{await page.evaluate(v=>window.fedupIncidentCommand=v,value);await page.waitForTimeout(300);};
   await command('quiet');await command('finish_delivery');await page.waitForFunction(()=>window.fedupIncident.state==='call',null,{timeout:10000});
   await page.waitForTimeout(400);let s=await page.evaluate(()=>window.fedupIncident);const delivered=s.deliveries;
   if(s.panel[0]<0||s.panel[1]<0||s.panel[0]+s.panel[2]>s.viewport[0]+2||s.panel[1]+s.panel[3]>s.viewport[1]+2)throw Error('Call panel cropped');
   await page.screenshot({path:`docs/incident-call-${width}x${height}.png`});
   if(width===390)await tap(s.skip);
   else for(let i=0;i<7;i++){s=await page.evaluate(()=>window.fedupIncident);await tap(s.next);}
   await page.waitForFunction(()=>window.fedupIncident.state==='recall');
   if(!(await page.evaluate(()=>window.fedupIncident.active)))throw Error('Recall locked driving');
   await page.screenshot({path:`docs/incident-recall-${width}x${height}.png`});
   // Physical drive-back, no arrival teleport fixture.
   await page.keyboard.down('w');await page.waitForFunction(()=>window.fedupIncident.position[1]<5,null,{timeout:35000});await page.keyboard.up('w');
   await page.waitForFunction(()=>window.fedupIncident.state==='hatching');
   await tap((await page.evaluate(()=>window.fedupIncident)).next);
   await page.waitForFunction(()=>window.fedupIncident.state==='hatching'&&window.fedupIncident.stage===1,null,{timeout:10000});
   await page.screenshot({path:`docs/incident-hex-egg-${width}x${height}.png`});
   await tap((await page.evaluate(()=>window.fedupIncident)).next);
   await page.waitForFunction(()=>window.fedupIncident.stage===2,null,{timeout:10000});
   await page.screenshot({path:`docs/incident-cracking-${width}x${height}.png`});
   await tap((await page.evaluate(()=>window.fedupIncident)).next);
   await tap((await page.evaluate(()=>window.fedupIncident)).next);
   await page.waitForFunction(()=>window.fedupIncident.state==='revealed',null,{timeout:15000});
   await page.waitForTimeout(600);s=await page.evaluate(()=>window.fedupIncident);if(s.stage!==3||s.deliveries!==delivered||s.quota!==12)throw Error('Recall changed manifest/receipt or failed to activate');
   const reveal=await page.evaluate(()=>window.fedupReveal);if(!reveal.truck_visible||!reveal.driver_visible||!reveal.open_carton||reveal.fragments||reveal.vehicle!==reveal.parked_vehicle)throw Error('Reveal lost vehicle, driver, source carton or shell continuity');
   await page.screenshot({path:`docs/incident-revealed-${width}x${height}.png`});await tap(s.next);
   await page.waitForFunction(()=>window.fedupIncident.state==='report');
   if(errors.length)throw Error(errors.join('\n'));results.push({width,height,touch,passed:true});console.log(`PASS INCIDENT ${width}x${height}`);
  }finally{await browser.close();}
 }
 fs.writeFileSync('docs/incident-browser-smoke.json',JSON.stringify(results,null,2));
})().catch(e=>{console.error(e);process.exit(1)});
