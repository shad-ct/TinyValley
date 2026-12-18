extends Node
## Maps touch widgets and the desktop keyboard into one set of actions (02 section 10).

signal action_pressed
signal action_released
signal interact_pressed
signal hotbar_select(index: int)

var touch_vector: Vector2 = Vector2.ZERO
var action_held: bool = false
var enabled: bool = true
var _blocks: Dictionary = {}


func block(key: String) -> void:
	_blocks[key] = true
	enabled = false
	touch_vector = Vector2.ZERO
	action_held = false


func unblock(key: String) -> void:
	_blocks.erase(key)
	enabled = _blocks.is_empty()


func get_move() -> Vector2:
	if not enabled:
		return Vector2.ZERO
	var v: Vector2 = touch_vector
	var k: Vector2 = Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		k.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		k.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		k.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		k.y += 1.0
	if k != Vector2.ZERO:
		v = k
	if v.length() < 0.15:
		return Vector2.ZERO
	var ang: float = snappedf(v.angle(), PI / 4.0)
	return Vector2.RIGHT.rotated(ang)


func press_action() -> void:
	if not enabled:
		return
	action_held = true
	action_pressed.emit()


func release_action() -> void:
	action_held = false
	action_released.emit()


func press_interact() -> void:
	if enabled:
		interact_pressed.emit()


func select_hotbar(i: int) -> void:
	if enabled:
		hotbar_select.emit(i)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or key.echo:
		return
	if key.physical_keycode == KEY_SPACE or key.physical_keycode == KEY_J:
		if key.pressed:
			press_action()
		else:
			release_action()
	elif key.pressed and (key.physical_keycode == KEY_E or key.physical_keycode == KEY_K):
		press_interact()
	elif key.pressed and key.physical_keycode >= KEY_1 and key.physical_keycode <= KEY_4:
		select_hotbar(int(key.physical_keycode - KEY_1))
