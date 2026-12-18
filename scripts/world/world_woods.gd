class_name TVWorldWoods
extends TVWorldBase
## Zone 4: The Hushwood (04/07/09/10). Uses original 16x16 mossy tiles/props + verified CC0 Honeyfield trees.

var ground: TileMapLayer
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func build() -> void:
	zone_id = "woods"
	display_name = "The Hushwood"
	tile_px = 16
	size_tiles = Vector2i(42, 28)
	_rng.seed = 4040
	ground = TileMapLayer.new()
	ground.name = "Layer_Ground"
	ground.tile_set = TVArt.tileset(["res://assets/original/woods_tiles.png"])
	add_child(ground)
	_paint_ground()
	_place_props()
	_spawn_forage()


func _paint_ground() -> void:
	for y in size_tiles.y:
		for x in size_tiles.x:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(_rng.randi_range(0, 3), 0))
	# Quiet forest brook along the west edge (x = 3..4, y = 4..20)
	for y in range(4, 21):
		for x in [3, 4]:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(_rng.randi_range(0, 3), 1))
	static_box(Vector2(4.0 * TILE, 12.5 * TILE), Vector2(2.0 * TILE, 17.0 * TILE))
	# Main footpath from trailhead (21, 27) up to Well (21, 7) and Overlook (21, 3)
	for y in range(3, 28):
		ground.set_cell(Vector2i(20, y), 0, Vector2i(_rng.randi_range(4, 7), 0))
		ground.set_cell(Vector2i(21, y), 0, Vector2i(_rng.randi_range(4, 7), 0))
	# Branch west to Hollow Stump (x=7..20, y=18)
	for x in range(7, 21):
		ground.set_cell(Vector2i(x, 18), 0, Vector2i(_rng.randi_range(4, 7), 0))
	# Branch northwest to Lost Letter & Moss Shrine
	for x in range(10, 21):
		ground.set_cell(Vector2i(x, 11), 0, Vector2i(_rng.randi_range(4, 7), 0))
	for y in range(6, 12):
		ground.set_cell(Vector2i(10, y), 0, Vector2i(_rng.randi_range(4, 7), 0))
	# Branch east to Three Stones & Fairy Ring
	for x in range(21, 34):
		ground.set_cell(Vector2i(x, 14), 0, Vector2i(_rng.randi_range(4, 7), 0))
	for y in range(6, 15):
		ground.set_cell(Vector2i(32, y), 0, Vector2i(_rng.randi_range(4, 7), 0))


