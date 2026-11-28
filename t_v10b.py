import asyncio, sys, base64
from playwright.async_api import async_playwright
SEED = """(() => { let s = 12345; Math.random = () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; }; })();"""
async def main(path, out):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        ctx = await b.new_context(viewport={'width':900,'height':506}); await ctx.add_init_script(SEED)
        pg = await ctx.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { window.requestAnimationFrame = () => 0; }"); await pg.wait_for_timeout(300)
        r = await pg.evaluate("""async () => { const L = window.__rw; L.sfx.play=()=>{}; L.cfg.view=(window.__V||'first'); L.startRun('sector', false, 1); L.bot=false; L.dm=0.2;
          const shot=()=>{L.render(); return document.getElementById('c').toDataURL('image/png')}; const o=[];
          for (let i=0;i<100;i++){ L.step(1/60); L.ents.length=0; } o.push(shot());
          L.fireHeld=true; for (let i=0;i<9;i++){ L.step(1/60); L.ents.length=0; L.render(); } o.push(shot());
          // gunner demo: add a target far ahead
          L.fireHeld=false; L.bolts.length=0; L.spawnEnemy('drone', 3, 1, 40); const e=L.ents[L.ents.length-1]; e.state='hold'; e.hold=1e9;
          for (let i=0;i<14;i++){ L.step(1/60); e.z=40; e.x=3; e.y=1; L.render(); } o.push(shot());
          return {o, gb:L.bolts.filter(b=>b.src==='gunner').length}; }""")
        for i,v in enumerate(r['o']): open(f'{out}_{i}.png','wb').write(base64.b64decode(v.split(',')[1]))
        print(r['gb'], errs); await b.close()
asyncio.run(main(sys.argv[1], sys.argv[2]))
