class_name TVWorldVillageA
extends TVWorldBase
## Zone 2-A: Pebblebrook Square. Seed stall, villager doors, ambient NPCs, festival lights.

var ground: TileMapLayer
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func build() -> void:
	zone_id = "village_a"
	display_name = "Pebblebrook Square"
	tile_px = 16
	size_tiles = Vector2i(36, 22)
	_rng.seed = 4321
	ground = TileMapLayer.new()
	ground.name = "Layer_Ground"
	ground.tile_set = TVArt.tileset(["res://assets/village/town_ground.png"])
	add_child(ground)
	_paint_ground()
	_place_props()
	_spawn_ambient()


func _paint_ground() -> void:
	var plaza: Rect2i = Rect2i(8, 10, 20, 9)
	for y in size_tiles.y:
		for x in size_tiles.x:
			var c: Vector2i = Vector2i(x, y)
			var atlas: Vector2i
			if plaza.has_point(c):
				atlas = Vector2i(_rng.randi_range(0, 2), 4)
				if _rng.randf() < 0.05:
					atlas = Vector2i(3, 4)
			elif y == 17 and (x < 8 or x > 27):
				atlas = Vector2i(_rng.randi_range(0, 1), 1)
			elif y >= 8 and y <= 9 and x >= 6 and x <= 29:
				atlas = Vector2i(_rng.randi_range(0, 1), 1)
			else:
				atlas = Vector2i(_rng.randi_range(0, 2), 3)
				var r: float = _rng.randf()
				if r < 0.06:
					atlas = Vector2i(3, 3)
				elif r < 0.1:
					atlas = Vector2i(6, 3)
			ground.set_cell(c, 0, atlas)
	ground.set_cell(Vector2i(17, 14), 0, Vector2i(8, 4))
	ground.set_cell(Vector2i(18, 14), 0, Vector2i(8, 4))


