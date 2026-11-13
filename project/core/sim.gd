class_name WorldSim
extends RefCounted
## Authoritative world simulation. Holds all gameplay state; the client only sends commands (cmd)
## and renders state + events. A future server runs this same class and streams state/events.

var rng := RandomNumberGenerator.new()
var time := 0.0
var players := {}      # pid -> persistent dict (see new_player)
var rt := {}           # pid -> runtime dict (not saved): target, path, cooldowns, buffs...
var mobs := {}         # id -> mob dict
var drops := {}        # id -> {id, pos, item|gold, owner, t}
var events: Array = [] # consumed by client each frame
var solids: Array = []
var _next_id := 1000
var _next_drop := 100000
var _next_uid := 1

func _init(seed_v: int = 0) -> void:
	rng.seed = seed_v if seed_v != 0 else int(Time.get_unix_time_from_system())
	solids = Layout.solids()
	for zi in range(Defs.ZONES.size()):
		var z: Dictionary = Defs.ZONES[zi]
		for k in range(int(z["count"])): _spawn_mob(zi)

# ------------------------------------------------------------------ players
static func new_player(pname: String, cls: String) -> Dictionary:
	var c: Dictionary = Defs.CLASSES[cls]
	var p := {"name": pname, "cls": cls, "level": 1, "xp": 0, "sp": 3, "sp_xp": 0, "stat_points": 0,
		"str": int(c["str"]), "int": int(c["int"]), "hp": 1, "mp": 1, "gold": 120, "pos": [0.0, 8.0],
		"masteries": {}, "skills": {}, "bag": [], "storage": [], "equip": {}, "hotbar": [],
		"kills": 0, "deaths": 0, "played": 0.0, "version": 1, "quests": {}, "quests_done": []}
	for t in Rules.trees_for(cls): p["masteries"][t] = 0
	p["bag"].resize(Defs.BAG_SIZE); p["storage"].resize(Defs.STORAGE_SIZE); p["hotbar"].resize(10)
	for s in Defs.EQUIP_SLOTS: p["equip"][s] = null
	return p

func add_player(pid: int, p: Dictionary) -> void:
	players[pid] = p
	_normalise(p)
	if p["equip"]["weapon"] == null and _bag_count(p, "") == 0 and p["level"] == 1 and p["xp"] == 0:
		var w: String = {"blade": "sabre_1", "glaive": "glaive_1", "bow": "bow_1"}[p["cls"]]
		p["equip"]["weapon"] = _item(w)
		p["equip"]["chest"] = _item("chest_1"); p["equip"]["feet"] = _item("feet_1")
		if p["cls"] == "blade": p["equip"]["shield"] = _item("shield_1")
		_give(p, _item("hp_s", 0, 20)); _give(p, _item("mp_s", 0, 15)); _give(p, _item("scroll_return", 0, 2))
		p["hotbar"][8] = {"t": "item", "id": "hp_s"}; p["hotbar"][9] = {"t": "item", "id": "mp_s"}
	_refresh_uid(p)
	rt[pid] = {"target": -1, "path": [], "atk_cd": 0.0, "cds": {}, "buffs": {}, "pot_cd": {"hp": 0.0, "mp": 0.0},
		"dead": false, "combat": 99.0, "queued": "", "lock": 0.0, "shield": 0, "pick": -1, "chant": 0.0, "moving": false,
		"facing": 0.0, "regen_t": 0.0}
	var d := stats(pid)
	if int(p["hp"]) <= 1: p["hp"] = d["max_hp"]; p["mp"] = d["max_mp"]

func _normalise(p: Dictionary) -> void:
	## JSON round-trip turns ints into floats and Vector2 into arrays; fix the important ones.
	for k in ["level", "xp", "sp", "sp_xp", "stat_points", "str", "int", "hp", "mp", "gold", "kills", "deaths"]:
		p[k] = int(p.get(k, 0))
	for t in p["masteries"]: p["masteries"][t] = int(p["masteries"][t])
	for s in p["skills"]: p["skills"][s] = int(p["skills"][s])
	for arr in [p["bag"], p["storage"]]:
		for it in arr: if it != null: _norm_item(it)
	for s in Defs.EQUIP_SLOTS:
		if not p["equip"].has(s): p["equip"][s] = null
		if p["equip"][s] != null: _norm_item(p["equip"][s])
	while p["bag"].size() < Defs.BAG_SIZE: p["bag"].append(null)
	while p["storage"].size() < Defs.STORAGE_SIZE: p["storage"].append(null)
	while p["hotbar"].size() < 10: p["hotbar"].append(null)
	if not p.has("quests"): p["quests"] = {}
	if not p.has("quests_done"): p["quests_done"] = []
	for q in p["quests"]: p["quests"][q] = int(p["quests"][q])

func _norm_item(it: Dictionary) -> void:
	for k in ["uid", "rarity", "plus", "n"]: it[k] = int(it.get(k, 0 if k != "n" else 1))
	var b: Dictionary = it.get("bonus", {})
	for k in b: b[k] = int(b[k])
	it["bonus"] = b

func _refresh_uid(p: Dictionary) -> void:
	for arr in [p["bag"], p["storage"], p["equip"].values()]:
		for it in arr: if it != null: _next_uid = max(_next_uid, int(it["uid"]) + 1)

func _item(base: String, rarity: int = 0, n: int = 1) -> Dictionary:
	_next_uid += 1
	return Rules.make_item(rng, _next_uid, base, rarity, n)

func stats(pid: int) -> Dictionary:
	return Rules.derive(players[pid], rt[pid]["buffs"] if rt.has(pid) else {})

