import asyncio, sys
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        ctx = await b.new_context(viewport={'width':844,'height':390}, has_touch=True, is_mobile=True)
        pg = await ctx.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        r = await pg.evaluate("""() => { const L = window.__rw; L.sfx.play=()=>{}; L.startRun('sector', false, 0); L.bot=true; L.dm=1; let k0=0, shots=0;
          for (let i=0;i<1500;i++){ L.step(1/60); } 
          const gb = L.bolts.filter(b=>b.src==='gunner').length;
          return {view:L.cfg.view, gun: !!L.gun, gb, score:L.score, hull:L.player.hull, state:L.state}; }""")
        print(r)
        await pg.wait_for_timeout(300); await pg.screenshot(path='g_first.png')
        await pg.evaluate("""() => { const L = window.__rw; L.cfg.view='chase'; L.ups={gundef:2,gunsplit:2,gunrate:2}; for (let i=0;i<200;i++) L.step(1/60); }""")
        await pg.wait_for_timeout(300); await pg.screenshot(path='g_chase.png')
        print('errs', errs); await b.close()
asyncio.run(main(sys.argv[1]))
