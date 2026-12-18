class_name TVWorldBase
extends Node2D
## Shared helpers for a zone. Only the active zone is mounted at (0, 0); props go into Main's y-sorted Entities node.

const TILE: int = 16

var zone_id: String = ""
var display_name: String = ""
var tile_px: int = 16
var size_tiles: Vector2i = Vector2i(40, 24)
var entities: Node2D
var night_swaps: Array[Dictionary] = []
var _was_night: bool = false
var _created_entities: Array[Node] = []


func setup(p_entities: Node2D) -> void:
	entities = p_entities
	build()
	_add_walls()


func cleanup_entities() -> void:
	for n in _created_entities:
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.queue_free()
	_created_entities.clear()


func build() -> void:
	pass


func bounds() -> Rect2:
	return Rect2(position, Vector2(size_tiles * tile_px))


func cell_center(cell: Vector2i) -> Vector2:
	return position + Vector2(cell * tile_px) + Vector2(tile_px * 0.5, tile_px * 0.5)


func marker(marker_name: String, local: Vector2) -> void:
	WorldState.markers[marker_name] = {"zone": zone_id, "pos": position + local}


func track_entity(n: Node) -> Node:
	entities.add_child(n)
	_created_entities.append(n)
	return n


func spawn_cat(cat_id: String, safe: Rect2, nap: Vector2, shelter: Vector2, spots: Array[Vector2], sheet: String, walk_speed: float = 22.0) -> TVPorchCat:
	var tree: SceneTree = get_tree()
	if tree != null:
		for existing in tree.get_nodes_in_group("porch_cats"):
			if is_instance_valid(existing) and not existing.is_queued_for_deletion() and str(existing.get("id")) == cat_id:
				return existing as TVPorchCat
	var cat: TVPorchCat = TVPorchCat.new()
	cat.configure(cat_id, zone_id, safe, nap, shelter, spots, sheet, walk_speed)
	track_entity(cat)
	return cat


func prop(texture: Texture2D, local: Vector2, collide: Vector2 = Vector2.ZERO, collide_offset: Vector2 = Vector2.ZERO) -> Sprite2D:
	var s: Sprite2D = Sprite2D.new()
	s.texture = texture
	s.centered = false
	s.offset = Vector2(-floorf(texture.get_width() / 2.0), -texture.get_height())
	s.position = position + local
	track_entity(s)
	if collide != Vector2.ZERO:
		static_box(local + collide_offset + Vector2(0, -collide.y / 2.0), collide)
	return s


func anim_prop(frames: SpriteFrames, local: Vector2, frame_size: Vector2, collide: Vector2 = Vector2.ZERO) -> AnimatedSprite2D:
	var a: AnimatedSprite2D = AnimatedSprite2D.new()
	a.sprite_frames = frames
	a.centered = false
	a.offset = Vector2(-floorf(frame_size.x / 2.0), -frame_size.y)
	a.position = position + local
	track_entity(a)
	a.play("default")
	a.frame = randi() % maxi(1, frames.get_frame_count("default"))
	if collide != Vector2.ZERO:
		static_box(local + Vector2(0, -collide.y / 2.0), collide)
	return a


func static_box(local_center: Vector2, box_size: Vector2) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = local_center
	var cs: CollisionShape2D = CollisionShape2D.new()
	var r: RectangleShape2D = RectangleShape2D.new()
	r.size = box_size
	cs.shape = r
	body.add_child(cs)
	add_child(body)


func interactable(kind: String, label_text: String, local: Vector2, radius: float = 26.0, payload: String = "", spawn_marker: String = "", prop_id: String = "", nook_id: int = 0) -> TVInteractable:
	var it: TVInteractable = TVInteractable.new()
	it.kind = kind
	it.label = label_text
	it.zone = zone_id
	it.radius = radius
	it.payload = payload
	it.spawn_marker = spawn_marker
	it.prop_id = prop_id
	it.nook_id = nook_id
	it.position = local
	add_child(it)
	return it


func glint_prop(local: Vector2) -> Sprite2D:
	var s: Sprite2D = prop(TVArt.tex("res://assets/original/glint.png"), local)
	s.z_index = 4
	return s


func swap_at_night(s: Sprite2D, day_tex: Texture2D, night_tex: Texture2D) -> void:
	night_swaps.append({"sprite": s, "day": day_tex, "night": night_tex})


func update_time() -> void:
	var night: bool = TimeManager.is_night()
	if night == _was_night:
		return
	_was_night = night
	for d in night_swaps:
		var s: Sprite2D = d["sprite"]
		if is_instance_valid(s):
			s.texture = d["night"] if night else d["day"]


func _add_walls() -> void:
	var w: float = size_tiles.x * tile_px
	var h: float = size_tiles.y * tile_px
	static_box(Vector2(w / 2.0, -8), Vector2(w, 16))
	static_box(Vector2(w / 2.0, h + 8), Vector2(w, 16))
	static_box(Vector2(-8, h / 2.0), Vector2(16, h))
	static_box(Vector2(w + 8, h / 2.0), Vector2(16, h))


## Scatters small decorations, skipping the given local rects.
func scatter(textures: Array[Texture2D], count: int, avoid: Array[Rect2], seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var placed: int = 0
	var tries: int = 0
	var area: Vector2 = Vector2(size_tiles * tile_px)
	while placed < count and tries < count * 20:
		tries += 1
		var p: Vector2 = Vector2(rng.randf_range(12, area.x - 12), rng.randf_range(20, area.y - 8))
		var bad: bool = false
		for r in avoid:
			if r.has_point(p):
				bad = true
				break
		if bad:
			continue
		prop(textures[rng.randi_range(0, textures.size() - 1)], p)
		placed += 1