func pos_of(pid: int) -> Vector2:
	var a = players[pid]["pos"]; return Vector2(float(a[0]), float(a[1]))

func set_pos(pid: int, v: Vector2) -> void:
	players[pid]["pos"] = [v.x, v.y]

# ------------------------------------------------------------------ inventory helpers
func _bag_count(p: Dictionary, base: String) -> int:
	var n := 0
	for it in p["bag"]:
		if it != null and (base == "" or it["base"] == base): n += int(it["n"]) if base != "" else 1
	return n

func count_item(pid: int, base: String) -> int: return _bag_count(players[pid], base)

func free_slots(pid: int) -> int:
	var n := 0
	for it in players[pid]["bag"]: if it == null: n += 1
	return n

func _give(p: Dictionary, it: Dictionary, arr_key: String = "bag") -> bool:
	var arr: Array = p[arr_key]
	var d: Dictionary = Defs.ITEMS[it["base"]]
	if d.has("stack"):
		for o in arr:
			if o != null and o["base"] == it["base"] and int(o["n"]) < int(d["stack"]):
				var room := int(d["stack"]) - int(o["n"])
				var mv := mini(room, int(it["n"]))
				o["n"] = int(o["n"]) + mv; it["n"] = int(it["n"]) - mv
				if it["n"] <= 0: return true
	for i in range(arr.size()):
		if arr[i] == null: arr[i] = it; return true
	return false

func _take(p: Dictionary, base: String, n: int) -> bool:
	if _bag_count(p, base) < n: return false
	for i in range(p["bag"].size()):
		var o = p["bag"][i]
		if o != null and o["base"] == base:
			var t := mini(n, int(o["n"])); o["n"] = int(o["n"]) - t; n -= t
			if o["n"] <= 0: p["bag"][i] = null
			if n <= 0: return true
	return true

# ------------------------------------------------------------------ mobs
func _spawn_mob(zi: int) -> void:
	var z: Dictionary = Defs.ZONES[zi]
	var md: Dictionary = Defs.MOBS[z["mob"]]
	var id := _next_id; _next_id += 1
	var c: Vector2 = z["center"]
	var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * float(z["radius"])
	var lvl := int(md["level"]) + (rng.randi_range(0, 1) if not md.get("unique", false) else 0)
	var hp := int(md["hp"] * (1.0 + 0.15 * (lvl - int(md["level"]))))
	mobs[id] = {"id": id, "kind": z["mob"], "zone": zi, "level": lvl, "hp": hp, "max_hp": hp, "pos": p, "home": p,
		"alive": true, "respawn": 0.0, "target": -1, "atk_cd": 1.0, "wander": rng.randf() * 4.0, "dest": p,
		"stun": 0.0, "dots": [], "facing": rng.randf() * TAU, "slam_cd": 6.0, "returning": false, "dmg_by": {}, "moving": false}

func _mob_tick(m: Dictionary, dt: float) -> void:
	var md: Dictionary = Defs.MOBS[m["kind"]]
	if not m["alive"]:
		m["respawn"] -= dt
		if m["respawn"] <= 0:
			var zi: int = m["zone"]; mobs.erase(m["id"]); _spawn_mob(zi)
			events.append({"e": "spawn"})
		return
	# damage over time
	for d in m["dots"].duplicate():
		d["t"] -= dt
		if d["t"] <= 0:
			d["t"] += 1.0; d["n"] -= 1
			_hit_mob(m, int(d["pid"]), int(d["amt"]), false, "mag")
			if d["n"] <= 0: m["dots"].erase(d)
			if not m["alive"]: return
	if m["stun"] > 0: m["stun"] -= dt; m["moving"] = false; return
	m["atk_cd"] -= dt; m["slam_cd"] -= dt
	var zone: Dictionary = Defs.ZONES[m["zone"]]
	var tgt := int(m["target"])
	if tgt == -1 and float(md["aggro"]) > 0 and not m["returning"]:
		for pid in players:
			if rt[pid]["dead"]: continue
			if pos_of(pid).distance_to(m["pos"]) < float(md["aggro"]) and not Layout.in_town(pos_of(pid)):
				m["target"] = pid; tgt = pid; break
	if tgt != -1 and (not players.has(tgt) or rt[tgt]["dead"] or Layout.in_town(pos_of(tgt))):
		m["target"] = -1; tgt = -1; m["returning"] = true
	if tgt != -1 and m["pos"].distance_to(zone["center"]) > float(zone["radius"]) + 22.0:
		m["target"] = -1; tgt = -1; m["returning"] = true   # leash
	var spd := float(md["speed"])
	if m["returning"]:
		m["moving"] = _step_mob(m, m["home"], spd * 1.3, dt)
		if m["pos"].distance_to(m["home"]) < 0.6:
			m["returning"] = false; m["hp"] = m["max_hp"]; m["dmg_by"] = {}
		return
	if tgt != -1:
		var pp := pos_of(tgt)
		var dist: float = m["pos"].distance_to(pp)
		if md.has("slam") and m["slam_cd"] <= 0 and dist < float(md["slam"]["radius"]):
			m["slam_cd"] = float(md["slam"]["cd"])
			events.append({"e": "slam", "id": m["id"], "r": float(md["slam"]["radius"])})
			for pid in players:
				if not rt[pid]["dead"] and pos_of(pid).distance_to(m["pos"]) < float(md["slam"]["radius"]):
					_hit_player(pid, m, float(md["slam"]["mult"]))
		if dist > float(md["range"]):
			m["moving"] = _step_mob(m, pp, spd, dt)
		else:
			m["moving"] = false
			m["facing"] = atan2(pp.x - m["pos"].x, pp.y - m["pos"].y)
			if m["atk_cd"] <= 0:
				m["atk_cd"] = float(md["aspd"])
				events.append({"e": "mob_atk", "id": m["id"]})
				_hit_player(tgt, m, 1.0)
		return
	m["wander"] -= dt
	if m["wander"] <= 0:
		m["wander"] = rng.randf_range(3.0, 8.0)
		m["dest"] = zone["center"] + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * float(zone["radius"])
		if rng.randf() < 0.35: m["dest"] = m["pos"]
	m["moving"] = _step_mob(m, m["dest"], spd * 0.45, dt)
	if not m["moving"]: m["home"] = m["pos"]

