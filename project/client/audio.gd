extends Node
## Plays the synthesised SFX (pooled), rotates the three music pieces with crossfades, loops the wind.
const SFX := ["hit", "crit", "whiff", "swing", "bow", "hurt", "bite", "skill", "buff", "fire", "aoe", "slam", "kill", "level", "coin", "pickup", "potion", "die", "teleport", "ui", "error", "equip", "heal"]
const TRACKS := ["music_dune", "music_caravan", "music_lantern"]
var streams := {}
var pool: Array = []
var music: AudioStreamPlayer
var amb: AudioStreamPlayer
var vol := {"music": 0.55, "sfx": 0.8, "amb": 0.6}
var muted := false
var _track := -1
var _last := {}

func _ready() -> void:
	for s in SFX: streams[s] = load("res://audio/%s.wav" % s)
	for i in range(12):
		var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	music = AudioStreamPlayer.new(); add_child(music); music.finished.connect(_next_track)
	amb = AudioStreamPlayer.new(); add_child(amb)
	var a: AudioStreamOggVorbis = load("res://audio/ambience.ogg"); a.loop = true; amb.stream = a
	_apply()

func start_music() -> void:
	if not amb.playing: amb.play()
	if not music.playing: _next_track()

func _next_track() -> void:
	_track = (_track + 1 + randi() % 2) % TRACKS.size()
	music.stream = load("res://audio/%s.ogg" % TRACKS[_track])
	music.volume_db = -60.0; music.play()
	var tw := create_tween(); tw.tween_property(music, "volume_db", _db(vol["music"]) - 6.0, 4.0)

func play(n: String) -> void:
	if muted or not streams.has(n): return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(n, 0)) < 45: return   # avoid machine-gun stacking
	_last[n] = now
	for p in pool:
		if not p.playing:
			p.stream = streams[n]; p.volume_db = _db(vol["sfx"]) + ({"ui": -8.0, "hit": -3.0, "coin": -4.0, "whiff": -6.0}.get(n, 0.0)); p.pitch_scale = randf_range(0.93, 1.07); p.play(); return

func _db(v: float) -> float: return linear_to_db(maxf(v, 0.0001))

func set_volume(k: String, v: float) -> void:
	vol[k] = v; _apply()

func toggle_mute() -> void:
	muted = not muted; _apply()

func _apply() -> void:
	if music: music.volume_db = -80.0 if muted else _db(vol["music"]) - 6.0
	if amb: amb.volume_db = -80.0 if muted else _db(vol["amb"]) - 10.0
