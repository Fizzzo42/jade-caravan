extends Node3D
## Jade Caravan client: title/creation screens, input, camera, event -> view/audio/log, autosave.
var sim: WorldSim
var bot := HuntBot.new()
var world: Node3D
var actors: Node3D
var hud: Control
var cam: Camera3D
var audio: Node
var ui_layer: CanvasLayer
var title_ui: Control
var pid := 1
var playing := false
var opts := {"music": 0.55, "sfx": 0.8, "amb": 0.6}
var cam_yaw := 0.0
var cam_pitch := 0.75
var cam_dist := 14.0
var _rdrag := false
var _save_t := 0.0
var _wasd_t := 0.0
var _title_t := 0.0
var _web_t := 0.0
var _errors_shown := {}

func _ready() -> void:
	UiKit.init()
	world = Node3D.new(); world.set_script(load("res://client/world.gd")); add_child(world); world.build()
	world.environment(self)
	cam = Camera3D.new(); cam.fov = 55; cam.far = 600; add_child(cam)
	audio = Node.new(); audio.set_script(load("res://client/audio.gd")); add_child(audio)
	ui_layer = CanvasLayer.new(); add_child(ui_layer)
	sim = WorldSim.new()
	actors = Node3D.new(); actors.set_script(load("res://client/actors.gd")); add_child(actors); actors.setup(world, sim)
	var d := SaveGame.read()
	if d.has("opts"): for k in d["opts"]: opts[k] = d["opts"][k]
	for k in opts: audio.set_volume(k, float(opts[k]))
	_title()
	if OS.has_feature("web"): _web_hooks()

# ------------------------------------------------------------------ title & creation
func _title() -> void:
	playing = false
	if title_ui: title_ui.queue_free()
	title_ui = Control.new(); title_ui.set_anchors_preset(Control.PRESET_FULL_RECT); title_ui.theme = UiKit.theme(); ui_layer.add_child(title_ui)
	var shade := ColorRect.new(); shade.color = Color(0.05, 0.03, 0.02, 0.35); shade.set_anchors_preset(Control.PRESET_FULL_RECT); shade.mouse_filter = Control.MOUSE_FILTER_IGNORE; title_ui.add_child(shade)
	var v := UiKit.vbox(14); v.set_anchors_preset(Control.PRESET_CENTER); v.position = Vector2(-260, -230); v.custom_minimum_size = Vector2(520, 0); title_ui.add_child(v)
	var t := UiKit.title(Defs.GAME_NAME, 76); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t)
	var st := UiKit.label("Tales of the %s gate - an offline caravan-road prototype" % Defs.TOWN, 20, Color(1, 0.92, 0.8)); st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(st)
	var d := SaveGame.read()
	if d.has("player"):
		var p: Dictionary = d["player"]
		var cont := UiKit.button("Continue  -  %s, Lv %d %s" % [p["name"], int(p["level"]), Defs.CLASSES[p["cls"]]["name"]], func(): _start(d["player"], d.get("bot", {})), 22)
		cont.name = "Continue"; v.add_child(cont)
	v.add_child(UiKit.button("New character", _creation, 22))
	if d.has("player"):
		var del := UiKit.button("Delete saved character", func(): SaveGame.erase(); _title(), 15); v.add_child(del)
	var hint := UiKit.label("Original game. Town, creatures, skills and art made for this prototype.", 14, Color(0.9, 0.85, 0.75, 0.8)); hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(hint)