func _step_mob(m: Dictionary, to: Vector2, spd: float, dt: float) -> bool:
	var d: Vector2 = to - m["pos"]
	if d.length() < 0.15: return false
	var step := minf(d.length(), spd * dt)
	var np: Vector2 = m["pos"] + d.normalized() * step
	np.x = clampf(np.x, Defs.FIELD_RECT.position.x, Defs.FIELD_RECT.end.x)
	np.y = clampf(np.y, Defs.FIELD_RECT.position.y + 3.0, Defs.FIELD_RECT.end.y)
	m["pos"] = np; m["facing"] = atan2(d.x, d.y)
	return true

func _hit_player(pid: int, m: Dictionary, mult: float) -> void:
	var p: Dictionary = players[pid]; var r: Dictionary = rt[pid]
	var md: Dictionary = Defs.MOBS[m["kind"]]
	var s := stats(pid)
	var atk := float(md["atk"]) * (1.0 + 0.12 * (int(m["level"]) - int(md["level"])))
	var res := Rules.damage(rng, atk, mult, s["pdef"], int(m["level"]), int(p["level"]), 3.0, s["block"])
	r["combat"] = 0.0
	if res["miss"] or res["block"]:
		events.append({"e": "miss", "id": pid, "txt": "Block" if res["block"] else "Miss"}); return
	var amt: int = res["amt"]
	if r["shield"] > 0:
		var ab := mini(int(r["shield"]), amt); r["shield"] -= ab; amt -= ab
		if r["shield"] <= 0: r["buffs"].erase("celestial_ward")
	p["hp"] = int(p["hp"]) - amt
	r["chant"] = 0.0   # being hit interrupts the homeward chant
	events.append({"e": "dmg", "id": pid, "amt": amt, "crit": res["crit"], "src": m["id"]})
	if p["hp"] <= 0: _player_die(pid)
	# retaliate automatically if idle (classic MMO behaviour)
	if r["target"] == -1 and r["path"].is_empty(): r["target"] = m["id"]

func _player_die(pid: int) -> void:
	var p: Dictionary = players[pid]; var r: Dictionary = rt[pid]
	p["hp"] = 0; r["dead"] = true; r["target"] = -1; r["path"] = []; r["buffs"] = {}; r["shield"] = 0; r["chant"] = 0.0
	var loss := int(Defs.xp_to_next(int(p["level"])) * 0.03)
	p["xp"] = max(0, int(p["xp"]) - loss); p["deaths"] = int(p["deaths"]) + 1
	for m in mobs.values(): if int(m["target"]) == pid: m["target"] = -1; m["returning"] = true
	events.append({"e": "die", "id": pid, "loss": loss})
	events.append({"e": "msg", "txt": "You have fallen. %d experience lost." % loss, "c": "bad"})

func _hit_mob(m: Dictionary, pid: int, amt: int, crit: bool, kind: String) -> void:
	if not m["alive"]: return
	m["hp"] = int(m["hp"]) - amt
	m["dmg_by"][pid] = int(m["dmg_by"].get(pid, 0)) + amt
	if int(m["target"]) == -1: m["target"] = pid; m["returning"] = false
	events.append({"e": "dmg", "id": m["id"], "amt": amt, "crit": crit, "kind": kind, "src": pid})
	rt[pid]["combat"] = 0.0
	if m["hp"] <= 0: _mob_die(m, pid)

func _mob_die(m: Dictionary, killer: int) -> void:
	var md: Dictionary = Defs.MOBS[m["kind"]]
	m["alive"] = false; m["hp"] = 0; m["dots"] = []; m["target"] = -1
	m["respawn"] = float(md.get("respawn", rng.randf_range(9.0, 16.0)))
	events.append({"e": "kill", "id": m["id"], "kind": m["kind"]})
	var p: Dictionary = players[killer]
	p["kills"] = int(p["kills"]) + 1
	for q in p["quests"]:
		var qd: Dictionary = Defs.QUESTS[q]
		if qd["kill"] == m["kind"] and int(p["quests"][q]) < int(qd["n"]):
			p["quests"][q] = int(p["quests"][q]) + 1
			if int(p["quests"][q]) == int(qd["n"]): events.append({"e": "msg", "txt": "Contract complete: %s - report to %s." % [qd["name"], Defs.NPCS[qd["giver"]]["name"]], "c": "gold"}); events.append({"e": "quest", "id": killer})
	var xp := Rules.xp_reward(int(md["xp"]), int(m["level"]), int(p["level"]))
	_gain_xp(killer, xp)
	# loot
	var boss: bool = md.get("unique", false)
	var g: Array = md["gold"]
	_drop(m["pos"], killer, {"gold": rng.randi_range(int(g[0]), int(g[1])) * (1 + int(m["level"]) - int(md["level"]))})
	if rng.randf() < 0.28: _drop(m["pos"], killer, {"item": _item("hp_s" if int(m["level"]) < 6 or rng.randf() < 0.5 else "hp_m", 0, rng.randi_range(1, 3))})
	if rng.randf() < 0.22: _drop(m["pos"], killer, {"item": _item("mp_s" if int(m["level"]) < 6 or rng.randf() < 0.5 else "mp_m", 0, rng.randi_range(1, 3))})
	if Defs.MOB_MATS.has(m["kind"]) and rng.randf() < (1.0 if boss else 0.45):
		_drop(m["pos"], killer, {"item": _item(Defs.MOB_MATS[m["kind"]], 0, rng.randi_range(1, 2))})
	if int(m["level"]) >= 5 and rng.randf() < (1.0 if boss else 0.08): _drop(m["pos"], killer, {"item": _item("jade_shard", 0, rng.randi_range(1, 3 if boss else 1))})
	var gear_n := 3 if boss else (1 if rng.randf() < 0.13 else 0)
	for k in range(gear_n):
		var pool := Rules.gear_pool(int(m["level"]))
		if boss and int(m["level"]) >= 10:   # the Ember Sow favours top-tier gear
			pool = pool.filter(func(b): return int(Defs.ITEMS[b].get("lvl", 1)) >= 8)
		var base: String = pool[rng.randi() % pool.size()]
		_drop(m["pos"], killer, {"item": _item(base, Rules.roll_rarity(rng, boss))})
	if boss: events.append({"e": "msg", "txt": "%s has fallen! Her hoard scatters across the sand." % md["name"], "c": "gold"})

