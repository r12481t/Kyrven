import asyncio, sys, json
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        pg = await b.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(1500)
        r = await pg.evaluate("""async () => { const L = window.__rw, S = L.sfx; await S.unlock(); await new Promise(r=>setTimeout(r,800));
          const o = {names: [...S.bufs.keys()].filter(k=>/laser|beam|swoop/.test(k)), variants: {bosslaser: S.bufs.get('bosslaser').length, beam: S.bufs.get('beam').length}};
          o.dur = {bosslaser: S.bufs.get('bosslaser')[0].duration, beam: S.bufs.get('beam')[0].duration, beamcharge: S.bufs.get('beamcharge')[0].duration};
          let started = 0; const orig = S.ctx.createBufferSource.bind(S.ctx); S.ctx.createBufferSource = () => { started++; return orig(); };
          for (let i=0;i<10;i++) S.play('swoop', 0.12, 1.5, 0.6); o.swoopStartedOutOf10 = started; started = 0;
          for (let i=0;i<10;i++) S.play('bosslaser', 0.85, 1); o.laserStartedOutOf10 = started;
          return o; }""")
        print(json.dumps(r)); print('errs', errs); await b.close()
asyncio.run(main(sys.argv[1]))
