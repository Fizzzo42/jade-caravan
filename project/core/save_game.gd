class_name SaveGame
## Local save (user:// -> IndexedDB on the web). One character slot + autopilot settings + options.
const PATH := "user://jade_caravan_save.json"

static func exists() -> bool: return FileAccess.file_exists(PATH)

static func write(player: Dictionary, bot: Dictionary, opts: Dictionary) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify({"v": 1, "player": player, "bot": bot, "opts": opts, "saved": Time.get_unix_time_from_system()}))
	f.close()

static func read() -> Dictionary:
	if not exists(): return {}
	var f := FileAccess.open(PATH, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	return d if typeof(d) == TYPE_DICTIONARY else {}

static func erase() -> void:
	if exists(): DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
