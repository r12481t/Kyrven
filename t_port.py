import asyncio, sys
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        ctx = await b.new_context(viewport={'width':844,'height':390}, has_touch=True, is_mobile=True)
        pg = await ctx.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { const L=window.__rw; L.sfx.play=()=>{}; L.startRun('sector', false, 1); for(let i=0;i<30;i++) L.step(1/60); }")
        print('landscape', await pg.evaluate("() => [getComputedStyle(document.getElementById('rot')).display, window.__rw.paused]"))
        await pg.set_viewport_size({'width':390,'height':844}); await pg.wait_for_timeout(500)
        print('portrait', await pg.evaluate("() => [getComputedStyle(document.getElementById('rot')).display, window.__rw.paused]"))
        await pg.screenshot(path='/home/claude/v9/port.png'); print(errs); await b.close()
asyncio.run(main(sys.argv[1]))
