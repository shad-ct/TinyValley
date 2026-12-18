class_name TVMain
extends Node2D
## TinyValley root. Builds the world (two zones side by side), actors and UI, and routes player intent.
## Upper layer: it calls down into autoloads and listens to EventBus; nothing below references it.

const VILLAGE_OFFSET: Vector2 = Vector2(2000, 0)
const REPEAT_SEC: float = 0.28

var world_root: Node2D
var entities: Node2D
var farm: TVWorldFarm
var village: TVWorldVillage
var zones: Dictionary = {}
var player: TVPlayer
var npcs: Dictionary = {}
var camera: Camera2D
var modulate_node: CanvasModulate
var rain: CPUParticles2D
var highlight: TargetHighlight

var ui_root: Control
var hud: TVMobileHUD
var bubbles: TVBubbleLayer
var chat: TVChatOverlay
var tutorial: TVTutorial
var shop: TVShopPanel
var bag: TVBagPanel
var goals_panel: TVGoalsPanel
var summary: TVSummaryPanel
var settings_panel: TVSettingsPanel
var credits: TVCreditsPanel
var debug_panel: TVDebugPanel
var message: TVMessagePanel
var menu: TVMainMenu
var fade: ColorRect

var tool_index: int = 0
var _repeat_t: float = 0.0
var _gossip_t: float = 3.0
var _gossip_busy: bool = false
var _gossip_cd: Dictionary = {}
var _hint_t: float = 0.0
var _in_game: bool = false
var _ai_prompt_pending: bool = false


class TargetHighlight extends Node2D:
	var cell: Vector2i = Vector2i.ZERO
	var valid: bool = true
	var shake: float = 0.0

	func _process(delta: float) -> void:
		if shake > 0.0:
			shake -= delta
			queue_redraw()

	func set_target(c: Vector2i, ok: bool) -> void:
		if c != cell or ok != valid:
			cell = c
			valid = ok
			queue_redraw()

	func _draw() -> void:
		var off: float = sin(shake * 60.0) * 2.0 if shake > 0.0 else 0.0
		var r: Rect2 = Rect2(Vector2(cell * 16) + Vector2(off, 0), Vector2(16, 16))
		var col: Color = Color(0.55, 1.0, 0.5, 0.9) if valid else Color(1.0, 0.4, 0.35, 0.9)
		draw_rect(r.grow(-0.5), Color(col, 0.18), true)
		draw_rect(r.grow(-0.5), col, false, 1.0)
		if not valid:
			draw_line(r.position + Vector2(4, 4), r.end - Vector2(4, 4), col, 1.0)
			draw_line(Vector2(r.end.x - 4, r.position.y + 4), Vector2(r.position.x + 4, r.end.y - 4), col, 1.0)


func _ready() -> void:
	_build_world()
	_build_actors()
	_build_ui()
	_connect_signals()
	_show_menu()
	Log.i("main", "TinyValley ready. Backend %s, model %s" % [LLMBridge.backend_name(), ModelManager.state_name()])


# ---------------------------------------------------------------- build
func _build_world() -> void:
	modulate_node = CanvasModulate.new()
	add_child(modulate_node)
	world_root = Node2D.new()
	world_root.name = "World"
	add_child(world_root)
	entities = Node2D.new()
	entities.name = "Entities"
	entities.y_sort_enabled = true
	farm = TVWorldFarm.new()
	farm.name = "WorldFarm"
	world_root.add_child(farm)
	village = TVWorldVillage.new()
	village.name = "WorldVillage"
	village.position = VILLAGE_OFFSET
	world_root.add_child(village)
	highlight = TargetHighlight.new()
	world_root.add_child(highlight)
	world_root.add_child(entities)
	farm.setup(entities)
	village.setup(entities)
	zones = {"farm": farm, "village": village}


