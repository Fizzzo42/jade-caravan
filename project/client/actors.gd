extends Node3D
## Renders sim entities (players, mobs, drops, NPCs) and combat effects. Read-only view of WorldSim.
var world: Node3D
var sim: WorldSim
var views := {}       # entity id -> {node, model, label, bar, bar_bg, kind, t}
var drop_views := {}
var npc_views := {}
var target_ring: MeshInstance3D
var move_marker: MeshInstance3D
var hover_id := -1
var _font: Font

func setup(w: Node3D, s: WorldSim) -> void:
	world = w; sim = s
	_font = load("res://fonts/AlegreyaSans-Bold.ttf")
	target_ring = _ring(0.9, Color(1, 0.3, 0.2)); add_child(target_ring); target_ring.visible = false
	move_marker = _ring(0.4, Color(1, 0.9, 0.4)); add_child(move_marker); move_marker.visible = false
	for k in Defs.NPCS:
		var d: Dictionary = Defs.NPCS[k]
		var n := Node3D.new(); add_child(n)
		var m: Node3D = world.model(d["model"]); n.add_child(m); m.rotation.y = PI
		n.position = Vector3(d["pos"].x, 0, d["pos"].y)
		n.rotation.y = atan2(-d["pos"].x, -(d["pos"].y - 12.0)) + PI if k != "guard" else PI
		var lb := _label(d["name"], Color(1.0, 0.85, 0.45), 2.45); n.add_child(lb)
		var tag := _label({"shop": "[Merchant]", "storage": "[Storage]", "teleport": "[Waystone]", "talk": "[Talk]"}[d["role"]], Color(0.75, 0.9, 1.0), 2.2, 34); n.add_child(tag)
		_pick_body(n, 8, 0.6, 2.0, k)
		npc_views[k] = n
	spawn_folk()

# --- townsfolk: purely visual walkers that make Lanmen feel alive (not part of the simulation)
var folk: Array = []
const FOLK_POINTS := [Vector2(0, 24), Vector2(0, 12), Vector2(-3, 4), Vector2(3, 4), Vector2(0, -6), Vector2(-14, -8), Vector2(14, -8), Vector2(-14, 12), Vector2(14, 12), Vector2(-6, 18), Vector2(6, 18)]
func spawn_folk() -> void:
	var models := ["npc_tailor", "npc_herbal", "npc_keeper", "npc_smith", "npc_sage"]
	for i in range(9):
		var n := Node3D.new(); add_child(n)
		var m: Node3D = world.model(models[i % models.size()]); n.add_child(m); m.scale = Vector3.ONE * randf_range(0.85, 1.0)
		var p: Vector2 = FOLK_POINTS[randi() % FOLK_POINTS.size()]
		n.position = Vector3(p.x, 0, p.y)
		folk.append({"n": n, "m": m, "to": p, "wait": randf_range(0, 6), "t": randf() * 10})

func _folk_tick(dt: float) -> void:
	for f in folk:
		var n: Node3D = f["n"]
		if f["wait"] > 0:
			f["wait"] -= dt; f["m"].position.y = 0; continue
		var cur := Vector2(n.position.x, n.position.z)
		var d: Vector2 = f["to"] - cur
		if d.length() < 0.3:
			f["to"] = FOLK_POINTS[randi() % FOLK_POINTS.size()] + Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5)); f["wait"] = randf_range(2, 9); continue
		var step := d.normalized() * minf(d.length(), 1.6 * dt)
		n.position += Vector3(step.x, 0, step.y)
		n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.y) + PI, dt * 6)
		f["t"] += dt * 8; f["m"].position.y = abs(sin(f["t"])) * 0.05