func _drop(at: Vector2, owner: int, what: Dictionary) -> void:
	var id := _next_drop; _next_drop += 1
	var d := what.duplicate(); d["id"] = id; d["owner"] = owner; d["t"] = 120.0
	d["pos"] = at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.4, 1.6)
	drops[id] = d
	events.append({"e": "drop", "id": id})

func _gain_xp(pid: int, xp: int) -> void:
	var p: Dictionary = players[pid]
	p["xp"] = int(p["xp"]) + xp
	p["sp_xp"] = int(p["sp_xp"]) + xp
	while p["sp_xp"] >= 220:
		p["sp_xp"] -= 220; p["sp"] = int(p["sp"]) + 1
	events.append({"e": "xp", "id": pid, "amt": xp})
	while int(p["level"]) < Defs.MAX_LEVEL and p["xp"] >= Defs.xp_to_next(int(p["level"])):
		p["xp"] -= Defs.xp_to_next(int(p["level"]))
		p["level"] = int(p["level"]) + 1
		p["str"] = int(p["str"]) + 1; p["int"] = int(p["int"]) + 1
		p["stat_points"] = int(p["stat_points"]) + 3; p["sp"] = int(p["sp"]) + 2
		var s := stats(pid); p["hp"] = s["max_hp"]; p["mp"] = s["max_mp"]
		events.append({"e": "level", "id": pid, "lvl": p["level"]})
		events.append({"e": "msg", "txt": "You reached level %d! +3 stat points, +2 skill points." % p["level"], "c": "gold"})

# ------------------------------------------------------------------ tick
func tick(dt: float) -> void:
	time += dt
	for m in mobs.values(): _mob_tick(m, dt)
	for id in drops.keys():
		drops[id]["t"] -= dt
		if drops[id]["t"] <= 0: drops.erase(id); events.append({"e": "undrop", "id": id})
	for pid in players: _player_tick(pid, dt)

