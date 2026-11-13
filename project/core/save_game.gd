class_name SaveGame
## Local save (user:// -> IndexedDB on the web). One character slot + autopilot settings + options.
const PATH := "user://jade_caravan_save.json"

const LS_KEY := "jade_caravan_save"

# On the web, user:// lives in IndexedDB and is flushed asynchronously, so a fast reload can lose the
# latest write. We mirror the save into localStorage (synchronous) and read whichever copy is newer.
static func _ls_get() -> String:
	if not OS.has_feature("web"): return ""
	var v = JavaScriptBridge.eval("localStorage.getItem('%s') || ''" % LS_KEY, true)
	return str(v) if v != null else ""

static func exists() -> bool: return FileAccess.file_exists(PATH) or _ls_get() != ""

static func write(player: Dictionary, bot: Dictionary, opts: Dictionary) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	var txt := JSON.stringify({"v": 1, "player": player, "bot": bot, "opts": opts, "saved": Time.get_unix_time_from_system()})
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.setItem('%s', %s)}catch(e){}" % [LS_KEY, JSON.stringify(txt)], true)
	if f == null: return
	f.store_string(txt)
	f.close()

static func read() -> Dictionary:
	var best: Dictionary = {}
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if typeof(d) == TYPE_DICTIONARY: best = d
	var ls := _ls_get()
	if ls != "":
		var d2 = JSON.parse_string(ls)
		if typeof(d2) == TYPE_DICTIONARY and float(d2.get("saved", 0)) >= float(best.get("saved", 0)): best = d2
	return best

static func erase() -> void:
	if FileAccess.file_exists(PATH): DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	if OS.has_feature("web"): JavaScriptBridge.eval("localStorage.removeItem('%s')" % LS_KEY, true)
