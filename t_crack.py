import asyncio, sys, base64
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        ctx = await b.new_context(viewport={'width':900,'height':506}); pg = await ctx.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { window.requestAnimationFrame = () => 0; }"); await pg.wait_for_timeout(300)
        r = await pg.evaluate("""() => { const L = window.__rw; L.sfx.play=()=>{}; L.cfg.view='first'; L.startRun('sector', false, 1); L.dm=0.2;
          for (let i=0;i<100;i++){ L.step(1/60); L.ents.length=0; }
          L.player.hull = L.player.max*0.2; L.hurtVig = 1; L.render(); const a=document.getElementById('c').toDataURL('image/png');
          // gunner accuracy: count hits on a static target
          L.hurtVig=0; L.player.hull=L.player.max; L.bolts.length=0; L.spawnEnemy('drone', 2, 1, 40); const e=L.ents[L.ents.length-1]; e.state='hold'; e.hold=1e9; e.hp=1e5;
          let shots=0, hits=0; const hp0=()=>e.hp;
          for (let i=0;i<600;i++){ L.step(1/60); L.ents=L.ents.filter(q=>q===e); e.z=40; e.x=2; e.y=1; e.alive=true; }
          return {a, hpLost: 1e5-e.hp, gbolts: L.bolts.filter(b=>b.src==='gunner').length}; }""")
        open('/home/claude/v9/crack.png','wb').write(base64.b64decode(r['a'].split(',')[1])); print(r['hpLost'], errs); await b.close()
asyncio.run(main(sys.argv[1]))