func _player_tick(pid: int, dt: float) -> void:
	var p: Dictionary = players[pid]; var r: Dictionary = rt[pid]
	p["played"] = float(p.get("played", 0.0)) + dt
	if r["dead"]: return
	var s := stats(pid)
	r["combat"] += dt; r["atk_cd"] -= dt; r["lock"] -= dt
	for k in r["cds"].keys():
		r["cds"][k] -= dt
		if r["cds"][k] <= 0: r["cds"].erase(k)
	for k in ["hp", "mp"]: r["pot_cd"][k] = maxf(0.0, r["pot_cd"][k] - dt)
	for b in r["buffs"].keys():
		r["buffs"][b] -= dt
		if r["buffs"][b] <= 0:
			r["buffs"].erase(b)
			if b == "celestial_ward": r["shield"] = 0
			events.append({"e": "msg", "txt": "%s has worn off." % Defs.SKILLS[b]["name"], "c": "dim"})
	# regen (faster out of combat and in town)
	r["regen_t"] += dt
	if r["regen_t"] >= 1.0:
		r["regen_t"] -= 1.0
		var f := 1.0 if r["combat"] < 5.0 else (3.0 if not Layout.in_town(pos_of(pid)) else 8.0)
		p["hp"] = mini(int(s["max_hp"]), int(p["hp"]) + int(ceil(s["hp_regen"] * f)))
		p["mp"] = mini(int(s["max_mp"]), int(p["mp"]) + int(ceil(s["mp_regen"] * f)))
	p["hp"] = mini(int(p["hp"]), int(s["max_hp"])); p["mp"] = mini(int(p["mp"]), int(s["max_mp"]))
	# homeward chant
	if r["chant"] > 0:
		r["chant"] -= dt
		if r["chant"] <= 0:
			set_pos(pid, Defs.SPAWN + Vector2(rng.randf_range(-2, 2), rng.randf_range(0, 2))); r["path"] = []; r["target"] = -1
			events.append({"e": "teleport", "id": pid}); events.append({"e": "msg", "txt": "You arrive in %s." % Defs.TOWN, "c": "dim"})
		return
	# pick up
	if r["pick"] != -1:
		if not drops.has(r["pick"]): r["pick"] = -1
		else:
			var dp: Vector2 = drops[r["pick"]]["pos"]
			if pos_of(pid).distance_to(dp) <= 1.4: _pickup(pid, r["pick"]); r["pick"] = -1; r["path"] = []
			else: r["path"] = [dp]
	# combat
	var tgt := int(r["target"])
	if tgt != -1 and (not mobs.has(tgt) or not mobs[tgt]["alive"]):
		r["target"] = -1; tgt = -1; r["queued"] = ""
	if tgt != -1 and r["pick"] == -1:
		var m: Dictionary = mobs[tgt]
		var dist: float = pos_of(pid).distance_to(m["pos"])
		var q: String = r["queued"]
		var need: float = s["range"]
		if q != "":
			var sk: Dictionary = Defs.SKILLS[q]
			if sk["type"] in ["attack", "aoe", "dot"]: need = float(sk.get("range", s["range"]))
			if sk.get("aoe_on", "") == "self": need = float(sk.get("radius", 3.0)) * 0.8
		if dist > need:
			r["path"] = [m["pos"]]
		else:
			r["path"] = []
			var mp_: Vector2 = m["pos"]; var pp := pos_of(pid)
			r["facing"] = atan2(mp_.x - pp.x, mp_.y - pp.y)
			if q != "" and r["lock"] <= 0:
				_cast(pid, q, tgt); r["queued"] = ""
			elif r["atk_cd"] <= 0 and r["lock"] <= 0:
				r["atk_cd"] = s["aspd"]
				var res := Rules.damage(rng, s["patk"], 1.0, float(Defs.MOBS[m["kind"]]["def"]), int(p["level"]), int(m["level"]), s["crit"])
				events.append({"e": "atk", "id": pid, "tgt": tgt, "w": Defs.CLASSES[p["cls"]]["weapon"]})
				if res["miss"]:
					events.append({"e": "miss", "id": tgt, "txt": "Miss"})
					if int(m["target"]) == -1: m["target"] = pid
				else:
					_hit_mob(m, pid, res["amt"], res["crit"], "phys")
	# movement
	r["moving"] = false
	if not r["path"].is_empty():
		var to: Vector2 = r["path"][0]
		var cur := pos_of(pid)
		var d := to - cur
		if d.length() < 0.2:
			r["path"].pop_front()
		else:
			var step := minf(d.length(), float(s["speed"]) * dt)
			var np := _collide(cur, cur + d.normalized() * step)
			if np.distance_to(cur) < step * 0.1 and r["path"].size() == 1 and tgt == -1:
				r["path"] = []   # stuck against a wall
			set_pos(pid, np); r["facing"] = atan2(d.x, d.y); r["moving"] = true

func _collide(from: Vector2, to: Vector2) -> Vector2:
	var p := to
	for rc: Rect2 in solids:
		var g := rc.grow(0.45)
		if g.has_point(p):
			# push out along the axis of least penetration (slides along walls)
			var dl := p.x - g.position.x; var dr := g.end.x - p.x
			var dtp := p.y - g.position.y; var db := g.end.y - p.y
			var mn := minf(minf(dl, dr), minf(dtp, db))
			if mn == dl: p.x = g.position.x
			elif mn == dr: p.x = g.end.x
			elif mn == dtp: p.y = g.position.y
			else: p.y = g.end.y
	# world bounds: inside the walls or on the plain
	if not Layout.in_town(p) and not Defs.FIELD_RECT.has_point(p) and not (abs(p.x) < Defs.GATE_HALF + 1 and p.y > 0):
		return from
	p.x = clampf(p.x, Defs.FIELD_RECT.position.x, Defs.FIELD_RECT.end.x)
	p.y = clampf(p.y, -Defs.TOWN_HALF + 1.5, Defs.FIELD_RECT.end.y)
	return p

func route(from: Vector2, to: Vector2) -> Array:
	## Waypoints; walks through the south gate when crossing the wall.
	var a := Layout.in_town(from); var b := Layout.in_town(to)
	if a and not b: return [Vector2(0, 22), Vector2(0, 36), to]
	if b and not a: return [Vector2(0, 36), Vector2(0, 22), to]
	return [to]

func _pickup(pid: int, did: int) -> void:
	var d: Dictionary = drops[did]; var p: Dictionary = players[pid]
	if d.has("gold"):
		p["gold"] = int(p["gold"]) + int(d["gold"])
		events.append({"e": "loot", "id": pid, "txt": "+%d gold" % d["gold"], "gold": int(d["gold"])})
	else:
		var it: Dictionary = d["item"]
		var name := Defs.item_name(it) + (" x%d" % it["n"] if int(it["n"]) > 1 else "")
		if not _give(p, it):
			events.append({"e": "msg", "txt": "Your bag is full.", "c": "bad"}); return
		events.append({"e": "loot", "id": pid, "txt": name, "rarity": int(it["rarity"])})
	drops.erase(did); events.append({"e": "undrop", "id": did})

# ------------------------------------------------------------------ skills
func can_cast(pid: int, sid: String) -> String:
	var p: Dictionary = players[pid]; var r: Dictionary = rt[pid]
	if not p["skills"].has(sid): return "Not learned"
	if r["cds"].has(sid): return "Not ready"
	var sk: Dictionary = Defs.SKILLS[sid]
	if int(p["mp"]) < Rules.skill_mp(sk, int(p["skills"][sid])): return "Not enough MP"
	if r["dead"]: return "Dead"
	return ""

