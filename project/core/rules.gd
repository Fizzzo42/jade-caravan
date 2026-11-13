class_name Rules
## Pure game rules: derived stats, damage formula, loot rolls. No engine state, deterministic given an RNG.

static func trees_for(cls: String) -> Array:
	return [Defs.CLASSES[cls]["weapon"], "ember", "jade"]

static func _bonus_sum(p: Dictionary, key: String) -> float:
	var t := 0.0
	for slot in Defs.EQUIP_SLOTS:
		var it = p["equip"].get(slot)
		if it == null: continue
		t += float(it.get("bonus", {}).get(key, 0))
	return t

static func _base_sum(p: Dictionary, key: String) -> float:
	var t := 0.0
	for slot in Defs.EQUIP_SLOTS:
		var it = p["equip"].get(slot)
		if it == null: continue
		var d: Dictionary = Defs.ITEMS[it["base"]]
		var v := float(d.get(key, 0))
		if v != 0 and key in ["patk", "matk", "pdef", "mdef"]:
			v *= 1.0 + 0.1 * int(it.get("plus", 0)) + 0.06 * int(it.get("rarity", 0))   # rarity adds base power
		t += v
	return t

static func buff_sum(buffs: Dictionary, key: String) -> float:
	var t := 0.0
	for id in buffs:
		var fx: Dictionary = Defs.SKILLS.get(id, {}).get("fx", {})
		t += float(fx.get(key, 0))
	return t

static func derive(p: Dictionary, buffs: Dictionary = {}) -> Dictionary:
	var lvl := int(p["level"])
	var s := float(p["str"]) + _bonus_sum(p, "str")
	var i := float(p["int"]) + _bonus_sum(p, "int")
	var w = p["equip"].get("weapon")
	var wd: Dictionary = Defs.ITEMS[w["base"]] if w != null else {}
	var wtree: String = Defs.CLASSES[p["cls"]]["weapon"]
	var m: Dictionary = p["masteries"]
	var d := {}
	d["str"] = s; d["int"] = i
	d["max_hp"] = int((180 + s * 9 + lvl * 18 + _base_sum(p, "hp") + _bonus_sum(p, "hp")) * (1.0 + buff_sum(buffs, "hp_pct") / 100.0))
	d["max_mp"] = int(120 + i * 9 + lvl * 14 + _base_sum(p, "mp") + _bonus_sum(p, "mp"))
	var patk := (_base_sum(p, "patk") + s * 1.2 + 4) * (1.0 + 0.02 * int(m.get(wtree, 0)))
	patk *= 1.0 + (_bonus_sum(p, "patk_pct") + buff_sum(buffs, "patk_pct")) / 100.0
	var matk := (_base_sum(p, "matk") + i * 1.3 + 4) * (1.0 + 0.02 * int(m.get("ember", 0)) + 0.01 * int(m.get("jade", 0)))
	matk *= 1.0 + (_bonus_sum(p, "matk_pct") + buff_sum(buffs, "matk_pct")) / 100.0
	d["patk"] = patk; d["matk"] = matk
	d["pdef"] = (_base_sum(p, "pdef") + s * 0.4) * (1.0 + (_bonus_sum(p, "pdef_pct") + buff_sum(buffs, "pdef_pct")) / 100.0)
	d["mdef"] = (_base_sum(p, "mdef") + i * 0.4) * (1.0 + buff_sum(buffs, "mdef_pct") / 100.0)
	d["block"] = _base_sum(p, "block") + buff_sum(buffs, "block")
	d["crit"] = 5.0 + _bonus_sum(p, "crit") + buff_sum(buffs, "crit")
	d["aspd"] = float(wd.get("aspd", 1.4)) / (1.0 + buff_sum(buffs, "aspd_pct") / 100.0)
	d["range"] = float(wd.get("range", 1.8)) + (buff_sum(buffs, "range") if wd.get("wtype", "") == "bow" else 0.0)
	d["speed"] = (5.2 + _base_sum(p, "speed")) * (1.0 + (_bonus_sum(p, "speed_pct") + buff_sum(buffs, "speed_pct")) / 100.0)
	d["hp_regen"] = 1.0 + lvl * 0.2 + _bonus_sum(p, "hp_regen")
	d["mp_regen"] = 1.2 + i * 0.03 + buff_sum(buffs, "mp_regen")
	return d

static func damage(rng: RandomNumberGenerator, atk: float, mult: float, def: float, la: int, ld: int, crit: float = 5.0, block: float = 0.0) -> Dictionary:
	## Returns {amt:int, crit:bool, miss:bool, block:bool}
	var miss_ch := 0.04 + maxi(0, ld - la) * 0.03
	if rng.randf() < miss_ch: return {"amt": 0, "crit": false, "miss": true, "block": false}
	if block > 0 and rng.randf() * 100.0 < block: return {"amt": 0, "crit": false, "miss": false, "block": true}
	var lf := 1.0 + clampf((la - ld) * 0.05, -0.45, 0.3)
	var v := atk * mult * 120.0 / (120.0 + def) * lf * rng.randf_range(0.9, 1.1)
	var c := rng.randf() * 100.0 < crit
	if c: v *= 1.8
	return {"amt": max(1, int(v)), "crit": c, "miss": false, "block": false}

