class_name TVMain
extends Node2D
## TinyValley root. Mounts one active zone at a time via ZoneManager, owns actors/UI, and routes story/gameplay.

const REPEAT_SEC: float = 0.28

var world_root: Node2D
var entities: Node2D
var current_world: TVWorldBase = null
var farm: TVWorldFarm:
	get:
		return current_world as TVWorldFarm
var player: TVPlayer
var npcs: Dictionary = {}
var helper_actors: Dictionary = {}
var camera: Camera2D
var modulate_node: CanvasModulate
var rain: CPUParticles2D
var fog_rect: ColorRect
var highlight: TargetHighlight

var ui_root: Control
var hud: TVMobileHUD
var bubbles: TVBubbleLayer
var chat: TVChatOverlay
var tutorial: TVTutorial
var shop: TVShopPanel
var bag: TVBagPanel
var goals_panel: TVGoalsPanel
var journal: TVJournalPanel
var cutscene: TVCutscenePanel
var ambient_dialog: TVAmbientDialog
var help_board: TVHelpBoardPanel
var goods_panel: TVGoodsPanel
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
var _story_t: float = 0.6
var _visit_t: float = 0.4
var _in_game: bool = false
var _ai_prompt_pending: bool = false
var _sit_active: bool = false
var _bell_day: int = -1
var _e06_parcel_held: bool = false
var _well_hinted: bool = false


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
	highlight = TargetHighlight.new()
	world_root.add_child(highlight)
	world_root.add_child(entities)
	mount_zone("farm")


func _make_zone(zone_id: String) -> TVWorldBase:
	var zid: String = ZoneManager.normalize_zone(zone_id)
	match zid:
		"farm":
			return TVWorldFarm.new()
		"village_a":
			return TVWorldVillageA.new()
		"village_b":
			return TVWorldVillageB.new()
		"interior":
			var wi: TVWorldInterior = TVWorldInterior.new()
			wi.active_room = WorldState.current_interior_room
			return wi
		"woods":
			return TVWorldWoods.new()
		"market":
			return TVWorldMarket.new()
	return TVWorldFarm.new()


func mount_zone(zone_id: String) -> void:
	var zid: String = ZoneManager.normalize_zone(zone_id)
	if current_world != null and current_world.zone_id == zid:
		if zid != "interior" or (current_world as TVWorldInterior).active_room == WorldState.current_interior_room:
			return
	if current_world != null:
		current_world.cleanup_entities()
		world_root.remove_child(current_world)
		current_world.queue_free()
		current_world = null
	var z: TVWorldBase = _make_zone(zid)
	z.position = Vector2.ZERO
	world_root.add_child(z)
	world_root.move_child(z, 0)
	z.setup(entities)
	current_world = z
	ZoneManager.mark_visited(zid)
	if camera != null:
		_apply_zone(zid)
	for id in npcs.keys():
		(npcs[id] as TVNPC).sync_from_world_state()
	_sync_helper_actors()


func _build_actors() -> void:
	player = TVPlayer.new()
	player.name = "Player"
	entities.add_child(player)
	camera = Camera2D.new()
	camera.zoom = ZoneManager.camera_zoom("farm")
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
	_sync_helper_actors()


func _sync_helper_actors() -> void:
	if entities == null:
		return
	for hid in helper_actors.keys():
		if not HelperManager.contracts.has(hid):
			if bubbles != null:
				bubbles.unregister(str(hid))
			var old: TVHelperActor = helper_actors[hid]
			if is_instance_valid(old):
				old.queue_free()
			helper_actors.erase(hid)
	for hid in HelperManager.contracts.keys():
		var ha: TVHelperActor
		if helper_actors.has(hid) and is_instance_valid(helper_actors[hid]):
			ha = helper_actors[hid]
		else:
			ha = TVHelperActor.new()
			ha.setup(str(hid))
			entities.add_child(ha)
			helper_actors[hid] = ha
			if bubbles != null:
				bubbles.register(ha)
		ha.sync_from_manager()


