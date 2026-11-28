import asyncio, sys
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        ctx = await b.new_context(viewport={'width':844,'height':390}, has_touch=True, is_mobile=True)
        pg = await ctx.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("""() => { const L = window.__rw; L.sfx.play=()=>{}; L.cfg.view='first'; L.startRun('sector', false, 0); L.time=0; L.bot=true; L.botMode='pro'; L.dm=0.5; for (let i=0;i<900;i++) L.step(1/60); L.wing={t:30,x:-3,y:0.6,cd:0.4}; for (let i=0;i<40;i++) L.step(1/60); }""")
        await pg.wait_for_timeout(500); await pg.screenshot(path='fp_w1.png')
        await pg.evaluate("""() => { const L = window.__rw; L.cfg.view='chase'; for (let i=0;i<5;i++) L.step(1/60); }""")
        await pg.wait_for_timeout(500); await pg.screenshot(path='fp_w2.png')
        print('errs', errs); await b.close()
asyncio.run(main(sys.argv[1]))
