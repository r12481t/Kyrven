import asyncio, sys
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        pg = await (await b.new_context(viewport={'width':640,'height':360})).new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { window.requestAnimationFrame = () => 0; }")
        for k in (0,1):
            r = await pg.evaluate("""([k]) => { const L = window.__rw; const plays={}; L.sfx.play = (n)=>{plays[n]=(plays[n]||0)+1}; L.cfg.view='first'; L.bot = true; L.botMode='pro'; L.startRun('sector', false, k); let ex=null;
              for (let i=0;i<2400;i++){ L.boostHeld = (i % 240) < 70; try { L.step(1/30); L.render(); } catch(e) { ex = String(e.stack||e).slice(0,300); break; } }
              return {state:L.state, ch:L.chapter, hull:L.player.hull, ex, boostPlays:{b:plays.boost, e:plays.boostend}}; }""", [k])
            print(k, r)
        print('errs', errs); await b.close()
asyncio.run(main(sys.argv[1]))