func _on_chat_helper_requested(helper_id: String) -> void:
	if helper_actors.has(helper_id) and is_instance_valid(helper_actors[helper_id]):
		(helper_actors[helper_id] as TVHelperActor).in_chat = true
	chat.open_helper(helper_id)


func _on_manage_jobs_requested() -> void:
	if HelperManager.is_unlocked():
		help_board.open()
	else:
		EventBus.toast.emit(HelperManager.unlock_reason())


func _on_chat_closed() -> void:
	for hid in helper_actors.keys():
		if is_instance_valid(helper_actors[hid]):
			(helper_actors[hid] as TVHelperActor).in_chat = false
	hud.visible = _in_game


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
	fog_rect = ColorRect.new()
	fog_rect.color = Color(0.92, 0.94, 0.96, 0.0)
	fog_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fog_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(fog_rect)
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
	ambient_dialog = TVAmbientDialog.new()
	ui_root.add_child(ambient_dialog)
	help_board = TVHelpBoardPanel.new()
	ui_root.add_child(help_board)
	goods_panel = TVGoodsPanel.new()
	ui_root.add_child(goods_panel)
	shop = TVShopPanel.new()
	ui_root.add_child(shop)
	bag = TVBagPanel.new()
	ui_root.add_child(bag)
	goals_panel = TVGoalsPanel.new()
	ui_root.add_child(goals_panel)
	journal = TVJournalPanel.new()
	ui_root.add_child(journal)
	cutscene = TVCutscenePanel.new()
	ui_root.add_child(cutscene)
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
	hud.journal_pressed.connect(func() -> void: journal.open())
	hud.story_hint_pressed.connect(func() -> void:
		journal._select_tab("story")
		journal.open())
	hud.sit_toggled.connect(func(active: bool) -> void: _sit_active = active)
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
	chat.closed_chat.connect(_on_chat_closed)
	chat.trigger_scene.connect(_play_scene_safe)
	chat.manage_jobs_requested.connect(_on_manage_jobs_requested)
	cutscene.scene_done.connect(_on_scene_done)
	EventBus.chat_opened.connect(func(_id: String) -> void: hud.visible = false)
	EventBus.day_ended.connect(_on_day_ended)
	EventBus.goal_completed.connect(_on_goal)
	EventBus.all_goals_completed.connect(_on_all_goals)
	EventBus.settings_changed.connect(_on_settings_changed)
	EventBus.helpers_changed.connect(_sync_helper_actors)
	help_board.chat_helper_requested.connect(_on_chat_helper_requested)
	ambient_dialog.open_goods_shop.connect(func(sid: String) -> void: goods_panel.open_shop(sid))
	summary.closed.connect(_on_summary_closed)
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
	mount_zone("farm")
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
	var pz: String = ZoneManager.normalize_zone(str(WorldState.player.get("zone", "interior" if not loaded else "farm")))
	var pp: Array = WorldState.player.get("pos", [])
	mount_zone(pz)
	if farm != null:
		farm.refresh_all()
	var start: Dictionary = WorldState.markers.get("home_kitchen" if pz == "interior" else "player_start", {"pos": Vector2(124, 178)})
	if loaded and pp.size() >= 2:
		player.teleport(Vector2(float(pp[0]), float(pp[1])), pz)
	else:
		player.teleport(start["pos"], pz)
	_apply_zone(player.zone)
	for id in npcs.keys():
		var n: TVNPC = npcs[id]
		if loaded:
			n.restore(WorldState.npc(str(id)))
		else:
			n.reset_for_new_day()
		n.sync_from_world_state()
	_sync_helper_actors()
	tool_index = -1
	_select_tool(int(WorldState.player.get("tool", 0)))
	menu.visible = false
	InputRouter.unblock("menu")
	hud.visible = true
	hud.refresh_hotbar()
	hud.refresh_story_hint()
	_in_game = true
	SaveManager.game_active = true
	TimeManager.start()
	if loaded and StoryManager.is_flag_set("epilogue_done"):
		call_deferred("_show_story_ending")
	if not loaded:
		EventBus.toast.emit("Welcome to Marigold Acre!")
		SaveManager.save_game()
		call_deferred("_check_story_triggers")
	elif not StoryManager.active_scene.is_empty():
		var act_id: String = str(StoryManager.active_scene.get("id", ""))
		var act_idx: int = int(StoryManager.active_scene.get("index", 0))
		if act_id != "" and not StoryManager.is_scene_seen(act_id):
			_play_scene_safe(act_id, act_idx)


