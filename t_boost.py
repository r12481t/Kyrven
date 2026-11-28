import asyncio, sys
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        pg = await (await b.new_context(viewport={'width':900,'height':506})).new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2000)
        r = await pg.evaluate("""async () => { const L = window.__rw; await L.sfx.unlock(); await new Promise(r=>setTimeout(r,800));
          const names = ['boost','boostloop','boostend'].map(n => [n, (L.sfx.bufs.get(n)||[]).length, (L.sfx.bufs.get(n)||[{duration:0}])[0].duration]);
          const started=[]; const orig=L.sfx.ctx.createBufferSource.bind(L.sfx.ctx);
          L.sfx.loop('boostloop', true, 0.5); const on = !!(L.sfx.loops && L.sfx.loops.boostloop && L.sfx.loops.boostloop.src.loop);
          L.sfx.loop('boostloop', false); const off = !(L.sfx.loops.boostloop);
          L.sfx.play('boost', 0.9, 1, 0.3); const vox = L.sfx.vox.get('boost');
          L.sfx.setMuted(true); L.sfx.loop('boostloop', true, 0.5); const mutedNoLoop = !(L.sfx.loops.boostloop);
          return {names, on, off, vox, mutedNoLoop, state: L.sfx.ctx.state}; }""")
        print(r); print('errs', errs); await b.close()
asyncio.run(main(sys.argv[1]))
