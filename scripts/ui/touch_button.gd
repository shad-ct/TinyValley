class_name TVTouchButton
extends Control
## Multi-touch friendly button: reacts to InputEventScreenTouch of any finger, so you can hold
## the joystick and press Action at the same time. Desktop clicks arrive as emulated touches.

signal pressed_down
signal released

var text: String = ""
var icon: Texture2D = null
var round_shape: bool = true
var selected: bool = false
var pulse: bool = false
var corner_text: String = ""
var base_color: Color = TVUITheme.HONEY
var font_size: int = 20
var _down: bool = false
var _index: int = -1
var _t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


func _gui_input(event: InputEvent) -> void:
	var st: InputEventScreenTouch = event as InputEventScreenTouch
	if st == null:
		return
	if st.pressed and not _down:
		_down = true
		_index = st.index
		Settings.haptic()
		AudioManager.play_sfx("tap")
		pressed_down.emit()
		queue_redraw()
		accept_event()
	elif not st.pressed and st.index == _index:
		_release()
		accept_event()


func _release() -> void:
	if not _down:
		return
	_down = false
	_index = -1
	released.emit()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_release()


func _process(delta: float) -> void:
	if pulse:
		_t += delta
		queue_redraw()


func set_props(p_text: String, p_icon: Texture2D = null) -> void:
	text = p_text
	icon = p_icon
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size / 2.0
	var rad: float = minf(size.x, size.y) / 2.0
	var col: Color = base_color.darkened(0.18) if _down else base_color
	var border: Color = Color(1, 1, 1) if selected else TVUITheme.BROWN_SOFT
	if round_shape:
		draw_circle(c, rad, border)
		draw_circle(c, rad - (5.0 if selected else 3.0), col)
	else:
		draw_style_box(TVUITheme.box(col, 14, border, 5 if selected else 3, 0), Rect2(Vector2.ZERO, size))
	if pulse:
		var a: float = 0.35 + 0.35 * sin(_t * 6.0)
		draw_arc(c, rad + 5.0, 0.0, TAU, 48, Color(1, 1, 0.7, a), 5.0)
	var fs: int = int(font_size * Settings.text_scale())
	var font: Font = get_theme_default_font()
	if icon != null:
		var isz: float = minf(size.x, size.y) * (0.5 if text != "" else 0.62)
		var top: float = c.y - isz / 2.0 - (fs * 0.45 if text != "" else 0.0)
		draw_texture_rect(icon, Rect2(Vector2(c.x - isz / 2.0, top), Vector2(isz, isz)), false)
	if text != "":
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var y: float = c.y + fs * 0.35 if icon == null else size.y - fs * 0.55
		draw_string(font, Vector2(c.x - w / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, TVUITheme.BROWN)
	if corner_text != "":
		var cs: int = int(16 * Settings.text_scale())
		var cw: float = font.get_string_size(corner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, cs).x
		draw_string(font, Vector2(size.x - cw - 6, cs + 2), corner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, cs, TVUITheme.BROWN)