var _cls := "blade"
var _name_edit: LineEdit
func _creation() -> void:
	for c in title_ui.get_children(): c.queue_free()
	var panel := PanelContainer.new(); panel.set_anchors_preset(Control.PRESET_CENTER); panel.position = Vector2(-470, -260); title_ui.add_child(panel)
	var v := UiKit.vbox(12); panel.add_child(v)
	v.add_child(UiKit.title("Create your traveller", 34))
	var h := UiKit.hbox(10); v.add_child(h); h.add_child(UiKit.label("Name", 20))
	_name_edit = LineEdit.new(); _name_edit.text = ["Liang", "Suyin", "Tarik", "Wenshu", "Anaru", "Kesh"].pick_random(); _name_edit.max_length = 14; _name_edit.custom_minimum_size = Vector2(240, 0); h.add_child(_name_edit)
	var cards := UiKit.hbox(12); v.add_child(cards)
	var group := ButtonGroup.new()
	for k in Defs.CLASSES:
		var c: Dictionary = Defs.CLASSES[k]
		var b := Button.new(); b.toggle_mode = true; b.button_group = group; b.custom_minimum_size = Vector2(296, 250); b.focus_mode = Control.FOCUS_NONE
		b.button_pressed = k == _cls; b.toggled.connect(func(on): if on: _cls = k; _cam_preview())
		b.name = "class_" + k
		var bv := UiKit.vbox(6); bv.position = Vector2(14, 10); bv.custom_minimum_size = Vector2(268, 0); bv.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(bv)
		bv.add_child(UiKit.title(c["name"], 26))
		var trees: Array = Rules.trees_for(k)
		bv.add_child(UiKit.label("%s  ·  STR %d / INT %d" % [Defs.TREES[trees[0]]["name"], c["str"], c["int"]], 15, UiKit.GOLD))
		var dl := UiKit.label(c["desc"], 15); dl.autowrap_mode = TextServer.AUTOWRAP_WORD; dl.custom_minimum_size = Vector2(268, 0); bv.add_child(dl)
		var sk := UiKit.label("Arts: %s, %s, %s" % [Defs.TREES[trees[0]]["name"], Defs.TREES["ember"]["name"], Defs.TREES["jade"]["name"]], 13, Color(0.8, 0.75, 0.65)); sk.autowrap_mode = TextServer.AUTOWRAP_WORD; sk.custom_minimum_size = Vector2(268, 0); bv.add_child(sk)
		for c2 in bv.get_children(): c2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cards.add_child(b)
	var row := UiKit.hbox(10); v.add_child(row)
	row.add_child(UiKit.button("Back", _title, 18))
	var go := UiKit.button("Begin the journey", func(): _start(WorldSim.new_player(_name_edit.text.strip_edges() if _name_edit.text.strip_edges() != "" else "Traveller", _cls), {}), 22)
	go.name = "Begin"; row.add_child(go)

func _cam_preview() -> void: pass

func _start(p: Dictionary, bot_settings: Dictionary) -> void:
	if title_ui: title_ui.queue_free(); title_ui = null
	sim = WorldSim.new()
	sim.add_player(pid, p)
	for c in actors.get_children(): c.queue_free()
	actors.views = {}; actors.drop_views = {}; actors.npc_views = {}; actors.folk = []
	actors.setup(world, sim)
	bot = HuntBot.new(); bot.load_settings(bot_settings)
	if hud: hud.queue_free()
	hud = Control.new(); hud.set_script(load("res://client/hud.gd")); ui_layer.add_child(hud); hud.setup(self, sim, bot)
	playing = true
	cam_yaw = 0.0; cam_pitch = 0.7; cam_dist = 14.0
	hud.msg("Welcome to %s, %s. Merchants line the avenue; the plain lies beyond the south gate." % [Defs.TOWN, p["name"]], "gold")
	hud.msg("Click to move and to attack. Press H for help, B for the Caravan Autopilot.", "dim")
	audio.start_music()
	save_game()

func quit_to_title() -> void:
	save_game(); bot.stop(); playing = false
	if hud: hud.queue_free(); hud = null
	for c in actors.get_children(): c.queue_free()
	sim = WorldSim.new(); actors.views = {}; actors.drop_views = {}; actors.npc_views = {}; actors.folk = []; actors.setup(world, sim)
	_title()

func _notification(what: int) -> void:
	# save when the tab loses focus / the window closes, so a browser reload loses nothing
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if playing: save_game()