func _build_actors() -> void:
	player = TVPlayer.new()
	player.name = "Player"
	entities.add_child(player)
	camera = Camera2D.new()
	camera.zoom = Vector2(3, 3)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.position = Vector2(0, -10)
	player.add_child(camera)
	rain = CPUParticles2D.new()
	rain.amount = 160
	rain.lifetime = 0.7
	rain.texture = TVArt.tex("res://assets/fx/rain.png")
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(320, 10)
	rain.position = Vector2(40, -170)
	rain.direction = Vector2(0.15, 1)
	rain.spread = 4.0
	rain.gravity = Vector2(30, 500)
	rain.initial_velocity_min = 180.0
	rain.initial_velocity_max = 240.0
	rain.z_index = 50
	rain.local_coords = false
	rain.emitting = false
	camera.add_child(rain)
	for id in GameData.villager_ids():
		var n: TVNPC = TVNPC.new()
		n.setup(id, player)
		entities.add_child(n)
		npcs[id] = n


func _build_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	ui_root = Control.new()
	ui_root.name = "UIRoot"
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = TVUITheme.build(Settings.text_scale())
	layer.add_child(ui_root)
	bubbles = TVBubbleLayer.new()
	ui_root.add_child(bubbles)
	for id in npcs.keys():
		bubbles.register(npcs[id])
	hud = TVMobileHUD.new()
	ui_root.add_child(hud)
	tutorial = TVTutorial.new()
	ui_root.add_child(tutorial)
	chat = TVChatOverlay.new()
	ui_root.add_child(chat)
	shop = TVShopPanel.new()
	ui_root.add_child(shop)
	bag = TVBagPanel.new()
	ui_root.add_child(bag)
	goals_panel = TVGoalsPanel.new()
	ui_root.add_child(goals_panel)
	summary = TVSummaryPanel.new()
	ui_root.add_child(summary)
	message = TVMessagePanel.new()
	ui_root.add_child(message)
	menu = TVMainMenu.new()
	ui_root.add_child(menu)
	settings_panel = TVSettingsPanel.new()
	ui_root.add_child(settings_panel)
	credits = TVCreditsPanel.new()
	ui_root.add_child(credits)
	debug_panel = TVDebugPanel.new()
	debug_panel.npcs = npcs
	ui_root.add_child(debug_panel)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(fade)


func _connect_signals() -> void:
	InputRouter.action_pressed.connect(_on_action_pressed)
	InputRouter.interact_pressed.connect(_interact)
	InputRouter.hotbar_select.connect(_select_tool)
	hud.menu_pressed.connect(func() -> void: settings_panel.open())
	hud.bag_pressed.connect(func() -> void: bag.open())
	hud.goals_pressed.connect(func() -> void: goals_panel.open())
	menu.continue_game.connect(_start_game.bind(true))
	menu.new_game.connect(_start_game.bind(false))
	menu.open_settings.connect(func() -> void: settings_panel.open())
	menu.open_credits.connect(func() -> void: credits.open())
	settings_panel.open_credits.connect(func() -> void: credits.open())
	settings_panel.open_debug.connect(func() -> void: debug_panel.open())
	settings_panel.new_game_requested.connect(_show_menu)
	settings_panel.main_menu_requested.connect(_show_menu)
	tutorial.hint_slot.connect(hud.pulse_slot)
	tutorial.finished.connect(_on_tutorial_finished)
	chat.closed_chat.connect(func() -> void: hud.visible = _in_game)
	EventBus.chat_opened.connect(func(_id: String) -> void: hud.visible = false)
	EventBus.day_ended.connect(_on_day_ended)
	EventBus.goal_completed.connect(_on_goal)
	EventBus.all_goals_completed.connect(_on_all_goals)
	EventBus.settings_changed.connect(_on_settings_changed)
	message.choice.connect(_on_message_choice)


# ---------------------------------------------------------------- game flow
func _show_menu() -> void:
	if _in_game:
		SaveManager.save_game()
	_in_game = false
	SaveManager.game_active = false
	TimeManager.running = false
	if chat.visible:
		chat.close()
	hud.visible = false
	tutorial.visible = false
	menu.refresh()
	menu.visible = true
	InputRouter.block("menu")
	var start: Dictionary = WorldState.markers.get("player_start", {})
	if not start.is_empty():
		player.teleport(start["pos"], "farm")
	_apply_zone("farm")


