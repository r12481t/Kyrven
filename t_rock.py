import asyncio, sys, json
from playwright.async_api import async_playwright
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        pg = await b.new_page(viewport={'width':1280,'height':720})
        errs=[]
        pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file://'+path)
        await pg.wait_for_timeout(1500)
        r = await pg.evaluate("""async () => {
          const L = window.__rw; const out = {};
          L.startRun('sector', false, 0);
          await new Promise(r=>setTimeout(r,300));
          L.paused = true;
          const kinds = {};
          const orig = L.spawnEnemy.bind(L);
          let cur = 0;
          L.spawnEnemy = function(k,...a){ kinds[cur] = kinds[cur] || {}; kinds[cur][k] = (kinds[cur][k]||0)+1; const e = orig(k,...a); e.alive=false; return e; };
          for (let k = 0; k < 6; k++) {
            for (let rep = 0; rep < 8; rep++) {
              cur = k; L.chapter = k; L.chScript(k);
              for (const it of L.script || []) { try { it.fn(); } catch(e) {} }
            }
          }
          return kinds;
        }""")
        print(json.dumps({k:{kk:vv for kk,vv in v.items() if kk in ('rocket','seeker','rock','gunner','drone')} for k,v in r.items()}))
        # bolt blocking test
        r2 = await pg.evaluate("""async () => {
          const L = window.__rw;
          L.startRun('sector', false, 1);
          await new Promise(r=>setTimeout(r,200));
          L.ents.length = 0; L.bolts.length = 0;
          const rock = L.spawnEnemy('rock', 0, 0, 20, 2.6);
          rock.vz = 0;
          L.addBolt(false, [0.2, 0.1, 30], [0, 0, -18], 10, 0.3, 1.0, 'test');
          L.addBolt(false, [5, 0, 30], [0, 0, -18], 10, 0.3, 1.0, 'test2');
          const n0 = L.bolts.length;
          rock.z = 20;
          await new Promise(r=>setTimeout(r,700));
          return {n0, n1: L.bolts.filter(b=>b.src==='test').length, n2: L.bolts.filter(b=>b.src==='test2').length};
        }""")
        print(json.dumps(r2)); print('pageerrors', errs)
        await b.close()
asyncio.run(main(sys.argv[1]))
