import asyncio, sys, json, collections
from playwright.async_api import async_playwright
async def main(path, k0, secs):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader','--autoplay-policy=no-user-gesture-required'])
        ctx = await b.new_context(viewport={'width':800,'height':450}); pg = await ctx.new_page()
        await pg.goto('file://'+path); await pg.wait_for_timeout(2500)
        cdp = await ctx.new_cdp_session(pg)
        await pg.evaluate("(k0)=>{const L=window.__rw; L.bot=true; L.botMode='pro'; L.startRun('sector', false, k0);}", int(k0))
        await pg.wait_for_timeout(1500)
        await cdp.send('HeapProfiler.enable'); await cdp.send('HeapProfiler.startSampling', {'samplingInterval': 2048, 'includeObjectsCollectedByMajorGC': True, 'includeObjectsCollectedByMinorGC': True})
        await pg.wait_for_timeout(int(float(secs)*1000))
        prof = (await cdp.send('HeapProfiler.stopSampling'))['profile']
        agg = collections.Counter(); tot=0
        def walk(n):
            nonlocal tot
            cf = n['callFrame']; key=f"{cf['functionName'] or '(anon)'}:{cf['lineNumber']+1}"
            agg[key]+=n['selfSize']; tot+=n['selfSize']
            for c in n.get('children',[]): walk(c)
        walk(prof['head'])
        print('total MB', tot/1e6)
        for k,v in agg.most_common(30): print(f"{v/1e6:8.2f} MB {100*v/tot:5.1f}%  {k}")
        await b.close()
asyncio.run(main(sys.argv[1], sys.argv[2], sys.argv[3]))
