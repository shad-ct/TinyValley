class_name TVModalPanel
extends Control
## Base for every modal screen: dimmed background, centered cream panel, pauses time and blocks movement.

signal closed

var content: VBoxContainer
var title_text: String = ""
var panel_width: float = 640.0
var pause_reason: String = "panel"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var arr: Array = TVUITheme.modal(title_text, panel_width)
	var root: Control = arr[0]
	content = arr[1]
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()


func _build() -> void:
	pass


func refresh() -> void:
	pass


func open() -> void:
	var pc: Control = content.get_parent() as Control
	if pc != null:
		pc.custom_minimum_size.x = minf(panel_width, get_viewport_rect().size.x - 48.0)
	refresh()
	visible = true
	if pause_reason != "":
		TimeManager.pause(pause_reason + str(get_instance_id()))
	InputRouter.block("panel" + str(get_instance_id()))


func close() -> void:
	if not visible:
		return
	visible = false
	if pause_reason != "":
		TimeManager.resume(pause_reason + str(get_instance_id()))
	InputRouter.unblock("panel" + str(get_instance_id()))
	closed.emit()


func add_close_button(text: String = "Close") -> Button:
	var b: Button = TVUITheme.button(text, Vector2(220, 60))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(close)
	content.add_child(b)
	return b


static func clear_box(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func scroll_box(height: float) -> VBoxContainer:
	var sc: ScrollContainer = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, height)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb
