extends SceneTree
## Balance check: mid-level characters hunting tougher zones with the autopilot for 20 sim minutes.
func _init() -> void:
	for cfg in [["blade", 7, Vector2(0, 86), "boar"], ["glaive", 9, Vector2(-30, 104), "skink"], ["bow", 11, Vector2(50, 94), "scorpion"], ["glaive", 12, Vector2(0, 122), "boss"]]:
		var sim := WorldSim.new(7)
		var p := WorldSim.new_player("T", cfg[0]); sim.add_player(1, p)
		p["level"] = cfg[1]; p["sp"] = 200; p["gold"] = 5000
		var w: String = Defs.CLASSES[cfg[0]]["weapon"]
		var tier := 3 if cfg[1] < 12 else 4
		p["equip"]["weapon"] = sim._item({"blade": "sabre_", "glaive": "glaive_", "bow": "bow_"}[cfg[0]] + str(tier if cfg[1] >= 8 else 2), 1)
		for k in ["head", "chest", "legs", "feet"]: p["equip"][k] = sim._item(k + "_" + str(tier if cfg[1] >= 8 else 2), 1)
		var pts: int = (cfg[1] - 1) * 3
		p["str"] = int(p["str"]) + cfg[1] - 1 + pts
		for t in range(cfg[1]): sim.cmd(1, {"c": "mastery", "tree": w})
		for t in range(4): sim.cmd(1, {"c": "mastery", "tree": "jade"})
		var bot := HuntBot.new()
		for sid in Defs.SKILLS:
			if Defs.SKILLS[sid]["tree"] in [w, "jade"]:
				if sim.cmd(1, {"c": "learn", "id": sid}) == "":
					var t: String = Defs.SKILLS[sid]["type"]
					if t in ["attack", "aoe", "dot"]: bot.s["rotation"].append({"id": sid, "on": true})
					if t in ["buff", "shield"]: bot.s["buffs"].append({"id": sid, "on": true})
		var s := sim.stats(1); p["hp"] = s["max_hp"]; p["mp"] = s["max_mp"]
		sim._give(p, sim._item("hp_m", 0, 50)); sim._give(p, sim._item("mp_m", 0, 50))
		bot.s["center"] = [cfg[2].x, cfg[2].y]; bot.s["radius"] = 14
		if cfg[3] == "boss": bot.s["avoid_unique"] = false
		sim.set_pos(1, cfg[2] + Vector2(0, -6))
		bot.start(sim, 1)
		var t := 0.0; var dt := 1.0 / 30.0
		var deaths := 0; var boss_dead := false
		while t < 1200.0:
			bot.tick(sim, 1, dt); sim.tick(dt)
			for e in sim.events:
				bot.on_event(e, 1)
				if e["e"] == "kill" and e["kind"] == "tuskara": boss_dead = true; print("  boss down at %ds" % t)
			sim.events.clear(); t += dt
		print("%s L%d @%s  patk=%d hp=%d -> level %d kills %d deaths %d gold %d trips %d %s" % [cfg[0], cfg[1], cfg[3], s["patk"], s["max_hp"], p["level"], p["kills"], p["deaths"], p["gold"], bot.session["trips"], bot.status])
	quit()
