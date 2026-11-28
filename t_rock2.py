import asyncio, sys, json
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        pg = await b.new_page(viewport={'width':1280,'height':720})
        await pg.goto('file://'+path)
        await pg.wait_for_timeout(1500)
        r2 = await pg.evaluate("""async () => {
          const L = window.__rw; const log=[];
          L.startRun('sector', false, 1);
          await new Promise(r=>setTimeout(r,300));
          L.ents.length = 0; L.bolts.length = 0;
          const rock = L.spawnEnemy('rock', 0, 0, 20, 2.6);
          L.addBolt(false, [0.2, 0.1, 30], [0, 0, -18], 10, 0.3, 1.0, 'test');
          for (let i=0;i<8;i++){ await new Promise(r=>setTimeout(r,90)); const b=L.bolts.find(b=>b.src==='test'); log.push({rz:+rock.z.toFixed(1), rr: rock.r, alive:rock.alive, bz: b? +b.z.toFixed(1):null, bl:b?+b.life.toFixed(2):null, st:L.state, paused:L.paused}); }
          return log;
        }""")
        for x in r2: print(x)
        await b.close()
asyncio.run(main(sys.argv[1]))