func _start_game(from_save: bool) -> void:
	var loaded: bool = false
	if from_save:
		loaded = SaveManager.load_game()
	if not loaded:
		WorldState.new_game()
		TimeManager.time_minutes = TimeManager.DAY_START
	farm.refresh_all()
	var pz: String = str(WorldState.player.get("zone", "farm"))
	var pp: Array = WorldState.player.get("pos", [])
	var start: Dictionary = WorldState.markers.get("player_start", {"pos": Vector2(124, 178)})
	if loaded and pp.size() >= 2 and zones.has(pz):
		player.teleport(Vector2(float(pp[0]), float(pp[1])), pz)
	else:
		player.teleport(start["pos"], "farm")
	_apply_zone(player.zone)
	for id in npcs.keys():
		var n: TVNPC = npcs[id]
		if loaded:
			n.restore(WorldState.npc(str(id)))
		else:
			n.reset_for_new_day()
	tool_index = -1
	_select_tool(int(WorldState.player.get("tool", 0)))
	menu.visible = false
	InputRouter.unblock("menu")
	hud.visible = true
	hud.refresh_hotbar()
	_in_game = true
	SaveManager.game_active = true
	TimeManager.start()
	if not Settings.b("tutorial_done"):
		tutorial.begin()
	if not loaded:
		EventBus.toast.emit("Welcome to TinyValley!")
		SaveManager.save_game()


func _on_day_ended(day: int, s: Dictionary) -> void:
	if chat.visible:
		chat.close()
	for id in npcs.keys():
		(npcs[id] as TVNPC).reset_for_new_day()
	var start: Dictionary = WorldState.markers.get("player_start", {})
	if not start.is_empty():
		player.teleport(start["pos"], "farm")
	_apply_zone("farm")
	_flash_fade()
	summary.show_summary(day, s)


func _on_goal(id: String) -> void:
	for g in GameData.goals:
		if str((g as Dictionary).get("id", "")) == id:
			EventBus.toast.emit("Goal complete: " + str((g as Dictionary).get("title", id)))
			AudioManager.play_sfx("coin")


func _on_all_goals() -> void:
	await get_tree().create_timer(1.5).timeout
	message.set_meta("kind", "thanks")
	var opts: Array[String] = ["Keep playing"]
	message.show_message("Thanks for playing!", "You finished every goal in TinyValley. Your farm and friends are still here, so keep playing as long as you like.", opts)


func _on_tutorial_finished() -> void:
	_ai_prompt_pending = true
	get_tree().create_timer(25.0).timeout.connect(_maybe_prompt_ai)


## Optional AI brain prompt, never in the first minutes and only after the wow moment (03 section 6.5).
func _maybe_prompt_ai() -> void:
	if not _ai_prompt_pending or not _in_game or chat.visible:
		return
	_ai_prompt_pending = false
	if Settings.b("model_prompted") or Settings.b("model_declined") or not Settings.b("ai_enabled"):
		return
	if ModelManager.state != ModelManager.State.ABSENT or not ModelManager.engine_available():
		return
	Settings.set_value("model_prompted", true)
	message.set_meta("kind", "ai")
	var opts: Array[String] = ["Download", "Later", "No thanks"]
	message.show_message("Smarter villagers?", "Want villagers to understand everyday words? Download the AI brain (%d MB, Wi-Fi recommended). It runs offline on this phone. The game works fully without it." % ModelManager.size_mb(), opts)


func _on_message_choice(i: int) -> void:
	var kind: String = str(message.get_meta("kind", ""))
	if kind == "ai":
		if i == 0:
			ModelManager.ensure_model()
			EventBus.toast.emit("Downloading the AI brain in the background...")
		elif i == 2:
			Settings.set_value("model_declined", true)


var _theme_scale: float = 1.0


func _on_settings_changed() -> void:
	if not is_equal_approx(_theme_scale, Settings.text_scale()):
		_theme_scale = Settings.text_scale()
		ui_root.theme = TVUITheme.build(_theme_scale)


# ---------------------------------------------------------------- zones
func _apply_zone(zone_id: String) -> void:
	var z: TVWorldBase = zones.get(zone_id, farm)
	var b: Rect2 = z.bounds()
	camera.limit_left = int(b.position.x)
	camera.limit_top = int(b.position.y)
	camera.limit_right = int(b.end.x)
	camera.limit_bottom = int(b.end.y)
	camera.reset_smoothing()
	EventBus.zone_changed.emit(zone_id)