func _cast(pid: int, sid: String, tgt: int) -> void:
	var why := can_cast(pid, sid)
	if why != "": events.append({"e": "msg", "txt": "%s: %s" % [Defs.SKILLS[sid]["name"], why], "c": "dim"}); return
	var p: Dictionary = players[pid]; var r: Dictionary = rt[pid]
	var sk: Dictionary = Defs.SKILLS[sid]; var rank := int(p["skills"][sid])
	var s := stats(pid)
	p["mp"] = int(p["mp"]) - Rules.skill_mp(sk, rank)
	r["cds"][sid] = float(sk["cd"]); r["lock"] = 0.55; r["atk_cd"] = maxf(r["atk_cd"], 0.4)
	events.append({"e": "cast", "id": pid, "skill": sid, "tgt": tgt})
	var t: String = sk["type"]
	var power := Rules.skill_power(sk, rank)
	var atk: float = s["patk"] if sk.get("dmg", "phys") == "phys" else s["matk"]
	match t:
		"buff":
			r["buffs"][sid] = float(sk["dur"]) * (1.0 + 0.1 * (rank - 1))
		"shield":
			r["buffs"][sid] = float(sk["dur"]); r["shield"] = int(s["max_hp"] * float(sk["pct"]) / 100.0 * (1.0 + 0.1 * (rank - 1)))
		"heal":
			var amt := int((float(sk["base"]) + s["matk"] * power))
			p["hp"] = mini(int(s["max_hp"]), int(p["hp"]) + amt)
			events.append({"e": "heal", "id": pid, "amt": amt})
		"attack":
			if not mobs.has(tgt): return
			var m: Dictionary = mobs[tgt]
			for h in range(int(sk.get("hits", 1))):
				var res := Rules.damage(rng, atk, power, float(Defs.MOBS[m["kind"]]["def" if sk["dmg"] == "phys" else "mdef"]), int(p["level"]), int(m["level"]), s["crit"])
				if res["miss"]: events.append({"e": "miss", "id": tgt, "txt": "Miss"})
				else: _hit_mob(m, pid, res["amt"], res["crit"], sk["dmg"])
			if sk.has("stun") and m["alive"]: m["stun"] = float(sk["stun"]); events.append({"e": "msg", "txt": "%s is stunned!" % Defs.MOBS[m["kind"]]["name"], "c": "dim"})
		"aoe":
			var c: Vector2 = pos_of(pid) if sk.get("aoe_on", "self") == "self" else (mobs[tgt]["pos"] if mobs.has(tgt) else pos_of(pid))
			events.append({"e": "aoe", "at": c, "r": float(sk["radius"]), "skill": sid})
			for m in mobs.values():
				if m["alive"] and m["pos"].distance_to(c) <= float(sk["radius"]):
					var res := Rules.damage(rng, atk, power, float(Defs.MOBS[m["kind"]]["def" if sk["dmg"] == "phys" else "mdef"]), int(p["level"]), int(m["level"]), s["crit"])
					if not res["miss"]: _hit_mob(m, pid, res["amt"], res["crit"], sk["dmg"])
		"dot":
			if not mobs.has(tgt): return
			var m2: Dictionary = mobs[tgt]
			var res2 := Rules.damage(rng, atk, power, float(Defs.MOBS[m2["kind"]]["mdef"]), int(p["level"]), int(m2["level"]), 0.0)
			m2["dots"].append({"pid": pid, "amt": max(1, res2["amt"]), "n": int(sk["ticks"]), "t": 1.0})
			if int(m2["target"]) == -1: m2["target"] = pid

