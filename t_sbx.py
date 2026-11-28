import asyncio
from playwright.async_api import async_playwright
async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
        pg = await (await b.new_context(viewport={'width':1000,'height':620})).new_page(); errs=[]; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('file:///home/claude/cockpit_pack/cockpit_sandbox.html'); await pg.wait_for_timeout(800)
        await pg.fill('#hull','20') if False else None
        await pg.evaluate("()=>{document.getElementById('hull').value=20;document.getElementById('boosting').checked=true;document.getElementById('bank').value=40}")
        await pg.wait_for_timeout(500); await pg.screenshot(path='/home/claude/v9/sbx.png'); print('errs', errs); await b.close()
asyncio.run(main())