func _place_props() -> void:
	var tobi_shop: Sprite2D = prop(TVArt.tex("res://assets/village/bakery.png"), Vector2(150, 126), Vector2(60, 34))
	swap_at_night(tobi_shop, TVArt.tex("res://assets/village/bakery.png"), TVArt.tex("res://assets/village/bakery_night.png"))
	interactable("door", "Tobi's Shop", Vector2(150, 140), 26, "interior", "tobi_front")

	var bakery: Sprite2D = prop(TVArt.tex("res://assets/village/cafe.png"), Vector2(290, 126), Vector2(76, 34))
	swap_at_night(bakery, TVArt.tex("res://assets/village/cafe.png"), TVArt.tex("res://assets/village/cafe_night.png"))

	var post_office: Sprite2D = prop(TVArt.tex("res://assets/village/flower_shop.png"), Vector2(430, 126), Vector2(60, 34))
	swap_at_night(post_office, TVArt.tex("res://assets/village/flower_shop.png"), TVArt.tex("res://assets/village/flower_shop_night.png"))

	interactable("door", "Mira's Cottage", Vector2(90, 140), 24, "interior", "mira_home")
	interactable("door", "Wren's Cottage", Vector2(490, 140), 24, "interior", "wren_cottage")

	marker("home_mira", Vector2(90, 140))
	marker("home_tobi", Vector2(150, 140))
	marker("tobi_shop_door", Vector2(150, 140))
	marker("bakery", Vector2(290, 140))
	marker("post_office", Vector2(430, 140))
	marker("home_wren", Vector2(490, 140))
	marker("wren_cottage_door", Vector2(490, 140))

	prop(TVArt.tex("res://assets/village/stall.png"), Vector2(200, 238), Vector2(44, 14))
	interactable("shop", "Buy Seeds", Vector2(200, 248), 32)
	marker("stall", Vector2(200, 258))
	marker("seed_stall", Vector2(200, 258))

	prop(TVArt.tex("res://assets/original/help_board.png"), Vector2(258, 238), Vector2(14, 8))
	interactable("help_board", "Help Board", Vector2(258, 248), 26)
	marker("help_board", Vector2(258, 258))

	# Nook 11: Under the Seed Stall loose plank
	glint_prop(Vector2(226, 244))
	interactable("nook", "Loose Plank", Vector2(226, 244), 22, "", "", "seed_stall_under", 11)
	marker("seed_stall_under", Vector2(226, 244))

	prop(TVArt.tex("res://assets/village/crate_stack.png"), Vector2(236, 232), Vector2(12, 6))
	prop(TVArt.tex("res://assets/village/wooden_crate.png"), Vector2(166, 236), Vector2(12, 6))
	prop(TVArt.tex("res://assets/village/bench_wood_down.png"), Vector2(372, 236), Vector2(28, 6))
	marker("bench", Vector2(372, 250))
	marker("plaza", Vector2(288, 226))
	marker("square_center", Vector2(288, 226))

	# SQ20 Postcard spot
	interactable("prop", "Take Postcard", Vector2(288, 226), 24, "", "", "postcard_square")
	marker("postcard_square", Vector2(288, 226))

	var lamp_on: Texture2D = TVArt.tex("res://assets/village/lamppost_classic_on.png")
	var lamp_off: Texture2D = TVArt.tex("res://assets/village/lamppost_classic_off.png")
	for p in [Vector2(136, 176), Vector2(440, 176), Vector2(136, 296), Vector2(440, 296)]:
		var lamp: Sprite2D = prop(lamp_off, p, Vector2(6, 4))
		swap_at_night(lamp, lamp_off, lamp_on)

	# Progressive festival prep decorations on Days 22-27 (10 section 6.2)
	if WorldState.day >= 22 and not StoryManager.is_flag_set("festival_done"):
		var n_lights: int = clampi(WorldState.day - 21, 1, 6)
		for i in n_lights:
			prop(TVArt.tex("res://assets/original/paper_lantern.png"), Vector2(130 + i * 64, 154))

	prop(TVArt.tex("res://assets/village/patio_umbrella_mint.png"), Vector2(330, 178))
	prop(TVArt.tex("res://assets/village/terrace_table.png"), Vector2(330, 174), Vector2(10, 4))
	prop(TVArt.tex("res://assets/village/terrace_chair_left.png"), Vector2(316, 174))
	prop(TVArt.tex("res://assets/village/terrace_chair_right.png"), Vector2(344, 174))
	prop(TVArt.tex("res://assets/village/flower_buckets.png"), Vector2(470, 140))
	prop(TVArt.tex("res://assets/village/planter_box_pink.png"), Vector2(394, 140))
	prop(TVArt.tex("res://assets/village/planter_box_red.png"), Vector2(112, 140))
	prop(TVArt.tex("res://assets/village/mailbox_blue.png"), Vector2(194, 140), Vector2(8, 4))
	prop(TVArt.tex("res://assets/village/flower_pot_red.png"), Vector2(250, 140))
	prop(TVArt.tex("res://assets/village/round_planter.png"), Vector2(288, 300), Vector2(12, 6))
	var trees: Array[Texture2D] = [TVArt.tex("res://assets/village/tree_green.png"), TVArt.tex("res://assets/village/tree_apple.png"), TVArt.tex("res://assets/village/tree_pine.png")]
	var spots: Array[Vector2] = [Vector2(40, 120), Vector2(60, 220), Vector2(520, 120), Vector2(540, 210), Vector2(530, 330),
		Vector2(80, 340), Vector2(200, 345), Vector2(370, 345), Vector2(30, 40), Vector2(556, 40)]
	for i in spots.size():
		prop(trees[i % trees.size()], spots[i], Vector2(10, 6))
	for p in [Vector2(112, 320), Vector2(470, 320)]:
		prop(TVArt.tex("res://assets/village/hedge.png"), p, Vector2(30, 8))
	var deco: Array[Texture2D] = [TVArt.tex("res://assets/village/bush.png"), TVArt.tex("res://assets/village/wildflowers.png"), TVArt.tex("res://assets/farm/tulip.png")]
	var avoid: Array[Rect2] = [Rect2(100, 0, 400, 300), Rect2(0, 262, 140, 36), Rect2(460, 240, 120, 48)]
	scatter(deco, 26, avoid, 77)

	# E09 Hobb's Burnt Batch smoky pie
	if StoryManager.active_event == "E09":
		prop(TVArt.tex("res://assets/verified/icon_bread.png"), Vector2(316, 154))
		interactable("prop", "Try Smoky Pie", Vector2(316, 154), 22, "", "", "smoky_pie")

	marker("portal_farm", Vector2(10, 280))
	marker("arrive_village_a", Vector2(32, 280))
	marker("arrive_from_village_b", Vector2(538, 260))
	interactable("portal", "To Farm", Vector2(10, 280), 30, "farm", "arrive_farm")
	interactable("portal", "To Meadow", Vector2(562, 260), 30, "village_b", "arrive_village_b")


func _spawn_ambient() -> void:
	for entry in [
		["hobb", Vector2(276, 152)],
		["dill", Vector2(420, 152)],
		["pim", Vector2(354, 246)],
	]:
		var a: TVAmbientNPC = TVAmbientNPC.new()
		a.setup(str(entry[0]), zone_id, entry[1])
		track_entity(a)
	if StoryManager.is_flag_set("met_quill") or WorldState.day >= 7:
		var q: TVAmbientNPC = TVAmbientNPC.new()
		q.setup("quill", zone_id, Vector2(320, 280))
		track_entity(q)
	var sq_spots: Array[Vector2] = [
		Vector2(468.0, 296.0),
		Vector2(484.0, 294.0),
		Vector2(496.0, 304.0),
		Vector2(474.0, 306.0),
	]
	spawn_cat(
		"square_calico_cat",
		Rect2(464.0, 290.0, 34.0, 20.0),
		Vector2(482.0, 298.0),
		Vector2(470.0, 308.0),
		sq_spots,
		"res://assets/farm/cat_square.png",
		20.0
	)

