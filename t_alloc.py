import asyncio, sys, json
from playwright.async_api import async_playwright
async def main(path, k0):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--enable-precise-memory-info','--autoplay-policy=no-user-gesture-required'])
        pg = await b.new_page(viewport={'width':800,'height':450})
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        r = await pg.evaluate("""async (k0) => {
          const L = window.__rw; L.bot = true; L.botMode='pro'; L.startRun('sector', false, k0);
          await new Promise(r=>setTimeout(r,1500));
          let last = performance.memory.usedJSHeapSize, alloc = 0, frames = 0, gcs = 0;
          await new Promise(res => { const t0=performance.now(); const tick=()=>{ const m = performance.memory.usedJSHeapSize; if (m >= last) alloc += m-last; else gcs++; last = m; frames++; if (performance.now()-t0 < 12000) requestAnimationFrame(tick); else res(); }; requestAnimationFrame(tick); });
          return {frames, allocKBperFrame: +(alloc/frames/1024).toFixed(1), gcs, gcPerSec: +(gcs/12).toFixed(2)};
        }""", int(k0))
        print(json.dumps(r)); await b.close()
asyncio.run(main(sys.argv[1], sys.argv[2]))
