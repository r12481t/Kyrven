import asyncio, sys, json
from playwright.async_api import async_playwright
async def run(path, k0, mode, seed, maxsteps):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        ctx = await b.new_context(viewport={'width':800,'height':450}); 
        await ctx.add_init_script("(()=>{let s=1;window.__seed=(n)=>{s=n>>>0};Math.random=()=>{s=(s*1664525+1013904223)>>>0;return s/4294967296}})();")
        pg = await ctx.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2000)
        await pg.evaluate("() => { window.requestAnimationFrame = () => 0; }"); await pg.wait_for_timeout(200)
        r = await pg.evaluate("""([k0, mode, seed, maxsteps]) => { const L = window.__rw; L.sfx.play = () => {}; window.__seed(seed); L.bot = true; L.botMode = mode; L.dm = 1.3;
          L.startRun('sector', false, k0); L.time = 0; const log = []; let lastCh = L.chapter, lastSt = L.state, hullLost = 0, lastH = L.player.hull, picks = 0, ex = null, rollPerks = {};
          let i = 0; for (; i < maxsteps; i++) { try { L.step(1/60); } catch (e) { ex = String(e && e.stack || e).slice(0, 400); break; }
            if (L.chapter !== lastCh) { log.push(['ch', lastCh, '->', L.chapter, 't', +(i/60).toFixed(0), 'hull', L.player.hull]); lastCh = L.chapter; }
            if (L.state !== lastSt) { log.push(['st', lastSt, '->', L.state, 't', +(i/60).toFixed(0)]); lastSt = L.state; }
            if (L.player.hull < lastH) hullLost += lastH - L.player.hull; lastH = L.player.hull;
            if (L.state === 'dead' || L.state === 'over' || L.state === 'fail' || L.state === 'win' || L.state === 'results') { break; } }
          const ups = L.ups || {};
          return { endState: L.state, chapter: L.chapter, steps: i, secs: +(i/60).toFixed(0), hull: L.player.hull, hullLost, ups, ex, log: log.slice(0, 40) }; }""", [k0, mode, seed, maxsteps])
        await b.close(); return r, errs
async def main():
    path, k0, mode, seed, maxsteps = sys.argv[1], int(sys.argv[2]), sys.argv[3], int(sys.argv[4]), int(sys.argv[5])
    r, errs = await run(path, k0, mode, seed, maxsteps)
    print(sys.argv[1].split('/')[-1], mode, 'seed',seed, 'end', r['endState'], 'ch', r['chapter'], 'secs', r['secs'], 'hullLost', round(r['hullLost']), 'ex', r['ex'], 'errs', errs)
asyncio.run(main())
