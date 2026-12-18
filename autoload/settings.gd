extends Node
## Player settings, stored separately from the save slot in user://settings.json.

const PATH: String = "user://settings.json"
const DEFAULTS: Dictionary = {
	"music": 0.6,
	"sfx": 0.9,
	"joystick_fixed": false,
	"left_handed": false,
	"haptics": true,
	"text_large": false,
	"ai_enabled": true,
	"ai_battery_saver": true,
	"ai_idle_thoughts": false,
	"dev_ollama": false,
	"tutorial_done": false,
	"hud_story_hint": true,
	"model_prompted": false,
	"model_declined": false,
}
var data: Dictionary = {}


func _ready() -> void:
	data = DEFAULTS.duplicate(true)
	if FileAccess.file_exists(PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			for k in (parsed as Dictionary).keys():
				data[k] = (parsed as Dictionary)[k]


func b(key: String) -> bool:
	return bool(data.get(key, DEFAULTS.get(key, false)))


func f(key: String) -> float:
	return float(data.get(key, DEFAULTS.get(key, 0.0)))


func set_value(key: String, value: Variant) -> void:
	data[key] = value
	save()
	EventBus.settings_changed.emit()


func save() -> void:
	var fa: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	if fa == null:
		Log.e("settings", "cannot write settings")
		return
	fa.store_string(JSON.stringify(data, "  "))
	fa.close()


func text_scale() -> float:
	return 1.3 if b("text_large") else 1.0


func haptic(ms: int = 18) -> void:
	if b("haptics") and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
