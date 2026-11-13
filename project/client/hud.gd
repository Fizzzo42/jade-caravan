extends Control
## In-game HUD and windows. Talks to the game only through main.send(cmd) and reads sim state.
var main: Node
var sim: WorldSim
var pid := 1
var bot: HuntBot

var hp_bar: ProgressBar; var mp_bar: ProgressBar; var xp_bar: ProgressBar
var hp_lbl: Label; var mp_lbl: Label; var xp_lbl: Label; var name_lbl: Label; var buff_row: HBoxContainer
var tgt_panel: PanelContainer; var tgt_name: Label; var tgt_bar: ProgressBar; var tgt_hp: Label
var slots: Array = []
var log_box: RichTextLabel
var bot_lbl: Label; var bot_btn: Button
var windows := {}
var shop_id := ""
var minimap: Control
var death_panel: PanelContainer
var chant_bar: ProgressBar
var _dirty := true
var _acc := 0.0
var toast: Label
var quest_lbl: RichTextLabel
var hot_box: Control; var log_panel: Control; var bot_panel: Control

func setup(m: Node, s: WorldSim, b: HuntBot) -> void:
	main = m; sim = s; bot = b
	set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	_player_frame(); _target_frame(); _hotbar(); _xp(); _log(); _minimap(); _bot_status(); _death(); _chant()
	toast = UiKit.label("", 26, UiKit.GOLD, true); toast.position = Vector2(-300, 120)
	toast.custom_minimum_size = Vector2(600, 40); toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; toast.mouse_filter = MOUSE_FILTER_IGNORE; add_child(toast)
	for w in ["char", "bag", "skills", "bot", "shop", "storage", "talk", "menu", "help"]: windows[w] = null

func mark() -> void: _dirty = true

# ----------------------------------------------------------- frames
func _player_frame() -> void:
	var p := PanelContainer.new(); p.position = Vector2(12, 12); add_child(p)
	var v := UiKit.vbox(3); p.add_child(v)
	name_lbl = UiKit.label("", 19, UiKit.GOLD, true); v.add_child(name_lbl)
	hp_bar = UiKit.bar(Color(0.75, 0.12, 0.1), 260, 18); v.add_child(hp_bar)
	hp_lbl = UiKit.label("", 14); hp_bar.add_child(hp_lbl); hp_lbl.position = Vector2(70, -2); hp_lbl.custom_minimum_size = Vector2(120, 0); hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mp_bar = UiKit.bar(Color(0.15, 0.35, 0.8), 260, 18); v.add_child(mp_bar)
	mp_lbl = UiKit.label("", 14); mp_bar.add_child(mp_lbl); mp_lbl.position = Vector2(70, -2); mp_lbl.custom_minimum_size = Vector2(120, 0); mp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	buff_row = UiKit.hbox(3); v.add_child(buff_row); buff_row.custom_minimum_size = Vector2(0, 26)
	quest_lbl = RichTextLabel.new(); quest_lbl.bbcode_enabled = true; quest_lbl.fit_content = true; quest_lbl.custom_minimum_size = Vector2(300, 0)
	quest_lbl.position = Vector2(14, 150); quest_lbl.mouse_filter = MOUSE_FILTER_IGNORE; quest_lbl.add_theme_font_size_override("normal_font_size", 14)
	quest_lbl.add_theme_constant_override("outline_size", 5); quest_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9)); add_child(quest_lbl)

func _target_frame() -> void:
	tgt_panel = PanelContainer.new(); tgt_panel.position = Vector2(-170, 10); add_child(tgt_panel)
	var v := UiKit.vbox(2); tgt_panel.add_child(v)
	tgt_name = UiKit.label("", 18, Color.WHITE, true); tgt_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(tgt_name)
	tgt_bar = UiKit.bar(Color(0.75, 0.15, 0.1), 320, 16); v.add_child(tgt_bar)
	tgt_hp = UiKit.label("", 13); tgt_hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(tgt_hp)
	tgt_panel.visible = false

func _hotbar() -> void:
	var box := PanelContainer.new(); add_child(box); hot_box = box
	var h := UiKit.hbox(5); box.add_child(h)
	for i in range(10):
		var b := Button.new(); b.custom_minimum_size = Vector2(54, 54); b.focus_mode = Control.FOCUS_NONE; b.clip_text = true
		b.add_theme_font_override("font", UiKit.font_b); b.add_theme_font_size_override("font_size", 17)
		b.gui_input.connect(_slot_input.bind(i)); b.pressed.connect(func(): main.use_slot(i))
		var cd := ColorRect.new(); cd.color = Color(0, 0, 0, 0.6); cd.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(cd)
		var key := UiKit.label(str((i + 1) % 10), 13, Color(1, 1, 1, 0.8)); key.position = Vector2(4, 0); b.add_child(key)
		var cnt := UiKit.label("", 13, Color(1, 1, 0.8)); cnt.position = Vector2(30, 34); b.add_child(cnt)
		h.add_child(b); slots.append({"b": b, "cd": cd, "cnt": cnt})
	var sep := Control.new(); sep.custom_minimum_size = Vector2(8, 0); h.add_child(sep)
	for pair in [["C", "char", "Character (C)"], ["I", "bag", "Bag & equipment (I)"], ["K", "skills", "Skills & masteries (K)"], ["B", "bot", "Caravan Autopilot settings (B)"], ["≡", "menu", "Menu & save (Esc)"]]:
		var mb := UiKit.button(pair[0], toggle.bind(pair[1]), 18); mb.custom_minimum_size = Vector2(40, 54); mb.tooltip_text = pair[2]; h.add_child(mb)

func _slot_input(ev: InputEvent, i: int) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
		main.send({"c": "hotbar", "slot": i, "entry": null}); mark()

func _xp() -> void:
	xp_bar = UiKit.bar(Color(0.85, 0.65, 0.15), 100, 10); xp_bar.offset_top = -12; xp_bar.offset_bottom = -2; xp_bar.offset_left = 6; xp_bar.offset_right = -6; add_child(xp_bar)
	xp_lbl = UiKit.label("", 13); xp_lbl.position = Vector2(-150, -32); xp_lbl.custom_minimum_size = Vector2(300, 0); xp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; add_child(xp_lbl)

