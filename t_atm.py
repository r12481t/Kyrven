import asyncio, sys, base64
from playwright.async_api import async_playwright
SEED = """(() => { let s = 12345; Math.random = () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; }; })();"""
async def main(path, out, k0, fr):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        ctx = await b.new_context(viewport={'width':900,'height':506}, device_scale_factor=1); await ctx.add_init_script(SEED)
        pg = await ctx.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { window.requestAnimationFrame = () => 0; }"); await pg.wait_for_timeout(300)
        shots = await pg.evaluate("""async ([k0, fr]) => { const L = window.__rw; L.sfx.play = () => {}; L.bot = true; L.botMode='pro'; L.startRun('sector', false, k0); L.time = 0; const o = [];
          for (let i=0;i<200;i++){ L.step(1/60); L.render(); }
          L.airfield = false; L.afObjs = []; L.launchT = 6; const N = 375;
          for (const [p, extra] of fr) { L.envT = p * N; for (let i=0;i<extra;i++){ L.step(1/60); L.render(); } o.push(document.getElementById('c').toDataURL('image/png')); }
          return o; }""", [int(k0), fr])
        for i,v in enumerate(shots): open(f'{out}_{i}.png','wb').write(base64.b64decode(v.split(',')[1]))
        print('errs', errs); await b.close()
import json
asyncio.run(main(sys.argv[1], sys.argv[2], sys.argv[3], json.loads(sys.argv[4])))
