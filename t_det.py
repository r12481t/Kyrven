import asyncio, sys, json
from playwright.async_api import async_playwright
SEED = """(() => { let s = 12345; window.__seed = (n) => { s = n >>> 0; }; window.__rc = 0; Math.random = () => { window.__rc++; s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; }; })();"""
async def run(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        ctx = await b.new_context(viewport={'width':900,'height':506}); await ctx.add_init_script(SEED)
        pg = await ctx.new_page(); await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { window.requestAnimationFrame = () => 0; }"); await pg.wait_for_timeout(300)
        r = await pg.evaluate("""() => { const L = window.__rw; window.__seed(777); window.__rc=0; L.bot = true; L.botMode='pro'; L.sfx.play = () => {}; L.startRun('sector', false, 2); L.time = 0;
          const out=[]; for (let i=1;i<=200;i++){ L.step(1/60); L.render(); if ([1,2,5,10,20,50,100,200].includes(i)) out.push([i, window.__rc, +L.player.x.toFixed(4), L.ents.length, L.bolts.length, +L.time.toFixed(4), L.scriptI]); } return out; }""")
        await b.close(); return r
async def main():
    a = await run(sys.argv[1]); b = await run(sys.argv[1])
    for x,y in zip(a,b): print(x, y, 'SAME' if x==y else 'DIFF')
asyncio.run(main())