func _log() -> void:
	var p := PanelContainer.new(); p.custom_minimum_size = Vector2(380, 150); log_panel = p
	p.add_theme_stylebox_override("panel", UiKit.sb(Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), 0, 6, 8)); p.mouse_filter = MOUSE_FILTER_IGNORE; add_child(p)
	log_box = RichTextLabel.new(); log_box.bbcode_enabled = true; log_box.scroll_following = true; log_box.custom_minimum_size = Vector2(360, 140)
	log_box.add_theme_font_size_override("normal_font_size", 15); log_box.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(log_box)

var _last_msg := ""; var _last_msg_t := 0
func msg(t: String, c: String = "") -> void:
	var now := Time.get_ticks_msec()
	if t == _last_msg and now - _last_msg_t < 1500: return
	_last_msg = t; _last_msg_t = now
	var col := {"bad": "#ff7a6a", "gold": "#ffd36a", "dim": "#bfb5a5", "bot": "#8fe0ff", "loot": "#d8f0a0"}.get(c, "#f2e6cf")
	log_box.append_text("[color=%s]%s[/color]\n" % [col, t])
	if log_box.get_paragraph_count() > 60: log_box.remove_paragraph(0)

func show_toast(t: String) -> void:
	toast.text = t; toast.modulate.a = 1.0
	var tw := create_tween(); tw.tween_interval(2.2); tw.tween_property(toast, "modulate:a", 0.0, 0.8)

func _bot_status() -> void:
	var p := PanelContainer.new(); add_child(p); bot_panel = p
	var h := UiKit.hbox(8); p.add_child(h)
	bot_btn = UiKit.button("Autopilot: OFF", func(): main.toggle_bot(), 16); bot_btn.tooltip_text = "Start/stop the auto-hunt macro (P)"; h.add_child(bot_btn)
	bot_lbl = UiKit.label("", 15, Color(0.6, 0.9, 1.0)); bot_lbl.custom_minimum_size = Vector2(320, 0); h.add_child(bot_lbl)

func _death() -> void:
	death_panel = PanelContainer.new(); death_panel.position = Vector2(-170, -80); add_child(death_panel)
	var v := UiKit.vbox(10); death_panel.add_child(v)
	v.add_child(UiKit.title("You have fallen", 30))
	v.add_child(UiKit.label("The sand is warm beneath you...", 16))
	v.add_child(UiKit.button("Return to %s" % Defs.TOWN, func(): main.send({"c": "revive"}), 20))
	death_panel.visible = false

func _chant() -> void:
	chant_bar = UiKit.bar(Color(0.3, 0.8, 1.0), 260, 14); chant_bar.position = Vector2(-130, 120); chant_bar.max_value = 3.0; add_child(chant_bar); chant_bar.visible = false

func _minimap() -> void:
	minimap = Control.new(); minimap.set_script(load("res://client/minimap.gd"))
	minimap.position = Vector2(-212, 12); minimap.custom_minimum_size = Vector2(200, 200); minimap.size = Vector2(200, 200); add_child(minimap)
	minimap.sim = sim; minimap.pid = pid; minimap.bot = bot

# ----------------------------------------------------------- per frame
func _process(dt: float) -> void:
	if sim == null or not sim.players.has(pid): return
	var p: Dictionary = sim.players[pid]; var r: Dictionary = sim.rt[pid]
	var s := sim.stats(pid)
	name_lbl.text = "%s   Lv %d %s" % [p["name"], p["level"], Defs.CLASSES[p["cls"]]["name"]]
	hp_bar.max_value = s["max_hp"]; hp_bar.value = p["hp"]; hp_lbl.text = "%d / %d" % [p["hp"], s["max_hp"]]
	mp_bar.max_value = s["max_mp"]; mp_bar.value = p["mp"]; mp_lbl.text = "%d / %d" % [p["mp"], s["max_mp"]]
	var need := Defs.xp_to_next(int(p["level"]))
	xp_bar.max_value = need; xp_bar.value = p["xp"]; xp_lbl.text = "Level %d   %d / %d XP (%.1f%%)" % [p["level"], p["xp"], need, 100.0 * p["xp"] / need]
	var t := int(r["target"])
	if t != -1 and sim.mobs.has(t):
		var m: Dictionary = sim.mobs[t]; var md: Dictionary = Defs.MOBS[m["kind"]]
		tgt_panel.visible = true; tgt_name.text = "%s   Lv %d" % [md["name"], m["level"]]
		tgt_name.add_theme_color_override("font_color", main.actors.level_color(int(m["level"]), int(p["level"])) if not md.get("unique", false) else Color(1, 0.6, 0.2))
		tgt_bar.max_value = m["max_hp"]; tgt_bar.value = m["hp"]; tgt_hp.text = "%d / %d" % [m["hp"], m["max_hp"]]
	else: tgt_panel.visible = false
	for i in range(10):
		var e = p["hotbar"][i]; var sl: Dictionary = slots[i]; var b: Button = sl["b"]
		var frac := 0.0; var cnt := ""
		if e == null: b.text = ""; b.tooltip_text = "Empty slot - add skills from the Skills window (K)"; b.add_theme_stylebox_override("normal", UiKit.icon_style(Color(0.3, 0.25, 0.2), Color(0.4, 0.3, 0.2)))
		elif e["t"] == "skill":
			var sk: Dictionary = Defs.SKILLS[e["id"]]
			b.text = sk["icon"]; b.tooltip_text = "%s\n%s\nMP %d   Cooldown %.0fs" % [sk["name"], sk["desc"], Rules.skill_mp(sk, int(p["skills"].get(e["id"], 1))), sk["cd"]]
			b.add_theme_stylebox_override("normal", UiKit.icon_style(UiKit.tree_color(sk["tree"]), UiKit.tree_color(sk["tree"]).lightened(0.3)))
			if r["cds"].has(e["id"]): frac = r["cds"][e["id"]] / float(sk["cd"])
		else:
			var d: Dictionary = Defs.ITEMS[e["id"]]
			b.text = {"hp": "HP", "mp": "MP"}.get(d.get("restore", ""), "SC")
			b.tooltip_text = d["name"]; cnt = str(sim.count_item(pid, e["id"]))
			b.add_theme_stylebox_override("normal", UiKit.icon_style(Color(0.8, 0.2, 0.15) if d.get("restore", "") == "hp" else (Color(0.2, 0.4, 0.9) if d.get("restore", "") == "mp" else Color(0.6, 0.55, 0.3)), UiKit.GOLD))
			if d.has("restore"): frac = r["pot_cd"][d["restore"]]
		sl["cd"].size = Vector2(54, 54 * clampf(frac, 0, 1)); sl["cd"].position = Vector2(0, 54 * (1.0 - clampf(frac, 0, 1)))
		sl["cnt"].text = cnt
	bot_btn.text = "Autopilot: ON" if bot.s["enabled"] else "Autopilot: OFF"
	bot_btn.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6) if bot.s["enabled"] else Color(1.0, 0.92, 0.75))
	bot_lbl.text = bot.status if bot.s["enabled"] else "Press P to start hunting automatically"
	death_panel.visible = r["dead"]
	chant_bar.visible = r["chant"] > 0; chant_bar.value = 3.0 - r["chant"]
	_acc += dt
	if _acc > 0.5 or _dirty:
		_acc = 0.0; _buffs(r)
		var qt := ""
		for q in p["quests"]:
			var qd: Dictionary = Defs.QUESTS[q]; var n := int(p["quests"][q])
			qt += ("[color=#ffd36a]%s[/color]  %d/%d %s\n" % [qd["name"], n, qd["n"], "- report back!" if n >= int(qd["n"]) else ""])
		quest_lbl.text = qt
		for w in windows:
			if windows[w] != null and windows[w].visible and (w in ["char", "bot"] or _dirty): _refresh(w)
		_dirty = false
	minimap.queue_redraw()
	_layout()

func _layout() -> void:
	var vs := get_viewport_rect().size
	size = vs
	tgt_panel.position = Vector2((vs.x - tgt_panel.size.x) / 2.0, 10)
	hot_box.position = Vector2((vs.x - hot_box.size.x) / 2.0, vs.y - hot_box.size.y - 40)
	bot_panel.position = Vector2((vs.x - bot_panel.size.x) / 2.0, hot_box.position.y - bot_panel.size.y - 6)
	xp_bar.position = Vector2(6, vs.y - 12); xp_bar.size = Vector2(vs.x - 12, 10)
	xp_lbl.position = Vector2((vs.x - 300) / 2.0, vs.y - 34)
	log_panel.position = Vector2(10, vs.y - log_panel.size.y - 40)
	if hot_box.position.x < log_panel.size.x + 20: log_panel.position.y = bot_panel.position.y - log_panel.size.y - 6
	minimap.position = Vector2(vs.x - 212, 12)
	death_panel.position = (vs - death_panel.size) / 2.0
	chant_bar.position = Vector2((vs.x - 260) / 2.0, vs.y / 2.0 + 100)
	toast.position = Vector2((vs.x - 600) / 2.0, 110)
	for w in windows:   # keep windows on screen
		var win = windows[w]
		if win != null and win.visible:
			win.position.x = clampf(win.position.x, 0, maxf(0, vs.x - win.size.x))
			win.position.y = clampf(win.position.y, 0, maxf(0, vs.y - win.size.y))

func _buffs(r: Dictionary) -> void:
	for c in buff_row.get_children(): c.queue_free()
	for b in r["buffs"]:
		var sk: Dictionary = Defs.SKILLS[b]
		var l := UiKit.label("%s %d" % [sk["icon"], int(r["buffs"][b])], 13, Color.WHITE, true)
		var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", UiKit.icon_style(UiKit.tree_color(sk["tree"]), UiKit.GOLD)); pc.add_child(l)
		pc.tooltip_text = sk["name"] + ": " + sk["desc"]; buff_row.add_child(pc)
	if r["shield"] > 0: buff_row.add_child(UiKit.label("Ward %d" % r["shield"], 13, Color(0.6, 1, 0.9)))

# ----------------------------------------------------------- windows
func toggle(w: String) -> void:
	if windows[w] != null and windows[w].visible: close(w); return
	open(w)

func close(w: String) -> void:
	if windows[w] != null: windows[w].visible = false
	if w == "shop" or w == "storage": shop_id = ""; mark()

func any_open() -> bool:
	for w in windows: if windows[w] != null and windows[w].visible: return true
	return false

func close_all() -> bool:
	var any := false
	for w in windows:
		if windows[w] != null and windows[w].visible: close(w); any = true
	return any

func open(w: String, arg: String = "") -> void:
	if windows[w] == null:
		var win := PanelContainer.new(); add_child(win)
		var v := UiKit.vbox(6); win.add_child(v)
		var bar := UiKit.hbox(); v.add_child(bar)
		var tl := UiKit.title("", 22); tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bar.add_child(tl)
		tl.mouse_filter = MOUSE_FILTER_STOP; tl.gui_input.connect(_drag.bind(win))
		bar.add_child(UiKit.button("×", close.bind(w), 18))
		var body := UiKit.vbox(6); v.add_child(body)
		win.set_meta("title", tl); win.set_meta("body", body)
		var pos := {"char": Vector2(20, 130), "bag": Vector2(2000, 90), "skills": Vector2(300, 70), "bot": Vector2(300, 50), "shop": Vector2(300, 90), "storage": Vector2(300, 90), "talk": Vector2(420, 200), "menu": Vector2(490, 150), "help": Vector2(380, 80)}
		win.position = pos.get(w, Vector2(300, 100))
		windows[w] = win
	if w == "shop" or w == "storage": shop_id = arg
	if w == "talk": windows[w].set_meta("npc", arg)
	windows[w].visible = true; windows[w].move_to_front()
	_refresh(w)
	if w in ["shop", "storage"] and (windows["bag"] == null or not windows["bag"].visible): open("bag")

func _drag(ev: InputEvent, win: Control) -> void:
	if ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
		win.position += ev.relative; win.move_to_front()

func _body(w: String) -> VBoxContainer:
	var b: VBoxContainer = windows[w].get_meta("body")
	for c in b.get_children(): b.remove_child(c); c.queue_free()
	return b

func _refresh(w: String) -> void:
	if windows[w] == null: return
	var p: Dictionary = sim.players[pid]
	var tl: Label = windows[w].get_meta("title")
	match w:
		"char": tl.text = "Character"; _w_char(_body(w), p)
		"bag": tl.text = "Bag & Equipment"; _w_bag(_body(w), p)
		"skills": tl.text = "Skills & Masteries"; _w_skills(_body(w), p)
		"bot": tl.text = "Caravan Autopilot"; _w_bot(_body(w), p)
		"shop": tl.text = Defs.SHOPS[shop_id]["title"] if shop_id != "" else "Shop"; _w_shop(_body(w), p)
		"storage": tl.text = "Warehouse of Lanmen"; _w_storage(_body(w), p)
		"talk": var npc: String = windows[w].get_meta("npc"); tl.text = Defs.NPCS[npc]["name"]; _w_talk(_body(w), npc)
		"menu": tl.text = "Menu"; _w_menu(_body(w))
		"help": tl.text = "How to play"; _w_help(_body(w))
	windows[w].reset_size.call_deferred()

func _w_char(b: VBoxContainer, p: Dictionary) -> void:
	var s := sim.stats(pid)
	b.add_child(UiKit.label("%s - Level %d %s" % [p["name"], p["level"], Defs.CLASSES[p["cls"]]["name"]], 18, UiKit.GOLD, true))
	var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 14); b.add_child(g)
	for st in ["str", "int"]:
		g.add_child(UiKit.label(st.to_upper(), 18, Color.WHITE, true)); g.add_child(UiKit.label("%d" % int(s[st]), 18))
		var pb := UiKit.button("+", func(): main.send({"c": "stat", "stat": st}), 16); pb.disabled = int(p["stat_points"]) <= 0
		pb.tooltip_text = "STR: +HP, +physical attack & defence" if st == "str" else "INT: +MP, +magic attack & defence"; g.add_child(pb)
	b.add_child(UiKit.label("Unspent stat points: %d" % p["stat_points"], 16, Color(0.6, 1, 0.6) if p["stat_points"] > 0 else Color(0.8, 0.75, 0.65)))
	var g2 := GridContainer.new(); g2.columns = 2; g2.add_theme_constant_override("h_separation", 24); b.add_child(g2)
	for row in [["Max HP", "%d" % s["max_hp"]], ["Max MP", "%d" % s["max_mp"]], ["Phys. attack", "%d" % s["patk"]], ["Magic attack", "%d" % s["matk"]],
			["Phys. defence", "%d" % s["pdef"]], ["Magic defence", "%d" % s["mdef"]], ["Critical", "%.0f%%" % s["crit"]], ["Block", "%.0f%%" % s["block"]],
			["Attack interval", "%.2fs" % s["aspd"]], ["Range", "%.1fm" % s["range"]], ["Move speed", "%.1f" % s["speed"]], ["Regen HP/MP", "%.1f / %.1f" % [s["hp_regen"], s["mp_regen"]]],
			["Gold", "%d" % p["gold"]], ["Kills / deaths", "%d / %d" % [p["kills"], p["deaths"]]], ["Time played", "%dh %02dm" % [int(p["played"]) / 3600, int(p["played"]) / 60 % 60]]]:
		g2.add_child(UiKit.label(row[0], 16, Color(0.8, 0.75, 0.65))); g2.add_child(UiKit.label(row[1], 16))

func _item_button(it, cb: Callable, size: int = 50, right_cb = null) -> Button:
	var bt := Button.new(); bt.custom_minimum_size = Vector2(size, size); bt.focus_mode = Control.FOCUS_NONE; bt.clip_text = true
	bt.add_theme_font_size_override("font_size", 12)
	if it == null:
		bt.add_theme_stylebox_override("normal", UiKit.icon_style(Color(0.25, 0.2, 0.17), Color(0.35, 0.27, 0.2)))
	else:
		var d: Dictionary = Defs.ITEMS[it["base"]]
		var r := int(it["rarity"])
		var c := {"weapon": Color(0.6, 0.6, 0.7), "shield": Color(0.6, 0.3, 0.2), "potion": Color(0.8, 0.2, 0.2) if d.get("restore", "") == "hp" else Color(0.2, 0.35, 0.85), "scroll": Color(0.7, 0.6, 0.35), "material": Color(0.5, 0.45, 0.35)}.get(d["kind"], Color(0.45, 0.4, 0.3))
		bt.add_theme_stylebox_override("normal", UiKit.icon_style(c, Defs.RARITY_COLOR[r]))
		bt.add_theme_stylebox_override("hover", UiKit.icon_style(c.lightened(0.2), Color.WHITE))
		var short: String = d["name"].split(" ")[-1]
		bt.text = short.substr(0, 7) + ("\nx%d" % it["n"] if int(it["n"]) > 1 else ("\n+%d" % it["plus"] if int(it["plus"]) > 0 else ""))
		bt.add_theme_color_override("font_color", Defs.RARITY_COLOR[r])
		bt.tooltip_text = Defs.item_name(it) + "\n" + "\n".join(Rules.item_lines(it))
	bt.pressed.connect(cb)
	if right_cb != null:
		bt.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT: right_cb.call())
	return bt

func _w_bag(b: VBoxContainer, p: Dictionary) -> void:
	var top := UiKit.hbox(14); b.add_child(top)
	var eq := GridContainer.new(); eq.columns = 2; top.add_child(eq)
	for slot in Defs.EQUIP_SLOTS:
		var vb := UiKit.vbox(0); eq.add_child(vb)
		vb.add_child(UiKit.label(slot.capitalize(), 12, Color(0.75, 0.7, 0.6)))
		vb.add_child(_item_button(p["equip"][slot], func(): main.send({"c": "unequip", "slot": slot})))
	var right := UiKit.vbox(6); top.add_child(right)
	var g := GridContainer.new(); g.columns = 8; g.add_theme_constant_override("h_separation", 3); g.add_theme_constant_override("v_separation", 3); right.add_child(g)
	for i in range(Defs.BAG_SIZE):
		var it = p["bag"][i]
		g.add_child(_item_button(it, func(): main.bag_click(i), 50, func(): main.bag_right(i)))
	right.add_child(UiKit.label("Gold: %d      Free slots: %d" % [p["gold"], sim.free_slots(pid)], 17, UiKit.GOLD, true))
	var hint := "Left-click: equip / use.  Right-click: " + ("sell" if shop_id != "" and windows["shop"] != null and windows["shop"].visible else ("store" if windows["storage"] != null and windows["storage"].visible else "put potion/scroll on hotbar")) + ".  Shift+right-click: discard."
	var hl := UiKit.label(hint, 13, Color(0.8, 0.75, 0.65)); hl.autowrap_mode = TextServer.AUTOWRAP_WORD; hl.custom_minimum_size = Vector2(420, 0); right.add_child(hl)

func _w_shop(b: VBoxContainer, p: Dictionary) -> void:
	if shop_id == "": return
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(520, 380); b.add_child(sc)
	var v := UiKit.vbox(4); sc.add_child(v); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for base in Defs.SHOPS[shop_id]["sells"]:
		var d: Dictionary = Defs.ITEMS[base]
		var h := UiKit.hbox(8); v.add_child(h)
		var fake := {"base": base, "rarity": 0, "plus": 0, "bonus": {}, "n": 1}
		h.add_child(_item_button(fake, func(): pass, 44))
		var info := UiKit.vbox(0); info.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(info)
		var lvl := int(d.get("lvl", 1))
		info.add_child(UiKit.label(d["name"], 16, Color.WHITE if lvl <= int(p["level"]) else Color(1, 0.5, 0.45), true))
		info.add_child(UiKit.label(("Lv %d  ·  " % lvl if d.has("lvl") else "") + Rules.item_lines(fake)[0 if not d["kind"] in Defs.EQUIP_SLOTS else 2], 13, Color(0.8, 0.75, 0.65)))
		h.add_child(UiKit.label("%d g" % d["price"], 16, UiKit.GOLD, true))
		h.add_child(UiKit.button("Buy", func(): main.send({"c": "buy", "shop": shop_id, "base": base, "n": 1}), 15))
		if d.has("stack"): h.add_child(UiKit.button("x10", func(): main.send({"c": "buy", "shop": shop_id, "base": base, "n": 10}), 15))
	b.add_child(UiKit.label("Gold: %d.  Right-click items in your bag to sell them." % p["gold"], 15, UiKit.GOLD))

func _w_storage(b: VBoxContainer, p: Dictionary) -> void:
	var g := GridContainer.new(); g.columns = 8; b.add_child(g)
	for i in range(Defs.STORAGE_SIZE):
		g.add_child(_item_button(p["storage"][i], func(): main.send({"c": "withdraw", "slot": i}), 48))
	b.add_child(UiKit.label("Click to withdraw. Right-click bag items to store them.", 14, Color(0.8, 0.75, 0.65)))

func _w_talk(b: VBoxContainer, npc: String) -> void:
	var greet := {"tailor": "Lacquer, scale and silk - every traveller needs a second skin.", "herbal": "Roots, dews and tonics. Breathe slowly; the plain is patient.", "keeper": "Whatever you leave with me stays dry and counted."}
	var l := UiKit.label(Defs.TALK.get(npc, greet.get(npc, "...")), 16); l.autowrap_mode = TextServer.AUTOWRAP_WORD; l.custom_minimum_size = Vector2(420, 0); b.add_child(l)
	var role: String = Defs.NPCS[npc]["role"]
	if role == "shop" and npc != "smith": b.add_child(UiKit.button("Trade", func(): close("talk"); open("shop", npc), 16))
	if role == "storage": b.add_child(UiKit.button("Open the warehouse", func(): close("talk"); open("storage", "keeper"), 16))
	_quests_for(b, npc)
	if npc == "smith":
		b.add_child(UiKit.button("Trade", func(): close("talk"); open("shop", "smith"), 16))
		var p: Dictionary = sim.players[pid]
		b.add_child(UiKit.label("Enhance (gear in your bag):", 16, UiKit.GOLD, true))
		var any := false
		for i in range(p["bag"].size()):
			var it = p["bag"][i]
			if it == null or not Defs.ITEMS[it["base"]]["kind"] in Defs.EQUIP_SLOTS: continue
			any = true
			var c := WorldSim.enhance_cost(it)
			var h := UiKit.hbox(8); b.add_child(h)
			h.add_child(_item_button(it, func(): pass, 40))
			h.add_child(UiKit.label("%s  →  +%d   %d gold, %d shards, %d%%" % [Defs.item_name(it), int(it["plus"]) + 1, c["gold"], c["shards"], c["chance"]], 14))
			h.add_child(UiKit.button("Enhance", func(): main.send({"c": "enhance", "slot": i}), 14))
		if not any: b.add_child(UiKit.label("(Unequip gear to enhance it. You have %d shards.)" % sim.count_item(pid, "jade_shard"), 14, Color(0.8, 0.75, 0.65)))
		else: b.add_child(UiKit.label("Shards in bag: %d.  Failing above +3 lowers the item by one step - never destroys it." % sim.count_item(pid, "jade_shard"), 13, Color(0.8, 0.75, 0.65)))
	if npc == "sage": b.add_child(UiKit.button("Travel to the edge of the reeds (20 gold)", func(): main.send({"c": "teleport"}); close("talk"), 16))

func _quests_for(b: VBoxContainer, npc: String) -> void:
	var p: Dictionary = sim.players[pid]
	var first := true
	for qid in Defs.QUESTS:
		var q: Dictionary = Defs.QUESTS[qid]
		if q["giver"] != npc or qid in p["quests_done"]: continue
		if first: b.add_child(UiKit.label("Hunting contracts", 17, UiKit.GOLD, true)); first = false
		var box := UiKit.vbox(2); b.add_child(box)
		var have: bool = p["quests"].has(qid)
		var n := int(p["quests"].get(qid, 0))
		box.add_child(UiKit.label("%s  (Lv %d)  -  %s x%d" % [q["name"], q["lvl"], Defs.MOBS[q["kill"]]["name"], q["n"]], 15, Color.WHITE, true))
		var tl := UiKit.label(q["text"] + "  Reward: %d XP, %d gold, %s x%d." % [q["xp"], q["gold"], Defs.ITEMS[q["item"]]["name"], q["item_n"]], 13, Color(0.85, 0.8, 0.7))
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD; tl.custom_minimum_size = Vector2(440, 0); box.add_child(tl)
		if not have:
			var a := UiKit.button("Accept", func(): main.send({"c": "quest_accept", "id": qid}); _refresh("talk"), 14)
			a.disabled = int(p["level"]) < int(q["lvl"]); box.add_child(a)
		elif n >= int(q["n"]):
			box.add_child(UiKit.button("Claim reward", func(): main.send({"c": "quest_turnin", "id": qid}); _refresh("talk"), 14))
		else:
			box.add_child(UiKit.label("Progress: %d / %d" % [n, q["n"]], 14, Color(0.6, 0.9, 1.0)))

func _w_menu(b: VBoxContainer) -> void:
	b.custom_minimum_size = Vector2(300, 0)
	b.add_child(UiKit.button("Save now", func(): main.save_game(); show_toast("Game saved"), 18))
	b.add_child(UiKit.button("How to play", func(): open("help"), 18))
	for pair in [["Music", "music"], ["Sound effects", "sfx"], ["Ambience", "amb"]]:
		var h := UiKit.hbox(); b.add_child(h); var lb := UiKit.label(pair[0], 16); lb.custom_minimum_size = Vector2(110, 0); h.add_child(lb)
		var sl := HSlider.new(); sl.min_value = 0; sl.max_value = 1; sl.step = 0.05; sl.value = main.opts.get(pair[1], 0.7); sl.custom_minimum_size = Vector2(160, 20); h.add_child(sl)
		sl.value_changed.connect(func(v): main.set_volume(pair[1], v))
	b.add_child(UiKit.button("Save & quit to title", func(): main.quit_to_title(), 18))

func _w_help(b: VBoxContainer) -> void:
	var t := """[b]Move[/b]  left-click the ground, or WASD.  [b]Camera[/b]  right-drag / Q,E to turn, wheel to zoom.
[b]Fight[/b]  click a creature to target and auto-attack. Skills on 1-0 (add them in the Skills window, K).
[b]Loot[/b]  click a bag or coin on the ground.  [b]NPCs[/b]  click a merchant to trade, the keeper for storage.
[b]Grow[/b]  each level gives 3 stat points (C) and 2 skill points; kills give extra skill points.
Raise a mastery (K) to unlock and rank up its skills. STR feeds HP and weapon damage, INT feeds MP and Lantern Arts.
[b]Autopilot[/b]  open with B: set a hunting circle, a skill rotation, buffs, potion thresholds, a loot filter and when to go
home to restock. P toggles it. It keeps hunting, sells junk, buys tonics and walks back by itself.
[b]Tip[/b]  the Homeward Scroll takes you back to town. The game saves every 30 seconds."""
	var l := RichTextLabel.new(); l.bbcode_enabled = true; l.text = t; l.fit_content = true; l.custom_minimum_size = Vector2(640, 0); b.add_child(l)

# ----------------------------------------------------------- skills window
func _w_skills(b: VBoxContainer, p: Dictionary) -> void:
	b.add_child(UiKit.label("Skill points: %d   (next in %d XP)" % [p["sp"], 220 - int(p["sp_xp"])], 17, Color(0.6, 1, 0.6) if p["sp"] > 0 else UiKit.GOLD, true))
	var tabs := TabContainer.new(); tabs.custom_minimum_size = Vector2(640, 420); b.add_child(tabs)
	for tree in Rules.trees_for(p["cls"]):
		var td: Dictionary = Defs.TREES[tree]
		var page := UiKit.vbox(5); page.name = td["name"]; tabs.add_child(page)
		var lvl := int(p["masteries"][tree])
		var hh := UiKit.hbox(10); page.add_child(hh)
		hh.add_child(UiKit.label("%s mastery: %d / %d" % [td["name"], lvl, p["level"]], 17, UiKit.tree_color(tree).lightened(0.3), true))
		var up := UiKit.button("Raise (%d SP)" % Rules.mastery_cost(lvl), func(): main.send({"c": "mastery", "tree": tree}), 15)
		up.disabled = lvl >= int(p["level"]) or int(p["sp"]) < Rules.mastery_cost(lvl); hh.add_child(up)
		hh.add_child(UiKit.label(td["desc"] + " · +2% power per level", 13, Color(0.8, 0.75, 0.65)))
		var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(620, 340); page.add_child(sc)
		var list := UiKit.vbox(4); list.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(list)
		var ids := Defs.SKILLS.keys().filter(func(k): return Defs.SKILLS[k]["tree"] == tree)
		ids.sort_custom(func(a, c): return int(Defs.SKILLS[a]["req"]) < int(Defs.SKILLS[c]["req"]))
		for sid in ids:
			var sk: Dictionary = Defs.SKILLS[sid]
			var rank := int(p["skills"].get(sid, 0))
			var row := UiKit.hbox(8); list.add_child(row)
			var ic := PanelContainer.new(); ic.custom_minimum_size = Vector2(46, 46)
			ic.add_theme_stylebox_override("panel", UiKit.icon_style(UiKit.tree_color(tree) if rank > 0 else Color(0.3, 0.3, 0.3), UiKit.GOLD if rank > 0 else Color(0.4, 0.4, 0.4)))
			var il := UiKit.label(sk["icon"], 17, Color.WHITE, true); il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ic.add_child(il); row.add_child(ic)
			var info := UiKit.vbox(0); info.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(info)
			info.add_child(UiKit.label("%s   %s" % [sk["name"], ("rank %d/5" % rank) if rank > 0 else "(not learned)"], 16, Color.WHITE if rank > 0 else Color(0.75, 0.7, 0.65), true))
			var det := "%s  ·  MP %d  ·  CD %.0fs" % [sk["type"].capitalize(), Rules.skill_mp(sk, max(1, rank)), sk["cd"]]
			if sk.has("mult"): det += "  ·  power %d%%" % int(Rules.skill_power(sk, max(1, rank)) * 100)
			var dl := UiKit.label(sk["desc"] + "   " + det, 13, Color(0.8, 0.75, 0.65)); dl.autowrap_mode = TextServer.AUTOWRAP_WORD; dl.custom_minimum_size = Vector2(380, 0); info.add_child(dl)
			var nr := rank + 1
			var req := Rules.skill_rank_req(sk, nr)
			var lb := UiKit.button(("Learn" if rank == 0 else "Rank up") + " (%d SP)" % nr if nr <= 5 else "Mastered", func(): main.send({"c": "learn", "id": sid}), 14)
			lb.disabled = nr > 5 or lvl < req or int(p["sp"]) < nr
			lb.tooltip_text = "Requires %s mastery %d" % [td["name"], req]; row.add_child(lb)
			var bb := UiKit.button("To bar", func(): main.add_to_bar({"t": "skill", "id": sid}), 14); bb.disabled = rank == 0; row.add_child(bb)