func _on_scene_done(scene_id: String, _skipped: bool) -> void:
	if scene_id == "s00_intro":
		_play_scene_safe("s01_tin")
		return
	if scene_id == "s01_tin" and not Settings.b("tutorial_done"):
		tutorial.begin()
	if scene_id == "s16_lantern_night":
		_travel_to("farm", "player_start")
	if scene_id == "s17_epilogue":
		_show_story_ending()


func _on_day_ended(day: int, s: Dictionary) -> void:
	if chat.visible:
		chat.close()
	for id in npcs.keys():
		var n: TVNPC = npcs[id]
		n.reset_for_new_day(true)
		n.write_state()
	_sync_helper_actors()
	mount_zone("farm")
	var start: Dictionary = WorldState.markers.get("player_start", {})
	if not start.is_empty():
		player.teleport(start["pos"], "farm")
	_apply_zone("farm")
	_flash_fade()
	summary.show_summary(day, s)


func _on_summary_closed() -> void:
	_story_t = 0.1


func _on_goal(id: String) -> void:
	for g in GameData.goals:
		if str((g as Dictionary).get("id", "")) == id:
			EventBus.toast.emit("Goal complete: " + str((g as Dictionary).get("title", id)))
			AudioManager.play_sfx("coin")


func _on_all_goals() -> void:
	EventBus.toast.emit("All four milestones complete! See the Journal for your story.")


func _show_story_ending() -> void:
	if not _in_game or not StoryManager.is_flag_set("epilogue_done") or StoryManager.is_flag_set("ending_celebrated"):
		return
	StoryManager.set_flag("ending_celebrated")
	message.set_meta("kind", "ending")
	message.show_message("The lantern is lit!", "Main story complete. You helped Pebblebrook find its way again. Thanks for playing TinyValley! Marigold Acre and your friends are still here.", ["Keep playing"])
	message.celebrate()
	SaveManager.save_game()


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
	var zid: String = ZoneManager.normalize_zone(zone_id)
	if current_world == null or current_world.zone_id != zid:
		mount_zone(zid)
	var z: TVWorldBase = current_world
	var b: Rect2 = z.bounds()
	camera.zoom = ZoneManager.camera_zoom(zid)
	var vis_size: Vector2 = get_viewport_rect().size / camera.zoom
	if b.size.x < vis_size.x:
		var pad_x: float = (vis_size.x - b.size.x) * 0.5
		camera.limit_left = int(floorf(b.position.x - pad_x))
		camera.limit_right = int(ceilf(b.end.x + pad_x))
	else:
		camera.limit_left = int(b.position.x)
		camera.limit_right = int(b.end.x)
	if b.size.y < vis_size.y:
		var pad_y: float = (vis_size.y - b.size.y) * 0.5
		camera.limit_top = int(floorf(b.position.y - pad_y))
		camera.limit_bottom = int(ceilf(b.end.y + pad_y))
	else:
		camera.limit_top = int(b.position.y)
		camera.limit_bottom = int(b.end.y)
	camera.reset_smoothing()
	EventBus.zone_changed.emit(zid)


