class_name TVJoystick
extends Control
## Dynamic (appears under the thumb) or fixed joystick. 8-direction snapping and the 15% deadzone live in InputRouter.

var base_radius: float = 80.0
var knob_radius: float = 34.0
var fixed: bool = false
var mirrored: bool = false
var edge_margin: float = 48.0
var bottom_margin: float = 40.0
var _center: Vector2 = Vector2.ZERO
var _knob: Vector2 = Vector2.ZERO
var _index: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(reset_center)
	reset_center()


func _home() -> Vector2:
	var x: float = (size.x - base_radius - edge_margin) if mirrored else (base_radius + edge_margin)
	return Vector2(x, size.y - base_radius - bottom_margin)


func reset_center() -> void:
	if _index == -1:
		_center = _home()
		_knob = _center
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var st: InputEventScreenTouch = event as InputEventScreenTouch
	if st != null:
		if st.pressed and _index == -1:
			_index = st.index
			if not fixed:
				_center = st.position
			_update(st.position)
			accept_event()
		elif not st.pressed and st.index == _index:
			_index = -1
			InputRouter.touch_vector = Vector2.ZERO
			reset_center()
			accept_event()
		return
	var sd: InputEventScreenDrag = event as InputEventScreenDrag
	if sd != null and sd.index == _index:
		_update(sd.position)
		accept_event()


func _update(p: Vector2) -> void:
	var d: Vector2 = p - _center
	if d.length() > base_radius:
		d = d.normalized() * base_radius
	_knob = _center + d
	InputRouter.touch_vector = d / base_radius
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_index = -1
		InputRouter.touch_vector = Vector2.ZERO
		reset_center()


func _draw() -> void:
	draw_circle(_center, base_radius, Color(1, 1, 1, 0.16))
	draw_arc(_center, base_radius, 0.0, TAU, 64, Color(1, 1, 1, 0.55), 4.0)
	draw_circle(_knob, knob_radius, Color(0.99, 0.95, 0.84, 0.92))
	draw_arc(_knob, knob_radius, 0.0, TAU, 48, TVUITheme.BROWN_SOFT, 3.0)