# ------------------------------------------------------------------ commands (the only way to change state)
func cmd(pid: int, c: Dictionary) -> String:
	## Returns "" on success or a reason. Every command is validated as a server would.
	if not players.has(pid): return "no player"
	var p: Dictionary = players[pid]; var r: Dictionary = rt[pid]
	var k: String = c.get("c", "")
	if r["dead"] and k not in ["revive", "hotbar"]: return "You are dead"
	if r["chant"] > 0 and k in ["move", "attack", "skill"]:
		r["chant"] = 0.0; events.append({"e": "msg", "txt": "Chant interrupted.", "c": "dim"})
	match k:
		"move":
			var to := Vector2(float(c["to"][0]), float(c["to"][1]))
			r["target"] = -1; r["queued"] = ""; r["pick"] = -1
			r["path"] = route(pos_of(pid), to)
		"stop":
			r["path"] = []; r["target"] = -1; r["queued"] = ""; r["pick"] = -1
		"attack":
			var id := int(c["id"])
			if not mobs.has(id) or not mobs[id]["alive"]: return "No target"
			r["target"] = id; r["pick"] = -1
		"skill":
			var sid: String = c["id"]
			if not Defs.SKILLS.has(sid): return "Unknown skill"
			var why := can_cast(pid, sid)
			if why != "": return why
			var sk: Dictionary = Defs.SKILLS[sid]
			if sk["type"] in ["buff", "heal", "shield"] or (sk["type"] == "aoe" and sk.get("aoe_on", "") == "self" and r["target"] == -1 and not c.has("id_t")):
				if r["lock"] > 0: return "Busy"
				_cast(pid, sid, int(r["target"]))
			else:
				var t := int(c.get("target", r["target"]))
				if not mobs.has(t) or not mobs[t]["alive"]: return "No target"
				r["target"] = t; r["queued"] = sid; r["pick"] = -1
		"use_item":
			return _use_item(pid, String(c["base"]))
		"pickup":
			var did := int(c["id"])
			if not drops.has(did): return "Gone"
			r["pick"] = did; r["target"] = -1
		"equip":
			return _equip(pid, int(c["slot"]))
		"unequip":
			var slot: String = c["slot"]
			if p["equip"].get(slot) == null: return "Empty"
			if slot == "weapon": return "You can't fight barehanded here - swap weapons instead"
			if not _give(p, p["equip"][slot]): return "Bag full"
			p["equip"][slot] = null
		"buy":
			return _buy(pid, String(c["shop"]), String(c["base"]), int(c.get("n", 1)))
		"sell":
			return _sell(pid, int(c["slot"]))
		"store", "withdraw":
			if not _near_npc(pid, "keeper"): return "Too far from the warehouse"
			var src: Array = p["bag"] if k == "store" else p["storage"]
			var i := int(c["slot"])
			if i < 0 or i >= src.size() or src[i] == null: return "Empty"
			if not _give(p, src[i], "storage" if k == "store" else "bag"): return "No room"
			src[i] = null
		"discard":
			var i2 := int(c["slot"])
			if p["bag"][i2] == null: return "Empty"
			p["bag"][i2] = null
		"swap":
			var a := int(c["a"]); var b := int(c["b"])
			var tmp = p["bag"][a]; p["bag"][a] = p["bag"][b]; p["bag"][b] = tmp
		"enhance":
			return _enhance(pid, int(c["slot"]))
		"quest_accept":
			var qid: String = c["id"]
			if not Defs.QUESTS.has(qid): return "Unknown contract"
			var q: Dictionary = Defs.QUESTS[qid]
			if not _near_npc(pid, q["giver"]): return "Too far away"
			if p["quests"].has(qid) or qid in p["quests_done"]: return "Already taken"
			if int(p["level"]) < int(q["lvl"]): return "Requires level %d" % q["lvl"]
			if p["quests"].size() >= 5: return "You can hold at most 5 contracts"
			p["quests"][qid] = 0
			events.append({"e": "msg", "txt": "Contract accepted: %s" % q["name"], "c": "gold"})
		"quest_turnin":
			var qid2: String = c["id"]
			if not p["quests"].has(qid2): return "Not on that contract"
			var q2: Dictionary = Defs.QUESTS[qid2]
			if not _near_npc(pid, q2["giver"]): return "Too far away"
			if int(p["quests"][qid2]) < int(q2["n"]): return "Not finished yet"
			var it := _item(q2["item"], 1 if Defs.ITEMS[q2["item"]]["kind"] in Defs.EQUIP_SLOTS else 0, int(q2["item_n"]))
			if not _give(p, it): return "Make room in your bag first"
			p["quests"].erase(qid2); p["quests_done"].append(qid2)
			p["gold"] = int(p["gold"]) + int(q2["gold"])
			events.append({"e": "msg", "txt": "Contract fulfilled: %s  (+%d XP, +%d gold, %s)" % [q2["name"], q2["xp"], q2["gold"], Defs.item_name(it)], "c": "gold"})
			events.append({"e": "quest", "id": pid})
			_gain_xp(pid, int(q2["xp"]))
		"stat":
			if int(p["stat_points"]) <= 0: return "No stat points"
			var st: String = c["stat"]
			if st not in ["str", "int"]: return "bad stat"
			p[st] = int(p[st]) + 1; p["stat_points"] = int(p["stat_points"]) - 1
		"mastery":
			var tr: String = c["tree"]
			if not p["masteries"].has(tr): return "Not your art"
			var cur := int(p["masteries"][tr])
			if cur >= int(p["level"]): return "Mastery can't exceed your level"
			var cost := Rules.mastery_cost(cur)
			if int(p["sp"]) < cost: return "Need %d skill points" % cost
			p["sp"] = int(p["sp"]) - cost; p["masteries"][tr] = cur + 1
		"learn":
			var sid2: String = c["id"]
			var sk2: Dictionary = Defs.SKILLS[sid2]
			if not p["masteries"].has(sk2["tree"]): return "Not your art"
			var nr := int(p["skills"].get(sid2, 0)) + 1
			if nr > 5: return "Already mastered"
			if int(p["masteries"][sk2["tree"]]) < Rules.skill_rank_req(sk2, nr): return "Needs %s mastery %d" % [Defs.TREES[sk2["tree"]]["name"], Rules.skill_rank_req(sk2, nr)]
			if int(p["sp"]) < nr: return "Need %d skill points" % nr
			p["sp"] = int(p["sp"]) - nr; p["skills"][sid2] = nr
		"hotbar":
			var hi := int(c["slot"])
			if hi < 0 or hi >= 10: return "bad slot"
			p["hotbar"][hi] = c.get("entry")
		"revive":
			if not r["dead"]: return "Not dead"
			r["dead"] = false
			var s := stats(pid); p["hp"] = int(s["max_hp"] * 0.6); p["mp"] = int(s["max_mp"] * 0.6)
			set_pos(pid, Defs.SPAWN + Vector2(rng.randf_range(-2, 2), 1))
			events.append({"e": "revive", "id": pid})
		"teleport":
			if not _near_npc(pid, "sage"): return "Too far from the waystone"
			if int(p["gold"]) < 20: return "Need 20 gold"
			p["gold"] = int(p["gold"]) - 20; set_pos(pid, Vector2(0, 38)); r["path"] = []
			events.append({"e": "teleport", "id": pid})
		_:
			return "unknown command"
	return ""

static func enhance_cost(it: Dictionary) -> Dictionary:
	var plus := int(it.get("plus", 0))
	var lvl := int(Defs.ITEMS[it["base"]].get("lvl", 1))
	var chance: int = [100, 95, 85, 75, 60, 50, 40, 30, 20][mini(plus, 8)]
	return {"gold": int(30 * (plus + 1) * (plus + 1) * (1 + lvl / 4.0)), "shards": plus + 1, "chance": chance}