func _travel_to(zone_id: String, spawn_marker: String = "") -> void:
	var zid: String = ZoneManager.normalize_zone(zone_id)
	if zid == "interior":
		WorldState.current_interior_room = TVWorldInterior.room_for_spawn(spawn_marker)
		WorldState.player["interior_room"] = WorldState.current_interior_room
	mount_zone(zid)
	var m_key: String = spawn_marker if (spawn_marker != "" and WorldState.markers.has(spawn_marker)) else "arrive_" + zid
	var m: Dictionary = WorldState.markers.get(m_key, WorldState.markers.get("spawn_default", {}))
	if m.is_empty():
		return
	AudioManager.play_sfx("door")
	_flash_fade()
	player.teleport(m["pos"], zid)
	var cid: String = _current_companion_id()
	if cid != "" and npcs.has(cid):
		var cn: TVNPC = npcs[cid]
		cn.zone = zid
		cn.global_position = Vector2(m["pos"]) + Vector2(-18, 8)
		cn.write_state()
	_well_hinted = false
	_apply_zone(zid)
	var zlabel: String = current_world.display_name if (zid == "interior" and current_world != null) else ZoneManager.display_name(zid)
	EventBus.toast.emit(zlabel)
	_story_t = 0.25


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
	var best_cat: Node2D = null
	var best_cat_d: float = INF
	var cands: Array = get_tree().get_nodes_in_group("interactable")
	for id in npcs.keys():
		cands.append(npcs[id])
	for n in cands:
		var node: Node2D = n as Node2D
		if node == null or not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		if str(node.get("zone")) != player.zone or not bool(node.call("can_interact")):
			continue
		var d: float = node.global_position.distance_to(player.global_position)
		if d > float(node.get("radius")):
			continue
		if node is TVPorchCat:
			if d < best_cat_d:
				best_cat_d = d
				best_cat = node
		elif d < best_d:
			best_d = d
			best = node
	return best if best != null else best_cat


func _interact_prompt(n: Node2D) -> Dictionary:
	if n == null:
		return {"verb": "", "kind": "", "dest": ""}
	if n is TVNPC or n is TVAmbientNPC or n is TVHelperActor:
		return {"verb": "Talk", "kind": "talk", "dest": ""}
	if n is TVPorchCat:
		return {"verb": "Pet", "kind": "pet", "dest": ""}
	var it: TVInteractable = n as TVInteractable
	if it == null:
		return {"verb": "Use", "kind": "prop", "dest": ""}
	match it.kind:
		"door":
			if it.payload == "interior":
				var rm: String = TVWorldInterior.room_for_spawn(it.spawn_marker)
				var rm_title: String = str((TVWorldInterior.ROOM_SPECS.get(rm, {}) as Dictionary).get("title", "Inside"))
				return {"verb": "Enter", "kind": "door", "dest": rm_title}
			return {"verb": "Exit", "kind": "door", "dest": ZoneManager.display_name(it.payload)}
		"portal":
			return {"verb": "Go", "kind": "portal", "dest": ZoneManager.display_name(it.payload)}
		"help_board":
			return {"verb": "Board", "kind": it.kind, "dest": ""}
		"sleep":
			return {"verb": "Sleep", "kind": it.kind, "dest": ""}
		"ship":
			return {"verb": "Ship", "kind": it.kind, "dest": ""}
		"shop", "home_goods", "highgate_decor":
			return {"verb": "Shop", "kind": it.kind, "dest": ""}
		"bell":
			return {"verb": "Ring", "kind": it.kind, "dest": ""}
		"mailbox":
			return {"verb": "Mail", "kind": it.kind, "dest": ""}
		"bookshelf", "sticky_note", "remember_book":
			return {"verb": "Read", "kind": it.kind, "dest": ""}
		"recipe_box", "keepsakes":
			return {"verb": "Open", "kind": it.kind, "dest": ""}
		"forage":
			return {"verb": "Pick", "kind": it.kind, "dest": ""}
		"nook":
			return {"verb": "Listen" if it.prop_id == "whistling_bridge" else "Inspect", "kind": it.kind, "dest": ""}
		"prop":
			if it.prop_id.begins_with("postcard_"):
				return {"verb": "Snap", "kind": it.kind, "dest": ""}
			if it.prop_id == "trailhead_invite":
				return {"verb": "Ask", "kind": it.kind, "dest": ""}
			if it.prop_id == "smoky_pie":
				return {"verb": "Taste", "kind": it.kind, "dest": ""}
			return {"verb": "Inspect", "kind": it.kind, "dest": ""}
	return {"verb": "Use", "kind": it.kind, "dest": ""}


