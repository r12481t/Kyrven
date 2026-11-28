import asyncio, sys, time
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        ctx = await b.new_context(viewport={'width':844,'height':390}, has_touch=True, is_mobile=True, device_scale_factor=1)
        pg = await ctx.new_page()
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { const L = window.__rw ; L.sfx.play = () => {}; L.startRun('sector', false, 1); }")
        await pg.wait_for_timeout(1000)
        r = await pg.evaluate("""async () => { const L = window.__rw; const t0 = performance.now(), g0 = L.runT; await new Promise(r=>setTimeout(r,3000)); return {wall:(performance.now()-t0)/1000, game: L.runT-g0, fps: L.fps}; }""")
        print(path.split('/')[-1], r); await b.close()
asyncio.run(main(sys.argv[1]))
