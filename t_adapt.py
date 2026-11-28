import asyncio, sys, json
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        ctx = await b.new_context(viewport={'width':1280,'height':720}, device_scale_factor=2); pg = await ctx.new_page()
        errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        r = await pg.evaluate("""async () => { const L = window.__rw; L.startRun('sector', false, 2); const o=[]; for (let i=0;i<9;i++){ await new Promise(r=>setTimeout(r,2000)); o.push({t:i*2+2, fps:+L.fps.toFixed(1), rs:L.rs, cw:document.getElementById('c').width, state:L.state, hull:L.player.hull, plLvl:L.pl.lvl}); } return o; }""")
        for x in r: print(x)
        print('errs', errs); await b.close()
asyncio.run(main(sys.argv[1]))