func views_hidden_player() -> bool:   # test helper: hide own avatar for creature line-ups
	if actors and actors.views.has(pid): actors.views[pid]["node"].scale = Vector3.ONE * 0.001
	return true

func save_game() -> void:
	if sim and sim.players.has(pid): SaveGame.write(sim.players[pid], bot.s, opts)

func set_volume(k: String, v: float) -> void:
	opts[k] = v; audio.set_volume(k, v)

# ------------------------------------------------------------------ commands
func send(c: Dictionary) -> String:
	var why := sim.cmd(pid, c)
	if why != "" and c["c"] not in ["move"]:
		hud.msg(why, "bad"); audio.play("error")
	if why == "" and c["c"] == "learn" and int(sim.players[pid]["skills"].get(c["id"], 0)) == 1:
		add_to_bar({"t": "skill", "id": c["id"]})   # newly learned skills go straight onto the hotbar
	if hud: hud.mark()
	return why

func toggle_bot() -> void:
	if bot.s["enabled"]:
		bot.stop(); hud.msg("Autopilot stopped.", "bot")
	else:
		hud._sync_skill_lists(sim.players[pid])
		bot.start(sim, pid); hud.msg("Autopilot engaged - hunting around (%d, %d), radius %d m." % [bot.center().x, bot.center().y, bot.s["radius"]], "bot")
	audio.play("ui"); hud.mark(); save_game()

func bot_changed(redraw: bool = true) -> void:
	if redraw: hud.mark()

func use_slot(i: int) -> void:
	var e = sim.players[pid]["hotbar"][i]
	if e == null: return
	if e["t"] == "skill": send({"c": "skill", "id": e["id"]})
	else: send({"c": "use_item", "base": e["id"]})

func add_to_bar(entry: Dictionary) -> void:
	var hb: Array = sim.players[pid]["hotbar"]
	for i in range(10):
		if hb[i] != null and hb[i]["t"] == entry["t"] and hb[i]["id"] == entry["id"]: hud.msg("Already on the hotbar.", "dim"); return
	for i in range(10):
		if hb[i] == null: send({"c": "hotbar", "slot": i, "entry": entry}); hud.msg("Placed on slot %d." % ((i + 1) % 10), "dim"); return
	hud.msg("Hotbar full - right-click a slot to clear it.", "bad")

func bag_click(i: int) -> void:
	send({"c": "equip", "slot": i}); audio.play("equip")

func bag_right(i: int) -> void:
	var it = sim.players[pid]["bag"][i]
	if it == null: return
	if Input.is_key_pressed(KEY_SHIFT): send({"c": "discard", "slot": i}); return
	if hud.shop_id != "" and hud.windows["shop"] != null and hud.windows["shop"].visible: send({"c": "sell", "slot": i}); return
	if hud.windows["storage"] != null and hud.windows["storage"].visible: send({"c": "store", "slot": i}); return
	var k: String = Defs.ITEMS[it["base"]]["kind"]
	if k in ["potion", "scroll"]: add_to_bar({"t": "item", "id": it["base"]})

# ------------------------------------------------------------------ input
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_RIGHT or ev.button_index == MOUSE_BUTTON_MIDDLE: _rdrag = ev.pressed
		if ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP: cam_dist = maxf(5.0, cam_dist * 0.9)
		if ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN: cam_dist = minf(36.0, cam_dist * 1.1)
		if ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and playing: _click(ev.position)
	elif ev is InputEventMouseMotion:
		if _rdrag: cam_yaw -= ev.relative.x * 0.008; cam_pitch = clampf(cam_pitch + ev.relative.y * 0.006, 0.2, 1.35)
		elif playing: _hover(ev.position)
	elif ev is InputEventKey and ev.pressed and not ev.echo and playing:
		var k: int = ev.keycode
		if k >= KEY_1 and k <= KEY_9: use_slot(k - KEY_1)
		elif k == KEY_0: use_slot(9)
		elif k == KEY_C: hud.toggle("char")
		elif k == KEY_I: hud.toggle("bag")
		elif k == KEY_K: hud.toggle("skills")
		elif k == KEY_B: hud.toggle("bot")
		elif k == KEY_H: hud.toggle("help")
		elif k == KEY_P: toggle_bot()
		elif k == KEY_M: audio.toggle_mute()
		elif k == KEY_TAB: _tab_target()
		elif k == KEY_ESCAPE:
			if not hud.close_all(): hud.open("menu")

