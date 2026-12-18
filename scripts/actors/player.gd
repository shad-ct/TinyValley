class_name TVPlayer
extends CharacterBody2D
## Player body. Movement comes only from InputRouter (joystick or WASD); facing picks the target tile.

const SPEED: float = 80.0

var zone: String = "farm"
var facing: Vector2i = Vector2i(0, 1)
var tool_index: int = 0
var sprite: AnimatedSprite2D


func _ready() -> void:
	add_to_group("persist")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	var cs: CollisionShape2D = CollisionShape2D.new()
	var r: RectangleShape2D = RectangleShape2D.new()
	r.size = Vector2(10, 6)
	cs.shape = r
	cs.position = Vector2(0, -3)
	add_child(cs)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = TVArt.character_frames("res://assets/chars/player.png")
	sprite.offset = Vector2(0, -12)
	add_child(sprite)
	sprite.play("idle_down")


func _physics_process(_delta: float) -> void:
	var mv: Vector2 = InputRouter.get_move()
	velocity = mv * SPEED
	move_and_slide()
	if mv != Vector2.ZERO:
		if absf(mv.x) > absf(mv.y) + 0.01:
			facing = Vector2i(int(signf(mv.x)), 0)
		else:
			facing = Vector2i(0, int(signf(mv.y)))
	var anim: String = ("walk_" if mv != Vector2.ZERO else "idle_") + dir_name()
	if sprite.animation != anim:
		sprite.play(anim)


func dir_name() -> String:
	if facing.x < 0:
		return "left"
	if facing.x > 0:
		return "right"
	if facing.y < 0:
		return "up"
	return "down"


func face_towards(p: Vector2) -> void:
	var d: Vector2 = p - global_position
	if absf(d.x) > absf(d.y):
		facing = Vector2i(int(signf(d.x)), 0)
	else:
		facing = Vector2i(0, int(signf(d.y)) if d.y != 0.0 else 1)
	sprite.play("idle_" + dir_name())


## The farm zone sits at the world origin, so world pixels map straight to farm cells.
func stand_cell() -> Vector2i:
	return Vector2i(floori(global_position.x / 16.0), floori((global_position.y - 3.0) / 16.0))


func target_cell() -> Vector2i:
	return stand_cell() + facing


func teleport(p: Vector2, new_zone: String) -> void:
	global_position = p
	zone = new_zone
	velocity = Vector2.ZERO


func write_state() -> void:
	WorldState.player["pos"] = [global_position.x, global_position.y]
	WorldState.player["zone"] = zone
	WorldState.player["tool"] = tool_index