func _ring(r: float, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = r * 0.82; t.outer_radius = r; t.rings = 32; t.ring_segments = 4
	m.mesh = t; m.scale = Vector3(1, 0.05, 1)
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.albedo_color = c
	mat.emission_enabled = true; mat.emission = c; m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func _label(t: String, c: Color, y: float, size: int = 44) -> Label3D:
	var l := Label3D.new(); l.text = t; l.modulate = c; l.position.y = y; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font = _font; l.font_size = size; l.outline_size = 10; l.outline_modulate = Color(0, 0, 0, 0.85); l.pixel_size = 0.009
	l.no_depth_test = false; l.fixed_size = false
	return l

func _pick_body(n: Node3D, layer: int, r: float, h: float, meta) -> void:
	var b := StaticBody3D.new(); b.collision_layer = layer; b.collision_mask = 0
	var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = r; cap.height = maxf(h, r * 2.0)
	cs.shape = cap; cs.position.y = h / 2.0; b.add_child(cs); b.set_meta("id", meta); n.add_child(b)

func _bar(parent: Node3D, y: float) -> Array:
	var res := []
	for c in [Color(0, 0, 0, 0.75), Color(0.85, 0.15, 0.1)]:
		var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(1.2, 0.12); q.mesh = qm
		var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.albedo_color = c
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mat.billboard_keep_scale = true; mat.no_depth_test = true
		mat.render_priority = 1 if res.size() == 1 else 0
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		q.material_override = mat; q.position.y = y; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(q); res.append(q)
	return res

func _make_player(pid: int) -> Dictionary:
	var p: Dictionary = sim.players[pid]
	var n := Node3D.new(); add_child(n)
	var m: Node3D = world.model(Defs.CLASSES[p["cls"]]["model"]); n.add_child(m)
	var lb := _label(p["name"], Color(0.85, 1.0, 0.85), 2.4); n.add_child(lb)
	var chant := _ring(0.8, Color(0.4, 0.9, 1.0)); n.add_child(chant); chant.visible = false
	return {"node": n, "model": m, "label": lb, "kind": "player", "t": 0.0, "atk": 0.0, "chant": chant}

func _make_mob(m: Dictionary) -> Dictionary:
	var md: Dictionary = Defs.MOBS[m["kind"]]
	var n := Node3D.new(); add_child(n)
	var model: Node3D = world.model(md["model"]); n.add_child(model)
	var hgt: float = {"hopper": 1.2, "fox": 1.3, "vulture": 1.9, "boar": 2.1, "skink": 1.0, "tuskara": 4.2, "greywhisker": 1.7, "scorpion": 1.7, "ram": 1.6}.get(m["kind"], 1.5)
	var lb := _label("%s  Lv %d" % [md["name"], m["level"]], Color.WHITE, hgt + 0.55, 40 if not md.get("unique", false) else 54); n.add_child(lb)
	var bars := _bar(n, hgt + 0.3)
	_pick_body(n, 2, 2.2 if m["kind"] == "tuskara" else 0.8, hgt, m["id"])
	var parts := {}
	for c in model.find_children("*", "Node3D", true, false):
		var nm := String(c.name)
		if nm.begins_with("leg_") or nm in ["head", "tail", "wing_l", "wing_r", "body"]: parts[nm] = c
	return {"node": n, "model": model, "label": lb, "bar_bg": bars[0], "bar": bars[1], "kind": "mob", "t": randf() * 10.0, "atk": 0.0, "hgt": hgt, "dead_t": 0.0, "parts": parts, "amp": 0.0}

## Procedural rig: models export joints as separate meshes (legs/head/tail/wings) pivoted at the joint.
const LEG_PHASE := {"leg_fl": 0.0, "leg_br": 0.0, "leg_fr": PI, "leg_bl": PI, "leg_ml": PI, "leg_mr": 0.0}
func _animate(v: Dictionary, m: Dictionary, dt: float) -> void:
	var P: Dictionary = v["parts"]
	if P.is_empty(): return
	var mv: bool = m["moving"] and m["alive"]
	v["amp"] = lerpf(float(v["amp"]), 1.0 if mv else 0.0, minf(1.0, dt * 8.0))
	var a: float = v["amp"]; var t: float = v["t"]; var atk := sin(float(v["atk"]) * PI)
	for k in LEG_PHASE:
		if P.has(k): (P[k] as Node3D).rotation.x = sin(t + LEG_PHASE[k]) * 0.6 * a
	if P.has("head"):
		var h: Node3D = P["head"]
		h.rotation.x = sin(t * 2.0) * 0.06 * a + sin(t * 0.9) * 0.05 * (1.0 - a) - atk * 0.45
		h.rotation.y = sin(t * 0.37) * 0.3 * (1.0 - a)
	if P.has("tail"): (P["tail"] as Node3D).rotation.y = sin(t * (1.6 if mv else 1.1)) * 0.45
	if P.has("body"): (P["body"] as Node3D).scale = Vector3(1.0, 1.0 + 0.025 * sin(t * 1.3), 1.0)
	if P.has("wing_l"):
		var f := sin(t * (0.9 if mv else 1.6)) * 0.45
		(P["wing_l"] as Node3D).rotation.z = f; (P["wing_r"] as Node3D).rotation.z = -f

func level_color(ml: int, pl: int) -> Color:
	var d := ml - pl
	if d >= 3: return Color(1.0, 0.35, 0.3)
	if d >= 1: return Color(1.0, 0.75, 0.35)
	if d >= -2: return Color(1, 1, 1)
	return Color(0.6, 0.85, 0.6)

func sync(dt: float, pid: int) -> void:
	_folk_tick(dt)
	# players
	for id in sim.players:
		if not views.has(id): views[id] = _make_player(id)
		var v: Dictionary = views[id]; var r: Dictionary = sim.rt[id]
		var pos := sim.pos_of(id)
		var n: Node3D = v["node"]
		var tgt := Vector3(pos.x, 0, pos.y)
		n.position = n.position.lerp(tgt, minf(1.0, dt * 18.0)) if n.position.distance_to(tgt) < 4 else tgt
		n.rotation.y = lerp_angle(n.rotation.y, r["facing"] + PI, minf(1.0, dt * 12.0))
		v["t"] += dt * (9.0 if r["moving"] else 2.0)
		var m: Node3D = v["model"]
		m.position.y = abs(sin(v["t"])) * (0.08 if r["moving"] else 0.0)
		m.rotation.z = sin(v["t"]) * (0.04 if r["moving"] else 0.0)
		v["atk"] = maxf(0.0, v["atk"] - dt * 3.0)
		m.rotation.x = -sin(v["atk"] * PI) * 0.35
		m.position.z = -sin(v["atk"] * PI) * 0.35
		n.visible = true
		if r["dead"]: m.rotation.z = lerpf(m.rotation.z, PI / 2, 0.2); m.position.y = 0.3
		v["chant"].visible = r["chant"] > 0
		if r["chant"] > 0: v["chant"].rotation.y += dt * 4.0; v["chant"].scale = Vector3.ONE * (1.0 + 0.2 * sin(sim.time * 8)) * Vector3(1, 0.05, 1)
	# mobs
	var pl := int(sim.players[pid]["level"]) if sim.players.has(pid) else 1
	var tgt_id := int(sim.rt[pid]["target"]) if sim.rt.has(pid) else -1
	for id in views.keys():
		if views[id]["kind"] == "mob" and not sim.mobs.has(id):
			views[id]["node"].queue_free(); views.erase(id)
	for m in sim.mobs.values():
		var id: int = m["id"]
		if not views.has(id): views[id] = _make_mob(m)
		var v: Dictionary = views[id]; var n: Node3D = v["node"]
		var tgt := Vector3(m["pos"].x, 0, m["pos"].y)
		n.position = n.position.lerp(tgt, minf(1.0, dt * 14.0)) if n.position.distance_to(tgt) < 4 else tgt
		n.rotation.y = lerp_angle(n.rotation.y, m["facing"] + PI, minf(1.0, dt * 8.0))
		var model: Node3D = v["model"]
		v["t"] += dt * (10.0 if m["moving"] else 1.5)
		if m["kind"] == "vulture": model.position.y = 1.2 + sin(v["t"] * 0.4) * 0.3; model.rotation.z = sin(v["t"] * 0.3) * 0.15
		else: model.position.y = abs(sin(v["t"])) * (0.05 if m["moving"] else 0.0)
		_animate(v, m, dt)
		v["atk"] = maxf(0.0, v["atk"] - dt * 3.0)
		model.position.z = -sin(v["atk"] * PI) * 0.45
		if not m["alive"]:
			v["dead_t"] += dt
			model.rotation.z = lerpf(model.rotation.z, PI / 2, 0.15)
			n.visible = v["dead_t"] < 2.5
			n.scale = Vector3.ONE * maxf(0.01, 1.0 - maxf(0.0, v["dead_t"] - 1.5))
			v["label"].visible = false; v["bar"].visible = false; v["bar_bg"].visible = false
			continue
		var near: bool = n.position.distance_to(views[pid]["node"].position) < 20.0 if views.has(pid) else true
		v["label"].visible = near or id == tgt_id or id == hover_id
		v["label"].modulate = level_color(int(m["level"]), pl) if not Defs.MOBS[m["kind"]].get("unique", false) else Color(1.0, 0.6, 0.2)
		var show_bar: bool = id == tgt_id or int(m["hp"]) < int(m["max_hp"]) or id == hover_id
		v["bar"].visible = show_bar; v["bar_bg"].visible = show_bar
		v["bar"].scale.x = maxf(0.001, float(m["hp"]) / float(m["max_hp"]))
	# target ring
	if tgt_id != -1 and views.has(tgt_id):
		target_ring.visible = true
		var tn: Node3D = views[tgt_id]["node"]
		target_ring.position = tn.position + Vector3(0, 0.05, 0)
		var big := 2.0 if sim.mobs[tgt_id]["kind"] == "tuskara" else 1.0
		target_ring.scale = Vector3(big, 0.05, big) * (1.0 + 0.06 * sin(sim.time * 6.0))
	else:
		target_ring.visible = false
	if move_marker.visible:
		move_marker.scale *= 0.97
		if move_marker.scale.x < 0.3 or (sim.rt.has(pid) and sim.rt[pid]["path"].is_empty()): move_marker.visible = false
	# drops
	for id in drop_views.keys():
		if not sim.drops.has(id): drop_views[id].queue_free(); drop_views.erase(id)
	for d in sim.drops.values():
		if not drop_views.has(d["id"]): drop_views[d["id"]] = _make_drop(d)
		var dn: Node3D = drop_views[d["id"]]
		dn.get_child(0).rotation.y += dt * 1.5

func _make_drop(d: Dictionary) -> Node3D:
	var n := Node3D.new(); add_child(n)
	n.position = Vector3(d["pos"].x, 0, d["pos"].y)
	var inner := Node3D.new(); n.add_child(inner)
	var col := Color(1.0, 0.82, 0.25)
	var txt := ""
	if d.has("gold"):
		var coin := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.22; cm.bottom_radius = 0.22; cm.height = 0.06
		coin.mesh = cm; coin.rotation.x = PI / 2; coin.position.y = 0.35
		var mat := StandardMaterial3D.new(); mat.albedo_color = col; mat.metallic = 0.8; mat.roughness = 0.3; mat.emission_enabled = true; mat.emission = col * 0.4
		coin.material_override = mat; inner.add_child(coin)
		txt = "%d gold" % d["gold"]
	else:
		var it: Dictionary = d["item"]
		col = Defs.RARITY_COLOR[int(it["rarity"])]
		var bag: Node3D = world.model("loot_bag"); inner.add_child(bag)
		txt = Defs.item_name(it) + (" x%d" % it["n"] if int(it["n"]) > 1 else "")
		if int(it["rarity"]) >= 2:   # light pillar for rare+ items
			var pil := MeshInstance3D.new(); var pc := CylinderMesh.new(); pc.top_radius = 0.05; pc.bottom_radius = 0.25; pc.height = 3.0
			pil.mesh = pc; pil.position.y = 1.5
			var pm := StandardMaterial3D.new(); pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pm.albedo_color = Color(col, 0.35)
			pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; pm.cull_mode = BaseMaterial3D.CULL_DISABLED
			pil.material_override = pm; pil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(pil)
	var lb := _label(txt, col, 0.95, 32); n.add_child(lb)
	_pick_body(n, 4, 0.45, 0.8, d["id"])
	return n

# ------------------------------------------------------------------ effects
func world_pos(id: int) -> Vector3:
	if views.has(id): return views[id]["node"].position
	return Vector3.ZERO

func float_text(at: Vector3, t: String, c: Color, size: int = 56) -> void:
	var l := _label(t, c, 0, size); add_child(l); l.no_depth_test = true; l.render_priority = 5
	l.position = at + Vector3(randf_range(-0.4, 0.4), 2.0, randf_range(-0.2, 0.2))
	var tw := create_tween(); tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + 1.6, 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 1.1).set_delay(0.35)
	tw.chain().tween_callback(l.queue_free)

