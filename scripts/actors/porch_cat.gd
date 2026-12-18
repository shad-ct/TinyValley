class_name TVPorchCat
extends Node2D
## Pettable porch cat on Gran's porch (doc 12): naps, wanders a safe porch area, shelters in rain,
## and reacts to Pet with a heart, idle hold, and optional purr without blocking doors, NPCs, or crops.

const STABLE_ID: String = "gran_porch_cat"
const SAFE_RECT: Rect2 = Rect2(44.0, 156.0, 28.0, 30.0) # x: 44..72, y: 156..186 (clear of door, bell, bench, crops)
const SHELTER_POS: Vector2 = Vector2(56.0, 158.0)
const NAP_POS: Vector2 = Vector2(60.0, 166.0)
const WANDER_SPOTS: Array[Vector2] = [
	Vector2(50.0, 166.0),
	Vector2(66.0, 164.0),
	Vector2(52.0, 178.0),
	Vector2(68.0, 180.0),
]

var id: String = STABLE_ID
var zone: String = "farm"
var radius: float = 22.0
var sprite: AnimatedSprite2D
var heart_fx: Sprite2D

var state: String = "NAP" # "NAP" | "WANDER" | "SHELTER" | "PETTED"
var _dest: Vector2 = NAP_POS
var _state_timer: float = 3.0
var _pet_timer: float = 0.0
var _cooldown: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("porch_cats")
	_rng.seed = hash(id)
	sprite = AnimatedSprite2D.new()
	var sf: SpriteFrames = TVArt.strip_frames("res://assets/farm/cat_porch.png", 32, 32, 2.5)
	sprite.sprite_frames = sf
	sprite.offset = Vector2(0, -10)
	add_child(sprite)
	sprite.play("default")
	heart_fx = Sprite2D.new()
	heart_fx.texture = TVArt.tex("res://assets/icons/emote_heart.png")
	heart_fx.position = Vector2(0, -24)
	heart_fx.scale = Vector2(0.75, 0.75)
	heart_fx.visible = false
	heart_fx.z_index = 10
	add_child(heart_fx)
	position = NAP_POS
	_apply_weather_or_routine(true)


func get_interact_label() -> String:
	return "Pet"


func can_interact() -> bool:
	return visible


func pet() -> bool:
	if _cooldown > 0.0:
		return false
	_cooldown = 1.6
	_pet_timer = 1.4
	state = "PETTED"
	if sprite != null:
		sprite.stop()
		sprite.frame = 0
		var tw: Tween = sprite.create_tween()
		tw.tween_property(sprite, "scale", Vector2(1.12, 0.9), 0.12)
		tw.tween_property(sprite, "scale", Vector2(1.0, 1.0), 0.18)
	_show_heart()
	AudioManager.play_sfx("purr")
	return true


func _show_heart() -> void:
	if heart_fx == null:
		return
	heart_fx.visible = true
	heart_fx.position = Vector2(0, -22)
	heart_fx.modulate = Color(1, 1, 1, 1)
	var tw: Tween = heart_fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(heart_fx, "position:y", -34.0, 1.1)
	tw.tween_property(heart_fx, "modulate:a", 0.0, 1.1).set_delay(0.35)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(heart_fx):
			heart_fx.visible = false)


func _apply_weather_or_routine(immediate: bool = false) -> void:
	if WorldState.weather == "rainy":
		state = "SHELTER"
		_dest = SHELTER_POS
		if immediate:
			position = SHELTER_POS
		return
	if state == "SHELTER":
		state = "NAP"
		_dest = NAP_POS
		_state_timer = _rng.randf_range(3.0, 6.0)


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)
	if not TimeManager.running or TimeManager.is_hard_paused():
		return
	if state == "PETTED":
		_pet_timer -= delta
		if _pet_timer <= 0.0:
			if sprite != null:
				sprite.play("default")
			state = "SHELTER" if WorldState.weather == "rainy" else "NAP"
			_dest = SHELTER_POS if state == "SHELTER" else NAP_POS
			_state_timer = _rng.randf_range(2.5, 5.0)
		return
	if WorldState.weather == "rainy":
		state = "SHELTER"
		_dest = SHELTER_POS
		_move_towards(_dest, delta, 24.0)
		return
	if state == "SHELTER":
		state = "NAP"
		_dest = NAP_POS
		_state_timer = _rng.randf_range(3.0, 5.5)
	match state:
		"NAP":
			if not _move_towards(NAP_POS, delta, 18.0):
				return
			_state_timer -= delta
			if _state_timer <= 0.0:
				state = "WANDER"
				_dest = WANDER_SPOTS[_rng.randi_range(0, WANDER_SPOTS.size() - 1)]
				_state_timer = _rng.randf_range(2.5, 4.5)
		"WANDER":
			if _move_towards(_dest, delta, 20.0):
				_state_timer -= delta
				if _state_timer <= 0.0:
					state = "NAP"
					_dest = NAP_POS
					_state_timer = _rng.randf_range(4.0, 7.0)


func _move_towards(target: Vector2, delta: float, spd: float) -> bool:
	var clamped: Vector2 = Vector2(
		clampf(target.x, SAFE_RECT.position.x, SAFE_RECT.end.x),
		clampf(target.y, SAFE_RECT.position.y, SAFE_RECT.end.y)
	)
	var d: Vector2 = clamped - position
	var dist: float = d.length()
	if dist <= 1.5:
		position = clamped
		return true
	var mv: float = spd * delta
	if mv >= dist:
		position = clamped
		return true
	position += d / dist * mv
	if sprite != null and absf(d.x) > 0.5:
		sprite.flip_h = d.x < 0.0
	return false