# ----------------------------------------------------------- autopilot window
var _bot_tab := 0
func _w_bot(b: VBoxContainer, p: Dictionary) -> void:
	var S: Dictionary = bot.s
	var top := UiKit.hbox(10); b.add_child(top)
	var run := UiKit.button("Stop autopilot (P)" if S["enabled"] else "Start autopilot (P)", func(): main.toggle_bot(), 17); top.add_child(run)
	var ss: Dictionary = bot.session
	var hrs := maxf(ss["t"], 1.0) / 3600.0
	var xp_gain := (bot._total_xp(sim, pid) - int(ss.get("xp0", bot._total_xp(sim, pid)))) if S["enabled"] or ss.has("xp0") else 0
	var gold_gain := int(p["gold"]) - int(ss.get("gold", p["gold"]))
	top.add_child(UiKit.label("Session %dm %02ds · %d kills · %d XP/h · %d gold/h · %d trips · %d deaths" % [int(ss["t"]) / 60, int(ss["t"]) % 60, ss["kills"], int(xp_gain / hrs) if ss["t"] > 10 else 0, int(gold_gain / hrs) if ss["t"] > 10 else 0, ss["trips"], ss["deaths"]], 14, Color(0.6, 0.9, 1.0)))
	b.add_child(UiKit.label("Status: " + bot.status, 15, Color(0.6, 0.9, 1.0)))
	var tabs := TabContainer.new(); tabs.custom_minimum_size = Vector2(700, 400); b.add_child(tabs)
	tabs.current_tab = -1
	tabs.tab_changed.connect(func(i): _bot_tab = i)
	# --- Hunt
	var hunt := UiKit.vbox(6); hunt.name = "Hunting ground"; tabs.add_child(hunt)
	var c := bot.center()
	var hc := UiKit.hbox(); hunt.add_child(hc)
	hc.add_child(UiKit.label("Centre: (%.0f, %.0f)   %s" % [c.x, c.y, _zone_name(c)], 16))
	hc.add_child(UiKit.button("Set to my position", func(): var pp := sim.pos_of(pid); S["center"] = [pp.x, pp.y]; main.bot_changed(), 14))
	for z in [["Hopper meadow", Vector2(-14, 44)], ["Fox reeds", Vector2(-26, 66)], ["Kite rocks", Vector2(24, 64)], ["Boar flats", Vector2(0, 86)], ["Skink dunes", Vector2(-30, 104)]]:
		hc.add_child(UiKit.button(z[0], func(): S["center"] = [z[1].x, z[1].y]; main.bot_changed(), 13))
	_slider(hunt, "Hunt radius (m)", S, "radius", 6, 45, 1)
	_option(hunt, "Target priority", S, "priority", HuntBot.PRIORITIES, HuntBot.PRIORITY_LABEL)
	_check(hunt, "Fight back against attackers first", S, "attackers_first")
	_spin(hunt, "Skip creatures more than N levels above me", S, "max_above", 0, 10)
	_check(hunt, "Never engage unique creatures (Tuskara)", S, "avoid_unique")
	var ig := UiKit.hbox(8); hunt.add_child(ig); ig.add_child(UiKit.label("Ignore:", 15))
	for k in Defs.MOBS:
		if Defs.MOBS[k].get("unique", false): continue
		var cb := CheckBox.new(); cb.text = Defs.MOBS[k]["name"]; cb.button_pressed = S["ignore"].get(k, false); cb.focus_mode = Control.FOCUS_NONE
		cb.toggled.connect(func(v): S["ignore"][k] = v; main.bot_changed()); ig.add_child(cb)
	# --- Skills
	var sk_page := UiKit.vbox(5); sk_page.name = "Skills & buffs"; tabs.add_child(sk_page)
	var cols := UiKit.hbox(20); sk_page.add_child(cols)
	var rot := UiKit.vbox(3); cols.add_child(rot); rot.add_child(UiKit.label("Attack rotation (top = highest priority)", 16, UiKit.GOLD, true))
	var buffs := UiKit.vbox(3); cols.add_child(buffs); buffs.add_child(UiKit.label("Keep these buffs up", 16, UiKit.GOLD, true))
	_sync_skill_lists(p)
	for i in range(S["rotation"].size()):
		var e: Dictionary = S["rotation"][i]
		var row := UiKit.hbox(4); rot.add_child(row)
		var cb := CheckBox.new(); cb.text = Defs.SKILLS[e["id"]]["name"]; cb.button_pressed = e["on"]; cb.focus_mode = Control.FOCUS_NONE; cb.custom_minimum_size = Vector2(200, 0)
		cb.toggled.connect(func(v): e["on"] = v; main.bot_changed()); row.add_child(cb)
		row.add_child(UiKit.button("▲", func(): _move(S["rotation"], i, -1), 12)); row.add_child(UiKit.button("▼", func(): _move(S["rotation"], i, 1), 12))
	if S["rotation"].is_empty(): rot.add_child(UiKit.label("Learn attack skills first (K).", 14, Color(0.8, 0.75, 0.65)))
	_check(rot, "Auto-attack between skills", S, "autoattack")
	for e in S["buffs"]:
		var cb2 := CheckBox.new(); cb2.text = Defs.SKILLS[e["id"]]["name"]; cb2.button_pressed = e["on"]; cb2.focus_mode = Control.FOCUS_NONE
		cb2.toggled.connect(func(v): e["on"] = v; main.bot_changed()); buffs.add_child(cb2)
	if S["buffs"].is_empty(): buffs.add_child(UiKit.label("No buff skills learned yet.", 14, Color(0.8, 0.75, 0.65)))
	_slider(buffs, "Recast when < s left", S, "rebuff_s", 0, 30, 1)
	# --- Recovery
	var rec := UiKit.vbox(6); rec.name = "Recovery"; tabs.add_child(rec)
	_slider(rec, "Drink HP tonic below % HP", S, "hp_pot", 0, 95, 5)
	_slider(rec, "Drink MP tonic below % MP", S, "mp_pot", 0, 95, 5)
	_slider(rec, "Cast Jade Mend below % HP", S, "heal_pct", 0, 95, 5)
	_slider(rec, "Rest between fights below % HP", S, "rest_below", 0, 90, 5)
	_slider(rec, "...and rest until % HP", S, "rest_until", 30, 100, 5)
	_slider(rec, "Flee home (scroll) below % HP when out of tonics", S, "flee_hp", 0, 60, 5)
	_spin(rec, "Use AoE skills first when this many foes attack me (0 = off)", S, "aoe_at", 0, 8)
	_option(rec, "Spend new stat points automatically", S, "auto_stats", ["none", "str", "int", "split"], {"none": "No - I'll do it", "str": "All into STR", "int": "All into INT", "split": "Alternate STR/INT"})
	_spin(rec, "Stop after N minutes (0 = never)", S, "time_limit", 0, 600)
	# --- Loot
	var lt := UiKit.vbox(6); lt.name = "Loot filter"; tabs.add_child(lt)
	var L: Dictionary = S["loot"]
	_check(lt, "Pick up gold", L, "gold"); _check(lt, "Pick up tonics & scrolls", L, "potions"); _check(lt, "Pick up trade goods (fangs, hides, scales)", L, "materials")
	_option(lt, "Pick up gear of at least", L, "gear_min", [-1, 0, 1, 2, 3, 4], {-1: "Never", 0: "Common", 1: "Fine", 2: "Rare", 3: "Epic", 4: "Unique"})
	_slider(lt, "Loot radius (m)", L, "radius", 3, 25, 1)
	_check(lt, "Only my own drops", L, "only_mine")
	# --- Return & supply
	var rs := UiKit.vbox(5); rs.name = "Return & restock"; tabs.add_child(rs)
	var R: Dictionary = S["ret"]; var SP: Dictionary = S["supply"]
	rs.add_child(UiKit.label("Go back to town when...", 16, UiKit.GOLD, true))
	_spin(rs, "free bag slots ≤", R, "bag_free", 0, 20); _spin(rs, "HP tonics ≤", R, "hp_pots", 0, 50); _spin(rs, "MP tonics ≤", R, "mp_pots", 0, 50)
	_check(rs, "Use a Homeward Scroll when available", R, "use_scroll"); _check(rs, "If I fall: revive, restock and continue", R, "on_death")
	rs.add_child(UiKit.label("In town...", 16, UiKit.GOLD, true))
	var hb := UiKit.hbox(8); rs.add_child(hb)
	_option(hb, "HP tonic", SP, "hp", ["hp_s", "hp_m"], {"hp_s": "Red Herb", "hp_m": "Crimson Root"}); _spin(hb, "buy up to", SP, "hp_n", 0, 200)
	var mb := UiKit.hbox(8); rs.add_child(mb)
	_option(mb, "MP tonic", SP, "mp", ["mp_s", "mp_m"], {"mp_s": "Blue Dew", "mp_m": "Azure Dew"}); _spin(mb, "buy up to", SP, "mp_n", 0, 200)
	_spin(rs, "Homeward Scrolls to carry", SP, "scrolls", 0, 10)
	_option(rs, "Sell gear below rarity", SP, "sell_below", [0, 1, 2, 3], {0: "Sell nothing", 1: "Fine (sell Common)", 2: "Rare (sell Common+Fine)", 3: "Epic (sell up to Rare)"})
	_check(rs, "Sell trade goods", SP, "sell_mats"); _check(rs, "Store trade goods in the warehouse instead", SP, "store_mats")
	tabs.current_tab = clampi(_bot_tab, 0, tabs.get_tab_count() - 1)