func attack_anim(id: int) -> void:
	if views.has(id): views[id]["atk"] = 1.0

func projectile(from_id: int, to_id: int, c: Color, big: bool = false) -> void:
	if not views.has(from_id) or not views.has(to_id): return
	var m := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.12 if not big else 0.3; sm.height = sm.radius * 2
	if not big: sm.height = 0.9; sm.radius = 0.05
	m.mesh = sm
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.albedo_color = c; mat.emission_enabled = true; mat.emission = c; mat.emission_energy_multiplier = 3
	m.material_override = mat; add_child(m)
	var a := world_pos(from_id) + Vector3(0, 1.3, 0); var b := world_pos(to_id) + Vector3(0, 0.8, 0)
	m.position = a
	if not big: m.look_at_from_position(a, b, Vector3.UP); m.rotate_object_local(Vector3.RIGHT, PI / 2)
	var tw := create_tween(); tw.tween_property(m, "position", b, clampf(a.distance_to(b) / 30.0, 0.08, 0.5)); tw.tween_callback(m.queue_free)

func ring_burst(at: Vector3, r: float, c: Color) -> void:
	var m := _ring(1.0, c); add_child(m); m.position = at + Vector3(0, 0.1, 0)
	m.scale = Vector3(0.2, 0.05, 0.2)
	var tw := create_tween(); tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3(r, 0.05, r), 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "transparency", 1.0, 0.5).set_delay(0.15)
	tw.chain().tween_callback(m.queue_free)

func pillar(at: Vector3, c: Color, h: float = 6.0) -> void:
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.3; cm.bottom_radius = 1.0; cm.height = h; m.mesh = cm
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.albedo_color = Color(c, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.cull_mode = BaseMaterial3D.CULL_DISABLED; mat.emission_enabled = true; mat.emission = c
	m.material_override = mat; m.position = at + Vector3(0, h / 2, 0); add_child(m)
	var tw := create_tween(); tw.tween_property(m, "scale", Vector3(1.6, 1.0, 1.6), 1.2); tw.parallel().tween_property(m, "transparency", 1.0, 1.2)
	tw.tween_callback(m.queue_free)

func marker(at: Vector3) -> void:
	move_marker.position = at + Vector3(0, 0.06, 0); move_marker.scale = Vector3(1.2, 0.05, 1.2); move_marker.visible = true
