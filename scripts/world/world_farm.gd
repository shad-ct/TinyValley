class_name TVWorldFarm
extends TVWorldBase
## Zone 1: Marigold Acre (Home Farm). 16x16 tiles, zoom 4.

var ground: TileMapLayer
var path_layer: TileMapLayer
var farmland: TileMapLayer
var crop_sprites: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


class PlotHint extends Node2D:
	var rect: Rect2

	func _draw() -> void:
		draw_rect(rect, Color(1, 1, 0.8, 0.10), true)
		draw_rect(rect, Color(0.45, 0.3, 0.15, 0.55), false, 1.0)


func build() -> void:
	zone_id = "farm"
	display_name = "Marigold Acre"
	tile_px = 16
	size_tiles = Vector2i(40, 24)
	_rng.seed = 1234
	ground = TileMapLayer.new()
	ground.name = "Layer_Ground"
	ground.tile_set = TVArt.tileset(["res://assets/farm/grass.png", "res://assets/farm/water.png"])
	add_child(ground)
	path_layer = TileMapLayer.new()
	path_layer.name = "Layer_Path"
	path_layer.tile_set = TVArt.tileset(["res://assets/farm/soil.png"])
	path_layer.self_modulate = Color(1, 0.95, 0.85, 0.7)
	add_child(path_layer)
	farmland = TileMapLayer.new()
	farmland.name = "Layer_Farmland"
	farmland.tile_set = TVArt.tileset(["res://assets/farm/soil.png", "res://assets/farm/soil_watered.png"])
	add_child(farmland)
	var hint: PlotHint = PlotHint.new()
	hint.rect = Rect2(Vector2(WorldState.PLOT_ORIGIN * TILE), Vector2(WorldState.PLOT_SIZE * TILE))
	add_child(hint)
	var mira_hint: PlotHint = PlotHint.new()
	mira_hint.rect = Rect2(Vector2(WorldState.MIRA_ROW_ORIGIN * TILE), Vector2(WorldState.MIRA_ROW_SIZE * TILE))
	mira_hint.visible = StoryManager.has_perk("mira_row")
	add_child(mira_hint)
	_paint_ground()
	_place_props()
	EventBus.tile_changed.connect(_refresh_tile)
	EventBus.crop_changed.connect(_refresh_crop)
	refresh_all()


func _exit_tree() -> void:
	if EventBus.tile_changed.is_connected(_refresh_tile):
		EventBus.tile_changed.disconnect(_refresh_tile)
	if EventBus.crop_changed.is_connected(_refresh_crop):
		EventBus.crop_changed.disconnect(_refresh_crop)


func _paint_ground() -> void:
	var pond: Rect2i = Rect2i(27, 18, 7, 5)
	for y in size_tiles.y:
		for x in size_tiles.x:
			var c: Vector2i = Vector2i(x, y)
			if pond.has_point(c):
				ground.set_cell(c, 1, Vector2i(_rng.randi_range(0, 5), 0))
			else:
				var v: int = _rng.randi_range(0, 3) if _rng.randf() < 0.75 else _rng.randi_range(0, 11)
				ground.set_cell(c, 0, Vector2i(v, 0))
	for x in range(5, size_tiles.x):
		path_layer.set_cell(Vector2i(x, 17), 0, Vector2i(_rng.randi_range(0, 5), 0))
	for y in range(9, 17):
		path_layer.set_cell(Vector2i(7, y), 0, Vector2i(_rng.randi_range(0, 5), 0))
	for x in range(8, 12):
		path_layer.set_cell(Vector2i(x, 12), 0, Vector2i(_rng.randi_range(0, 5), 0))
	static_box(Vector2(pond.position * TILE) + Vector2(pond.size * TILE) / 2.0, Vector2(pond.size * TILE) - Vector2(4, 4))


