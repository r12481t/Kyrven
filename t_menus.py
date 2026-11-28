import asyncio, sys
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        ctx = await b.new_context(viewport={'width':844,'height':390}, has_touch=True, is_mobile=True, device_scale_factor=1)
        pg = await ctx.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(3000)
        await pg.screenshot(path='/home/claude/v9/m_home.png')
        for name, sel in [('settings','#homeSet'),('hangar','#homeHangar'),('map','#homeMap'),('prac','#homePrac')]:
            try:
                await pg.click(sel, timeout=3000); await pg.wait_for_timeout(1200); await pg.screenshot(path=f'/home/claude/v9/m_{name}.png')
                await pg.keyboard.press('Escape'); await pg.wait_for_timeout(300)
                for tx in ['Back','Done']:
                    try: await pg.locator('.layer.on button:visible, .layer.show button:visible, button:visible', has_text=tx).last.click(timeout=800); break
                    except Exception: pass
                try: await pg.locator('button:visible', has_text='Done').first.click(timeout=1500)
                except Exception as e: print('done fail')
                await pg.wait_for_timeout(500)
                await pg.evaluate("() => { const L = window.__rw; if (L && L.state !== 'home') L.toHome && L.toHome(); document.querySelectorAll('.back,[data-back],#sBack,#hBack,#mBack,#pBack').forEach(e=>e.click()); }")
                await pg.wait_for_timeout(500)
            except Exception as e: print(name, 'fail', str(e)[:80])
        print('errs', errs); await b.close()
asyncio.run(main(sys.argv[1]))