func _enhance(pid: int, i: int) -> String:
	var p: Dictionary = players[pid]
	if not _near_npc(pid, "smith"): return "Only the weaponsmith can enhance gear"
	if i < 0 or i >= p["bag"].size() or p["bag"][i] == null: return "Empty"
	var it: Dictionary = p["bag"][i]
	if not Defs.ITEMS[it["base"]]["kind"] in Defs.EQUIP_SLOTS: return "Only gear can be enhanced"
	if int(it["plus"]) >= Defs.ENHANCE_MAX: return "Already at +%d" % Defs.ENHANCE_MAX
	var c := enhance_cost(it)
	if int(p["gold"]) < int(c["gold"]): return "Need %d gold" % c["gold"]
	if _bag_count(p, "jade_shard") < int(c["shards"]): return "Need %d Forge Jade Shards" % c["shards"]
	p["gold"] = int(p["gold"]) - int(c["gold"]); _take(p, "jade_shard", int(c["shards"]))
	if rng.randi_range(1, 100) <= int(c["chance"]):
		it["plus"] = int(it["plus"]) + 1
		events.append({"e": "enhance", "id": pid, "ok": true}); events.append({"e": "msg", "txt": "The jade sings! %s" % Defs.item_name(it), "c": "gold"})
	else:
		if int(it["plus"]) >= 3: it["plus"] = int(it["plus"]) - 1
		events.append({"e": "enhance", "id": pid, "ok": false}); events.append({"e": "msg", "txt": "The jade cracks... %s" % Defs.item_name(it), "c": "bad"})
	return ""

func _near_npc(pid: int, npc: String) -> bool:
	return pos_of(pid).distance_to(Defs.NPCS[npc]["pos"]) < 5.0

func _use_item(pid: int, base: String) -> String:
	var p: Dictionary = players[pid]; var r: Dictionary = rt[pid]
	if not Defs.ITEMS.has(base) or _bag_count(p, base) <= 0: return "None left"
	var d: Dictionary = Defs.ITEMS[base]
	if d["kind"] == "potion":
		var key: String = d["restore"]
		if r["pot_cd"][key] > 0: return "Not ready"
		var s := stats(pid)
		var mx := int(s["max_" + key])
		if int(p[key]) >= mx: return "Already full"
		_take(p, base, 1); r["pot_cd"][key] = 1.0
		p[key] = mini(mx, int(p[key]) + int(d["amount"]))
		events.append({"e": "potion", "id": pid, "k": key})
	elif d["kind"] == "scroll":
		if Layout.in_town(pos_of(pid)): return "You are already in town"
		if r["chant"] > 0: return "Already chanting"
		_take(p, base, 1); r["chant"] = 3.0; r["path"] = []; r["target"] = -1
		events.append({"e": "chant", "id": pid}); events.append({"e": "msg", "txt": "You begin the homeward chant...", "c": "dim"})
	else:
		return "Can't use that"
	return ""

func _equip(pid: int, i: int) -> String:
	var p: Dictionary = players[pid]
	var it = p["bag"][i]
	if it == null: return "Empty"
	var d: Dictionary = Defs.ITEMS[it["base"]]
	if d["kind"] in ["potion", "scroll"]: return _use_item(pid, it["base"])
	if not d["kind"] in Defs.EQUIP_SLOTS: return "Can't equip that"
	if int(d.get("lvl", 1)) > int(p["level"]): return "Requires level %d" % d["lvl"]
	if d["kind"] == "weapon" and d["wtype"] != Defs.CLASSES[p["cls"]]["weapon"]: return "Only a %s can wield that" % Defs.CLASSES_BY_WEAPON(d["wtype"])
	if d["kind"] == "shield" and p["cls"] != "blade": return "Only a Bladeguard carries a shield"
	var slot: String = d["kind"]
	p["bag"][i] = p["equip"][slot]; p["equip"][slot] = it
	events.append({"e": "equip", "id": pid})
	return ""

func _buy(pid: int, shop: String, base: String, n: int) -> String:
	var p: Dictionary = players[pid]
	if not Defs.SHOPS.has(shop) or not base in Defs.SHOPS[shop]["sells"]: return "Not sold here"
	if not _near_npc(pid, shop): return "Too far from the merchant"
	n = clampi(n, 1, 50)
	var cost := int(Defs.ITEMS[base]["price"]) * n
	if int(p["gold"]) < cost: return "Not enough gold"
	var d: Dictionary = Defs.ITEMS[base]
	if d.has("stack"):
		if not _give(p, _item(base, 0, n)): return "Bag full"
	else:
		for k in range(n):
			if not _give(p, _item(base)): return "Bag full"
	p["gold"] = int(p["gold"]) - cost
	events.append({"e": "coin", "id": pid})
	return ""

func _sell(pid: int, i: int) -> String:
	var p: Dictionary = players[pid]
	var it = p["bag"][i]
	if it == null: return "Empty"
	var near := false
	for s in Defs.SHOPS: if _near_npc(pid, s): near = true
	if not near: return "Find a merchant first"
	p["gold"] = int(p["gold"]) + Rules.sell_price(it); p["bag"][i] = null
	events.append({"e": "coin", "id": pid})
	return ""

# ------------------------------------------------------------------ snapshot (for a network client later)
func snapshot_for(pid: int) -> Dictionary:
	var ms := []
	for m in mobs.values():
		if m["pos"].distance_to(pos_of(pid)) < 80:
			ms.append({"id": m["id"], "k": m["kind"], "l": m["level"], "hp": m["hp"], "mx": m["max_hp"], "p": [m["pos"].x, m["pos"].y], "f": m["facing"], "a": m["alive"]})
	return {"t": time, "me": players[pid], "rt": {"target": rt[pid]["target"], "dead": rt[pid]["dead"], "buffs": rt[pid]["buffs"]}, "mobs": ms}
