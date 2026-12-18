class_name TVWorldInterior
extends TVWorldBase
## Zone 3: Interiors (Gran's House, Mira's Cottage, Tobi's Shop + Back Room, Wren's Cottage).
## Mounts ONLY the active room at local origin with a dark neutral surround (QA-04).

const ROOM_SPECS: Dictionary = {
	"gran": {"title": "Gran's House", "size": Vector2i(11, 11), "floor_row": 0, "spawn": "home_kitchen"},
	"mira": {"title": "Mira's Cottage", "size": Vector2i(9, 10), "floor_row": 0, "spawn": "mira_home"},
	"tobi_front": {"title": "Tobi's Shop", "size": Vector2i(10, 10), "floor_row": 1, "spawn": "tobi_front"},
	"tobi_back": {"title": "Tobi's Back Room", "size": Vector2i(9, 9), "floor_row": 1, "spawn": "tobi_back"},
	"wren": {"title": "Wren's Cottage", "size": Vector2i(10, 10), "floor_row": 0, "spawn": "wren_cottage"},
}

var active_room: String = "gran"
var ground: TileMapLayer
var _surround: ColorRect


static func room_for_spawn(spawn_marker: String) -> String:
	match spawn_marker:
		"mira_home":
			return "mira"
		"tobi_front":
			return "tobi_front"
		"tobi_back":
			return "tobi_back"
		"wren_cottage", "remember_book":
			return "wren"
	return "gran"


static func default_spawn_for_room(room_id: String) -> String:
	var spec: Variant = ROOM_SPECS.get(room_id, ROOM_SPECS["gran"])
	return str((spec as Dictionary).get("spawn", "home_kitchen"))


static func infer_legacy_room(pos: Array) -> String:
	if pos.size() < 2:
		return "gran"
	var px: float = float(pos[0])
	var py: float = float(pos[1])
	if px >= 550.0:
		return "wren"
	if px >= 350.0:
		return "tobi_back" if py <= 92.0 else "tobi_front"
	if px >= 195.0:
		return "mira"
	return "gran"


func build() -> void:
	zone_id = "interior"
	tile_px = 16
	if not ROOM_SPECS.has(active_room):
		active_room = "gran"
	var spec: Dictionary = ROOM_SPECS[active_room]
	display_name = str(spec["title"])
	size_tiles = spec["size"]

	_surround = ColorRect.new()
	_surround.name = "InteriorSurround"
	_surround.color = Color(0.11, 0.08, 0.07, 1.0)
	_surround.position = Vector2(-640, -640)
	_surround.size = Vector2(1600, 1600)
	_surround.z_index = -20
	add_child(_surround)

	ground = TileMapLayer.new()
	ground.name = "Layer_Ground"
	ground.tile_set = TVArt.tileset(["res://assets/original/interior_tiles.png"])
	add_child(ground)
	_paint_room(0, 0, size_tiles.x, size_tiles.y, int(spec["floor_row"]))
	_place_room_props()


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
	ground.set_cell(Vector2i(rx + rw / 2, ry + rh / 2), 0, Vector2i(3, 0))
	static_box(Vector2((rx + rw * 0.5) * TILE, (ry + 0.5) * TILE), Vector2(rw * TILE, TILE))
	static_box(Vector2((rx + rw * 0.5) * TILE, (ry + rh - 0.5) * TILE), Vector2(rw * TILE, TILE))
	static_box(Vector2((rx + 0.5) * TILE, (ry + rh * 0.5) * TILE), Vector2(TILE, rh * TILE))
	static_box(Vector2((rx + rw - 0.5) * TILE, (ry + rh * 0.5) * TILE), Vector2(TILE, rh * TILE))


func _place_room_props() -> void:
	match active_room:
		"gran":
			_build_gran_house()
		"mira":
			_build_mira_cottage()
		"tobi_front":
			_build_tobi_front()
		"tobi_back":
			_build_tobi_back()
		"wren":
			_build_wren_cottage()


