class_name TVWorldVillageB
extends TVWorldBase
## Zone 2-B: Meadow Outskirts. Uses verified CC0 Honeyfield + original 16x16 assets.
## Connects Pebblebrook Square (west), The Hushwood (north), and Highgate Market (east).

const STREAM_X0: int = 15
const STREAM_X1: int = 17
const BRIDGE_Y0: int = 15
const BRIDGE_Y1: int = 16
const BRIDGE_RECT: Rect2 = Rect2(STREAM_X0 * TILE, BRIDGE_Y0 * TILE, (STREAM_X1 - STREAM_X0 + 1) * TILE, (BRIDGE_Y1 - BRIDGE_Y0 + 1) * TILE)

var ground: TileMapLayer
var path_layer: TileMapLayer
var floor_layer: Node2D
var bridge_deck: Sprite2D
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func build() -> void:
	zone_id = "village_b"
	display_name = "Meadow Outskirts"
	tile_px = 16
	size_tiles = Vector2i(36, 22)
	_rng.seed = 6789
	ground = TileMapLayer.new()
	ground.name = "Layer_Ground"
	ground.tile_set = TVArt.tileset(["res://assets/farm/grass.png", "res://assets/farm/water.png"])
	add_child(ground)
	path_layer = TileMapLayer.new()
	path_layer.name = "Layer_Path"
	path_layer.tile_set = TVArt.tileset(["res://assets/farm/soil.png"])
	path_layer.self_modulate = Color(1, 0.96, 0.88, 0.82)
	add_child(path_layer)
	floor_layer = Node2D.new()
	floor_layer.name = "Layer_Floor"
	add_child(floor_layer)
	_paint_ground()
	_place_props()
	_spawn_ambient()


func _paint_ground() -> void:
	# Stream running north-south at x=15..17 (x=240..288), crossed by Whistling Bridge at y=15..16 (y=240..272)
	for y in size_tiles.y:
		for x in size_tiles.x:
			var c: Vector2i = Vector2i(x, y)
			if x >= STREAM_X0 and x <= STREAM_X1:
				ground.set_cell(c, 1, Vector2i(_rng.randi_range(0, 5), 0))
			else:
				var v: int = _rng.randi_range(0, 3) if _rng.randf() < 0.8 else _rng.randi_range(0, 11)
				ground.set_cell(c, 0, Vector2i(v, 0))
	# East-west road from Pebblebrook to Highgate road aligned cleanly to BRIDGE_Y0..BRIDGE_Y1 (rows 15..16)
	for x in range(0, size_tiles.x):
		for ry in [BRIDGE_Y0, BRIDGE_Y1]:
			if x < STREAM_X0 or x > STREAM_X1:
				path_layer.set_cell(Vector2i(x, ry), 0, Vector2i(_rng.randi_range(0, 5), 0))
	# North branch to Hushwood gate (x=18, y=0..14) connecting directly into row 15
	for y in range(0, BRIDGE_Y0):
		path_layer.set_cell(Vector2i(STREAM_X1 + 1, y), 0, Vector2i(_rng.randi_range(0, 5), 0))
	# Solid water colliders covering all open water north and south of BRIDGE_RECT (y=0..240 and y=272..352)
	var stream_cx: float = BRIDGE_RECT.position.x + BRIDGE_RECT.size.x * 0.5
	var stream_w: float = BRIDGE_RECT.size.x
	var north_h: float = BRIDGE_RECT.position.y
	if north_h > 0.0:
		static_box(Vector2(stream_cx, north_h * 0.5), Vector2(stream_w, north_h))
	var world_h: float = float(size_tiles.y * TILE)
	var south_h: float = world_h - BRIDGE_RECT.end.y
	if south_h > 0.0:
		static_box(Vector2(stream_cx, BRIDGE_RECT.end.y + south_h * 0.5), Vector2(stream_w, south_h))


