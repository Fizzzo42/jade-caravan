import assert from "node:assert/strict";
import { startGame } from "./web.mjs";
const K = "__jc";
const g = await startGame();
const cmd = (t, c) => t.page.evaluate((c) => window.__jcCmd(c), c);
try {
  const d = await g.open("desktop", "/", { context: { viewport: { width: 1280, height: 720 } } });
  await d.waitState(K, (s) => s.ready, "boot");
  await cmd(d, "new glaive");
  const s = await d.waitState(K, (s) => s.playing, "character created");
  await d.page.waitForTimeout(1500);
  await d.page.mouse.click(640, 250);
  await d.waitState(K, (n) => Math.hypot(n.pos[0] - s.pos[0], n.pos[1] - s.pos[1]) > 1, "click to move", 40000);
  await cmd(d, "teleport -12 42");
  await cmd(d, "bot");
  await d.waitState(K, (n) => n.bot, "autopilot on", 20000);
  for (const w of ["char", "bag", "skills", "bot"]) { await cmd(d, "open " + w); await d.page.waitForTimeout(400); await cmd(d, "close"); }
  await cmd(d, 'cmd {"c":"hotbar","slot":0,"entry":{"t":"item","id":"hp_s"}}');
  await cmd(d, "save");
  await d.page.waitForTimeout(1500);
  assert.ok(await d.page.evaluate(() => !!localStorage.getItem("jade_caravan_save")), "saved to localStorage");
  await d.page.reload();
  await d.waitState(K, (n) => n.ready && !n.playing, "reboot");
  await cmd(d, "continue");
  await d.waitState(K, (n) => n.playing && n.pos[1] > 30, "save restored", 40000);
  await d.finish();

  const m = await g.open("mobile");
  await m.waitState(K, (n) => n.ready, "mobile boot");
  await cmd(m, "new bow");
  await m.waitState(K, (n) => n.playing && n.mobs > 0, "mobile playing", 40000);
  await m.finish();
  console.log("PASS web smoke");
} finally { await g.stop(); }
