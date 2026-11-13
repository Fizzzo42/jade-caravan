class_name HuntBot
extends RefCounted
## "Caravan Autopilot" - the built-in auto-hunt macro. It only reads state and issues the same
## validated commands a player could send, so it can later run server-side unchanged.

const PRIORITIES := ["nearest", "lowest_hp", "highest_level", "lowest_level", "most_xp"]
const PRIORITY_LABEL := {"nearest": "Nearest first", "lowest_hp": "Weakest (lowest HP) first", "highest_level": "Highest level first", "lowest_level": "Lowest level first", "most_xp": "Best XP value first"}

var s: Dictionary = default_settings()
var state := "idle"        # idle | hunt | loot | rest | return | shop | travel
var status := "Off"
var session := {"t": 0.0, "kills": 0, "xp": 0, "gold": 0, "loot": 0, "trips": 0, "deaths": 0}
var _think := 0.0
var _shop_step := 0
var _rest_until := 0.0
var _last_hp := 0
var _stuck_t := 0.0
var _last_pos := Vector2.ZERO
var _blacklist := {}        # mob id -> time until ignored (unreachable)
var _target_t := 0.0

static func default_settings() -> Dictionary:
	return {
		"enabled": false, "center": [0.0, 46.0], "radius": 18.0,
		"priority": "nearest", "attackers_first": true, "max_above": 3, "ignore": {}, "avoid_unique": true,
		"rotation": [], "autoattack": true,
		"buffs": [], "rebuff_s": 3.0,
		"hp_pot": 55, "mp_pot": 30, "heal_pct": 45, "rest_below": 35, "rest_until": 85,
		"loot": {"gold": true, "potions": true, "materials": true, "gear_min": 0, "radius": 12.0, "only_mine": true},
		"ret": {"bag_free": 2, "hp_pots": 4, "mp_pots": 2, "use_scroll": true, "on_death": true},
		"auto_stats": "none", "flee_hp": 20, "time_limit": 0, "aoe_at": 3,
		"supply": {"hp": "hp_s", "hp_n": 60, "mp": "mp_s", "mp_n": 40, "scrolls": 2, "sell_below": 2, "sell_mats": true, "store_mats": false},
	}

func load_settings(d: Dictionary) -> void:
	var base := default_settings()
	for k in d:
		if base.has(k) and typeof(base[k]) == TYPE_DICTIONARY and typeof(d[k]) == TYPE_DICTIONARY:
			for k2 in d[k]: base[k][k2] = d[k][k2]
		else: base[k] = d[k]
	s = base
	s["enabled"] = false

func start(sim: WorldSim, pid: int) -> void:
	s["enabled"] = true; state = "hunt"; _shop_step = 0
	session = {"t": 0.0, "kills": 0, "xp": 0, "gold": int(sim.players[pid]["gold"]), "loot": 0, "trips": 0, "deaths": 0, "xp0": _total_xp(sim, pid)}
	if Layout.in_town(sim.pos_of(pid)): state = "travel"

func stop() -> void:
	s["enabled"] = false; state = "idle"; status = "Off"

func _total_xp(sim: WorldSim, pid: int) -> int:
	var p: Dictionary = sim.players[pid]; var t := 0
	for l in range(1, int(p["level"])): t += Defs.xp_to_next(l)
	return t + int(p["xp"])

func on_event(e: Dictionary, pid: int) -> void:
	if not s["enabled"]: return
	match e["e"]:
		"kill": session["kills"] += 1
		"loot": session["loot"] += 1
		"die": if int(e["id"]) == pid: session["deaths"] += 1

func center() -> Vector2: return Vector2(float(s["center"][0]), float(s["center"][1]))

