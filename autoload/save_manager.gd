extends Node
## Atomic JSON save with backup and version migration (02 section 5).

const VERSION: int = 2
const SAVE_PATH: String = "user://save_slot_1.json"
const TMP_PATH: String = "user://save_slot_1.tmp"
const BAK_PATH: String = "user://save_slot_1.bak"
const REPORTS_PATH: String = "user://reported_replies.json"

## Set by Main while a game is in progress, so menus never overwrite a save.
var game_active: bool = false


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(BAK_PATH)


func save_game() -> bool:
	if not game_active:
		return false
	get_tree().call_group("persist", "write_state")
	var d: Dictionary = WorldState.to_dict()
	d["version"] = VERSION
	d["saved_at_unix"] = int(Time.get_unix_time_from_system())
	d["time_min"] = int(TimeManager.time_minutes)
	var fa: FileAccess = FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if fa == null:
		Log.e("save", "cannot open tmp: %s" % error_string(FileAccess.get_open_error()))
		return false
	fa.store_string(JSON.stringify(d))
	fa.close()
	var save_abs: String = ProjectSettings.globalize_path(SAVE_PATH)
	var tmp_abs: String = ProjectSettings.globalize_path(TMP_PATH)
	var bak_abs: String = ProjectSettings.globalize_path(BAK_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(save_abs, bak_abs)
		DirAccess.remove_absolute(save_abs)
	var err: Error = DirAccess.rename_absolute(tmp_abs, save_abs)
	if err != OK:
		Log.e("save", "rename failed: %s" % error_string(err))
		return false
	Log.i("save", "saved day %d" % WorldState.day)
	return true


func load_game() -> bool:
	for path in [SAVE_PATH, BAK_PATH]:
		var d: Dictionary = _read(str(path))
		if d.is_empty():
			continue
		d = migrate(d)
		WorldState.from_dict(d)
		TimeManager.time_minutes = clampf(float(d.get("time_min", 360)), TimeManager.DAY_START, TimeManager.DAY_END - 30.0)
		if str(path) == BAK_PATH:
			EventBus.toast.emit("Save was damaged. Loaded the backup.")
		Log.i("save", "loaded %s" % path)
		return true
	return false


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	Log.w("save", "corrupt file " + path)
	return {}


## Upgrades older save versions in place. Version 0 = pre-release saves without a version tag. Version 1 = pre-story saves.
func migrate(d: Dictionary) -> Dictionary:
	var v: int = int(d.get("version", 0))
	if v < 1:
		if not d.has("stats"):
			d["stats"] = {}
		if not d.has("bin"):
			d["bin"] = {}
		d["version"] = 1
	if v < 2:
		var p: Dictionary = d.get("player", {})
		if str(p.get("zone", "farm")) == "village":
			p["zone"] = "village_a"
			d["player"] = p
		if not d.has("story"):
			# Pre-story saves already completed tutorial/farming, so mark intro_done and tin_opened to avoid blocking old saves
			d["story"] = {
				"player_name": "Sprout",
				"flags": ["intro_done", "tin_opened", "unlock_village_a"],
				"seen_scenes": ["s00_intro", "s01_tin"],
				"pending_scenes": [],
				"letters": [1],
				"nooks": [],
				"rumors": [],
				"keepsakes": [],
				"perks": [],
				"granted_rewards": ["scene:s00_intro", "scene:s01_tin"],
				"tone_counts": {"warm": 0, "playful": 0, "honest": 0},
				"journal_story": ["Continued from an earlier Marigold Acre save."],
				"event_counts": {},
				"epilogue_focus": "",
			}
		if not d.has("quests"):
			d["quests"] = {"quests": {}, "whisper_stage": "", "postcards": []}
		if not d.has("zones"):
			d["zones"] = {"visited": ["farm"]}
		d["version"] = 2
	if not d.has("helpers"):
		d["helpers"] = {}
	return d


func delete_save() -> void:
	for path in [SAVE_PATH, TMP_PATH, BAK_PATH]:
		if FileAccess.file_exists(str(path)):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(str(path)))
	Log.i("save", "save deleted")


func append_report(npc_id: String, text: String) -> void:
	var arr: Array = []
	if FileAccess.file_exists(REPORTS_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(REPORTS_PATH))
		if parsed is Array:
			arr = parsed
	arr.append({"npc": npc_id, "text": text, "day": WorldState.day, "unix": int(Time.get_unix_time_from_system())})
	var fa: FileAccess = FileAccess.open(REPORTS_PATH, FileAccess.WRITE)
	if fa != null:
		fa.store_string(JSON.stringify(arr, "  "))
		fa.close()


func report_count() -> int:
	if not FileAccess.file_exists(REPORTS_PATH):
		return 0
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(REPORTS_PATH))
	return (parsed as Array).size() if parsed is Array else 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_game()
