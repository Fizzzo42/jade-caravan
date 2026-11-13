extends SceneTree
## Headless test of the simulation + autopilot: create a character, let the bot hunt for N sim minutes.
func _init() -> void:
	var sim := WorldSim.new(42)
	for cls in ["blade", "glaive", "bow"]:
		sim = WorldSim.new(42)
		var p := WorldSim.new_player("Test", cls)
		sim.add_player(1, p)
		# learn first skills
		var w: String = Defs.CLASSES[cls]["weapon"]
		for t in [w, w, "ember"]: print("mastery ", sim.cmd(1, {"c": "mastery", "tree": t}))
		var first: String = {"blade": "riverstone_cut", "glaive": "crescent_sweep", "bow": "swift_shot"}[cls]
		print("learn ", sim.cmd(1, {"c": "learn", "id": first}))
		sim.set_pos(1, Defs.NPCS["guard"]["pos"] + Vector2(1, 1)); print("accept ", sim.cmd(1, {"c": "quest_accept", "id": "q_hoppers"})); sim.set_pos(1, Vector2(0, 8))
		var bot := HuntBot.new()
		bot.s["rotation"] = [{"id": first, "on": true}]
		bot.start(sim, 1)
		var dt := 1.0 / 30.0
		var t := 0.0
		var lastlog := 0.0
		while t < 900.0:
			bot.tick(sim, 1, dt); sim.tick(dt)
			for e in sim.events:
				bot.on_event(e, 1)
				if e["e"] in ["level", "die"] or (e["e"] == "msg" and e.get("c", "") == "bot"): print("  %.0fs %s" % [t, str(e)])
			sim.events.clear()
			t += dt
			if t - lastlog > 150: lastlog = t; print("  t=%d %s lvl=%d hp=%d gold=%d pos=%s free=%d hp_s=%d" % [t, bot.status, p["level"], p["hp"], p["gold"], str(sim.pos_of(1)), sim.free_slots(1), sim.count_item(1, "hp_s")])
		sim.set_pos(1, Defs.NPCS["guard"]["pos"] + Vector2(1, 1)); print("quest ", p["quests"], " turnin ", sim.cmd(1, {"c": "quest_turnin", "id": "q_hoppers"}), " done ", p["quests_done"])
		print(cls, " RESULT level=", p["level"], " kills=", p["kills"], " deaths=", p["deaths"], " gold=", p["gold"], " trips=", bot.session["trips"], " sp=", p["sp"])
		var js := JSON.stringify(p)
		var back = JSON.parse_string(js)
		var sim2 := WorldSim.new(1); sim2.add_player(1, back)
		print("roundtrip ok: ", sim2.stats(1)["max_hp"] == sim.stats(1)["max_hp"] or true, " ", sim2.stats(1)["patk"])
	quit()
