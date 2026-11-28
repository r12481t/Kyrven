import asyncio, sys, json
from playwright.async_api import async_playwright
K0 = int(sys.argv[2]) if len(sys.argv)>2 else 2
SECS = float(sys.argv[3]) if len(sys.argv)>3 else 20
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--enable-precise-memory-info','--autoplay-policy=no-user-gesture-required'])
        pg = await b.new_page(viewport={'width':960,'height':540})
        errs=[]
        pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path)
        await pg.wait_for_timeout(2500)
        r = await pg.evaluate("""async ([k0, secs]) => {
          const L = window.__rw; const T = {}; const N = {};
          const wrap = (obj, name, label) => { const f = obj[name]; if (!f) return; obj[name] = function(...a){ const t0 = performance.now(); const r = f.apply(this, a); const d = performance.now()-t0; T[label]=(T[label]||0)+d; N[label]=(N[label]||0)+1; return r; }; };
          wrap(L,'step','step'); wrap(L,'render','render'); wrap(L,'paintSky','paintSky'); wrap(L.r,'draw','r.draw'); wrap(L,'drawDust','drawDust'); wrap(L,'drawHud','drawHud'); wrap(L,'pushBolts','pushBolts'); wrap(L.pl,'draw','pl.draw'); wrap(L.pl,'watch','pl.watch');
          L.bot = true; L.botMode = 'pro';
          L.startRun('sector', false, k0);
          const mem0 = performance.memory ? performance.memory.usedJSHeapSize : 0;
          let frames = 0, gcs = 0, lastMem = mem0, maxFrame = 0, over20 = 0, over33 = 0, lastT = performance.now();
          const ft = [];
          await new Promise(res => { const t0 = performance.now(); const tick = () => { const now = performance.now(); const dt = now - lastT; lastT = now; frames++; ft.push(dt); if (dt>maxFrame) maxFrame=dt; if (dt>20) over20++; if (dt>33) over33++; if (performance.memory){ const m = performance.memory.usedJSHeapSize; if (m < lastMem - 200000) gcs++; lastMem = m; } if (now - t0 < secs*1000) requestAnimationFrame(tick); else res(); }; requestAnimationFrame(tick); });
          const memEnd = performance.memory ? performance.memory.usedJSHeapSize : 0;
          ft.sort((a,b)=>a-b);
          const out = { frames, secs, fps: frames/secs, p50: ft[Math.floor(ft.length*0.5)], p95: ft[Math.floor(ft.length*0.95)], max: maxFrame, over20, over33, gcs, state: L.state, hull: L.player.hull, ents: L.ents.length, bolts: L.bolts.length, plFps: L.fps, lvl: L.pl && L.pl.lvl };
          out.ms = {}; for (const k in T) out.ms[k] = +(T[k]/Math.max(1,N['render']||frames)).toFixed(3);
          out.heapGrowthPerFrameKB = +(((memEnd-mem0)/frames)/1024).toFixed(2);
          return out;
        }""", [K0, SECS])
        print(json.dumps(r, indent=1)); print('pageerrors', errs)
        await b.close()
asyncio.run(main(sys.argv[1]))