func _place_props() -> void:
	# Whistling Bridge deck (48x32) aligned to exact BRIDGE_RECT (240..288 x 240..272)
	# Mounted in Layer_Floor (below Entities/player/followers, above water/path tiles) so Y-sort never hides crossings.
	var bridge_cx: float = BRIDGE_RECT.position.x + BRIDGE_RECT.size.x * 0.5
	var bridge_cy: float = BRIDGE_RECT.position.y + BRIDGE_RECT.size.y * 0.5
	var bridge_tex: Texture2D = TVArt.tex("res://assets/original/whistling_bridge.png")
	bridge_deck = Sprite2D.new()
	bridge_deck.name = "WhistlingBridgeDeck"
	bridge_deck.texture = bridge_tex
	bridge_deck.centered = false
	bridge_deck.offset = Vector2(-floorf(bridge_tex.get_width() / 2.0), -bridge_tex.get_height())
	bridge_deck.position = position + Vector2(bridge_cx, BRIDGE_RECT.end.y)
	floor_layer.add_child(bridge_deck)
	interactable("nook", "Whistling Bridge", Vector2(bridge_cx, bridge_cy), 28, "", "", "whistling_bridge", 3)
	marker("whistling_bridge", Vector2(bridge_cx, bridge_cy))

	# Rain Garden (Nook 09 on rainy day)
	prop(TVArt.tex("res://assets/original/rain_garden.png"), Vector2(140, 290))
	interactable("nook", "Rain Garden", Vector2(140, 282), 26, "", "", "rain_garden", 9)
	marker("rain_garden", Vector2(140, 282))

	# Meadow Bench (Wren intro / SQ20 postcard)
	prop(TVArt.tex("res://assets/original/bench_wood.png"), Vector2(180, 140), Vector2(28, 8))
	interactable("prop", "Meadow Bench / Postcard", Vector2(180, 146), 24, "", "", "postcard_meadow")
	marker("meadow_bench", Vector2(180, 146))
	marker("postcard_meadow", Vector2(180, 146))

	# Signposts
	prop(TVArt.tex("res://assets/original/sign_post.png"), Vector2(304, 52), Vector2(8, 6))
	prop(TVArt.tex("res://assets/original/sign_post.png"), Vector2(520, 240), Vector2(8, 6))

	# Tobi's repaired cart appears at market_road during MQ01 wait step (09 section 12.3)
	if StoryManager.is_flag_set("cart_repair_started") and not StoryManager.is_flag_set("market_open"):
		prop(TVArt.tex("res://assets/original/cart_fixed.png"), Vector2(524, 274), Vector2(24, 12))

	# Trees & flowers from CC0 Honeyfield
	var oak: SpriteFrames = TVArt.strip_frames("res://assets/farm/oak_rustle_strip.png", 52, 94, 4.0)
	for p in [Vector2(60, 120), Vector2(420, 110), Vector2(490, 150), Vector2(80, 330), Vector2(440, 330)]:
		anim_prop(oak, p, Vector2(52, 94), Vector2(12, 6))
	var pine: Texture2D = TVArt.tex("res://assets/farm/pine.png")
	for p in [Vector2(220, 72), Vector2(340, 72), Vector2(520, 80)]:
		prop(pine, p, Vector2(10, 6))
	var deco: Array[Texture2D] = [
		TVArt.tex("res://assets/farm/tulip.png"), TVArt.tex("res://assets/farm/daffodil.png"),
		TVArt.tex("res://assets/farm/crocus.png"), TVArt.tex("res://assets/farm/clover.png"),
		TVArt.tex("res://assets/verified/tulip_bud.png"), TVArt.tex("res://assets/verified/pebbles.png"),
	]
	var avoid: Array[Rect2] = [Rect2(236, 0, 56, 352), Rect2(0, 236, 576, 40)]
	scatter(deco, 40, avoid, 2026)

	# Portals
	marker("arrive_village_b", Vector2(36, 260))
	marker("arrive_from_woods", Vector2(288, 44))
	marker("arrive_from_market", Vector2(536, 260))
	marker("woods_gate", Vector2(288, 22))
	marker("market_road", Vector2(548, 260))

	interactable("portal", "To Pebblebrook", Vector2(12, 260), 30, "village_a", "arrive_from_village_b")
	interactable("portal", "To Hushwood", Vector2(288, 16), 30, "woods", "arrive_woods")
	interactable("portal", "To Highgate", Vector2(562, 260), 30, "market", "arrive_market")


func _spawn_ambient() -> void:
	# Sable appears at Rain Garden on rainy days, every 3rd day, or while SQ18 is active (10 section 2)
	if (WorldState.weather == "rainy" or WorldState.day % 3 == 0 or QuestManager.is_active("SQ18")) and StoryManager.is_flag_set("met_wren"):
		var s: TVAmbientNPC = TVAmbientNPC.new()
		s.setup("sable", zone_id, Vector2(170, 276))
		track_entity(s)
	var md_spots: Array[Vector2] = [
		Vector2(124.0, 154.0),
		Vector2(138.0, 152.0),
		Vector2(148.0, 166.0),
		Vector2(130.0, 168.0),
	]
	spawn_cat(
		"meadow_tuxedo_cat",
		Rect2(122.0, 146.0, 30.0, 26.0),
		Vector2(138.0, 156.0),
		Vector2(126.0, 148.0),
		md_spots,
		"res://assets/farm/cat_meadow.png",
		24.0
	)