func _build_gran_house() -> void:
	prop(TVArt.tex("res://assets/original/bed.png"), Vector2(44, 68), Vector2(20, 18))
	interactable("sleep", "Sleep & Save", Vector2(44, 78), 26)
	marker("home_bed", Vector2(44, 72))

	prop(TVArt.tex("res://assets/original/lucky_kettle.png"), Vector2(72, 46), Vector2(12, 8))
	interactable("prop", "Lucky Kettle", Vector2(72, 58), 22, "", "", "lucky_kettle")
	marker("lucky_kettle", Vector2(72, 58))

	prop(TVArt.tex("res://assets/original/keepsake_shelf.png"), Vector2(104, 34))
	interactable("keepsakes", "Keepsake Shelf", Vector2(104, 48), 22)
	marker("keepsake_shelf", Vector2(104, 48))

	prop(TVArt.tex("res://assets/original/bookshelf.png"), Vector2(148, 50), Vector2(26, 16))
	interactable("bookshelf", "Bookshelf", Vector2(148, 62), 24)
	marker("home_bookshelf", Vector2(148, 62))

	prop(TVArt.tex("res://assets/original/armchair.png"), Vector2(144, 114), Vector2(16, 12))
	prop(TVArt.tex("res://assets/verified/chest_oak.png"), Vector2(116, 86), Vector2(14, 10))
	interactable("recipe_box", "Recipe Box", Vector2(116, 98), 22)
	marker("recipe_box", Vector2(116, 98))

	glint_prop(Vector2(124, 38))
	interactable("nook", "Attic Hatch", Vector2(124, 48), 22, "", "", "attic_hatch", 1)
	marker("attic_hatch", Vector2(124, 48))

	interactable("prop", "Window Postcard", Vector2(80, 34), 22, "", "", "postcard_window")
	marker("postcard_window", Vector2(80, 44))

	# Optional owned home-goods display slots (QA-05): fixed slots, never replace story props
	if StoryManager.is_flag_set("decor_rug_owned") and StoryManager.is_flag_set("decor_rug_placed"):
		var rug: Sprite2D = prop(TVArt.tex("res://assets/original/rain_garden.png"), Vector2(88, 104))
		rug.name = "DecorRug"
		rug.modulate = Color(0.95, 0.72, 0.55, 0.92)
		rug.z_index = -1
	if StoryManager.is_flag_set("decor_shelf_owned") and StoryManager.is_flag_set("decor_shelf_placed"):
		var pot: Sprite2D = prop(TVArt.tex("res://assets/village/flower_pot_red.png"), Vector2(56, 36))
		pot.name = "DecorShelfPot"

	marker("home_kitchen", Vector2(88, 128))
	marker("spawn_default", Vector2(88, 128))
	interactable("door", "Exit to Marigold Acre", Vector2(88, 152), 26, "farm", "home_door")


func _build_mira_cottage() -> void:
	prop(TVArt.tex("res://assets/original/bed.png"), Vector2(36, 62), Vector2(20, 18))
	prop(TVArt.tex("res://assets/original/bookshelf.png"), Vector2(108, 48), Vector2(26, 16))
	prop(TVArt.tex("res://assets/icons/hoe.png"), Vector2(72, 34))
	marker("mira_home", Vector2(72, 116))
	interactable("door", "Exit to Pebblebrook Square", Vector2(72, 136), 26, "village_a", "home_mira")


func _build_tobi_front() -> void:
	prop(TVArt.tex("res://assets/verified/barrel.png"), Vector2(34, 78), Vector2(18, 12))
	prop(TVArt.tex("res://assets/verified/crate_apple.png"), Vector2(60, 78), Vector2(14, 12))
	prop(TVArt.tex("res://assets/original/bookshelf.png"), Vector2(124, 48), Vector2(26, 14))
	prop(TVArt.tex("res://assets/verified/chest_oak.png"), Vector2(122, 84), Vector2(16, 10))
	interactable("home_goods", "Home Goods Counter", Vector2(122, 92), 26)
	interactable("door", "To Back Room", Vector2(80, 26), 24, "interior", "tobi_back")
	marker("tobi_front", Vector2(80, 116))
	interactable("door", "Exit to Pebblebrook Square", Vector2(80, 136), 26, "village_a", "tobi_shop_door")


func _build_tobi_back() -> void:
	prop(TVArt.tex("res://assets/original/bookshelf.png"), Vector2(42, 48), Vector2(26, 14))
	prop(TVArt.tex("res://assets/verified/barrel.png"), Vector2(108, 54), Vector2(18, 12))
	if StoryManager.is_flag_set("cart_repair_started") and not StoryManager.is_flag_set("market_open"):
		prop(TVArt.tex("res://assets/original/cart_fixed.png"), Vector2(104, 86), Vector2(24, 12))
	marker("tobi_back", Vector2(72, 92))
	interactable("door", "To Front Shop", Vector2(72, 122), 26, "interior", "tobi_front")


func _build_wren_cottage() -> void:
	prop(TVArt.tex("res://assets/original/bed.png"), Vector2(36, 62), Vector2(20, 18))
	prop(TVArt.tex("res://assets/original/bookshelf.png"), Vector2(124, 48), Vector2(26, 16))
	prop(TVArt.tex("res://assets/verified/icon_letter.png"), Vector2(80, 74))
	interactable("remember_book", "Remember Book", Vector2(80, 82), 24)
	marker("remember_book", Vector2(80, 82))
	marker("wren_cottage", Vector2(80, 116))
	interactable("door", "Exit to Pebblebrook Square", Vector2(80, 136), 26, "village_a", "wren_cottage_door")
