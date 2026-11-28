import asyncio, sys, json, collections
from playwright.async_api import async_playwright
K0 = int(sys.argv[2]) if len(sys.argv)>2 else 2
SECS = float(sys.argv[3]) if len(sys.argv)>3 else 15
async def main(path):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        ctx = await b.new_context(viewport={'width':960,'height':540})
        pg = await ctx.new_page()
        await pg.goto('file://'+path)
        await pg.wait_for_timeout(2500)
        cdp = await ctx.new_cdp_session(pg)
        await cdp.send('Profiler.enable'); await cdp.send('Profiler.setSamplingInterval', {'interval': 500})
        await pg.evaluate("([k0])=>{const L=window.__rw; L.bot=true; L.botMode='pro'; L.startRun('sector', false, k0);}", [K0])
        await pg.wait_for_timeout(1500)
        await cdp.send('Profiler.start')
        await pg.wait_for_timeout(int(SECS*1000))
        prof = (await cdp.send('Profiler.stop'))['profile']
        nodes = {n['id']: n for n in prof['nodes']}
        selft = collections.Counter(); total = 0
        dt = prof['timeDeltas']; samples = prof['samples']
        for sid, d in zip(samples, dt):
            n = nodes[sid]; cf = n['callFrame']
            key = f"{cf['functionName'] or '(anon)'}:{cf['lineNumber']+1}"
            selft[key] += d; total += d
        print('total ms', total/1000)
        for k,v in selft.most_common(28): print(f"{v/1000:8.1f} ms {100*v/total:5.1f}%  {k}")
        await b.close()
asyncio.run(main(sys.argv[1]))
