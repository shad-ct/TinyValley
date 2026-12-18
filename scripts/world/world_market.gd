class_name TVWorldMarket
extends TVWorldBase
## Zone 5: Highgate Market (04/07/09/10). Strictly 32x32 art (zoom 2); zero 16x16 tiles mixed in.

var ground: TileMapLayer
var road_layer: TileMapLayer
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func build() -> void:
	zone_id = "market"
	display_name = "Highgate Market"
	tile_px = 32
	size_tiles = Vector2i(28, 18)
	_rng.seed = 5050
	ground = TileMapLayer.new()
	ground.name = "Layer_Ground"
	ground.tile_set = TVArt.tileset(["res://assets/market_32/sp_tiles.png", "res://assets/market_32/r32_tiles.png"], 32)
	add_child(ground)
	road_layer = TileMapLayer.new()
	road_layer.name = "Layer_Road"
	road_layer.tile_set = TVArt.tileset(["res://assets/market_32/sp_tiles.png"], 32)
	add_child(road_layer)
	_paint_ground()
	_place_props()
	_spawn_ambient()


func _paint_ground() -> void:
	# Grass border using opaque 32x32 Summer Plains grass tiles (0..3, 8)
	for y in size_tiles.y:
		for x in size_tiles.x:
			ground.set_cell(Vector2i(x, y), 0, Vector2i(1, 1))
	# Warm paving keeps the booths and people readable instead of alternating dark tiles.
	for y in range(4, 12):
		for x in range(3, 26):
			road_layer.set_cell(Vector2i(x, y), 0, Vector2i(4, 1))
	for y in range(8, 11):
		for x in range(0, 4):
			road_layer.set_cell(Vector2i(x, y), 0, Vector2i(4, 1))
	for y in [14, 15]:
		for x in range(4, 25):
			road_layer.set_cell(Vector2i(x, y), 0, Vector2i(4, 1))

	var canal: Node2D = Node2D.new()
	canal.name = "CanalSurface"
	add_child(canal)
	var deck: Texture2D = TVArt.tex("res://assets/market_32/highgate_deck.svg")
	for row in range(2):
		var frames: SpriteFrames = SpriteFrames.new()
		frames.set_animation_speed("default", 4.0)
		for col in range(6):
			frames.add_frame("default", TVArt.region("res://assets/market_32/sp_water_anim.png", Rect2(col * 32, row * 32, 32, 32)))
		for x in range(4, 25):
			var a: AnimatedSprite2D = AnimatedSprite2D.new()
			a.sprite_frames = frames
			a.centered = false
			a.position = Vector2(x * 32, (12 + row) * 32)
			canal.add_child(a)
			a.play("default")
	for x in [8, 14, 20]:
		var b: Sprite2D = Sprite2D.new()
		b.texture = deck
		b.centered = false
		b.position = Vector2(x * 32, 12 * 32)
		canal.add_child(b)
	# Water colliders between the bridges (y = 12..14 -> center 13 * 32)
	static_box(Vector2(6.0 * 32, 13.0 * 32), Vector2(4.0 * 32, 2.0 * 32))
	static_box(Vector2(11.5 * 32, 13.0 * 32), Vector2(5.0 * 32, 2.0 * 32))
	static_box(Vector2(17.5 * 32, 13.0 * 32), Vector2(5.0 * 32, 2.0 * 32))
	static_box(Vector2(23.0 * 32, 13.0 * 32), Vector2(4.0 * 32, 2.0 * 32))


