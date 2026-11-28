import asyncio, sys
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        ctx = await b.new_context(viewport={'width':800,'height':450})
        await ctx.add_init_script("(()=>{let s=1;window.__seed=(n)=>{s=n>>>0};Math.random=()=>{s=(s*1664525+1013904223)>>>0;return s/4294967296}})();")
        pg = await ctx.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2000)
        r = await pg.evaluate("""() => { const L = window.__rw; L.sfx.play = () => {}; window.__seed(1); L.bot = true; L.botMode = 'pro'; L.dm = 1.3;
          L.startRun('sector', false, 0); L.time = 0; let i = 0; for (; i < 150000; i++) { L.step(1/60); if (L.state === 'over') break; }
          const g = L.result, ships = []; for (let k = 0; k < 6; k++) { try { ships.push(L.shipState(k)); } catch (e) { ships.push('x'); } }
          const camp = L.loadCamp();
          return { state: L.state, victory: g && g.victory, mode: g && g.mode, chapter: g && g.chapter, title: document.getElementById('overTitle').textContent, note: document.getElementById('overNote').textContent, cleared: camp.cleared, ships, prac: [...document.querySelectorAll('#pHal,#pCor,#pBul,#pMae,#pLan,#pDre')].map(e => getComputedStyle(e).display) }; }""")
        print(r); print('errs', errs); await b.close()
asyncio.run(main(sys.argv[1]))