func _ray(pos: Vector2, mask: int) -> Dictionary:
	var from := cam.project_ray_origin(pos); var dir := cam.project_ray_normal(pos)
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 400.0, mask)
	return get_world_3d().direct_space_state.intersect_ray(q)

func _hover(pos: Vector2) -> void:
	var h := _ray(pos, 2)
	actors.hover_id = int(h["collider"].get_meta("id")) if h else -1

func _click(pos: Vector2) -> void:
	var hit := _ray(pos, 2 | 4 | 8)
	if hit:
		var col: Object = hit["collider"]; var id = col.get_meta("id")
		match col.collision_layer:
			2: send({"c": "attack", "id": int(id)}); audio.play("ui"); return
			4: send({"c": "pickup", "id": int(id)}); return
			8: _npc(String(id)); return
	var g := _ray(pos, 1)
	if g:
		var p: Vector3 = g["position"]
		send({"c": "move", "to": [p.x, p.z]}); actors.marker(p)

var _npc_pending := ""
func _npc(k: String) -> void:
	var np: Vector2 = Defs.NPCS[k]["pos"]
	if sim.pos_of(pid).distance_to(np) < 4.5: _open_npc(k); return
	var stand := np + (sim.pos_of(pid) - np).normalized() * 2.0
	send({"c": "move", "to": [stand.x, stand.y]}); _npc_pending = k

func _open_npc(k: String) -> void:
	_npc_pending = ""
	var role: String = Defs.NPCS[k]["role"]
	audio.play("ui")
	var has_q := false
	for q in Defs.QUESTS: if Defs.QUESTS[q]["giver"] == k: has_q = true
	if k == "smith" or role == "talk" or role == "teleport" or has_q: hud.open("talk", k)
	elif role == "shop": hud.open("shop", k)
	elif role == "storage": hud.open("storage", "keeper")

func _tab_target() -> void:
	var best := -1; var bd := 25.0; var me := sim.pos_of(pid)
	var cur := int(sim.rt[pid]["target"])
	for m in sim.mobs.values():
		if not m["alive"] or m["id"] == cur: continue
		var d: float = m["pos"].distance_to(me)
		if d < bd: bd = d; best = m["id"]
	if best != -1: send({"c": "attack", "id": best})

# ------------------------------------------------------------------ loop
var _sim_acc := 0.0
const STEP := 1.0 / 30.0
func _step_sim(dt: float) -> void:
	## Fixed-step simulation, decoupled from rendering: stays real-time even at low frame rates.
	_sim_acc = minf(_sim_acc + dt, 1.0)
	while _sim_acc >= STEP:
		_sim_acc -= STEP
		if playing: bot.tick(sim, pid, STEP)
		sim.tick(STEP)

func _process(dt: float) -> void:
	_step_sim(dt)
	world.day_tick(dt)
	if playing:
		_wasd(dt)
		if _npc_pending != "" and sim.rt[pid]["path"].is_empty():
			if sim.pos_of(pid).distance_to(Defs.NPCS[_npc_pending]["pos"]) < 4.5: _open_npc(_npc_pending)
			else: _npc_pending = ""
		_save_t += dt
		if _save_t > 30.0: _save_t = 0.0; save_game()
	_events()
	actors.sync(dt, pid)
	_camera(dt)
	if OS.has_feature("web"):
		_web_t += dt
		if _web_t > 0.5: _web_t = 0.0; _web_state()