func _zone_name(c: Vector2) -> String:
	var best := ""; var bd := INF
	for z in Defs.ZONES:
		var d: float = z["center"].distance_to(c)
		if d < bd: bd = d; best = Defs.MOBS[z["mob"]]["name"] + " grounds" if d < 25 else "open plain"
	return best

func _sync_skill_lists(p: Dictionary) -> void:
	var S: Dictionary = bot.s
	var have_r: Array = S["rotation"].map(func(e): return e["id"]); var have_b: Array = S["buffs"].map(func(e): return e["id"])
	for sid in p["skills"]:
		var t: String = Defs.SKILLS[sid]["type"]
		if t in ["attack", "aoe", "dot"] and not sid in have_r: S["rotation"].append({"id": sid, "on": true})
		if t in ["buff", "shield"] and not sid in have_b: S["buffs"].append({"id": sid, "on": true})

func _move(arr: Array, i: int, d: int) -> void:
	var j := i + d
	if j < 0 or j >= arr.size(): return
	var t = arr[i]; arr[i] = arr[j]; arr[j] = t
	main.bot_changed(); _refresh("bot")

func _slider(parent: Control, text: String, d: Dictionary, key: String, lo: float, hi: float, step: float) -> void:
	var h := UiKit.hbox(8); parent.add_child(h)
	var l := UiKit.label(text, 15); l.custom_minimum_size = Vector2(240, 0); h.add_child(l)
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = step; s.value = float(d[key]); s.custom_minimum_size = Vector2(220, 22); s.focus_mode = Control.FOCUS_NONE; h.add_child(s)
	var v := UiKit.label(str(int(d[key])), 15, UiKit.GOLD, true); h.add_child(v)
	s.value_changed.connect(func(x): d[key] = x; v.text = str(int(x)); main.bot_changed(false))

func _check(parent: Control, text: String, d: Dictionary, key: String) -> void:
	var cb := CheckBox.new(); cb.text = text; cb.button_pressed = bool(d[key]); cb.focus_mode = Control.FOCUS_NONE
	cb.toggled.connect(func(v): d[key] = v; main.bot_changed(false)); parent.add_child(cb)

func _spin(parent: Control, text: String, d: Dictionary, key: String, lo: int, hi: int) -> void:
	var h := UiKit.hbox(6); parent.add_child(h); h.add_child(UiKit.label(text, 15))
	var s := SpinBox.new(); s.min_value = lo; s.max_value = hi; s.value = int(d[key]); s.custom_minimum_size = Vector2(90, 0)
	s.value_changed.connect(func(x): d[key] = int(x); main.bot_changed(false)); h.add_child(s)

func _option(parent: Control, text: String, d: Dictionary, key: String, values: Array, labels: Dictionary) -> void:
	var h := UiKit.hbox(6); parent.add_child(h); h.add_child(UiKit.label(text, 15))
	var o := OptionButton.new(); o.focus_mode = Control.FOCUS_NONE
	for i in range(values.size()):
		o.add_item(labels.get(values[i], str(values[i])), i)
		if str(values[i]) == str(d[key]): o.select(i)
	o.item_selected.connect(func(i): d[key] = values[i]; main.bot_changed(false)); h.add_child(o)