func tick(sim: WorldSim, pid: int, dt: float) -> void:
	if not s["enabled"]: return
	session["t"] += dt
	_think -= dt
	if _think > 0: return
	_think = 0.25
	var p: Dictionary = sim.players[pid]; var r: Dictionary = sim.rt[pid]
	var st := sim.stats(pid)
	var pos := sim.pos_of(pid)
	for k in _blacklist.keys():
		if sim.time > _blacklist[k]: _blacklist.erase(k)
	if r["dead"]:
		if s["ret"]["on_death"]:
			status = "Fallen - reviving in town"; sim.cmd(pid, {"c": "revive"}); state = "shop"; _shop_step = 0; session["trips"] += 1
		else:
			status = "Fallen - autopilot stopped"; stop()
		return
	if r["chant"] > 0: status = "Chanting homeward..."; return
	if int(s["time_limit"]) > 0 and session["t"] > float(s["time_limit"]) * 60.0:
		events_msg(sim, "Autopilot: session time limit reached - stopping."); stop(); return
	if int(p["stat_points"]) > 0 and s["auto_stats"] != "none":
		var which: String = s["auto_stats"]
		if which == "split": which = "str" if int(p["str"]) <= int(p["int"]) else "int"
		sim.cmd(pid, {"c": "stat", "stat": which})
	var hp_pct := 100.0 * float(p["hp"]) / float(st["max_hp"])
	var mp_pct := 100.0 * float(p["mp"]) / float(st["max_mp"])
	# --- survival always first
	if hp_pct < float(s["hp_pot"]): _potion(sim, pid, "hp")
	if mp_pct < float(s["mp_pot"]): _potion(sim, pid, "mp")
	if hp_pct < float(s["heal_pct"]) and p["skills"].has("jade_mend") and sim.can_cast(pid, "jade_mend") == "":
		sim.cmd(pid, {"c": "skill", "id": "jade_mend"})
	match state:
		"travel":
			status = "Travelling to hunting ground"
			if pos.distance_to(center()) < float(s["radius"]) * 0.6: state = "hunt"; return
			if r["path"].is_empty() or not r["moving"]:
				sim.cmd(pid, {"c": "move", "to": [center().x, center().y]})
			_fight_back(sim, pid)
			return
		"return":
			_go_home(sim, pid); return
		"shop":
			_do_shop(sim, pid); return
	# --- emergency: low HP and nothing left to drink
	if hp_pct < float(s["flee_hp"]) and _pots(sim, pid, "hp") == 0 and sim.count_item(pid, "scroll_return") > 0 and state != "return":
		events_msg(sim, "Autopilot: HP critical and out of tonics - fleeing home!")
		sim.cmd(pid, {"c": "stop"}); sim.cmd(pid, {"c": "use_item", "base": "scroll_return"}); state = "return"; session["trips"] += 1; return
	# --- in the hunting ground
	var why := _need_return(sim, pid)
	if why != "":
		events_msg(sim, "Autopilot: %s - heading to %s." % [why, Defs.TOWN])
		state = "return"; session["trips"] += 1; return
	# buffs
	for b in s["buffs"]:
		if not b.get("on", true): continue
		var bid: String = b["id"]
		if not p["skills"].has(bid): continue
		var left := float(r["buffs"].get(bid, 0.0))
		if left <= float(s["rebuff_s"]) and sim.can_cast(pid, bid) == "" and r["lock"] <= 0:
			sim.cmd(pid, {"c": "skill", "id": bid}); status = "Buffing: " + Defs.SKILLS[bid]["name"]; return
	# resting
	if state == "rest":
		if hp_pct >= float(s["rest_until"]) and mp_pct >= float(s["rest_until"]) - 20: state = "hunt"
		elif _attackers(sim, pid).is_empty(): status = "Resting (%d%% HP)" % int(hp_pct); sim.cmd(pid, {"c": "stop"}); return
	var tgt := int(r["target"])
	if tgt != -1 and sim.mobs.has(tgt) and sim.mobs[tgt]["alive"]:
		_target_t += 0.25
		if _target_t > 25.0 and int(sim.mobs[tgt]["hp"]) >= int(sim.mobs[tgt]["max_hp"]):
			_blacklist[tgt] = sim.time + 30.0; sim.cmd(pid, {"c": "stop"}); return
		_rotation(sim, pid, tgt)
		status = "Fighting %s" % Defs.MOBS[sim.mobs[tgt]["kind"]]["name"]
		return
	_target_t = 0.0
	# loot
	var drop := _pick_drop(sim, pid)
	if drop != -1:
		if int(r["pick"]) != drop: sim.cmd(pid, {"c": "pickup", "id": drop})
		status = "Looting"; return
	if hp_pct < float(s["rest_below"]) and _attackers(sim, pid).is_empty():
		state = "rest"; return
	var m := _choose(sim, pid)
	if m != -1:
		sim.cmd(pid, {"c": "attack", "id": m}); _rotation(sim, pid, m)
		status = "Engaging %s" % Defs.MOBS[sim.mobs[m]["kind"]]["name"]
		return
	# nothing in range: drift back to the centre
	status = "Searching for prey..."
	if pos.distance_to(center()) > 4.0 and r["path"].is_empty():
		sim.cmd(pid, {"c": "move", "to": [center().x + randf_range(-3, 3), center().y + randf_range(-3, 3)]})

