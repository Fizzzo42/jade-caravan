extends SceneTree
## Regression tests. Run: npm run test:godot
var fails := 0
var checks := 0

func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", msg)

func frames(n := 5) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	create_timer(240.0, true, false, true).timeout.connect(func(): print("FAIL timeout"); quit(1))
	await run()
	print("CI TESTS: %d checks, %d failures" % [checks, fails])
	quit(1 if fails or checks == 0 else 0)

var sim: WorldSim
var p: Dictionary

func fresh(cls := "blade") -> void:
	sim = WorldSim.new(42)
	p = WorldSim.new_player("Test", cls)
	sim.add_player(1, p)

func ok(c: Dictionary) -> void:
	var r := sim.cmd(1, c)
	check(r == "", "%s -> %s" % [c, r])

func bad(c: Dictionary) -> void:
	check(sim.cmd(1, c) != "", "rejected: %s" % c)

func go(npc: String) -> void:
	sim.set_pos(1, Defs.NPCS[npc]["pos"] + Vector2(1, 1))

func slot(base: String, arr := "bag") -> int:
	for i in p[arr].size():
		if p[arr][i] != null and p[arr][i]["base"] == base: return i
	return -1

func step(sec: float) -> void:
	var t := 0.0
	while t < sec:
		sim.tick(0.05); t += 0.05