func _interact() -> void:
	if not _in_game or chat.visible or cutscene.visible or ambient_dialog.visible:
		return
	var n: Node2D = _nearest_interactable()
	if n == null:
		return
	hud.clear_interact()
	if n is TVNPC:
		player.face_towards(n.global_position)
		chat.open(n as TVNPC)
		return
	if n is TVAmbientNPC:
		player.face_towards(n.global_position)
		ambient_dialog.open_npc(n as TVAmbientNPC)
		return
	if n is TVHelperActor:
		var ha: TVHelperActor = n as TVHelperActor
		player.face_towards(ha.global_position)
		ha.face_player(player.global_position)
		_on_chat_helper_requested(ha.id)
		return
	if n is TVPorchCat:
		player.face_towards(n.global_position)
		(n as TVPorchCat).pet()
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
		"home_goods":
			goods_panel.open_shop("home_goods")
		"highgate_decor":
			goods_panel.open_shop("highgate_decor")
		"help_board":
			if HelperManager.is_unlocked():
				help_board.open()
			else:
				EventBus.toast.emit(HelperManager.unlock_reason())
		"portal", "door":
			_handle_portal(it)
		"bell":
			_ring_bell()
		"mailbox":
			_check_mailbox()
		"bookshelf":
			if StoryManager.is_flag_set("first_rain_seen") and not StoryManager.is_flag_set("letter_2"):
				StoryManager.grant_letter(2)
			else:
				EventBus.toast.emit("Gran's farming books and almanacs.")
		"keepsakes":
			journal._select_tab("cast")
			journal.open()
		"recipe_box":
			if not QuestManager.is_active("SQ14") and not QuestManager.is_done("SQ14"):
				QuestManager.start_quest("SQ14")
			else:
				EventBus.toast.emit("Recipe Box: %d/3 recipes gathered." % _recipe_count())
		"remember_book":
			if StoryManager.is_flag_set("wren_h6"):
				EventBus.toast.emit("Mari, Mira, Tobi, %s — written neatly in ink." % StoryManager.player_name)
			else:
				EventBus.toast.emit("A large plain book on Wren's lectern.")
		"sticky_note":
			var opts: Array[String] = ["Got it"]
			message.set_meta("kind", "note")
			message.show_message("Gran's Sticky Note", it.payload, opts)
		"nook":
			_interact_nook(it)
		"prop":
			_interact_prop(it)
		"forage":
			WorldState.record_forage(it.payload, 1)
			StoryManager.mark_foraged_today(it.prop_id)
			AudioManager.play_sfx("harvest")
			EventBus.toast.emit("+1 " + GameData.item_name(it.payload))
			it.enabled = false
			it.visible = false
			if it.has_meta("sprite"):
				var sp: Node = it.get_meta("sprite")
				if is_instance_valid(sp):
					sp.queue_free()


func _handle_portal(it: TVInteractable) -> void:
	var dest: String = ZoneManager.normalize_zone(it.payload)
	if not ZoneManager.is_zone_unlocked(dest):
		if dest == "woods" and StoryManager.can_trigger_scene("s08_woods_open", player.zone):
			_play_scene_safe("s08_woods_open")
			return
		if dest == "market" and StoryManager.can_trigger_scene("s11_clear_road", player.zone):
			_play_scene_safe("s11_clear_road")
			return
		if dest == "woods":
			EventBus.toast.emit("The Hushwood gate is shy. Meet Old Wren and return on Day 8+.")
		elif StoryManager.is_flag_set("cart_repair_started"):
			EventBus.toast.emit("Tobi's repaired cart needs one night to settle. Sleep and check back tomorrow.")
		else:
			EventBus.toast.emit("Brambles block the Highgate road. Help Tobi repair his cart first.")
		return
	_travel_to(dest, it.spawn_marker)


func _ring_bell() -> void:
	if not StoryManager.has_perk("bell"):
		EventBus.toast.emit("Gran's old tin bell hangs by the door.")
		return
	AudioManager.play_sfx("coin")
	if _bell_day != WorldState.day:
		_bell_day = WorldState.day
		for id in GameData.villager_ids():
			WorldState.change_mood(id, 1)
		EventBus.toast.emit("Three clear notes! Everyone feels a little brighter.")
	else:
		EventBus.toast.emit("Three clear notes across Marigold Acre.")


func _check_mailbox() -> void:
	if StoryManager.is_flag_set("mailbox_has_cake"):
		StoryManager.clear_flag("mailbox_has_cake")
		WorldState.add_item("cake_slice", 1)
		EventBus.toast.emit("Mira left a slice of Carrot Cake in the mailbox!")
		return
	if StoryManager.active_event == "E06" and not _e06_parcel_held:
		_e06_parcel_held = true
		WorldState.add_item("errand_parcel", 1)
		EventBus.toast.emit("Found Dill's misdelivered parcel! Bring it inside Gran's House.")
		return
	EventBus.toast.emit("Mailbox: %s" % ("Daily deliveries active!" if StoryManager.has_perk("mailbox") else "No new parcels."))


func _recipe_count() -> int:
	var c: int = 0
	for k in ["recipe_carrot_cake", "recipe_stew", "pie_token"]:
		if StoryManager.has_keepsake(k):
			c += 1
	return c


func _interact_nook(it: TVInteractable) -> void:
	var nid: int = it.nook_id
	if nid == 5 and QuestManager.is_active("SQ16"):
		EventBus.prop_interacted.emit("moss_shrine_offer")
		return
	var nd: Dictionary = StoryManager.get_nook_data(nid)
	if nd.is_empty():
		return
	# Check Day / flag / window gates
	if WorldState.day < int(nd.get("day_min", 1)):
		EventBus.toast.emit("Too dusty to pull yet. Try again after Day %d." % int(nd["day_min"]))
		return
	for fl in nd.get("req_flags", []):
		if not StoryManager.is_flag_set(str(fl)):
			EventBus.toast.emit("Not quite ready yet.")
			return
	var win: String = str(nd.get("window", "any"))
	if not QuestManager.window_matches(win):
		var hint: String = "at dusk (17:00+)" if win == "dusk" else ("on a rainy day" if win == "rain" else "between 21:00 and midnight")
		EventBus.toast.emit("Nothing stirs right now. Try " + hint + ".")
		return
	if StoryManager.discover_nook(nid):
		var opts: Array[String] = ["Lovely"]
		message.set_meta("kind", "nook")
		message.show_message(str(nd.get("name", "Hidden Place")), str(nd.get("beat", "")), opts)
	else:
		EventBus.toast.emit(str(nd.get("caption", "")))
	if it.prop_id != "":
		EventBus.prop_interacted.emit(it.prop_id)
		EventBus.visited_marker.emit(it.prop_id)