static func skill_power(sk: Dictionary, rank: int) -> float:
	return float(sk.get("mult", 1.0)) * (1.0 + 0.12 * (rank - 1))

static func skill_mp(sk: Dictionary, rank: int) -> int:
	return int(float(sk.get("mp", 0)) * (1.0 + 0.15 * (rank - 1)))

static func skill_rank_req(sk: Dictionary, next_rank: int) -> int:
	return int(sk["req"]) + (next_rank - 1) * 2

static func mastery_cost(cur: int) -> int:
	return 1 + cur / 4

static func xp_reward(base: int, mob_lvl: int, pl_lvl: int) -> int:
	var diff := mob_lvl - pl_lvl
	var f := clampf(1.0 + diff * 0.12, 0.1, 1.6)
	return max(1, int(base * f))

# ---- loot ----------------------------------------------------------------------------------------
static func roll_rarity(rng: RandomNumberGenerator, boss: bool) -> int:
	var r := rng.randf() * 100.0
	if boss:
		if r < 25: return 4
		if r < 60: return 3
		return 2
	if r < 0.5: return 3
	if r < 6: return 2
	if r < 30: return 1
	return 0

static func make_item(rng: RandomNumberGenerator, uid: int, base: String, rarity: int = 0, n: int = 1) -> Dictionary:
	var it := {"uid": uid, "base": base, "rarity": rarity, "plus": 0, "bonus": {}, "n": n}
	var d: Dictionary = Defs.ITEMS[base]
	if d["kind"] in Defs.EQUIP_SLOTS:
		var keys := Defs.BONUSES.keys()
		var lines := rarity + (1 if rarity == 4 else 0)
		for k in range(lines):
			var key: String = keys[rng.randi() % keys.size()]
			var b: Dictionary = Defs.BONUSES[key]
			it["bonus"][key] = int(it["bonus"].get(key, 0)) + rng.randi_range(int(b["min"]), int(b["max"])) * (2 if rarity == 4 else 1)
		if rarity >= 3 and rng.randf() < 0.5: it["plus"] = rng.randi_range(1, rarity - 1)
	else:
		it["rarity"] = 0
	return it

static func gear_pool(mob_lvl: int) -> Array:
	var out: Array = []
	for k in Defs.ITEMS:
		var d: Dictionary = Defs.ITEMS[k]
		if d["kind"] in Defs.EQUIP_SLOTS and int(d.get("lvl", 1)) <= mob_lvl + 2 and int(d.get("lvl", 1)) >= mob_lvl - 6:
			out.append(k)
	return out

static func sell_price(it: Dictionary) -> int:
	var d: Dictionary = Defs.ITEMS[it["base"]]
	var p := int(d.get("sell", int(d.get("price", 0)) / 4))
	p = int(p * (1.0 + 0.8 * int(it.get("rarity", 0)) + 0.3 * int(it.get("plus", 0))))
	return max(1, p) * int(it.get("n", 1))

static func item_lines(it: Dictionary) -> Array:
	## Human-readable tooltip lines.
	var d: Dictionary = Defs.ITEMS[it["base"]]
	var lines: Array = []
	var r := int(it.get("rarity", 0))
	if d["kind"] in Defs.EQUIP_SLOTS:
		lines.append("%s %s" % [Defs.RARITY[r], d["kind"].capitalize() + (" (" + Defs.CLASSES_BY_WEAPON(d["wtype"]) + ")" if d.has("wtype") else "")])
		lines.append("Requires level %d" % int(d.get("lvl", 1)))
		var mul := 1.0 + 0.1 * int(it.get("plus", 0)) + 0.06 * r
		for k in ["patk", "matk", "pdef", "mdef"]:
			if d.has(k): lines.append("%s %d" % [{"patk": "Phys. attack", "matk": "Magic attack", "pdef": "Phys. defence", "mdef": "Magic defence"}[k], int(d[k] * mul)])
		if d.has("aspd"): lines.append("Attack interval %.2fs, range %.0fm" % [d["aspd"], d["range"]])
		if d.has("block"): lines.append("Block chance %d%%" % d["block"])
		if d.has("speed"): lines.append("Move speed +%.1f" % d["speed"])
		if d.has("hp"): lines.append("Max HP +%d" % d["hp"])
		if d.has("mp"): lines.append("Max MP +%d" % d["mp"])
		for k in it.get("bonus", {}):
			lines.append("+%d %s" % [int(it["bonus"][k]), Defs.BONUSES[k]["label"]])
	elif d["kind"] == "potion":
		lines.append("Restores %d %s" % [d["amount"], d["restore"].to_upper()])
	elif d["kind"] == "scroll":
		lines.append("Returns you to %s after a 3 s chant" % Defs.TOWN)
	else:
		lines.append("Trade good")
	lines.append("Sells for %d gold" % sell_price(it))
	return lines
