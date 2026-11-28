import asyncio, sys, json
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        pg = await b.new_page(viewport={'width':1280,'height':720}); errs=[]
        pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        ids = await pg.evaluate("() => ({rw: typeof window.__rw, btns: [...document.querySelectorAll('button')].filter(b=>b.offsetParent).map(b=>b.id||b.textContent.trim()).slice(0,20)})")
        print(ids)
        await pg.screenshot(path='rel_home.png')
        print('pageerrors', errs); await b.close()
asyncio.run(main(sys.argv[1]))