func _interact_prop(it: TVInteractable) -> void:
	if it.prop_id == "postcard_farm_bench" and StoryManager.is_flag_set("lantern_lit") and not StoryManager.is_flag_set("letter_8"):
		StoryManager.grant_letter(8)
	if it.prop_id == "smoky_pie":
		WorldState.add_item("smoky_pie", 1)
		EventBus.toast.emit("Hobb shared a slice of Smoky Pie!")
		it.enabled = false
		return
	if it.prop_id == "lucky_kettle":
		if _e06_parcel_held and WorldState.remove_item("errand_parcel", 1):
			_e06_parcel_held = false
			WorldState.add_gold(30)
			EventBus.toast.emit("Returned the parcel! +30g")
		else:
			EventBus.toast.emit("Gran's lucky kettle hums softly.")
		return
	if it.prop_id == "trailhead_invite":
		var cid: String = _current_companion_id()
		if cid != "":
			EventBus.toast.emit("%s is already walking with you." % cid.capitalize())
			return
		var pick: String = "wren" if (StoryManager.is_flag_set("met_wren") and npcs.has("wren")) else "mira"
		if npcs.has(pick):
			var n: TVNPC = npcs[pick]
			n.start_task("FOLLOW_PLAYER")
			n.zone = player.zone
			n.global_position = player.global_position + Vector2(-18, 8)
			n.visible = true
			n.write_state()
			EventBus.toast.emit("%s joined you for a walk in the woods." % n.display_name)
		return
	if it.prop_id == "lantern_well":
		_check_lantern_well(true)
		return
	if it.prop_id.begins_with("lantern_paper_") and (not QuestManager.is_active("SQ19") or not QuestManager.window_matches("rain_night")):
		if not QuestManager.is_active("SQ19"):
			EventBus.toast.emit("A quiet paper lantern frame swaying over the canal.")
		else:
			EventBus.toast.emit("Juniper's lanterns blow loose on a rainy night (21:00+).")
		return
	if it.prop_id.begins_with("canal_bank_") and not QuestManager.is_active("SQ11"):
		EventBus.toast.emit("Clear canal water glides beneath the stone arches.")
		return
	EventBus.prop_interacted.emit(it.prop_id)
	if it.prop_id.begins_with("postcard_"):
		EventBus.toast.emit("Captured postcard view: " + it.prop_id.replace("postcard_", "").replace("_", " ").capitalize())


func _check_lantern_well(from_interact: bool) -> void:
	if StoryManager.is_flag_set("well_found"):
		if from_interact:
			var nd: Dictionary = StoryManager.get_nook_data(6)
			EventBus.toast.emit("The Wayfinder Lantern warms the glade." if StoryManager.is_flag_set("lantern_lit") else str(nd.get("caption", "The Lantern Well hums softly.")))
		return
	var cid: String = _current_companion_id()
	if StoryManager.can_trigger_scene("s10_well_found", "woods", cid):
		_play_scene_safe("s10_well_found")
		return
	if cid == "":
		if from_interact or not _well_hinted:
			_well_hinted = true
			EventBus.toast.emit("It wanted company. Ask a neighbor (Mira, Tobi, or Wren) to walk with you.")
	elif from_interact:
		EventBus.toast.emit("A dry stone well. Wren's riddles may explain what wakes it.")


# ---------------------------------------------------------------- story & companion helpers
func _current_companion_id() -> String:
	for id in npcs.keys():
		var n: TVNPC = npcs[id]
		if n.has_task and n.state == "FOLLOW_PLAYER":
			return str(id)
	return ""


func _play_scene_safe(scene_id: String, resume_idx: int = 0) -> void:
	if not _in_game or cutscene.visible or chat.visible or summary.visible or ambient_dialog.visible:
		StoryManager.queue_scene(scene_id)
		return
	cutscene.play(scene_id, _current_companion_id(), resume_idx)


func _check_story_triggers() -> void:
	if not _in_game or cutscene.visible or chat.visible or summary.visible or message.visible or ambient_dialog.visible or settings_panel.visible:
		return
	if TimeManager.is_paused():
		return
	# Check any queued scenes first if their zone matches or if zone is "any"
	for qsid in StoryManager.pending_scenes.duplicate():
		if StoryManager.can_trigger_scene(qsid, player.zone, _current_companion_id()):
			cutscene.play(qsid, _current_companion_id())
			return
	var next_id: String = StoryManager.next_auto_scene(player.zone, _current_companion_id())
	if next_id != "":
		cutscene.play(next_id, _current_companion_id())