func _place_props() -> void:
	var house: Sprite2D = prop(TVArt.tex("res://assets/farm/house.png"), Vector2(88, 150), Vector2(120, 44))
	house.name = "House"
	interactable("door", "Enter House", Vector2(124, 160), 28, "interior", "home_kitchen")
	marker("house", Vector2(124, 168))
	marker("home_door", Vector2(124, 168))

	prop(TVArt.tex("res://assets/original/tin_bell.png"), Vector2(96, 152))
	interactable("bell", "Ring Bell", Vector2(96, 160), 22)
	marker("bell", Vector2(96, 160))

	prop(TVArt.tex("res://assets/original/bench_wood.png"), Vector2(158, 162), Vector2(28, 8))
	interactable("prop", "Bench / Postcard", Vector2(158, 168), 24, "", "", "postcard_farm_bench")
	marker("porch_bench", Vector2(158, 168))
	marker("postcard_farm_bench", Vector2(158, 168))

	prop(TVArt.tex("res://assets/verified/chest_oak.png"), Vector2(182, 162), Vector2(12, 8))
	interactable("mailbox", "Mailbox", Vector2(182, 168), 24)
	marker("mailbox", Vector2(182, 168))

	# Optional Highgate Market porch ornament (QA-05): decorative only, never affects Wayfinder Lantern
	if StoryManager.is_flag_set("decor_lantern_owned") and StoryManager.is_flag_set("decor_lantern_placed"):
		var porch_lantern: Sprite2D = prop(TVArt.tex("res://assets/original/paper_lantern.png"), Vector2(142, 150))
		porch_lantern.name = "PorchDecorLantern"

	_spawn_porch_cat()

	prop(TVArt.tex("res://assets/original/old_pump.png"), Vector2(80, 112), Vector2(12, 8))
	interactable("prop", "Old Pump", Vector2(80, 118), 24, "", "", "old_pump", 12)
	marker("old_pump", Vector2(80, 118))

	prop(TVArt.region("res://assets/farm/chest.png", Rect2(16, 16, 16, 16)), Vector2(344, 152), Vector2(14, 8))
	interactable("ship", "Ship", Vector2(344, 156), 26)
	marker("bin", Vector2(344, 170))

	# Verified CC0 Honeyfield fences around the Mira row / fence gap
	for fx in range(328, 376, 16):
		prop(TVArt.tex("res://assets/verified/fence_h.png"), Vector2(fx, 224))
	marker("fence_gap", Vector2(344, 232))

	prop(TVArt.region("res://assets/farm/cv_crops.png", Rect2(64, 0, 16, 32)), Vector2(184, 150), Vector2(6, 4))
	prop(TVArt.tex("res://assets/farm/shed.png"), Vector2(448, 132), Vector2(58, 22))
	prop(TVArt.tex("res://assets/farm/silo.png"), Vector2(508, 130), Vector2(40, 18))
	prop(TVArt.tex("res://assets/farm/coop.png"), Vector2(612, 140), Vector2(42, 18))
	prop(TVArt.tex("res://assets/farm/windmill.png"), Vector2(560, 236), Vector2(44, 24))
	anim_prop(TVArt.strip_frames("res://assets/farm/windmill_sails_strip.png", 96, 128, 8.0), Vector2(560, 236), Vector2(96, 128))
	var oak: SpriteFrames = TVArt.strip_frames("res://assets/farm/oak_rustle_strip.png", 52, 94, 4.0)
	for p in [Vector2(30, 290), Vector2(70, 360), Vector2(200, 360), Vector2(300, 64), Vector2(380, 372), Vector2(620, 372)]:
		anim_prop(oak, p, Vector2(52, 94), Vector2(12, 6))
	var pine: Texture2D = TVArt.tex("res://assets/farm/pine.png")
	for p in [Vector2(20, 110), Vector2(180, 60), Vector2(240, 70), Vector2(360, 70), Vector2(400, 58), Vector2(16, 200)]:
		prop(pine, p, Vector2(10, 6))
	prop(TVArt.tex("res://assets/farm/bush_big.png"), Vector2(170, 300), Vector2(24, 8))
	prop(TVArt.tex("res://assets/farm/bush_white.png"), Vector2(330, 250))
	prop(TVArt.tex("res://assets/farm/rock_large.png"), Vector2(596, 332), Vector2(20, 8))
	prop(TVArt.tex("res://assets/farm/reeds.png"), Vector2(440, 300))
	prop(TVArt.tex("res://assets/farm/reeds.png"), Vector2(548, 368))
	var deco: Array[Texture2D] = [
		TVArt.tex("res://assets/farm/tulip.png"), TVArt.tex("res://assets/farm/daffodil.png"), TVArt.tex("res://assets/farm/crocus.png"),
		TVArt.tex("res://assets/farm/tuft.png"), TVArt.tex("res://assets/farm/clover.png"), TVArt.tex("res://assets/farm/rock_small.png"),
		TVArt.tex("res://assets/farm/rock_medium.png"),
	]
	var avoid: Array[Rect2] = [
		Rect2(180, 130, 160, 130), Rect2(0, 0, 170, 170), Rect2(420, 280, 140, 100), Rect2(60, 262, 600, 36),
		Rect2(100, 150, 140, 60), Rect2(320, 130, 50, 50), Rect2(410, 90, 250, 160),
	]
	scatter(deco, 70, avoid, 99)
	var duck: AnimatedSprite2D = anim_prop(TVArt.strip_frames("res://assets/fx/duck_right_strip.png", 16, 10, 5.0), Vector2(470, 330), Vector2(16, 10))
	var tw: Tween = duck.create_tween().set_loops()
	tw.tween_property(duck, "position:x", position.x + 520, 6.0)
	tw.tween_callback(func() -> void: duck.flip_h = true)
	tw.tween_property(duck, "position:x", position.x + 460, 6.0)
	tw.tween_callback(func() -> void: duck.flip_h = false)
	for i in 3:
		var bf: AnimatedSprite2D = anim_prop(TVArt.strip_frames("res://assets/fx/butterfly_strip.png", 7, 5, 8.0), Vector2(80 + i * 150, 220 + i * 40), Vector2(7, 5))
		bf.z_index = 2
		var bt: Tween = bf.create_tween().set_loops()
		var base: Vector2 = bf.position
		bt.tween_property(bf, "position", base + Vector2(30, -14), 3.0 + i).set_trans(Tween.TRANS_SINE)
		bt.tween_property(bf, "position", base + Vector2(-20, 8), 3.5 + i).set_trans(Tween.TRANS_SINE)
		bt.tween_property(bf, "position", base, 2.5).set_trans(Tween.TRANS_SINE)

	# Day 1 Gran's sticky notes (09 section 3.2)
	if WorldState.day == 1:
		for sn in [
			["note_hoe", Vector2(142, 160), "Gran's Note", "Hoe's by the door. It sulks if left outside."],
			["note_till", Vector2(210, 152), "Gran's Note", "Till behind the house. Soft ground, hard feelings."],
			["note_pond", Vector2(420, 300), "Gran's Note", "Water twice if nervous. Once if not."],
			["note_bin", Vector2(362, 160), "Gran's Note", "Things go in, coins come out. I've never understood it either."],
		]:
			glint_prop(sn[1])
			interactable("sticky_note", "Read Note", sn[1], 22, str(sn[3]), "", str(sn[0]))

	marker("farm", Vector2(256, 256))
	marker("pond", Vector2(420, 312))
	marker("portal_farm", Vector2(632, 280))
	marker("arrive_farm", Vector2(604, 280))
	marker("player_start", Vector2(124, 178))
	interactable("portal", "To Pebblebrook", Vector2(628, 280), 30, "village_a", "arrive_village_a")