func _place_props() -> void:
	# Nook 02: Hollow Stump
	prop(TVArt.tex("res://assets/original/hollow_stump.png"), Vector2(120, 294), Vector2(18, 8))
	marker("hollow_stump", Vector2(120, 290))
	interactable("nook", "Hollow Stump", Vector2(120, 290), 26, "", "", "hollow_stump", 2)

	# Nook 04 / Riddle 2: Three Stones + hidden Fourth Stone
	var stone_tex: Texture2D = TVArt.tex("res://assets/original/standing_stone.png")
	prop(stone_tex, Vector2(502, 224), Vector2(10, 6))
	prop(stone_tex, Vector2(522, 206), Vector2(10, 6))
	prop(stone_tex, Vector2(538, 226), Vector2(10, 6))
	prop(TVArt.tex("res://assets/original/fourth_stone.png"), Vector2(520, 240), Vector2(10, 6))
	marker("three_stones", Vector2(520, 220))
	interactable("nook", "Three Stones", Vector2(520, 220), 30, "", "", "three_stones", 4)

	# Nook 05 / SQ09 / SQ16: Moss Shrine
	prop(TVArt.tex("res://assets/original/moss_shrine.png"), Vector2(160, 108), Vector2(22, 10))
	marker("moss_shrine", Vector2(160, 100))
	interactable("nook", "Moss Shrine", Vector2(160, 100), 30, "", "", "moss_shrine", 5)

	# Nook 10: Fairy Ring (night)
	prop(TVArt.tex("res://assets/original/fairy_ring.png"), Vector2(520, 96))
	marker("fairy_ring", Vector2(520, 90))
	interactable("nook", "Fairy Ring", Vector2(520, 90), 28, "", "", "fairy_ring", 10)

	# SQ07 Lost Letter flat stone & glint
	prop(TVArt.tex("res://assets/farm/rock_medium.png"), Vector2(240, 184), Vector2(14, 6))
	if not StoryManager.is_flag_set("sq07_done"):
		glint_prop(Vector2(240, 174))
	marker("lost_letter_spot", Vector2(240, 180))
	interactable("prop", "Flat Stone", Vector2(240, 180), 26, "", "", "lost_letter_spot")

	# SQ20 Postcard spot at the northern overlook
	prop(TVArt.tex("res://assets/original/bench_wood.png"), Vector2(336, 48), Vector2(26, 6))
	marker("woods_overlook", Vector2(336, 56))
	interactable("prop", "Take Postcard", Vector2(336, 56), 28, "", "", "postcard_woods")

	# The Lantern Well (Nook 06 / s10_well_found)
	var well_tex: Texture2D = TVArt.tex("res://assets/original/lantern_well_lit.png" if StoryManager.is_flag_set("lantern_lit") else "res://assets/original/lantern_well.png")
	prop(well_tex, Vector2(336, 128), Vector2(24, 10))
	marker("lantern_well", Vector2(336, 120))
	interactable("prop", "Lantern Well", Vector2(336, 120), 34, "", "", "lantern_well")

	# Trailhead companion invite signpost (unlocks one-tap neighbor follow for Riddle 3)
	prop(TVArt.tex("res://assets/original/sign_post.png"), Vector2(368, 392), Vector2(8, 6))
	if StoryManager.is_flag_set("riddle_1_done") and StoryManager.is_flag_set("riddle_2_done") and not StoryManager.is_flag_set("well_found"):
		interactable("prop", "Ask Companion", Vector2(368, 392), 28, "", "", "trailhead_invite")

	# Ambient hush-sprites appear on E12, after SQ09, or once Lantern is lit
	if StoryManager.active_event == "E12" or StoryManager.is_flag_set("sq09_done") or StoryManager.is_flag_set("lantern_lit"):
		var hs: Texture2D = TVArt.tex("res://assets/original/hush_sprite.png")
		for hp in [Vector2(142, 88), Vector2(182, 92), Vector2(312, 106), Vector2(360, 108), Vector2(520, 74)]:
			var sp: Sprite2D = prop(hs, hp)
			sp.z_index = 4

	# Dense CC0 Honeyfield forest canopy
	var pine: Texture2D = TVArt.tex("res://assets/farm/pine.png")
	var oak: SpriteFrames = TVArt.strip_frames("res://assets/farm/oak_rustle_strip.png", 52, 94, 3.6)
	for p in [
		Vector2(88, 64), Vector2(236, 56), Vector2(430, 56), Vector2(598, 64),
		Vector2(84, 176), Vector2(604, 172), Vector2(96, 384), Vector2(592, 360),
		Vector2(268, 340), Vector2(420, 340), Vector2(444, 152), Vector2(260, 128),
	]:
		prop(pine, p, Vector2(12, 6))
	for p in [Vector2(200, 290), Vector2(464, 296), Vector2(586, 260), Vector2(168, 200)]:
		anim_prop(oak, p, Vector2(52, 94), Vector2(14, 6))
	for p in [Vector2(276, 212), Vector2(416, 118)]:
		prop(TVArt.tex("res://assets/verified/oak_stump.png"), p, Vector2(12, 6))
	for p in [Vector2(68, 120), Vector2(68, 250)]:
		prop(TVArt.tex("res://assets/farm/reeds.png"), p)
	var deco: Array[Texture2D] = [
		TVArt.tex("res://assets/farm/bush_big.png"), TVArt.tex("res://assets/farm/rock_large.png"),
		TVArt.tex("res://assets/farm/clover.png"), TVArt.tex("res://assets/farm/tuft.png"),
	]
	var avoid: Array[Rect2] = [
		Rect2(304, 40, 64, 408), Rect2(96, 260, 192, 48),
		Rect2(120, 72, 224, 140), Rect2(340, 64, 240, 190),
	]
	scatter(deco, 38, avoid, 4041)

	# Portal south back to Meadow Outskirts
	marker("spawn_default", Vector2(336, 412))
	marker("arrive_woods", Vector2(336, 412))
	marker("portal_village_b", Vector2(336, 434))
	interactable("portal", "To Meadow", Vector2(336, 434), 30, "village_b", "arrive_from_woods")


func _spawn_forage() -> void:
	var spots: Array[Array] = [
		["forage_01", Vector2(120, 360)],
		["forage_02", Vector2(210, 310)],
		["forage_03", Vector2(440, 350)],
		["forage_04", Vector2(540, 290)],
		["forage_05", Vector2(140, 220)],
		["forage_06", Vector2(290, 240)],
		["forage_07", Vector2(480, 210)],
		["forage_08", Vector2(180, 130)],
		["forage_09", Vector2(380, 140)],
		["forage_10", Vector2(560, 120)],
	]
	var drng: RandomNumberGenerator = RandomNumberGenerator.new()
	drng.seed = WorldState.day * 7919 + 42
	# Deterministic daily shuffle of spot indices
	var order: Array[int] = []
	for i in spots.size():
		order.append(i)
	for i in range(order.size() - 1, 0, -1):
		var j: int = drng.randi_range(0, i)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	var want: int = 8 if StoryManager.active_event == "E07" else 6
	var pool: Array[String] = ["wood", "wood", "berry", "mushroom", "herb", "wood", "berry", "mushroom"]
	var extras: int = 2 if StoryManager.has_perk("fairy_ring_mushrooms") else 0
	var total: int = mini(spots.size(), want + extras)
	for k in total:
		var entry: Array = spots[order[k]]
		var fid: String = str(entry[0])
		var fpos: Vector2 = entry[1]
		marker(fid, fpos)
		if StoryManager.is_foraged_today(fid):
			continue
		var item_id: String = "mushroom" if k >= want else pool[k % pool.size()]
		var fdef: Dictionary = GameData.forage.get(item_id, {})
		var sp_path: String = str(fdef.get("sprite", "res://assets/original/forage_wood.png"))
		var sp: Sprite2D = prop(TVArt.tex(sp_path), fpos)
		var it: TVInteractable = interactable("forage", "Pick " + GameData.item_name(item_id), fpos, 24, item_id, fid, fid)
		it.set_meta("sprite", sp)

