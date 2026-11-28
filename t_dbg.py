import asyncio
from playwright.async_api import async_playwright
async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        pg = await (await b.new_context(viewport={'width':900,'height':506})).new_page()
        await pg.goto('file:///home/claude/v9/dev.html'); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { window.requestAnimationFrame = () => 0; }")
        r = await pg.evaluate("""() => { const L = window.__rw; L.sfx.play = () => {}; L.cfg.view='first'; L.startRun('sector', false, 1); for (let i=0;i<60;i++){L.step(1/60);L.render();}
          const t = L._ckT; const x = t.getContext('2d'); const px = (a,b)=>Array.from(x.getImageData(a,b,1,1).data);
          return {w:t.width,h:t.height, center:px(t.width/2,t.height*0.4), left:px(t.width*0.02,t.height*0.5), open:px(t.width*0.3,t.height*0.3), main: Array.from(document.getElementById('c').getContext('2d').getImageData(450,200,1,1).data), view: L.cfg.view}; }""")
        print(r); await b.close()
asyncio.run(main())
