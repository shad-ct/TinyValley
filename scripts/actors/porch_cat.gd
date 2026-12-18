class_name TVPorchCat
extends Node2D
## Pettable neighborhood cats (doc 12 / QA-07): complete idle/nap/walk sprites, zone-safe routines,
## rain shelter, nonblocking Pet reaction + purr without stealing doors, crops, or NPCs.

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
var sheet_path: String = "res://assets/farm/cat_porch.png"
var safe_rect: Rect2 = SAFE_RECT
var shelter_pos: Vector2 = SHELTER_POS
var nap_pos: Vector2 = NAP_POS
var wander_spots: Array[Vector2] = [
	Vector2(50.0, 166.0),
	Vector2(66.0, 164.0),
	Vector2(52.0, 178.0),
	Vector2(68.0, 180.0),
]
var walk_speed: float = 22.0

var sprite: AnimatedSprite2D
var heart_fx: Sprite2D

var state: String = "NAP" # "NAP" | "WANDER" | "SHELTER" | "PETTED"
var _dest: Vector2 = NAP_POS
var _state_timer: float = 3.0
var _pet_timer: float = 0.0
var _cooldown: float = 0.0
var _moving_now: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func configure(p_id: String, p_zone: String, p_safe: Rect2, p_nap: Vector2, p_shelter: Vector2, p_spots: Array[Vector2], p_sheet: String, p_speed: float = 22.0) -> void:
	id = p_id
	zone = p_zone
	safe_rect = p_safe
	nap_pos = p_nap
	shelter_pos = p_shelter
	wander_spots = p_spots.duplicate()
	sheet_path = p_sheet
	walk_speed = p_speed
	_dest = p_nap


func _build_frames(path: String) -> SpriteFrames:
	var sf: SpriteFrames = SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var tex: Texture2D = TVArt.tex(path)
	var fw: int = 24
	var fh: int = 24
	var regions: Array[AtlasTexture] = []
	for i in 6:
		var at: AtlasTexture = AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * fw, 0, fw, fh)
		regions.append(at)
	sf.add_animation("idle")
	sf.set_animation_speed("idle", 2.0)
	sf.set_animation_loop("idle", true)
	for f_idx in [0, 0, 0, 1]:
		sf.add_frame("idle", regions[f_idx])
	sf.add_animation("nap")
	sf.set_animation_speed("nap", 1.2)
	sf.set_animation_loop("nap", true)
	for f_idx in [2, 3]:
		sf.add_frame("nap", regions[f_idx])
	sf.add_animation("walk")
	sf.set_animation_speed("walk", 5.5)
	sf.set_animation_loop("walk", true)
	for f_idx in [4, 5]:
		sf.add_frame("walk", regions[f_idx])
	return sf


func _play_anim(anim_name: String) -> void:
	if sprite == null:
		return
	if sprite.animation != anim_name or not sprite.is_playing():
		sprite.play(anim_name)


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("porch_cats")
	_rng.seed = hash(id)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = _build_frames(sheet_path)
	sprite.scale = Vector2(0.85, 0.85)
	sprite.offset = Vector2(0, -10)
	add_child(sprite)
	_play_anim("nap")
	heart_fx = Sprite2D.new()
	heart_fx.texture = TVArt.tex("res://assets/icons/emote_heart.png")
	heart_fx.position = Vector2(0, -24)
	heart_fx.scale = Vector2(0.75, 0.75)
	heart_fx.visible = false
	heart_fx.z_index = 10
	add_child(heart_fx)
	position = nap_pos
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
	_moving_now = false
	if sprite != null:
		sprite.play("idle")
		sprite.pause()
		sprite.frame = 3 # Frame 1 in idle=[0,0,0,1]: happy purr blink sitting upright
		var tw: Tween = sprite.create_tween()
		tw.tween_property(sprite, "scale", Vector2(0.95, 0.77), 0.12)
		tw.tween_property(sprite, "scale", Vector2(0.85, 0.85), 0.18)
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
		_dest = shelter_pos
		if immediate:
			position = shelter_pos
			_moving_now = false
			_play_anim("nap")
		return
	if state == "SHELTER":
		state = "NAP"
		_dest = nap_pos
		_state_timer = _rng.randf_range(3.0, 6.0)
	if immediate:
		_play_anim("nap")


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)
	if not TimeManager.running or TimeManager.is_hard_paused():
		return
	if state == "PETTED":
		_moving_now = false
		_pet_timer -= delta
		if _pet_timer <= 0.0:
			state = "SHELTER" if WorldState.weather == "rainy" else "NAP"
			_dest = shelter_pos if state == "SHELTER" else nap_pos
			_state_timer = _rng.randf_range(2.5, 5.0)
			_play_anim("nap" if position.distance_to(_dest) <= 1.5 else "walk")
		return
	if WorldState.weather == "rainy":
		state = "SHELTER"
		_dest = shelter_pos
		var arrived_rain: bool = _move_towards(_dest, delta, walk_speed)
		_moving_now = not arrived_rain
		_play_anim("nap" if arrived_rain else "walk")
		return
	if state == "SHELTER":
		state = "NAP"
		_dest = nap_pos
		_state_timer = _rng.randf_range(3.0, 5.5)
	match state:
		"NAP":
			var arrived_nap: bool = _move_towards(nap_pos, delta, walk_speed * 0.85)
			_moving_now = not arrived_nap
			if not arrived_nap:
				_play_anim("walk")
				return
			_play_anim("nap")
			_state_timer -= delta
			if _state_timer <= 0.0 and not wander_spots.is_empty():
				state = "WANDER"
				_dest = wander_spots[_rng.randi_range(0, wander_spots.size() - 1)]
				_state_timer = _rng.randf_range(2.5, 4.5)
		"WANDER":
			var arrived_w: bool = _move_towards(_dest, delta, walk_speed)
			_moving_now = not arrived_w
			if not arrived_w:
				_play_anim("walk")
			else:
				_play_anim("idle")
				_state_timer -= delta
				if _state_timer <= 0.0:
					state = "NAP"
					_dest = nap_pos
					_state_timer = _rng.randf_range(4.0, 7.0)


func _move_towards(target: Vector2, delta: float, spd: float) -> bool:
	var clamped: Vector2 = Vector2(
		clampf(target.x, safe_rect.position.x, safe_rect.end.x),
		clampf(target.y, safe_rect.position.y, safe_rect.end.y)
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

