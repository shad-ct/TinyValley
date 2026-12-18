class_name TVTutorial
extends Control
## First-time guide (03 section 6). One short instruction at a time; skippable; replayable from Settings.

signal hint_slot(index: int)
signal finished

const STEPS: Array = [
	{"text": "Tap the Hoe, face the grass inside the plot, and press the big button to till.", "event": "till", "slot": 0},
	{"text": "Pick the Seeds and plant on the tilled soil.", "event": "plant", "slot": 2},
	{"text": "Grab the Watering can and water your seedling.", "event": "water", "slot": 1},
	{"text": "Go inside Gran's House and tap Sleep by the bed to grow your crops.", "event": "sleep", "slot": -1},
	{"text": "Good morning! Mira is on the farm. Walk up to her and tap Talk.", "event": "talk", "slot": -1},
	{"text": "Tap 'Ask for help' then 'Water crops' and watch her get to work!", "event": "chip", "slot": -1},
]

var step: int = -1
var _label: Label
var _panel: PanelContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", TVUITheme.box(Color(1, 0.97, 0.86, 0.95), 16, TVUITheme.HONEY.darkened(0.2), 4, 14))
	add_child(_panel)
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	_panel.add_child(hb)
	_label = TVUITheme.label("", 22)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(560, 0)
	hb.add_child(_label)
	var skip: Button = TVUITheme.button("Skip", Vector2(90, 48))
	skip.pressed.connect(finish)
	hb.add_child(skip)
	visible = false
	EventBus.player_action.connect(_on_action)


func begin() -> void:
	step = 0
	visible = true
	_show()


func _show() -> void:
	if step < 0 or step >= STEPS.size():
		return
	var s: Dictionary = STEPS[step]
	var vs: Vector2 = get_viewport_rect().size
	_label.custom_minimum_size = Vector2(minf(560.0, maxf(240.0, vs.x - 160.0)), 0)
	_label.add_theme_font_size_override("font_size", int(22 * Settings.text_scale()))
	_label.text = str(s["text"])
	_panel.reset_size()
	_panel.position = Vector2((vs.x - _panel.size.x) / 2.0, float(TVUITheme.safe_insets(vs)["top"]) + 140.0)
	hint_slot.emit(int(s["slot"]))


func _on_action(kind: String) -> void:
	if step < 0 or step >= STEPS.size():
		return
	if kind == str((STEPS[step] as Dictionary)["event"]):
		step += 1
		if step >= STEPS.size():
			finish()
		else:
			_show()


func finish() -> void:
	step = -1
	visible = false
	hint_slot.emit(-1)
	Settings.set_value("tutorial_done", true)
	finished.emit()
