import asyncio, sys, base64
from playwright.async_api import async_playwright
SEED = """(() => { let s = 12345; Math.random = () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; }; })();"""
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        ctx = await b.new_context(viewport={'width':900,'height':506}, device_scale_factor=1); await ctx.add_init_script(SEED)
        pg = await ctx.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { window.requestAnimationFrame = () => 0; }"); await pg.wait_for_timeout(300)
        r = await pg.evaluate("""async () => { const L = window.__rw; const plays=[]; const op=L.sfx.play.bind(L.sfx); L.sfx.play = (n,...a)=>{plays.push(n)}; L.cfg.view='first'; L.bot = true; L.botMode='pro'; L.startRun('sector', false, 1); L.time = 0; const o=[];
          for (let i=0;i<120;i++){ L.step(1/60); L.render(); }
          o.push(document.getElementById('c').toDataURL('image/png'));
          L.boostHeld = true; for (let i=0;i<40;i++){ L.step(1/60); L.render(); } o.push(document.getElementById('c').toDataURL('image/png'));
          L.boostHeld = false; for (let i=0;i<30;i++){ L.step(1/60); L.render(); }
          L.player.hull = L.player.max*0.2; L.doRoll(1); for (let i=0;i<12;i++){ L.step(1/60); L.render(); } o.push(document.getElementById('c').toDataURL('image/png'));
          return {o, plays: plays.filter(n=>n.startsWith('boost'))}; }""")
        for i,v in enumerate(r['o']): open(f'/home/claude/v9/cock_{i}.png','wb').write(base64.b64decode(v.split(',')[1]))
        print('boost sfx calls', r['plays']); print('errs', errs); await b.close()
asyncio.run(main(sys.argv[1]))
