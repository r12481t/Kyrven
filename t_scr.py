import asyncio, sys
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        ctx = await b.new_context(viewport={'width':844,'height':390}, has_touch=True, is_mobile=True)
        pg = await ctx.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("""() => { const L = window.__rw; L.sfx.play=()=>{}; L.startRun('sector', false, 0); L.time=0; for (let i=0;i<400;i++) L.step(1/60); L.openPick(null); }""")
        await pg.wait_for_timeout(1200); await pg.screenshot(path='s_pick.png')
        await pg.evaluate("""() => { const L = window.__rw; L.bot=true; L.dm=1.3; L.startRun('sector', false, 0); L.time=0; for (let i=0;i<150000;i++){ L.step(1/60); if (L.state==='over') break; } }""")
        await pg.wait_for_timeout(1500); await pg.screenshot(path='s_over.png')
        print('errs', errs); await b.close()
asyncio.run(main(sys.argv[1]))