func _place_props() -> void:
	# Highgate Gatehouse (west side near x=3..5, y=3..7)
	var brick_tex: Texture2D = TVArt.region("res://assets/market_32/r32_tiles.png", Rect2(0, 128, 32, 32))
	for gx in [3, 4, 5]:
		prop(brick_tex, Vector2(gx * 32 + 16, 180), Vector2(32, 20))
		prop(brick_tex, Vector2(gx * 32 + 16, 148))
	prop(TVArt.region("res://assets/market_32/r32_tiles.png", Rect2(0, 160, 32, 32)), Vector2(96, 268), Vector2(24, 16))
	marker("gate", Vector2(96, 300))
	marker("gatehouse_door", Vector2(160, 180))
	marker("gatehouse_roof", Vector2(160, 110))

	# Nook 07: Gatekeeper's Niche -> grants Letter 5 (independent of Ledger Shard!)
	var glint_tex: Texture2D = TVArt.region("res://assets/market_32/r32_tiles.png", Rect2(256, 544, 32, 32))
	prop(glint_tex, Vector2(112, 240))
	marker("gatekeepers_niche", Vector2(112, 240))
	interactable("nook", "Gatekeeper's Niche", Vector2(112, 240), 36, "", "", "gatekeepers_niche", 7)

	# Nook 08: Gatehouse Roof (unlocked after SQ12 Brindle's Watch Tea)
	interactable("nook", "Gatehouse Roof", Vector2(160, 180), 36, "", "", "gatehouse_roof", 8)

	# Highgate Market Stalls row (32x32 Summer Plains booths)
	var stall_tex: Texture2D = TVArt.tex("res://assets/market_32/highgate_stall_red.svg")
	var seed_stall: Texture2D = TVArt.tex("res://assets/market_32/highgate_stall_green.svg")
	var goods_stall: Texture2D = TVArt.tex("res://assets/market_32/highgate_stall_blue.svg")
	prop(stall_tex, Vector2(320, 210), Vector2(56, 22))
	prop(seed_stall, Vector2(448, 210), Vector2(56, 22))
	prop(goods_stall, Vector2(576, 210), Vector2(56, 22))
	marker("stalls_row", Vector2(448, 220))
	interactable("shop", "Highgate Stall", Vector2(448, 220), 42, "market")
	interactable("highgate_decor", "Highgate Goods", Vector2(576, 220), 42)

	# SQ11: Three canal ripple spots
	var ripple_tex: Texture2D = TVArt.tex("res://assets/original/sign_post.png")
	for entry in [
		["canal_bank_1", Vector2(256, 420), "West Canal Bank"],
		["canal_bank_2", Vector2(448, 420), "Mid Canal Bank"],
		["canal_bank_3", Vector2(640, 420), "East Canal Bank"],
	]:
		var cid: String = str(entry[0])
		var cpos: Vector2 = entry[1]
		marker(cid, cpos)
		prop(ripple_tex, Vector2(cpos.x, cpos.y - 12))
		interactable("prop", "Search " + str(entry[2]), cpos, 40, "", "", cid)

	# SQ19: Five Night Market paper lanterns (rainy nights)
	var lantern_tex: Texture2D = TVArt.tex("res://assets/original/paper_lantern.png")
	var lp_spots: Array[Array] = [
		["lantern_paper_1", Vector2(220, 380)],
		["lantern_paper_2", Vector2(340, 460)],
		["lantern_paper_3", Vector2(500, 380)],
		["lantern_paper_4", Vector2(620, 460)],
		["lantern_paper_5", Vector2(740, 390)],
	]
	for lp in lp_spots:
		var pid: String = str(lp[0])
		var ppos: Vector2 = lp[1]
		marker(pid, ppos)
		prop(lantern_tex, ppos)
		interactable("prop", "Paper Lantern", ppos, 36, "", "", pid)

	# SQ20: Postcard spot by central canal bridge
	prop(TVArt.tex("res://assets/original/sign_post.png"), Vector2(544, 336), Vector2(40, 14))
	interactable("prop", "Take Postcard", Vector2(544, 344), 38, "", "", "postcard_market")

	# 32x32 Summer Plains perimeter trees (keeping roads & canal clear)
	var oak32: Texture2D = TVArt.region("res://assets/market_32/sp_assets.png", Rect2(192, 32, 160, 192))
	var tall32: Texture2D = TVArt.region("res://assets/market_32/sp_assets.png", Rect2(384, 32, 128, 192))
	for tp in [Vector2(280, 108), Vector2(680, 108), Vector2(790, 220)]:
		prop(oak32, tp, Vector2(36, 18))
	for tp in [Vector2(140, 520), Vector2(760, 520)]:
		prop(tall32, tp, Vector2(32, 18))

	# West portal back to Meadow Outskirts
	marker("spawn_default", Vector2(64, 300))
	marker("arrive_market", Vector2(64, 300))
	marker("portal_village_b", Vector2(24, 300))
	interactable("portal", "To Meadow", Vector2(24, 300), 38, "village_b", "arrive_from_market")


func _spawn_ambient() -> void:
	var roster: Array[Array] = [
		["brindle", Vector2(112, 300)],
		["juniper", Vector2(336, 248)],
		["marn", Vector2(480, 244)],
		["ferris", Vector2(256, 360)],
	]
	if WorldState.day % 3 == 0 or StoryManager.active_event == "E03" or QuestManager.is_active("SQ13"):
		roster.append(["lark", Vector2(544, 320)])
	for entry in roster:
		var a: TVAmbientNPC = TVAmbientNPC.new()
		a.setup(str(entry[0]), zone_id, entry[1])
		track_entity(a)

