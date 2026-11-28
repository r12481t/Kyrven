import asyncio, sys, base64, json
from playwright.async_api import async_playwright
SEED = """(() => { let s = 12345; Math.random = () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; }; })();"""
async def main(path, boss, out, frames):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        ctx = await b.new_context(viewport={'width':900,'height':506}, device_scale_factor=1); await ctx.add_init_script(SEED)
        pg = await ctx.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        await pg.evaluate("() => { window.requestAnimationFrame = () => 0; }")
        r = await pg.evaluate("""([boss, frames]) => { const L = window.__rw; L.sfx.play = () => {}; L.bot = true; L.botMode='pro'; L.startRun(boss); const o=[], info=[]; const last=Math.max(...frames);
          for (let i=1;i<=last;i++){ if (i===305) { L.boss.core.alive=false; L.boss.core.hp=0; } L.step(1/60); L.render(); if (frames.includes(i)) { o.push(document.getElementById('c').toDataURL('image/png')); const bs = L.ents.find(e=>e.kind==='boss'); info.push([i, L.state, bs? (bs.state||bs.phase) : null, bs? Math.round(bs.hp):null]); } }
          return {o, info}; }""", [boss, frames])
        for i,v in enumerate(r['o']): open(f'{out}_{i}.png','wb').write(base64.b64decode(v.split(',')[1]))
        print(r['info']); print('errs', errs); await b.close()
asyncio.run(main(sys.argv[1], sys.argv[2], sys.argv[3], json.loads(sys.argv[4])))
