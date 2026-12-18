class_name TVWorldInterior
extends TVWorldBase
## Zone 3: Interiors (Gran's House, Mira's Cottage, Tobi's Shop + Back Room, Wren's Cottage).
## 16x16 tiles, zoom 4. Uses original CC0 interior_tiles and furniture + verified Honeyfield props.

var ground: TileMapLayer


func build() -> void:
	zone_id = "interior"
	display_name = "Indoors"
	tile_px = 16
	size_tiles = Vector2i(48, 20)
	ground = TileMapLayer.new()
	ground.name = "Layer_Ground"
	ground.tile_set = TVArt.tileset(["res://assets/original/interior_tiles.png"])
	add_child(ground)
	_paint_rooms()
	_place_props()


func _paint_room(rx: int, ry: int, rw: int, rh: int, floor_row: int) -> void:
	for y in range(ry, ry + rh):
		for x in range(rx, rx + rw):
			var c: Vector2i = Vector2i(x, y)
			if y == ry:
				ground.set_cell(c, 0, Vector2i(4, 0))
			elif x == rx or x == rx + rw - 1 or y == ry + rh - 1:
				ground.set_cell(c, 0, Vector2i(5, 0))
			else:
				ground.set_cell(c, 0, Vector2i((x + y) % 3, floor_row))
	# Rug in center
	ground.set_cell(Vector2i(rx + rw / 2, ry + rh / 2), 0, Vector2i(3, 0))
	# Walls colliders
	static_box(Vector2((rx + rw * 0.5) * TILE, (ry + 0.5) * TILE), Vector2(rw * TILE, TILE))
	static_box(Vector2((rx + rw * 0.5) * TILE, (ry + rh - 0.5) * TILE), Vector2(rw * TILE, TILE))
	static_box(Vector2((rx + 0.5) * TILE, (ry + rh * 0.5) * TILE), Vector2(TILE, rh * TILE))
	static_box(Vector2((rx + rw - 0.5) * TILE, (ry + rh * 0.5) * TILE), Vector2(TILE, rh * TILE))


func _paint_rooms() -> void:
	# Room 1: Gran's House (x 1..11, y 2..12)
	_paint_room(1, 2, 10, 10, 0)
	# Room 2: Mira's Cottage (x 13..21, y 2..11)
	_paint_room(13, 2, 8, 9, 0)
	# Room 3: Tobi's Shop + Back Room (x 23..33, y 2..12)
	_paint_room(23, 2, 10, 10, 1)
	# Room 4: Wren's Cottage (x 35..45, y 2..12)
	_paint_room(35, 2, 10, 10, 0)


func _place_props() -> void:
	# --- Room 1: Gran's House ---
	prop(TVArt.tex("res://assets/original/bed.png"), Vector2(44, 84), Vector2(20, 18))
	interactable("sleep", "Sleep & Save", Vector2(44, 96), 26)
	marker("home_bed", Vector2(48, 96))

	prop(TVArt.tex("res://assets/original/lucky_kettle.png"), Vector2(68, 70), Vector2(12, 8))
	interactable("prop", "Lucky Kettle", Vector2(68, 82), 22, "", "", "lucky_kettle")
	marker("lucky_kettle", Vector2(68, 82))

	prop(TVArt.tex("res://assets/original/keepsake_shelf.png"), Vector2(96, 52))
	interactable("keepsakes", "Keepsake Shelf", Vector2(96, 66), 22)
	marker("keepsake_shelf", Vector2(96, 66))

	prop(TVArt.tex("res://assets/original/bookshelf.png"), Vector2(138, 66), Vector2(26, 16))
	interactable("bookshelf", "Bookshelf", Vector2(138, 80), 24)
	marker("home_bookshelf", Vector2(138, 80))

	prop(TVArt.tex("res://assets/original/armchair.png"), Vector2(136, 128), Vector2(16, 12))
	prop(TVArt.tex("res://assets/verified/chest_oak.png"), Vector2(114, 104), Vector2(14, 10))
	interactable("recipe_box", "Recipe Box", Vector2(114, 114), 22)
	marker("recipe_box", Vector2(114, 114))

	# Attic Hatch (Nook 01, Letter 7, old_pillow after Day 8)
	glint_prop(Vector2(112, 54))
	interactable("nook", "Attic Hatch", Vector2(112, 62), 22, "", "", "attic_hatch", 1)
	marker("attic_hatch", Vector2(112, 62))

	# Gran's window postcard (SQ20)
	interactable("prop", "Window Postcard", Vector2(76, 52), 22, "", "", "postcard_window")
	marker("postcard_window", Vector2(76, 52))

	# E06 Dill's Mail Mix-up parcel dropoff if active
	marker("home_kitchen", Vector2(96, 136))
	interactable("door", "Exit to Farm", Vector2(96, 168), 26, "farm", "home_door")

	# --- Room 2: Mira's Cottage ---
	prop(TVArt.tex("res://assets/original/bed.png"), Vector2(236, 80), Vector2(20, 18))
	prop(TVArt.tex("res://assets/original/bookshelf.png"), Vector2(292, 66), Vector2(26, 16))
	marker("mira_home", Vector2(272, 120))
	interactable("door", "Exit to Square", Vector2(272, 152), 26, "village_a", "home_mira")

	# --- Room 3: Tobi's Shop + Back Room ---
	prop(TVArt.tex("res://assets/verified/barrel.png"), Vector2(400, 100), Vector2(20, 12))
	prop(TVArt.tex("res://assets/verified/crate_apple.png"), Vector2(440, 100), Vector2(14, 12))
	prop(TVArt.tex("res://assets/original/bookshelf.png"), Vector2(416, 60), Vector2(26, 14))
	if StoryManager.is_flag_set("cart_repair_started") and not StoryManager.is_flag_set("market_open"):
		prop(TVArt.tex("res://assets/original/cart_fixed.png"), Vector2(476, 80), Vector2(24, 12))
	marker("tobi_front", Vector2(448, 136))
	marker("tobi_back", Vector2(448, 76))
	interactable("door", "Exit to Square", Vector2(448, 168), 26, "village_a", "tobi_shop_door")

	# --- Room 4: Wren's Cottage ---
	prop(TVArt.tex("res://assets/original/bed.png"), Vector2(592, 80), Vector2(20, 18))
	prop(TVArt.tex("res://assets/original/bookshelf.png"), Vector2(656, 64), Vector2(26, 16))
	prop(TVArt.tex("res://assets/verified/icon_letter.png"), Vector2(630, 88))
	interactable("remember_book", "Remember Book", Vector2(630, 96), 24)
	marker("remember_book", Vector2(630, 96))
	marker("wren_cottage", Vector2(636, 136))
	interactable("door", "Exit to Square", Vector2(636, 168), 26, "village_a", "wren_cottage_door")

