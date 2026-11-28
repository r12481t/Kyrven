import asyncio, sys, json
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        pg = await b.new_page(viewport={'width':1280,'height':720})
        errs=[]
        pg.on('console', lambda m: errs.append(('console.'+m.type, m.text)) if m.type in ('error','warning') else None)
        pg.on('pageerror', lambda e: errs.append(('pageerror', str(e))))
        await pg.goto('file://'+path)
        await pg.wait_for_timeout(2500)
        r = await pg.evaluate("""() => { const L = window.__rw; return {has: !!L, state: L && L.state}; }""")
        print('loaded', r)
        print('errors', errs[:10])
        await b.close()
asyncio.run(main(sys.argv[1]))