func _wasd(dt: float) -> void:
	if get_viewport().gui_get_focus_owner() is LineEdit: return
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W): v.y -= 1
	if Input.is_physical_key_pressed(KEY_S): v.y += 1
	if Input.is_physical_key_pressed(KEY_A): v.x -= 1
	if Input.is_physical_key_pressed(KEY_D): v.x += 1
	if Input.is_physical_key_pressed(KEY_Q): cam_yaw += dt * 1.8
	if Input.is_physical_key_pressed(KEY_E): cam_yaw -= dt * 1.8
	if Input.is_physical_key_pressed(KEY_LEFT): cam_yaw += dt * 1.8
	if Input.is_physical_key_pressed(KEY_RIGHT): cam_yaw -= dt * 1.8
	_wasd_t -= dt
	if v != Vector2.ZERO and _wasd_t <= 0:
		_wasd_t = 0.12
		var dir := v.normalized().rotated(-cam_yaw)
		var p := sim.pos_of(pid) + dir * 2.0
		sim.cmd(pid, {"c": "move", "to": [p.x, p.y]})
		if bot.s["enabled"]: bot.stop(); hud.msg("Autopilot stopped (manual control).", "bot")

func _camera(dt: float) -> void:
	var focus: Vector3
	if playing and actors.views.has(pid):
		focus = actors.views[pid]["node"].position + Vector3(0, 1.5, 0)
	else:
		_title_t += dt * 0.05
		focus = Vector3(0, 4, 8); cam_yaw = _title_t; cam_pitch = 0.35; cam_dist = 46.0
	var off := Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * cam_dist
	cam.position = cam.position.lerp(focus + off, minf(1.0, dt * 10.0)) if playing else focus + off
	cam.look_at(focus, Vector3.UP)

func _events() -> void:
	var evs := sim.events; sim.events = []
	for e in evs:
		bot.on_event(e, pid)
		if hud == null: continue
		var me: bool = int(e.get("id", -1)) == pid
		match e["e"]:
			"dmg":
				var at: Vector3 = actors.world_pos(int(e["id"]))
				if me: actors.float_text(at, "-%d" % e["amt"], Color(1, 0.35, 0.3), 50); audio.play("hurt")
				else: actors.float_text(at, ("%d!" if e["crit"] else "%d") % e["amt"], Color(1, 0.85, 0.3) if e["crit"] else (Color(0.75, 0.6, 1.0) if e.get("kind", "") == "mag" else Color.WHITE), 70 if e["crit"] else 54); audio.play("crit" if e["crit"] else "hit")
				if not me and int(e.get("src", -1)) >= 1000: actors.attack_anim(int(e["src"]))
			"miss": actors.float_text(actors.world_pos(int(e["id"])), e["txt"], Color(0.8, 0.8, 0.8), 40); audio.play("whiff")
			"heal": actors.float_text(actors.world_pos(pid), "+%d" % e["amt"], Color(0.4, 1, 0.5), 54); actors.pillar(actors.world_pos(pid), Color(0.3, 1, 0.6), 3.0); audio.play("heal")
			"atk":
				actors.attack_anim(pid)
				if e["w"] == "bow": actors.projectile(pid, int(e["tgt"]), Color(0.95, 0.9, 0.7)); audio.play("bow")
				else: audio.play("swing")
			"mob_atk": actors.attack_anim(int(e["id"])); audio.play("bite")
			"cast":
				var sk: Dictionary = Defs.SKILLS[e["skill"]]
				actors.attack_anim(pid)
				var col := UiKit.tree_color(sk["tree"])
				if sk["type"] in ["buff", "shield"]: actors.pillar(actors.world_pos(pid), col, 4.0); audio.play("buff")
				elif sk["tree"] == "ember" or sk["tree"] == "bow": actors.projectile(pid, int(e["tgt"]), col, sk["tree"] == "ember"); audio.play("fire" if sk["tree"] == "ember" else "bow")
				else: audio.play("skill")
				if sk["type"] in ["attack", "dot"]: actors.ring_burst(actors.world_pos(int(e["tgt"])), 1.5, col)
			"aoe":
				var sk2: Dictionary = Defs.SKILLS[e["skill"]]
				actors.ring_burst(Vector3(e["at"].x, 0, e["at"].y), e["r"], UiKit.tree_color(sk2["tree"])); audio.play("aoe")
			"slam": actors.ring_burst(actors.world_pos(int(e["id"])), e["r"], Color(1, 0.4, 0.1)); audio.play("slam")
			"kill": audio.play("kill")
			"xp": if me: actors.float_text(actors.world_pos(pid) + Vector3(0, 0.6, 0), "+%d XP" % e["amt"], Color(0.6, 0.85, 1.0), 38)
			"level": actors.pillar(actors.world_pos(pid), Color(1, 0.85, 0.3), 9.0); hud.show_toast("Level %d!" % e["lvl"]); audio.play("level")
			"loot":
				hud.msg("Picked up " + e["txt"], "loot"); audio.play("coin" if e.has("gold") else "pickup")
				if e.get("rarity", 0) >= 2: hud.show_toast("%s found: %s" % [Defs.RARITY[int(e["rarity"])], e["txt"]])
			"msg": hud.msg(e["txt"], e.get("c", ""))
			"die": if me: audio.play("die")
			"revive", "teleport": if me: audio.play("teleport"); actors.pillar(actors.world_pos(pid), Color(0.4, 0.9, 1.0), 5.0)
			"potion": if me: audio.play("potion")
			"coin": audio.play("coin")
			"equip": hud.mark()
			"chant": audio.play("buff")
			"quest": if me: audio.play("level")
			"enhance": audio.play("level" if e["ok"] else "error"); actors.pillar(actors.world_pos(pid), Color(0.3, 1, 0.7) if e["ok"] else Color(0.5, 0.5, 0.5), 3.0)
		hud.mark()

