import asyncio, sys, json
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        pg = await b.new_page(viewport={'width':1280,'height':720})
        errs=[]
        pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path)
        await pg.wait_for_timeout(1500)
        r = await pg.evaluate("""async () => {
          const L = window.__rw; const out = {};
          L.startRun('sector', false, 0);
          await new Promise(r=>setTimeout(r,400));
          out.air = L.airfield; out.lt = L.launchT;
          window.dispatchEvent(new KeyboardEvent('keydown',{key:'d'}));
          window.dispatchEvent(new KeyboardEvent('keydown',{key:'q'}));
          L.doRoll(1);
          L.boostHeld = true;
          L.fireHeld = true;
          await new Promise(r=>setTimeout(r,500));
          out.early = {lock: L.liftLock(), rolling: L.player.rolling, tx: L.player.tx, x: L.player.x, boosting: L.player.boosting, bolts: L.bolts.length, rollCh: L.player.rollCh};
          window.dispatchEvent(new KeyboardEvent('keyup',{key:'d'}));
          await new Promise(r=>setTimeout(r,4000));
          out.late = {lock: L.liftLock(), launchT: L.launchT};
          L.doRoll(1);
          out.afterRoll = {rolling: L.player.rolling, rollCh: L.player.rollCh, rollCd: L.player.rollCd, state: L.state};
          return out;
        }""")
        print(json.dumps(r))
        print('pageerrors', errs)
        await b.close()
asyncio.run(main(sys.argv[1]))
