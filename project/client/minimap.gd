extends Control
## Top-right minimap: town walls, gate, creatures, loot, NPCs, autopilot circle.
var sim: WorldSim
var pid := 1
var bot: HuntBot
var scale_m := 1.1   # pixels per metre

func _draw() -> void:
	if sim == null or not sim.players.has(pid): return
	var sz := size; var c := sz / 2.0
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.12, 0.09, 0.06, 0.8))
	var me := sim.pos_of(pid)
	var f := func(w: Vector2) -> Vector2: return c + (w - me) * scale_m
	# plain + town
	var tl: Vector2 = f.call(Vector2(-Defs.TOWN_HALF, -Defs.TOWN_HALF))
	draw_rect(Rect2(tl, Vector2(Defs.TOWN_HALF * 2, Defs.TOWN_HALF * 2) * scale_m), Color(0.45, 0.38, 0.3, 0.8))
	draw_rect(Rect2(tl, Vector2(Defs.TOWN_HALF * 2, Defs.TOWN_HALF * 2) * scale_m), Color(0.85, 0.65, 0.35), false, 2.0)
	var gs: Vector2 = f.call(Vector2(-Defs.GATE_HALF, Defs.TOWN_HALF))
	draw_line(gs, gs + Vector2(Defs.GATE_HALF * 2 * scale_m, 0), Color(0.3, 0.25, 0.2), 3.0)
	if bot.s["enabled"] or true:
		draw_arc(f.call(bot.center()), float(bot.s["radius"]) * scale_m, 0, TAU, 40, Color(0.4, 0.85, 1.0, 0.7 if bot.s["enabled"] else 0.3), 1.5)
	for k in Defs.NPCS: draw_circle(f.call(Defs.NPCS[k]["pos"]), 2.5, Color(1.0, 0.85, 0.3))
	for d in sim.drops.values(): draw_circle(f.call(d["pos"]), 1.8, Color(1, 1, 0.6))
	for m in sim.mobs.values():
		if not m["alive"]: continue
		var col := Color(1.0, 0.35, 0.25) if Defs.MOBS[m["kind"]]["aggro"] > 0 else Color(0.95, 0.9, 0.85)
		if Defs.MOBS[m["kind"]].get("unique", false): col = Color(1, 0.55, 0.1); draw_circle(f.call(m["pos"]), 4.0, col); continue
		draw_circle(f.call(m["pos"]), 2.0, col)
	var fa: float = sim.rt[pid]["facing"]
	var dir := Vector2(sin(fa), cos(fa))
	draw_colored_polygon(PackedVector2Array([c + dir * 7, c + dir.rotated(2.5) * 5, c + dir.rotated(-2.5) * 5]), Color(0.4, 1.0, 0.5))
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.8, 0.6, 0.3), false, 2.0)
	var where := Defs.TOWN if Layout.in_town(me) else Defs.FIELD
	draw_string(UiKit.font_b, Vector2(6, sz.y - 6), "%s  (%d, %d)" % [where, me.x, me.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.9, 0.7))
