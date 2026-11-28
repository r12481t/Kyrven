import asyncio, sys
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        pg = await (await b.new_context(viewport={'width':900,'height':506})).new_page()
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { window.requestAnimationFrame = () => 0; }")
        for z in (20,40):
          r = await pg.evaluate("""(Z) => { const L = window.__rw; L.sfx.play=()=>{}; L.startRun('sector', false, 1); L.dm=0.01;
            for (let i=0;i<60;i++){ L.step(1/60); } L.ents.length=0; L.player.hull=1e5; L.player.max=1e5;
            L.spawnEnemy('drone', 2, 1, Z); const e=L.ents[L.ents.length-1]; e.state='hold'; e.hold=1e9; e.hp=1e5;
            let shots=0, mind=[]; const oa=L.addBolt.bind(L); L.addBolt=function(...a){ if(a[6]==='gunner') shots++; return oa(...a); };
            for (let i=0;i<600;i++){ L.step(1/60); L.ents=L.ents.filter(q=>q===e); e.z=Z; e.x=2; e.y=1; e.alive=true; e.hp=Math.max(e.hp,1e4); for(const b of L.bolts) if(b.src==='gunner'&&b.z>Z-2&&b.z<Z+2) mind.push(Math.hypot(b.x-e.x,b.y-e.y)); }
            mind.sort((a,b)=>a-b); return {shots, n:mind.length, med:mind[Math.floor(mind.length/2)], lost: 1e5-e.hp, hpnow:e.hp, tgt: !!(L.gun&&L.gun.tgt), r:e.r}; }""", z)
          print(z, r)
        await b.close()
asyncio.run(main(sys.argv[1]))