func _travel_to(zone_id: String) -> void:
	var m: Dictionary = WorldState.markers.get("arrive_" + zone_id, {})
	if m.is_empty():
		return
	AudioManager.play_sfx("door")
	_flash_fade()
	player.teleport(m["pos"], zone_id)
	_apply_zone(zone_id)
	var z: TVWorldBase = zones[zone_id]
	EventBus.toast.emit(z.display_name)


func _flash_fade() -> void:
	fade.color = Color(0, 0, 0, 1)
	fade.create_tween().tween_property(fade, "color:a", 0.0, 0.35)


# ---------------------------------------------------------------- tools
func _select_tool(i: int) -> void:
	if i == 2 and tool_index == 2:
		_cycle_seed()
	tool_index = clampi(i, 0, 3)
	player.tool_index = tool_index
	hud.set_tool(tool_index)
	EventBus.tool_selected.emit(tool_index)


func _cycle_seed() -> void:
	var ids: Array[String] = GameData.crop_ids()
	var start: int = maxi(0, ids.find(WorldState.selected_seed))
	for k in range(1, ids.size() + 1):
		var cid: String = ids[(start + k) % ids.size()]
		if WorldState.count(str(GameData.crop(cid).get("seed_item", ""))) > 0:
			WorldState.selected_seed = cid
			EventBus.inventory_changed.emit()
			EventBus.toast.emit("Seeds: " + str(GameData.crop(cid).get("name", cid)))
			return
	EventBus.toast.emit("No other seeds. Buy some at the Village stall.")


func _can_use(cell: Vector2i) -> bool:
	match tool_index:
		0:
			return WorldState.can_till(cell)
		1:
			return WorldState.can_water(cell)
		2:
			return WorldState.can_plant(cell, WorldState.selected_seed)
		3:
			return WorldState.is_ripe(cell)
	return false


func _on_action_pressed() -> void:
	_repeat_t = REPEAT_SEC * 1.6
	_use_tool(false)


func _use_tool(silent: bool) -> void:
	if not _in_game or chat.visible:
		return
	if player.zone != "farm":
		if not silent:
			EventBus.toast.emit("Tools work on your farm.")
		return
	var cell: Vector2i = player.target_cell()
	if silent and not _can_use(cell):
		return
	var wp: Vector2 = Vector2(cell * 16) + Vector2(8, 2)
	var ok: bool = false
	match tool_index:
		0:
			ok = WorldState.till(cell)
			if ok:
				AudioManager.play_sfx("till")
				EventBus.player_action.emit("till")
		1:
			ok = WorldState.water(cell)
			if ok:
				AudioManager.play_sfx("water")
				EventBus.float_text.emit(wp, "~", Color(0.6, 0.8, 1.0))
				EventBus.player_action.emit("water")
		2:
			var seed_item: String = str(GameData.crop(WorldState.selected_seed).get("seed_item", ""))
			if WorldState.count(seed_item) <= 0 and WorldState.seed_to_plant() != "":
				WorldState.selected_seed = WorldState.seed_to_plant()
				EventBus.inventory_changed.emit()
			if WorldState.seed_to_plant() == "":
				if not silent:
					EventBus.toast.emit("No seeds. Buy some at the Village stall.")
					AudioManager.play_sfx("bad")
				return
			ok = WorldState.plant(cell, WorldState.selected_seed)
			if ok:
				AudioManager.play_sfx("plant")
				EventBus.player_action.emit("plant")
		3:
			var item: String = WorldState.harvest(cell)
			ok = item != ""
			if ok:
				AudioManager.play_sfx("harvest")
				EventBus.float_text.emit(wp, "+1 " + GameData.item_name(item), Color(1, 0.95, 0.6))
				EventBus.player_action.emit("harvest")
	if not ok and not silent:
		highlight.shake = 0.25
		AudioManager.play_sfx("bad")
		if tool_index == 3 and WorldState.has_crop(cell):
			EventBus.toast.emit("Not ripe yet.")


