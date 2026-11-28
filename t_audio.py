import asyncio, sys, json
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        pg = await b.new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path); await pg.wait_for_timeout(1500)
        r = await pg.evaluate("""async () => { const L = window.__rw, S = L.sfx; await S.unlock(); await new Promise(r=>setTimeout(r,800));
          const o = {ready: S.ready, state: S.ctx && S.ctx.state, names: [...S.bufs.keys()].length, variants: {shoot: S.bufs.get('shoot').length, boom: S.bufs.get('boom').length}};
          // spam enemyshoot 20x at the same moment
          let started = 0; const orig = S.ctx.createBufferSource.bind(S.ctx); S.ctx.createBufferSource = () => { started++; return orig(); };
          for (let i=0;i<20;i++) S.play('enemyshoot', 0.8, 1, 0.03, 0.3);
          o.enemyshootStartedOutOf20 = started; started = 0;
          await new Promise(r=>setTimeout(r,120));
          for (let i=0;i<30;i++) S.play(['hit','boom','tink','shoot','ring'][i%5], 0.8, 1, 0.0);
          o.mixedStarted = started; o.total = S.total; o.busAgain = S.busA.gain.value;
          S.play('boombig',1,1); o.duckedA = S.busA.gain.value;
          return o; }""")
        print(json.dumps(r)); print('errs', errs); await b.close()
asyncio.run(main(sys.argv[1]))
