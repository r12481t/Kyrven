import asyncio, sys, base64
from playwright.async_api import async_playwright
SEED = """(() => { let s = 12345; Math.random = () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; }; })();"""
async def main(path, out):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        ctx = await b.new_context(viewport={'width':900,'height':506}, device_scale_factor=1); await ctx.add_init_script(SEED)
        pg = await ctx.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { window.requestAnimationFrame = () => 0; }"); await pg.wait_for_timeout(300)
        r = await pg.evaluate("""async () => { const L = window.__rw; L.sfx.play=()=>{}; L.cfg.view='first'; L.startRun('sector', false, 0); L.bot=false; L.dm=0.3;
          const shot=()=>{L.render(); return document.getElementById('c').toDataURL('image/png')}; const o=[];
          for (let i=0;i<20;i++){ L.step(1/60); } L.render(); o.push(shot());           // on the runway
          const camY0=L.r.cam.y;
          L.boostHeld=true; for (let i=0;i<260;i++){ L.step(1/60); L.render(); } L.boostHeld=false; o.push(shot());
          L.cfg.view='first'; L.fireHeld=true; L.lockHeld=false;
          for (let i=0;i<70;i++){ L.step(1/60); L.render(); } o.push(shot());           // flying, firing
          const gb=L.bolts.filter(b=>b.src==='gunner').length, pb=L.bolts.filter(b=>b.src==='player');
          const info={camY0, camY:L.r.cam.y, launchT:L.launchT, airfield:L.airfield, gunnerBolts:gb, playerBolt: pb[0]&&[pb[0].x-L.player.x, pb[0].y-L.player.y, pb[0].z, pb[0].vx, pb[0].vy], gun: L.gun&&{act:L.gun.act, tgt:!!L.gun.tgt}};
          // force a rocket warning
          L.spawnEnemy('rocket', L.player.x+1, -8, 0); const e=L.ents[L.ents.length-1]; e.state='tell'; e.st=0; e.tellDur=1.6; for(let i=0;i<50;i++){ L.step(1/60);} L.render(); o.push(shot());
          info.rocket={state:e.state, alive:e.alive};
          return {o, info}; }""")
        for i,v in enumerate(r['o']): open(f'{out}_{i}.png','wb').write(base64.b64decode(v.split(',')[1]))
        print(r['info']); print('errs', errs); await b.close()
asyncio.run(main(sys.argv[1], sys.argv[2]))
