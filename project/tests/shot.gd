extends Node
## Screenshot harness: boots main, runs a scripted scenario, saves PNGs.
## usage: godot --path . res://tests/shot.tscn -- <outdir> <scenario>
var main: Node
var out := "/tmp"
var scen := "overview"
var f := 0

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	if a.size() > 1: scen = a[1]
	main = load("res://main.tscn").instantiate(); add_child(main)

func snap(n: String) -> void:
	var img := get_viewport().get_texture().get_image(); img.save_png(out + "/" + n + ".png"); print("saved ", n)

func _process(_dt: float) -> void:
	f += 1
	match scen:
		"title":
			if f == 40: snap("title")
			if f == 42: main._creation()
			if f == 70: snap("create")
			if f == 72: get_tree().quit()
		"town":
			if f == 5: main._start(WorldSim.new_player("Suyin", "glaive"), {})
			if f == 8: main.cam_yaw = 0.3; main.cam_pitch = 0.55; main.cam_dist = 34.0; main.sim.set_pos(1, Vector2(0, 22))
			if f == 60: snap("town_overview")
			if f == 62: main.sim.set_pos(1, Vector2(-6, 11)); main.cam_yaw = -0.6; main.cam_pitch = 0.4; main.cam_dist = 12.0
			if f == 100: main.sim.set_pos(1, Vector2(-8, 18)); main._open_npc("herbal")
			if f == 130: snap("shop")
			if f == 132: get_tree().quit()
		"combat":
			if f == 5:
				var p := WorldSim.new_player("Liang", "blade")
				main._start(p, {}); p["level"] = 6; p["sp"] = 40; p["stat_points"] = 4
				var s0: WorldSim = main.sim
				for b in ["sabre_2", "head_2", "ring_2", "neck_1", "legs_2"]: s0._give(p, s0._item(b, s0.rng.randi_range(0, 3)))
				var s: WorldSim = main.sim
				for t in ["blade", "blade", "blade", "blade", "blade", "blade", "jade", "jade", "jade"]: s.cmd(1, {"c": "mastery", "tree": t})
				for sk in ["riverstone_cut", "tortoise_stance", "twin_crane", "jade_mend", "jade_skin"]: print(sk, s.cmd(1, {"c": "learn", "id": sk})); main.add_to_bar({"t": "skill", "id": sk})
				s.set_pos(1, Vector2(-14, 50))
				main.cam_yaw = 0.8; main.cam_pitch = 0.5; main.cam_dist = 11.0
			if f == 20: main.send({"c": "skill", "id": "tortoise_stance"})
			if f == 30: main._tab_target()
			if f > 30 and f % 40 == 0: main.send({"c": "skill", "id": "riverstone_cut"}); main.send({"c": "skill", "id": "twin_crane"})
			if f > 30 and int(main.sim.rt[1]["target"]) == -1: main._tab_target()
			if f == 230: snap("combat")
			if f == 232: main.hud.open("skills")
			if f == 260: snap("skills")
			if f == 262: main.hud.close_all(); main.hud.open("bag"); main.hud.open("char")
			if f == 290: snap("inventory")
			if f == 292: main.hud.close_all(); main.hud.open("bot")
			if f == 320: snap("bot_settings")
			if f == 322: main.toggle_bot(); main.hud.close_all()
			if f == 900: main.hud.open("bot")
			if f == 930: snap("bot_running")
			if f == 932: get_tree().quit()
		"repro":
			if f == 5: main._js_cmd(["new glaive"])
			if f == 10: main._js_cmd(["teleport -12 42"])
			if f == 20: main._js_cmd(["bot"])
			if f % 60 == 0:
				var p: Dictionary = main.sim.players[1]; var r: Dictionary = main.sim.rt[1]
				var t := int(r["target"])
				print("f=%d kills=%d hp=%d pos=%s tgt=%d path=%d atkcd=%.2f lock=%.2f pick=%d q=%s st=%s %s" % [f, p["kills"], p["hp"], str(main.sim.pos_of(1)), t, r["path"].size(), r["atk_cd"], r["lock"], r["pick"], r["queued"], main.bot.status, str(main.sim.mobs[t]["pos"]) + " hp" + str(main.sim.mobs[t]["hp"]) if main.sim.mobs.has(t) else ""])
			if f == 420: get_tree().quit()
		"mobs", "mobs2", "mobswalk", "closeup":
			if f == 5:
				main._start(WorldSim.new_player("Wenshu", "blade"), {}); main.sim.set_pos(1, Vector2(0, 66))
				main.cam_yaw = 0.0; main.cam_pitch = 0.22; main.cam_dist = 8.0
				if scen == "closeup": main.sim.set_pos(1, Vector2(0.3, 61.5)); main.cam_dist = 3.6; main.cam_pitch = 0.3
			if main.views_hidden_player(): pass
			if f >= 6 and (scen != "mobswalk" or f == 6):
				var kinds := ["hopper", "fox", "vulture", "boar", "skink", "greywhisker", "tuskara"] if scen in ["mobs", "mobswalk"] else (["hopper", "boar"] if scen == "closeup" else ["scorpion", "ram", "hopper", "boar"])
				var used := {}
				for id in main.sim.mobs:
					var m: Dictionary = main.sim.mobs[id]
					var k: String = m["kind"]
					var i := kinds.find(k)
					if i < 0 or used.has(k) or not m["alive"]: m["pos"] = Vector2(200, 200 + id); m["home"] = m["pos"]; continue
					used[k] = true
					var xs := [-8.0, -5.5, -3.0, -0.2, 3.0, 6.0, 10.5] if scen in ["mobs", "mobswalk"] else ([-0.9, 1.4] if scen == "closeup" else [-6.0, -1.5, 2.5, 6.0])
					m["pos"] = Vector2(xs[i] * 0.85, 59.0); m["home"] = m["pos"]; m["dest"] = m["pos"]; m["target"] = -1; m["facing"] = 0.6; m["atk_cd"] = 99.0
					if scen == "mobswalk": m["dest"] = m["pos"] + Vector2(-6, 9); m["wander"] = 99.0; m["home"] = m["dest"]
			if scen == "mobswalk" and f == 30: snap("mobswalk_" + out.get_file())
			if f == 90 and scen != "mobswalk": snap(scen + "_" + out.get_file())
			if f == 92: get_tree().quit()
		"quest":
			if f == 5: main._start(WorldSim.new_player("Wenshu", "blade"), {}); main.sim.set_pos(1, Defs.NPCS["guard"]["pos"] + Vector2(1.5, 1.5)); main.sim.cmd(1, {"c": "quest_accept", "id": "q_hoppers"}); main.sim.players[1]["quests"]["q_hoppers"] = 7; main.hud.open("talk", "guard")
			if f == 60: snap("contracts")
			if f == 62: get_tree().quit()
		"night":
			if f == 5: main._start(WorldSim.new_player("Wenshu", "bow"), {}); main.world.clock = 0.8; main.sim.set_pos(1, Vector2(0, 16)); main.cam_yaw = 3.1; main.cam_pitch = 0.32; main.cam_dist = 16.0
			if f == 70: snap("town_night")
			if f == 72: get_tree().quit()
		"boss":
			if f == 5:
				var p2 := WorldSim.new_player("Anaru", "bow")
				main._start(p2, {}); p2["level"] = 14; p2["str"] = 60
				var s2: WorldSim = main.sim
				p2["equip"]["weapon"] = s2._item("bow_4", 3); for k in ["head", "chest", "legs", "feet"]: p2["equip"][k] = s2._item(k + "_4", 2)
				p2["hp"] = 5000; s2.set_pos(1, Vector2(-6, 108)); main.cam_yaw = 2.6; main.cam_pitch = 0.45; main.cam_dist = 15.0
			if f == 15:
				for m in main.sim.mobs.values():
					if m["kind"] == "tuskara": main.send({"c": "attack", "id": m["id"]})
			if f == 150: snap("boss")
			if f == 202: get_tree().quit()