# ---------------------------------------------------------------- interact
func _nearest_interactable() -> Node2D:
	var best: Node2D = null
	var best_d: float = INF
	var cands: Array = get_tree().get_nodes_in_group("interactable")
	for id in npcs.keys():
		cands.append(npcs[id])
	for n in cands:
		var node: Node2D = n as Node2D
		if node == null or str(node.get("zone")) != player.zone or not bool(node.call("can_interact")):
			continue
		var d: float = node.global_position.distance_to(player.global_position)
		if d <= float(node.get("radius")) and d < best_d:
			best_d = d
			best = node
	return best


func _interact() -> void:
	if not _in_game or chat.visible:
		return
	var n: Node2D = _nearest_interactable()
	if n == null:
		return
	if n is TVNPC:
		player.face_towards(n.global_position)
		chat.open(n as TVNPC)
		return
	var it: TVInteractable = n as TVInteractable
	match it.kind:
		"sleep":
			AudioManager.play_sfx("door")
			TimeManager.sleep_now()
		"ship":
			var moved: int = WorldState.ship_all()
			if moved > 0:
				AudioManager.play_sfx("coin")
				EventBus.toast.emit("Shipped %d. You get paid when you sleep." % moved)
				EventBus.player_action.emit("ship")
			else:
				EventBus.toast.emit("Nothing to ship. Harvest crops first.")
		"shop":
			shop.open()
		"portal":
			_travel_to(it.payload)


# ---------------------------------------------------------------- frame
func _process(delta: float) -> void:
	modulate_node.color = TimeManager.tint()
	farm.update_time()
	village.update_time()
	rain.emitting = WorldState.weather == "rainy" and _in_game
	if not _in_game:
		highlight.visible = false
		return
	_hint_t -= delta
	if _hint_t <= 0.0:
		_hint_t = 0.1
		var n: Node2D = _nearest_interactable()
		hud.set_interact("" if n == null or chat.visible else str(n.call("get_interact_label")))
	highlight.visible = player.zone == "farm" and not chat.visible
	if highlight.visible:
		var cell: Vector2i = player.target_cell()
		highlight.set_target(cell, _can_use(cell))
	if InputRouter.action_held:
		_repeat_t -= delta
		if _repeat_t <= 0.0:
			_repeat_t = REPEAT_SEC
			_use_tool(true)
	_gossip_tick(delta)


## Evening gossip between nearby villagers: templates only, 3 min cooldown per pair (04 section 8).
func _gossip_tick(delta: float) -> void:
	_gossip_t -= delta
	if _gossip_t > 0.0:
		return
	_gossip_t = 3.0
	if _gossip_busy or chat.visible or TimeManager.is_paused():
		return
	var t: float = TimeManager.time_minutes
	if t < 1080.0 or t >= 1260.0:
		return
	var ids: Array = npcs.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: TVNPC = npcs[ids[i]]
			var b: TVNPC = npcs[ids[j]]
			if a.zone != b.zone or a.has_task or b.has_task or a.sleeping or b.sleeping:
				continue
			if a.global_position.distance_to(b.global_position) > 60.0:
				continue
			var key: String = str(ids[i]) + ">" + str(ids[j])
			if Time.get_ticks_msec() < int(_gossip_cd.get(key, 0)):
				continue
			_gossip_cd[key] = Time.get_ticks_msec() + 180000
			_run_gossip(a, b)
			return


func _run_gossip(a: TVNPC, b: TVNPC) -> void:
	_gossip_busy = true
	var rainy: bool = WorldState.weather == "rainy"
	EventBus.npc_said.emit(a.id, GameData.gossip_line(a.id, b.id, rainy), "none")
	await get_tree().create_timer(2.8).timeout
	if not chat.visible:
		EventBus.npc_said.emit(b.id, GameData.gossip_line(b.id, a.id, rainy), "none")
	await get_tree().create_timer(2.8).timeout
	_gossip_busy = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back()


## Android back button: close the top-most panel, else open Settings.
func _on_back() -> void:
	for p in [debug_panel, credits, settings_panel, shop, bag, goals_panel, message]:
		var mp: TVModalPanel = p
		if mp.visible:
			mp.close()
			return
	if chat.visible:
		chat.close()
		return
	if summary.visible:
		summary.close()
		return
	if _in_game:
		settings_panel.open()
