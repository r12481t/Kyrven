import asyncio, sys, base64
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        pg = await (await b.new_context(viewport={'width':900,'height':506})).new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { window.requestAnimationFrame = () => 0; }")
        o = await pg.evaluate("""() => { const L = window.__rw; L.sfx.play = () => {}; L.cfg.view='first'; L.startRun('sector', false, 1); const out=[];
          for (let i=0;i<90;i++){ L.step(1/60); L.render(); }
          for (const sp of [0, 0.9, -0.9]) { L.player.spin = sp; L.player.bank = 0; for (let i=0;i<30;i++){ L.render(); } out.push(document.getElementById('c').toDataURL('image/png')); }
          return out; }""")
        for i,v in enumerate(o): open(f'/home/claude/v9/sky_{i}.png','wb').write(base64.b64decode(v.split(',')[1]))
        print('errs', errs); await b.close()
asyncio.run(main(sys.argv[1]))