func run() -> void:
	# data integrity
	for s in Defs.SHOPS:
		check(Defs.NPCS.has(s), "shop npc " + s)
		for b in Defs.SHOPS[s]["sells"]: check(Defs.ITEMS.has(b), "shop item " + b)
	for q in Defs.QUESTS.values():
		check(Defs.NPCS.has(q["giver"]) and Defs.MOBS.has(q["kill"]) and Defs.ITEMS.has(q["item"]), "quest refs " + q["name"])
	for z in Defs.ZONES: check(Defs.MOBS.has(z["mob"]), "zone mob")
	for sk in Defs.SKILLS.values(): check(Defs.TREES.has(sk["tree"]), "skill tree")
	fresh()
	var rng := RandomNumberGenerator.new(); rng.seed = 1
	for b in Defs.ITEMS:
		var it := sim._item(b, 3)
		check(Defs.item_name(it) != "" and Rules.sell_price(it) >= 0, "item " + b)
		Rules.item_lines(it)

	# commands
	bad({"c": "nope"})
	check(sim.cmd(9, {"c": "stop"}) == "no player", "unknown player")
	var start := sim.pos_of(1)
	ok({"c": "move", "to": [0, 14]}); step(1.0)
	check(sim.pos_of(1).distance_to(start) > 1.0, "moves")
	ok({"c": "stop"})
	bad({"c": "use_item", "base": "hp_s"})
	p["hp"] = 10
	ok({"c": "use_item", "base": "hp_s"})
	check(p["hp"] > 10, "potion heals")
	bad({"c": "use_item", "base": "hp_s"})
	bad({"c": "unequip", "slot": "weapon"})
	ok({"c": "unequip", "slot": "chest"})
	ok({"c": "equip", "slot": slot("chest_1")})
	sim._give(p, sim._item("bow_1")); sim._give(p, sim._item("sabre_4"))
	bad({"c": "equip", "slot": slot("bow_1")})
	bad({"c": "equip", "slot": slot("sabre_4")})
	ok({"c": "discard", "slot": slot("sabre_4")})
	ok({"c": "swap", "a": slot("bow_1"), "b": 30})
	check(slot("bow_1") == 30, "swap")
	bad({"c": "buy", "shop": "herbal", "base": "hp_s"})
	go("herbal")
	var g: int = p["gold"]
	ok({"c": "buy", "shop": "herbal", "base": "hp_s", "n": 2})
	check(p["gold"] < g and sim.count_item(1, "hp_s") == 21, "buy")
	bad({"c": "buy", "shop": "herbal", "base": "hp_m", "n": 50})
	g = p["gold"]
	ok({"c": "sell", "slot": 30})
	check(p["gold"] > g, "sell")
	go("keeper")
	ok({"c": "store", "slot": slot("mp_s")})
	check(sim.count_item(1, "mp_s") == 0, "stored")
	ok({"c": "withdraw", "slot": slot("mp_s", "storage")})
	go("smith")
	sim._give(p, sim._item("head_1")); sim._give(p, sim._item("jade_shard", 0, 2))
	ok({"c": "enhance", "slot": slot("head_1")})
	check(p["bag"][slot("head_1")]["plus"] == 1, "enhanced")
	bad({"c": "stat", "stat": "str"})
	sim._gain_xp(1, Defs.xp_to_next(1))
	check(p["level"] == 2, "level up")
	ok({"c": "stat", "stat": "str"})
	ok({"c": "hotbar", "slot": 0, "entry": {"t": "item", "id": "hp_s"}})
	bad({"c": "hotbar", "slot": 10})
	go("sage")
	ok({"c": "teleport"})
	check(not Layout.in_town(sim.pos_of(1)), "teleported out")
	ok({"c": "use_item", "base": "scroll_return"}); step(3.5)
	check(Layout.in_town(sim.pos_of(1)), "scroll returns home")
	sim._drop(sim.pos_of(1), 1, {"gold": 50})
	g = p["gold"]
	ok({"c": "pickup", "id": sim.drops.keys()[0]}); step(2.0)
	check(p["gold"] == g + 50, "loot picked up")
	go("guard")
	ok({"c": "quest_accept", "id": "q_hoppers"})
	bad({"c": "quest_accept", "id": "q_hoppers"})
	bad({"c": "quest_turnin", "id": "q_hoppers"})
	p["quests"]["q_hoppers"] = Defs.QUESTS["q_hoppers"]["n"]
	ok({"c": "quest_turnin", "id": "q_hoppers"})
	check("q_hoppers" in p["quests_done"], "quest done")
	sim._player_die(1)
	bad({"c": "stop"})
	ok({"c": "revive"})
	check(p["hp"] > 0 and p["deaths"] == 1, "revived")
	check(sim.snapshot_for(1).has("me"), "snapshot")

	# every skill can be learned and cast
	for cls in Defs.CLASSES:
		fresh(cls)
		p["level"] = Defs.MAX_LEVEL; p["sp"] = 99999
		for t in p["masteries"]:
			for i in Defs.MAX_LEVEL: ok({"c": "mastery", "tree": t})
		for sid in Defs.SKILLS:
			if not p["masteries"].has(Defs.SKILLS[sid]["tree"]): continue
			ok({"c": "learn", "id": sid})
			var mob: Dictionary = sim.mobs.values()[0]
			mob["alive"] = true; mob["hp"] = 100000; mob["max_hp"] = 100000
			sim.set_pos(1, mob["pos"] + Vector2(1, 0))
			p["mp"] = 99999
			sim.rt[1]["lock"] = 0.0
			ok({"c": "skill", "id": sid, "target": mob["id"]})
			step(1.0)
			check(sim.rt[1]["cds"].has(sid) or Rules.skill_mp(Defs.SKILLS[sid], 1) == 0 or p["mp"] < 99999, "cast " + sid)

	# autopilot hunts with every class
	for cls in ["blade", "glaive", "bow"]:
		fresh(cls)
		var w: String = Defs.CLASSES[cls]["weapon"]
		var first: String = {"blade": "riverstone_cut", "glaive": "crescent_sweep", "bow": "swift_shot"}[cls]
		ok({"c": "mastery", "tree": w}); ok({"c": "learn", "id": first})
		var bot := HuntBot.new()
		bot.s["rotation"] = [{"id": first, "on": true}]
		bot.start(sim, 1)
		for i in 30 * 180:
			bot.tick(sim, 1, 1.0 / 30.0); sim.tick(1.0 / 30.0)
			for e in sim.events: bot.on_event(e, 1)
			sim.events.clear()
		check(p["kills"] >= 10 and p["level"] >= 2, "%s bot hunts (%d kills)" % [cls, p["kills"]])
		SaveGame.write(p, bot.s, {})
		var sim2 := WorldSim.new(1); sim2.add_player(1, SaveGame.read()["player"])
		check(sim2.stats(1)["max_hp"] == sim.stats(1)["max_hp"], "save roundtrip")
	SaveGame.erase()
	check(not SaveGame.exists(), "save erased")

	# client
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await frames(10)
	main._js_cmd(["new blade"])
	await frames(10)
	check(main.playing and main.hud != null, "client playing")
	for w in main.hud.windows.keys():
		main.hud.open(w, "smith" if w == "shop" else ("keeper" if w == "storage" else ("guard" if w == "talk" else "")))
		await frames(3)
		check(main.hud.windows[w] != null and main.hud.windows[w].visible, "window " + w)
		main.hud.close_all()
	main._js_cmd(["teleport -12 42"]); main._js_cmd(["bot"])
	await create_timer(2.0).timeout
	check(main.bot.s["enabled"], "client bot on")
	main._js_cmd(["save"])
	check(SaveGame.exists(), "client saved")
	main.queue_free(); await frames(3)
