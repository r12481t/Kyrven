import asyncio, sys
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        ctx = await b.new_context(viewport={'width':844,'height':390}, has_touch=True, is_mobile=True, device_scale_factor=1)
        pg = await ctx.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { const L = window.__rw; L.sfx.play = () => {}; L.cfg.tip = 0; L.cfg.rbtn = 1; L.saveCfg && L.saveCfg(); L.startRun('sector', false, 1); }")
        await pg.wait_for_timeout(2500)
        print('tip text:', await pg.evaluate("() => document.querySelector('.keys.tc') && document.querySelector('.keys.tc').textContent"))
        await pg.screenshot(path='touch_on.png')
        await pg.evaluate("() => { const L = window.__rw; document.getElementById('sRollBtn').querySelector('[data-v=\"0\"]').click(); L.cfg.tip = 0; }")
        await pg.wait_for_timeout(800)
        await pg.screenshot(path='touch_off.png')
        print('tip text off:', await pg.evaluate("() => document.querySelector('.keys.tc').textContent"))
        await pg.evaluate("() => { const L = window.__rw; L.cfg.view='first'; document.getElementById('sRollBtn').querySelector('[data-v=\"1\"]').click(); }")
        await pg.wait_for_timeout(800); await pg.screenshot(path='touch_first.png')
        print('errs', errs); await b.close()
asyncio.run(main(sys.argv[1]))