func events_msg(sim: WorldSim, t: String) -> void:
	sim.events.append({"e": "msg", "txt": t, "c": "bot"})

func _potion(sim: WorldSim, pid: int, k: String) -> void:
	for base in (["hp_m", "hp_s"] if k == "hp" else ["mp_m", "mp_s"]):
		if sim.count_item(pid, base) > 0:
			if sim.cmd(pid, {"c": "use_item", "base": base}) == "": return

func _pots(sim: WorldSim, pid: int, k: String) -> int:
	return sim.count_item(pid, k + "_s") + sim.count_item(pid, k + "_m")

func _need_return(sim: WorldSim, pid: int) -> String:
	var rr: Dictionary = s["ret"]
	if sim.free_slots(pid) <= int(rr["bag_free"]): return "bag nearly full"
	if _pots(sim, pid, "hp") <= int(rr["hp_pots"]) and int(s["supply"]["hp_n"]) > 0: return "HP tonics running low"
	if _pots(sim, pid, "mp") <= int(rr["mp_pots"]) and int(s["supply"]["mp_n"]) > 0: return "MP tonics running low"
	return ""

func _attackers(sim: WorldSim, pid: int) -> Array:
	var out := []
	for m in sim.mobs.values():
		if m["alive"] and int(m["target"]) == pid: out.append(m["id"])
	return out

func _fight_back(sim: WorldSim, pid: int) -> void:
	var a := _attackers(sim, pid)
	if not a.is_empty() and int(sim.rt[pid]["target"]) == -1: sim.cmd(pid, {"c": "attack", "id": a[0]})

func _choose(sim: WorldSim, pid: int) -> int:
	var p: Dictionary = sim.players[pid]
	var pos := sim.pos_of(pid)
	if s["attackers_first"]:
		var a := _attackers(sim, pid)
		if not a.is_empty(): return a[0]
	var best := -1; var best_v := INF
	for m in sim.mobs.values():
		if not m["alive"] or _blacklist.has(m["id"]) or m["returning"]: continue
		var md: Dictionary = Defs.MOBS[m["kind"]]
		if s["ignore"].get(m["kind"], false): continue
		if s["avoid_unique"] and md.get("unique", false): continue
		if int(m["level"]) - int(p["level"]) > int(s["max_above"]): continue
		if m["pos"].distance_to(center()) > float(s["radius"]): continue
		var other := int(m["target"])
		if other != -1 and other != pid: continue
		var dist: float = m["pos"].distance_to(pos)
		var v := dist
		match s["priority"]:
			"lowest_hp": v = float(m["hp"]) + dist * 0.5
			"highest_level": v = -int(m["level"]) * 1000.0 + dist
			"lowest_level": v = int(m["level"]) * 1000.0 + dist
			"most_xp": v = -float(Rules.xp_reward(int(md["xp"]), int(m["level"]), int(p["level"]))) / maxf(1.0, float(m["hp"])) * 1000.0 + dist * 0.2
		if v < best_v: best_v = v; best = m["id"]
	return best

func _rotation(sim: WorldSim, pid: int, tgt: int) -> void:
	var r: Dictionary = sim.rt[pid]
	if r["queued"] != "" or r["lock"] > 0: return
	var crowd := 0
	for m in sim.mobs.values():
		if m["alive"] and m["pos"].distance_to(sim.pos_of(pid)) < 5.0 and (int(m["target"]) == pid): crowd += 1
	if int(s["aoe_at"]) > 0 and crowd >= int(s["aoe_at"]):   # crowd: AoE skills first
		for e in s["rotation"]:
			if e.get("on", true) and Defs.SKILLS[e["id"]]["type"] == "aoe" and sim.can_cast(pid, e["id"]) == "":
				if sim.cmd(pid, {"c": "skill", "id": e["id"], "target": tgt}) == "": return
	for e in s["rotation"]:
		if not e.get("on", true): continue
		var sid: String = e["id"]
		if sim.can_cast(pid, sid) == "":
			if sim.cmd(pid, {"c": "skill", "id": sid, "target": tgt}) == "": return
	if not s["autoattack"] and r["queued"] == "":
		pass   # waits for the next skill to come off cooldown

