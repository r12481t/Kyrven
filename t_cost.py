import asyncio, sys
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        pg = await (await b.new_context(viewport={'width':844,'height':390})).new_page()
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { window.requestAnimationFrame = () => 0; }")
        r = await pg.evaluate("""() => { const L = window.__rw; L.sfx.play = () => {}; L.bot = true; L.botMode='pro'; L.startRun('sector', false, 1); for (let i=0;i<120;i++){L.step(1/60);L.render();}
          const m = (view) => { L.cfg.view = view; const t0 = performance.now(); for (let i=0;i<90;i++){L.step(1/60);L.render();} return (performance.now()-t0)/90; };
          const a = m('chase'), b = m('first'), a2 = m('chase'), b2 = m('first');
          const t0 = performance.now(); for (let i=0;i<90;i++){ L.drawCockpit(L.r.ctx, L.r); } const ck = (performance.now()-t0)/90;
          return {chase:[a,a2], first:[b,b2], cockpitOnly: ck}; }""")
        print(r); await b.close()
asyncio.run(main(sys.argv[1]))