# ------------------------------------------------------------------ web test hooks
func _web_hooks() -> void:
	var cb := JavaScriptBridge.create_callback(_js_cmd); set_meta("jscb", cb)
	var w = JavaScriptBridge.get_interface("window"); w.__jcCmdGodot = cb
	JavaScriptBridge.eval("window.__jcCmd = function(s){ window.__jcCmdGodot(s); }; window.__jc = {ready:true, playing:false};", true)

func _js_cmd(args: Array) -> void:
	var s: String = str(args[0])
	var parts := s.split(" ")
	match parts[0]:
		"new": _start(WorldSim.new_player("Tester", parts[1] if parts.size() > 1 else "blade"), {})
		"continue": var d := SaveGame.read(); if d.has("player"): _start(d["player"], d.get("bot", {}))
		"open": if hud: hud.open(parts[1])
		"close": if hud: hud.close_all()
		"bot": toggle_bot()
		"cmd": send(JSON.parse_string(s.substr(4)))
		"teleport": sim.set_pos(pid, Vector2(float(parts[1]), float(parts[2])))
		"cam": cam_yaw = float(parts[1]); cam_pitch = float(parts[2]); cam_dist = float(parts[3])
		"save": save_game()

func _web_state() -> void:
	var st := {"ready": true, "playing": playing}
	if playing and sim.players.has(pid):
		var p: Dictionary = sim.players[pid]
		st.merge({"level": p["level"], "xp": p["xp"], "hp": p["hp"], "gold": p["gold"], "kills": p["kills"], "pos": p["pos"], "target": sim.rt[pid]["target"],
			"bot": bot.s["enabled"], "bot_status": bot.status, "free": sim.free_slots(pid), "skills": p["skills"].size(), "mobs": sim.mobs.size(), "drops": sim.drops.size()})
	JavaScriptBridge.eval("window.__jc = " + JSON.stringify(st) + ";", true)
