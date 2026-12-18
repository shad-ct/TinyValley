class_name TVAmbientNPC
extends Node2D
## Ambient villager or traveler (08 section 6, 10 section 5). Template dialogue only, never LLM.

var id: String = ""
var def: Dictionary = {}
var zone: String = "village_a"
var radius: float = 28.0
var sprite_node: Sprite2D = null
var anim_sprite: AnimatedSprite2D = null
var _last_greet: String = ""


func setup(p_id: String, p_zone: String, p_pos: Vector2) -> void:
	id = p_id
	zone = p_zone
	position = p_pos
	def = GameData.ambient.get(id, {})
	name = "Ambient_" + id.capitalize()


func _ready() -> void:
	add_to_group("interactable")
	if def.has("tile32"):
		var coords: Array = def["tile32"]
		sprite_node = Sprite2D.new()
		sprite_node.texture = TVArt.region(str(def.get("sheet", "")), Rect2(int(coords[0]) * 32, int(coords[1]) * 32, 32, 32))
		sprite_node.offset = Vector2(0, -16)
		add_child(sprite_node)
	elif bool(def.get("merchant_strip", false)):
		sprite_node = Sprite2D.new()
		sprite_node.texture = TVArt.region(str(def.get("sheet", "")), Rect2(0, 0, 44, 50))
		sprite_node.offset = Vector2(0, -25)
		add_child(sprite_node)
	else:
		anim_sprite = AnimatedSprite2D.new()
		anim_sprite.sprite_frames = TVArt.character_frames(str(def.get("sheet", "")))
		anim_sprite.offset = Vector2(0, -12)
		add_child(anim_sprite)
		anim_sprite.play("idle_down")


func display_name() -> String:
	return str(def.get("name", id.capitalize()))


func role_name() -> String:
	return str(def.get("role", "Neighbor"))


func get_interact_label() -> String:
	return "Talk"


func can_interact() -> bool:
	return visible


func pick_greeting() -> String:
	var bucket: String = "rain" if WorldState.weather == "rainy" else (
		"morning" if TimeManager.time_minutes < 720.0 else (
			"day" if TimeManager.time_minutes < 1020.0 else "evening"))
	var gr: Dictionary = def.get("greetings", {})
	var pool: Array = gr.get(bucket, def.get("idle", ["Hello!"]))
	var line: String = GameData.pick_no_repeat("amb:" + id + ":" + bucket, pool)
	if line == _last_greet and pool.size() > 1:
		line = GameData.pick_no_repeat("amb:" + id + ":" + bucket + "_alt", pool)
	_last_greet = line
	return StoryManager.format_text(line)


func pick_farewell() -> String:
	return GameData.pick_no_repeat("amb_bye:" + id, def.get("farewell", ["See you soon!"]))


func get_rumor_line() -> String:
	for entry in GameData.hidden_places:
		var d: Dictionary = entry
		if str(d.get("rumor_source", "")) == id:
			var nid: int = int(d.get("id", 0))
			if not StoryManager.has_nook(nid):
				if not StoryManager.rumors.has(nid):
					StoryManager.add_rumor(nid)
					return str(d.get("rumor_text", ""))
				return str(d.get("rumor_repeat", d.get("rumor_text", "")))
	return GameData.pick_no_repeat("amb_idle:" + id, def.get("idle", ["Quiet day today."]))