func _wants(sim: WorldSim, pid: int, d: Dictionary) -> bool:
	var L: Dictionary = s["loot"]
	if L["only_mine"] and int(d["owner"]) != pid: return false
	if d.has("gold"): return L["gold"]
	var it: Dictionary = d["item"]; var kind: String = Defs.ITEMS[it["base"]]["kind"]
	if kind in ["potion", "scroll"]: return L["potions"]
	if kind == "material": return L["materials"]
	return int(L["gear_min"]) >= 0 and int(it["rarity"]) >= int(L["gear_min"])

func _pick_drop(sim: WorldSim, pid: int) -> int:
	var pos := sim.pos_of(pid); var best := -1; var bd := INF
	for d in sim.drops.values():
		var dist: float = d["pos"].distance_to(pos)
		if dist > float(s["loot"]["radius"]) or not _wants(sim, pid, d): continue
		if sim.free_slots(pid) == 0 and not d.has("gold"): continue
		if dist < bd: bd = dist; best = d["id"]
	return best

func _go_home(sim: WorldSim, pid: int) -> void:
	var r: Dictionary = sim.rt[pid]
	var pos := sim.pos_of(pid)
	if Layout.in_town(pos): state = "shop"; _shop_step = 0; return
	if s["ret"]["use_scroll"] and sim.count_item(pid, "scroll_return") > 0 and _attackers(sim, pid).is_empty():
		if sim.cmd(pid, {"c": "use_item", "base": "scroll_return"}) == "": status = "Reading Homeward Scroll"; return
	_fight_back(sim, pid)
	if int(r["target"]) != -1: _rotation(sim, pid, int(r["target"])); status = "Fighting my way out"; return
	status = "Walking back to %s" % Defs.TOWN
	if r["path"].is_empty(): sim.cmd(pid, {"c": "move", "to": [Defs.SPAWN.x, Defs.SPAWN.y]})

func _walk_to_npc(sim: WorldSim, pid: int, npc: String) -> bool:
	var np: Vector2 = Defs.NPCS[npc]["pos"]
	var pos := sim.pos_of(pid)
	var stand := np + (Vector2(0, 0) - np).normalized() * 0.0 + Vector2(0, 2.0)
	if pos.distance_to(np) < 4.0: return true
	if sim.rt[pid]["path"].is_empty(): sim.cmd(pid, {"c": "move", "to": [stand.x, stand.y]})
	status = "Walking to %s" % Defs.NPCS[npc]["name"]
	return false

func _do_shop(sim: WorldSim, pid: int) -> void:
	var p: Dictionary = sim.players[pid]
	var sp: Dictionary = s["supply"]
	match _shop_step:
		0:   # sell junk at the herbalist (any merchant buys)
			if not _walk_to_npc(sim, pid, "herbal"): return
			for i in range(p["bag"].size()):
				var it = p["bag"][i]
				if it == null: continue
				var kind: String = Defs.ITEMS[it["base"]]["kind"]
				if kind in Defs.EQUIP_SLOTS and int(it["rarity"]) < int(sp["sell_below"]): sim.cmd(pid, {"c": "sell", "slot": i})
				elif kind == "material" and sp["sell_mats"] and not sp["store_mats"]: sim.cmd(pid, {"c": "sell", "slot": i})
			_shop_step = 1
		1:
			for pair in [[sp["hp"], int(sp["hp_n"])], [sp["mp"], int(sp["mp_n"])], ["scroll_return", int(sp["scrolls"])]]:
				var need: int = pair[1] - sim.count_item(pid, pair[0])
				if need > 0:
					var afford := int(p["gold"]) / maxi(1, int(Defs.ITEMS[pair[0]]["price"]))
					var n := mini(need, afford)
					if n > 0:
						var why := sim.cmd(pid, {"c": "buy", "shop": "herbal", "base": pair[0], "n": n})
						if why != "": events_msg(sim, "Autopilot: couldn't buy %s (%s)" % [Defs.ITEMS[pair[0]]["name"], why])
			status = "Restocked tonics"
			_shop_step = 2 if sp["store_mats"] else 3
		2:
			if not _walk_to_npc(sim, pid, "keeper"): return
			for i in range(p["bag"].size()):
				var it = p["bag"][i]
				if it != null and Defs.ITEMS[it["base"]]["kind"] == "material": sim.cmd(pid, {"c": "store", "slot": i})
			_shop_step = 3
		3:
			var reason := _need_return(sim, pid)
			if reason != "":
				events_msg(sim, "Autopilot: still %s after shopping (not enough gold?) - stopping." % reason); stop(); return
			events_msg(sim, "Autopilot: resupplied, returning to the hunt.")
			state = "travel"; sim.cmd(pid, {"c": "move", "to": [center().x, center().y]})