# ---------------------------------------------------------------- frame
func _process(delta: float) -> void:
	var tint_col: Color = TimeManager.tint()
	if player.zone == "woods":
		tint_col = tint_col * Color(0.84, 0.90, 0.95)
	elif player.zone == "interior":
		tint_col = Color(0.95, 0.91, 0.86)
	modulate_node.color = tint_col
	if current_world != null:
		current_world.update_time()
	rain.emitting = WorldState.weather == "rainy" and _in_game and player.zone != "interior"
	if fog_rect != null:
		var fog_on: bool = _in_game and StoryManager.active_event == "E01" and TimeManager.time_minutes < 540.0 and player.zone != "interior"
		fog_rect.color.a = 0.16 if fog_on else 0.0
	if not _in_game:
		hud.clear_interact()
		highlight.visible = false
		return
	var ui_busy: bool = not InputRouter.enabled or chat.visible or cutscene.visible or ambient_dialog.visible or help_board.visible or goods_panel.visible or shop.visible or bag.visible or journal.visible or goals_panel.visible or settings_panel.visible or menu.visible or message.visible
	if ui_busy:
		hud.clear_interact()
		_hint_t = 0.0
	else:
		_hint_t -= delta
		if _hint_t <= 0.0:
			_hint_t = 0.1
			var n: Node2D = _nearest_interactable()
			var pr: Dictionary = _interact_prompt(n)
			hud.set_interact(str(pr["verb"]), str(pr["kind"]), str(pr["dest"]))
	highlight.visible = player.zone == "farm" and not chat.visible
	if highlight.visible:
		var cell: Vector2i = player.target_cell()
		highlight.set_target(cell, _can_use(cell))
	if InputRouter.action_held:
		_repeat_t -= delta
		if _repeat_t <= 0.0:
			_repeat_t = REPEAT_SEC
			_use_tool(true)
	_visit_t -= delta
	if _visit_t <= 0.0:
		_visit_t = 0.4
		_check_markers_proximity()
	_story_t -= delta
	if _story_t <= 0.0:
		_story_t = 1.2
		_check_story_triggers()
	_gossip_tick(delta)


func _check_markers_proximity() -> void:
	if player.zone == "woods" and WorldState.markers.has("moss_shrine"):
		var ms: Dictionary = WorldState.markers["moss_shrine"]
		var near_shrine: bool = player.global_position.distance_to(ms["pos"]) <= 42.0
		if hud.sit_btn != null:
			hud.sit_btn.visible = near_shrine and QuestManager.is_active("SQ09") and QuestManager.window_matches("dusk")
			if not near_shrine or player.velocity.length() > 1.0:
				_sit_active = false
				hud.sit_active = false
				hud.sit_btn.text = "Sit Still"
			elif _sit_active:
				var res: Dictionary = QuestManager.add_sit_progress(0.4)
				if bool(res.get("done", false)):
					_sit_active = false
					hud.sit_active = false
					hud.sit_btn.visible = false
					EventBus.toast.emit("Three hush-sprites drift softly above the moss!")
	elif hud.sit_btn != null:
		hud.sit_btn.visible = false
	for mname in ["lost_letter_spot", "whistling_bridge", "home_kitchen"]:
		if WorldState.markers.has(mname):
			var md: Dictionary = WorldState.markers[mname]
			if str(md["zone"]) == player.zone and player.global_position.distance_to(md["pos"]) <= 32.0:
				EventBus.visited_marker.emit(mname)
	if player.zone == "woods" and WorldState.markers.has("lantern_well"):
		var lw: Dictionary = WorldState.markers["lantern_well"]
		if player.global_position.distance_to(lw["pos"]) <= 40.0:
			_check_lantern_well(false)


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
			if a.zone != ZoneManager.current_zone or a.zone != b.zone or a.has_task or b.has_task or a.sleeping or b.sleeping:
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
	for p in [debug_panel, credits, settings_panel, help_board, shop, bag, goals_panel, journal, ambient_dialog, message]:
		var mp: TVModalPanel = p
		if mp.visible:
			mp.close()
			return
	if cutscene.visible:
		cutscene.close()
		return
	if chat.visible:
		chat.close()
		return
	if summary.visible:
		summary.close()
		return
	if _in_game:
		settings_panel.open()
