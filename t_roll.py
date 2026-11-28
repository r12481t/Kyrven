import asyncio, sys
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        ctx = await b.new_context(viewport={'width':844,'height':390}, has_touch=True, is_mobile=True, device_scale_factor=1)
        pg = await ctx.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { const L = window.__rw; L.sfx.play = () => {}; L.startRun('sector', false, 1); }")
        await pg.wait_for_timeout(1500)
        box = await pg.evaluate("() => { const e = document.getElementById('bRoll'); const r = e.getBoundingClientRect(); return {x:r.x,y:r.y,w:r.width,h:r.height, disp:getComputedStyle(e).display, fire: document.getElementById('bFire').getBoundingClientRect().toJSON(), lock: document.getElementById('bLock').getBoundingClientRect().toJSON()}; }")
        print('bRoll box', box)
        await pg.touchscreen.tap(box['x']+box['w']/2, box['y']+box['h']/2)
        await pg.wait_for_timeout(120)
        st = await pg.evaluate("() => { const p = window.__rw.player; return {rolling:p.rolling, ch:p.rollCh, dir:p.rollDir}; }")
        print('after tap', st)
        await pg.wait_for_timeout(700)
        st2 = await pg.evaluate("() => { const p = window.__rw.player; const e=document.getElementById('bRoll'); return {rolling:p.rolling, ch:p.rollCh, cd:p.rollCd, p:e.style.getPropertyValue('--p'), cool:e.classList.contains('cool')}; }")
        print('after 0.8s', st2)
        # setting off hides the button
        await pg.evaluate("() => { const L = window.__rw; L.cfg.rbtn = 0; document.getElementById('sRollBtn').querySelector('[data-v=\"0\"]').click(); }")
        print('hidden when off', await pg.evaluate("() => getComputedStyle(document.getElementById('bRoll')).display"))
        await pg.screenshot(path='roll_ui.png')
        print('pageerrors', errs); await b.close()
asyncio.run(main(sys.argv[1]))