func _spawn_porch_cat() -> void:
	var tree: SceneTree = get_tree()
	if tree != null:
		for existing in tree.get_nodes_in_group("porch_cats"):
			if is_instance_valid(existing) and not existing.is_queued_for_deletion() and str(existing.get("id")) == TVPorchCat.STABLE_ID:
				return
	var cat: TVPorchCat = TVPorchCat.new()
	track_entity(cat)


func refresh_all() -> void:
	farmland.clear()
	for c in crop_sprites.keys():
		var old: Sprite2D = crop_sprites[c]
		if is_instance_valid(old):
			old.queue_free()
	crop_sprites.clear()
	for cell in WorldState.tiles.keys():
		_refresh_tile(cell)
	for cell in WorldState.crops.keys():
		_refresh_crop(cell)


func _refresh_tile(cell: Vector2i) -> void:
	var st: String = WorldState.tile_state(cell)
	if st == "":
		farmland.erase_cell(cell)
		return
	var v: int = absi(cell.x * 7 + cell.y * 13) % 6
	farmland.set_cell(cell, 1 if st == WorldState.WATERED else 0, Vector2i(v, 0))


func _refresh_crop(cell: Vector2i) -> void:
	if not WorldState.has_crop(cell):
		if crop_sprites.has(cell):
			var old: Sprite2D = crop_sprites[cell]
			if is_instance_valid(old):
				old.queue_free()
			crop_sprites.erase(cell)
		return
	var c: Dictionary = WorldState.crop_at(cell)
	var s: Sprite2D
	var fresh: bool = false
	if crop_sprites.has(cell) and is_instance_valid(crop_sprites[cell]):
		s = crop_sprites[cell]
	else:
		s = Sprite2D.new()
		s.centered = false
		s.offset = Vector2(-8, -14)
		s.position = position + Vector2(cell * TILE) + Vector2(8, 14)
		track_entity(s)
		crop_sprites[cell] = s
		fresh = true
	s.texture = TVArt.crop_texture(str(c.get("crop_id", "")), int(c.get("stage", 0)), int(c.get("max_stage", 1)))
	if fresh:
		s.scale = Vector2(0.3, 0.3)
		s.create_tween().tween_property(s, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
