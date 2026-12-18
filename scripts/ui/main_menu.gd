class_name TVMainMenu
extends Control
## Continue / New Game / Settings / Credits (03 section 2). Centered card; the farm renders behind it.

signal continue_game
signal new_game
signal open_settings
signal open_credits

var panel: PanelContainer
var buttons: Array[Button] = []
var _continue: Button
var _new: Button
var _armed: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.1, 0.08, 0.04, 0.4)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(480, 0)
	center.add_child(panel)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vb)
	var title: Label = TVUITheme.label("TinyValley", 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var sub: Label = TVUITheme.label("A cozy farm with villagers you can talk to", 18, TVUITheme.BROWN_SOFT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(sub)
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	vb.add_child(gap)
	_continue = _add_button(vb, "Continue", 64)
	_continue.pressed.connect(func() -> void: continue_game.emit())
	_new = _add_button(vb, "New Game", 64)
	_new.pressed.connect(_on_new)
	var st: Button = _add_button(vb, "Settings", 56)
	st.pressed.connect(func() -> void: open_settings.emit())
	var cr: Button = _add_button(vb, "Credits", 56)
	cr.pressed.connect(func() -> void: open_credits.emit())
	var ver: Label = TVUITheme.label("v%s  -  offline, no ads" % str(ProjectSettings.get_setting("application/config/version", "1.0")), 15, TVUITheme.BROWN_SOFT)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ver)
	refresh()


func _add_button(box: VBoxContainer, text: String, h: float) -> Button:
	var b: Button = TVUITheme.button(text, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(b)
	buttons.append(b)
	return b


func refresh() -> void:
	_continue.visible = SaveManager.has_save()
	_armed = false
	_new.text = "New Game"


func _on_new() -> void:
	if SaveManager.has_save() and not _armed:
		_armed = true
		_new.text = "Start over? Tap again"
		return
	new_game.emit()
