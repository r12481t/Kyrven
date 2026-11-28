import asyncio, sys, base64, json
from playwright.async_api import async_playwright
SEED = """(() => { let s = 12345; window.__seed = (n) => { s = n >>> 0; }; Math.random = () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; }; })();"""
async def main(path, view):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        ctx = await b.new_context(viewport={'width':900,'height':506}, device_scale_factor=1); await ctx.add_init_script(SEED)
        pg = await ctx.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { window.requestAnimationFrame = () => 0; }"); await pg.wait_for_timeout(300)
        out = await pg.evaluate("""async ([view]) => { const L = window.__rw; L.sfx.play = () => {}; window.__seed(5); L.cfg.view = view; L.startRun('sector', false, 1); L.time = 0;
          for (let i = 0; i < 200; i++) L.step(1/60);
          const shots = [], log = [];
          // rock dead ahead of the camera line, closing at 20 u/s
          const A = L.player; L.ents.length = 0; const r = L.spawnEnemy('rock', A.x * 0.62, A.y * 0.5 + 1.5, 8, 3.0); r.dx = 0; r.dy = 0;
          for (let i = 0; i < 70; i++) { L.step(1/60); if (i % 10 === 5) { L.render(); shots.push(L.r.canvas.toDataURL('image/png')); log.push([i, +r.z.toFixed(1), +L.r.cam.x.toFixed(2), +L.r.cam.y.toFixed(2), r.alive, L.r.count]); } }
          return { shots, log }; }""", [view])
        for i, v in enumerate(out['shots']): open(f'cam_{view}_{i}.png', 'wb').write(base64.b64decode(v.split(',')[1]))
        print(json.dumps(out['log'])); print('errs', errs); await b.close()
asyncio.run(main(sys.argv[1], sys.argv[2]))
