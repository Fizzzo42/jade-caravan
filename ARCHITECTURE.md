# Jade Caravan - architecture & online plan

Jade Caravan is an original offline 3D MMORPG prototype (Godot 4.7, GL Compatibility, web export).
Everything (name, town of Lanmen, Reedwind Plain, creatures, skills, items, art, music, text) is original.

## Layers

```
core/   (pure gameplay, no scene nodes - runs headless, ready to move server-side)
  defs.gd       static data: classes, mastery trees, skills, creatures, zones, items, shops, NPCs
  rules.gd      derived stats (STR/INT/gear/buffs), damage formula, loot rolls, tooltips
  layout.gd     shared world layout + collision rects (town walls, gate, buildings)
  sim.gd        WorldSim: the authoritative world. players{pid}, mobs, drops, tick(dt), cmd(pid, {...}) -> "" | reason,
                events[] (dmg, miss, kill, loot, level, cast, aoe, msg ...), snapshot_for(pid)
  bot.gd        HuntBot ("Caravan Autopilot"): reads sim state and issues the same validated commands a player can
  save_game.gd  local JSON save in user:// (IndexedDB on the web)
client/ (presentation only)
  main.gd       title/creation, input -> sim.cmd, fixed-step sim loop (30 Hz, FPS-independent), events -> FX/audio/log
  world.gd      builds Lanmen + the plain from Layout and the Blender GLBs
  actors.gd     renders players/mobs/drops/NPCs from sim state, damage numbers, projectiles, rings, pillars
  hud.gd        HUD + windows (character, bag/equipment, skills, autopilot, shop, storage, smith, menu, help)
  audio.gd      synthesised SFX pool, rotating generative music pieces, wind ambience
```

The client never mutates gameplay state directly: every action is a command dictionary such as
`{"c": "skill", "id": "dragon_thrust", "target": 1042}` that `WorldSim.cmd` validates (range to NPC, gold, MP,
cooldowns, level, class restrictions) exactly as a server would. All state is plain Dictionaries/Arrays
(JSON-serialisable; Vector2 only inside the sim for mob/drop positions, players store `[x, z]`).

## Going online (plan)

1. **Server**: run `core/` unchanged in a headless Godot server (or port the same rules to TypeScript in a
   Cloudflare Durable Object per zone - the data is plain JSON, so `defs.gd` can be exported to JSON once).
   One `WorldSim` per zone instance; `add_player(pid, saved_dict)` on join.
2. **Protocol** (WebSocket): client -> server: the existing command dicts (+ sequence number).
   Server -> client: `snapshot_for(pid)` at 10 Hz (nearby mobs, drops, other players), plus the `events` array
   filtered by interest radius. Client interpolates positions (actors.gd already lerps).
3. **Authority**: the server owns RNG, damage, loot, XP, gold, inventory. Client prediction only for own movement.
4. **Persistence**: player dicts saved server-side (D1/KV/Postgres) instead of `user://`; bot settings stay a
   per-character JSON blob. The autopilot (`bot.gd`) can run server-side as a fair, rate-limited macro.
5. **Multiplayer rules already modelled**: drops have an `owner`; mobs track `dmg_by` per player (for kill credit /
   party XP later); NPC commands check distance; the loot filter supports "only my drops".
6. **Anti-abuse**: commands rate-limited per connection; server validates every command (already the design).

## Build / deploy
- `./export-web.sh` - Web export to build/web (fails if the paid GDAI addon ever ends up in the build;
  the export preset excludes `addons/*`, `tests/*`, `tools/*`).
- `deploy/prepare.sh` -> Cloudflare assets upload session (step1.js via the Cloudflare MCP) -> `deploy/finish.sh <result>`
  -> `deploy.js` (Worker upload). Worker `jade-caravan` serves the static files; `/index.wasm` from a br/gzip copy.
- Tests: `godot --headless --path project -s tests/sim_test.gd` (autopilot levelling, save round-trip),
  `tests/sim_test2.gd` (balance), `./shot.sh <scenario>` (screenshots), `uv run tools/webtest.py URL prefix` (live).
- Assets: `art/scripts/*.py` run inside Blender through the blender-mcp socket (`art/scripts/run.py`).
- Audio: `python3 tools/make_audio.py` (numpy synthesis, no samples).
