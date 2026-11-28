import asyncio, sys, json, base64, hashlib
from playwright.async_api import async_playwright
SEED = """(() => { let s = 12345; window.__seed = (n) => { s = n >>> 0; }; Math.random = () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; }; })();"""
async def run(path, tag, k0, frames_at):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        ctx = await b.new_context(viewport={'width':900,'height':506}, device_scale_factor=1)
        await ctx.add_init_script(SEED)
        pg = await ctx.new_page()
        errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { window.requestAnimationFrame = () => 0; }")
        await pg.wait_for_timeout(300)
        res = await pg.evaluate("""async ([k0, at]) => {
          const L = window.__rw; L.sfx.play = () => {}; L.startRun('sector', false, k0); window.__seed(777); L.bot = true; L.botMode = 'pro'; L.startRun('sector', false, k0); L.time = 0; window.__seed(777);
          const shots = {}; let t0 = performance.now(); let tot = 0;
          const last = Math.max(...at);
          for (let i = 1; i <= last; i++) { const a = performance.now(); L.step(1/60); L.render(); tot += performance.now() - a; if (at.includes(i)) shots[i] = document.getElementById('c').toDataURL('image/png'); }
          return {shots, msPerFrame: tot/last, hull: L.player.hull, ents: L.ents.length};
        }""", [k0, frames_at])
        for k,v in res['shots'].items():
            open(f'cmp_{tag}_{k0}_{k}.png','wb').write(base64.b64decode(v.split(',')[1]))
        print(tag, 'ms/frame', round(res['msPerFrame'],2), 'hull', res['hull'], 'ents', res['ents'], 'errs', errs)
        await b.close()
async def main():
    k0 = int(sys.argv[3]); at=[60, 120, 180]
    await run(sys.argv[1], 'A', k0, at); await run(sys.argv[2], 'B', k0, at)
asyncio.run(main())
