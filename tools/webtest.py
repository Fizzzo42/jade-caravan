# /// script
# dependencies = ["playwright==1.55.0"]
# ///
# usage: uv run tools/webtest.py URL PREFIX  -> shots/PREFIX_*.png, prints PASS/FAIL lines
import asyncio, sys, json
from playwright.async_api import async_playwright
URL = sys.argv[1].rstrip('/'); PFX = sys.argv[2]; OUT = "/workspace/silk-road-mmo/shots"
def ok(name, cond, info=""): print(("PASS " if cond else "FAIL ") + name, info, flush=True)
async def st(pg):
    s = await pg.evaluate("window.__jc ? JSON.stringify(window.__jc) : null"); return json.loads(s) if s else None
async def wait(pg, pred, n=120):
    s = None
    for _ in range(n):
        s = await st(pg)
        if s and pred(s): return s
        await pg.wait_for_timeout(500)
    return s
def dist(a, b): return ((a[0]-b[0])**2 + (a[1]-b[1])**2) ** 0.5
async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path="/usr/bin/google-chrome", args=["--no-sandbox", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist", "--autoplay-policy=no-user-gesture-required"])
        pg = await b.new_page(viewport={"width": 1280, "height": 720})
        errs = []
        pg.on("console", lambda m: errs.append(m.text) if m.type == "error" else None)
        pg.on("pageerror", lambda e: errs.append(str(e)))
        resp = await pg.goto(URL + "/", wait_until="load", timeout=120000)
        ok("page loads", resp and resp.ok, str(resp.status if resp else None))
        s = await wait(pg, lambda s: s.get("ready"), 240)
        ok("game boots", s and s.get("ready"))
        await pg.wait_for_timeout(3000); await pg.screenshot(path=f"{OUT}/{PFX}_title.png")
        await pg.evaluate("window.__jcCmd('new glaive')")
        s = await wait(pg, lambda s: s.get("playing"), 60)
        ok("character created & playing", s and s.get("playing"), json.dumps(s)[:200])
        p0 = s["pos"]
        await pg.mouse.click(640, 250)
        s = await wait(pg, lambda s: dist(s["pos"], p0) > 1.0, 40)
        ok("click-to-move", dist(s["pos"], p0) > 1.0, str(s["pos"]))
        await pg.evaluate("window.__jcCmd('teleport -12 42')"); await pg.wait_for_timeout(1000)
        await pg.evaluate("window.__jcCmd('bot')")
        s = await wait(pg, lambda s: s.get("kills", 0) >= 2, 160)
        ok("autopilot hunts (2+ kills)", s and s.get("kills", 0) >= 2, json.dumps(s)[:240])
        await pg.screenshot(path=f"{OUT}/{PFX}_hunt.png")
        await pg.evaluate("window.__jcCmd('open bot')"); await pg.wait_for_timeout(2500)
        await pg.screenshot(path=f"{OUT}/{PFX}_bot.png")
        await pg.evaluate("window.__jcCmd('save')"); await pg.wait_for_timeout(5000)
        await pg.reload(wait_until="load"); s = await wait(pg, lambda s: s.get("ready"), 240)
        await pg.evaluate("window.__jcCmd('continue')"); s = await wait(pg, lambda s: s.get("playing"), 60)
        ok("save persists across reload", s and s.get("playing") and s.get("kills", 0) >= 2, json.dumps(s)[:160])
        bad = [e for e in errs if "favicon" not in e]
        ok("no console errors", not bad, "; ".join(bad[:3]))
        await b.close()
asyncio.run(main())
