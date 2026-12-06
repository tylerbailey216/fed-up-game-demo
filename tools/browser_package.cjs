const {chromium}=require('./webqa/node_modules/playwright');
const fs=require('fs');
(async()=>{
 const results=[];
 const requested=process.argv.find(a=>a.startsWith('--layout='))?.slice(9);
 for(const [width,height,touch] of [[390,844,true],[844,390,true],[768,1024,true],[1280,720,false]].filter(([w,h])=>!requested||requested===`${w}x${h}`)){
  const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,args:['--enable-webgl']});
  try{
   const page=await browser.newPage({viewport:{width,height},hasTouch:touch});const errors=[];
   page.on('console',m=>{if(/SCRIPT ERROR|Parse Error|Invalid call/.test(m.text()))errors.push(m.text());});
   await page.goto((process.argv[2]||'http://127.0.0.1:8767/')+'?qa=package');
   await page.waitForFunction(()=>window.fedupPackage,{timeout:120000});
   await page.locator('#loading').waitFor({state:'hidden',timeout:30000});
   const state=()=>page.evaluate(()=>window.fedupPackage);
   const command=async cmd=>{await page.evaluate(c=>window.fedupPackageCommand=c,cmd);await page.waitForTimeout(500);};
   const click=async(key,fraction=.5)=>{
    const s=await state(),r=s[key];const x=(r[0]+r[2]*fraction)*width/s.viewport[0],y=(r[1]+r[3]/2)*height/s.viewport[1];
    if(x<0||x>width||y<0||y>height)throw Error('Control clipped '+key+' '+JSON.stringify(s));
    if(touch)await page.touchscreen.tap(x,y);else await page.mouse.click(x,y);await page.waitForTimeout(350);
   };
   await command('fixture');await command('walk');
   await page.waitForFunction(()=>window.fedupPackage.panel&&window.fedupPackage.aim[1]>window.fedupPackage.viewport[1]*.5);
   await click('aim');
   await page.waitForFunction(()=>window.fedupPackage.aiming);
   if(!(await state()).aiming){await page.screenshot({path:'docs/package-debug.png'});throw Error('One tap did not aim '+JSON.stringify(await state())+' '+errors.join('\n'));}
   await click('power',.05);await click('launch');
   await page.waitForFunction(()=>window.fedupPackage.state==='missed',null,{timeout:8000});
   await command('recover_setup');await page.keyboard.down('a');await page.waitForTimeout(650);await page.keyboard.up('a');await page.waitForTimeout(400);
   if((await state()).state!=='aboard')throw Error('Miss recovery failed');
   await command('truck');await click('aim');
   await page.screenshot({path:`docs/package-aim-${width}x${height}.png`});
   await click('launch');await page.waitForFunction(()=>window.fedupPackage.delivered,null,{timeout:8000});
   if((await state()).receipt)throw Error('Early delivery receipt');
   if(errors.length)throw Error(errors.join('\n'));
   results.push({width,height,touch,passed:true});console.log('PASS PACKAGE',width,height);
  }finally{await browser.close();}
 }
 fs.writeFileSync('docs/package-browser-smoke.json',JSON.stringify(results,null,2));
})().catch(e=>{console.error(e);process.exit(1);});
