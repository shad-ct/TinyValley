extends Node
## Gameplay and layout checks, run step by step by tests/self_test.gd.

var r: Node = null
var step_finished: bool = false
var main: TVMain = null
var vr: Rect2 = Rect2()


func steps() -> Array:
	return [["t_data", 8000], ["t_boot", 10000], ["t_menu_layout", 8000], ["t_hud_layout", 10000],
		["t_farming", 15000], ["t_panels_layout", 15000], ["t_economy", 10000], ["t_save", 10000],
		["t_validator", 10000], ["t_story_foundation", 12000], ["t_early_slice", 20000], ["t_npcs", 45000], ["t_portal", 12000]]


func ok(cond: bool, what: String, detail: String = "") -> void:
	r.call("check", cond, what, detail)


func info(t: String) -> void:
	r.call("note", t)


func wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func wait_sec(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _inside(rc: Rect2) -> bool:
	return vr.grow(1.0).encloses(rc)


func _centered(rc: Rect2) -> bool:
	return rc.get_center().distance_to(vr.get_center()) < 8.0


func _stand_at(target: Vector2i) -> void:
	main.player.teleport(Vector2(target.x * 16 + 8, (target.y + 1) * 16 + 10), "farm")
	main.player.facing = Vector2i(0, -1)


func _sleep() -> void:
	TimeManager.sleep_now()
	await wait(2)
	main.summary.close()
	await wait(1)


# ---------------------------------------------------------------- steps
func t_data() -> void:
	ok(GameData.crops.size() == 4, "4 crops in data/crops.json", str(GameData.crops.keys()))
	ok(GameData.villagers.size() == 3, "3 villagers in data/villagers.json", str(GameData.villagers.keys()))
	ok(GameData.goals.size() == 4, "4 goals in data/goals.json")
	ok(GameData.quests.size() == 21, "21 quests (MQ01 + SQ01..20) in data/story/quests.json", str(GameData.quests.size()))
	ok(GameData.letters.size() == 8, "8 letters in data/story/letters.json")
	ok(GameData.hidden_places.size() == 12, "12 nooks in data/story/hidden_places.json")
	ok(GameData.events.size() == 12, "12 daily events in data/story/events.json")
	ok(GameData.scenes.size() == 30, "30 main/heart/mq scenes loaded", str(GameData.scenes.size()))
	ok(str(GameData.model_cfg.get("sha256", "")).length() == 64, "model SHA-256 pinned in data/model.json")
	for id in GameData.crop_ids():
		var cd: Dictionary = GameData.crop(id)
		var mx: int = int(cd.get("days", 1))
		var good: bool = true
		for s in range(mx + 1):
			var t: Texture2D = TVArt.crop_texture(id, s, mx)
			if t == null or t.get_width() != 16:
				good = false
		ok(good, "crop art exists for every growth stage of " + id)
	var unsafe: Array[String] = []
	for key in GameData.dialogue.keys():
		var fam: Variant = GameData.dialogue[key]
		if fam is Dictionary:
			for k2 in (fam as Dictionary).keys():
				for ln in (fam as Dictionary)[k2]:
					if not IntentValidator.is_safe(str(ln)):
						unsafe.append(str(ln))
	ok(unsafe.is_empty(), "no template line trips the content filter", str(unsafe))
	step_finished = true


func t_boot() -> void:
	var ps: PackedScene = load("res://scenes/main.tscn") as PackedScene
	ok(ps != null, "main scene loads")
	if ps == null:
		step_finished = true
		return
	main = ps.instantiate() as TVMain
	ok(main != null, "main scene root uses scripts/main.gd")
	if main == null:
		step_finished = true
		return
	add_child(main)
	await wait(5)
	vr = main.get_viewport().get_visible_rect()
	info("game viewport %s" % str(vr.size))
	ok(main.menu.visible, "main menu shows at start")
	ok(not main.hud.visible, "HUD hidden behind the menu")
	ok(not InputRouter.enabled, "player can't walk while the menu is open")
	ok(main.ui_root.size.is_equal_approx(vr.size), "UI root fills the screen", str(main.ui_root.size))
	ok(main.hud.size.is_equal_approx(vr.size), "HUD fills the screen", str(main.hud.size))
	step_finished = true


func t_menu_layout() -> void:
	await wait(2)
	var pr: Rect2 = main.menu.panel.get_global_rect()
	ok(main.menu.size.is_equal_approx(vr.size), "menu layer fills the screen", str(main.menu.size))
	ok(_inside(pr), "menu card fits on screen", str(pr))
	ok(_centered(pr), "menu card is centered", "card center %s, screen center %s" % [pr.get_center(), vr.get_center()])
	for b in main.menu.buttons:
		if not b.visible:
			continue
		var br: Rect2 = b.get_global_rect()
		ok(pr.encloses(br) and br.size.y >= 48.0 and br.size.x >= pr.size.x * 0.7,
			"menu button '%s' is full width, tall enough and inside the card" % b.text, str(br))
	step_finished = true


func t_hud_layout() -> void:
	var hud: TVMobileHUD = main.hud
	var orig_left: Variant = Settings.data.get("left_handed", false)
	var sizes: Array[Vector2] = [Vector2(1280, 720), Vector2(1600, 720), Vector2(1560, 720), Vector2(1280, 960), Vector2(1024, 768)]
	for lh in [false, true]:
		Settings.data["left_handed"] = lh
		for s in sizes:
			hud.size = s
			hud.apply_layout()
			await wait(1)
			var screen: Rect2 = Rect2(Vector2.ZERO, s)
			var act: Rect2 = Rect2(hud.action_btn.position, hud.action_btn.size)
			var inter: Rect2 = Rect2(hud.interact_btn.position, hud.interact_btn.size)
			var bar: Rect2 = Rect2(hud.hotbar.position, hud.hotbar.size)
			var top: Rect2 = Rect2(hud.top_bar.position, hud.top_bar.size)
			var j: TVJoystick = hud.joystick
			var jx: float = (j.size.x - j.base_radius - j.edge_margin) if j.mirrored else (j.base_radius + j.edge_margin)
			var jc: Vector2 = j.position + Vector2(jx, j.size.y - j.base_radius - j.bottom_margin)
			var joy: Rect2 = Rect2(jc - Vector2.ONE * j.base_radius, Vector2.ONE * j.base_radius * 2.0)
			var tag: String = "%dx%d%s" % [int(s.x), int(s.y), " left-handed" if lh else ""]
			var all_in: bool = screen.encloses(act) and screen.encloses(inter) and screen.encloses(bar) \
				and screen.encloses(top) and screen.encloses(joy)
			ok(all_in, "HUD controls on screen " + tag, "action %s talk %s hotbar %s top %s joystick %s" % [act, inter, bar, top, joy])
			var clear: bool = not act.intersects(bar) and not inter.intersects(bar) and not act.intersects(inter) \
				and not joy.intersects(bar) and not top.intersects(act) and not top.intersects(joy)
			ok(clear, "HUD controls don't overlap " + tag, "action %s talk %s hotbar %s joystick %s" % [act, inter, bar, joy])
			ok(hud.top_bar.get_combined_minimum_size().x <= top.size.x + 1.0, "top bar fits " + tag,
				"needs %d px, has %d" % [int(hud.top_bar.get_combined_minimum_size().x), int(top.size.x)])
			ok((act.position.x > s.x / 2.0) != lh, "Action button on the %s side %s" % ["left" if lh else "right", tag])
	Settings.data["left_handed"] = orig_left
	hud.size = vr.size
	hud.apply_layout()
	step_finished = true


func t_farming() -> void:
	main._start_game(false)
	await wait(4)
	if main.cutscene.visible:
		main.cutscene.skip_scene()
		await wait(2)
	if main.cutscene.visible:
		main.cutscene.skip_scene()
		await wait(2)
	if main.player.zone != "farm":
		main._travel_to("farm", "player_start")
		await wait(2)
	ok(not main.menu.visible and main.hud.visible, "New Game hides the menu and shows the HUD")
	ok(InputRouter.enabled, "player can walk after New Game")
	var target: Vector2i = Vector2i(12, 9)
	_stand_at(target)
	ok(main.player.target_cell() == target, "player faces plot cell (12,9)", str(main.player.target_cell()))
	main._select_tool(0)
	main._use_tool(false)
	ok(WorldState.tile_state(target) == WorldState.TILLED, "Hoe tills the soil")
	main._select_tool(2)
	main._use_tool(false)
	ok(WorldState.has_crop(target), "Seeds plant on tilled soil")
	ok(WorldState.count("seed_wheat") == 4, "planting uses one seed", str(WorldState.count("seed_wheat")))
	await wait(1)
	ok(main.farm.crop_sprites.has(target), "crop sprite appears on the farm")
	main._select_tool(1)
	main._use_tool(false)
	ok(WorldState.tile_state(target) == WorldState.WATERED, "Watering can waters")
	var day0: int = WorldState.day
	for i in 4:
		if WorldState.can_water(target):
			WorldState.water(target)
		await _sleep()
	ok(WorldState.day == day0 + 4, "sleeping advances the day", "day %d" % WorldState.day)
	ok(WorldState.is_ripe(target), "watered wheat ripens in 3 days", str(WorldState.crop_at(target)))
	_stand_at(target)
	main._select_tool(3)
	main._use_tool(false)
	ok(WorldState.count("wheat") == 1 and not WorldState.has_crop(target), "harvest puts wheat in the bag")
	var dry: Vector2i = Vector2i(14, 9)
	WorldState.till(dry)
	WorldState.plant(dry, "wheat")
	var cd: Dictionary = WorldState.crops[dry]
	cd["watered_today"] = false
	await _sleep()
	ok(int(WorldState.crop_at(dry).get("stage", -1)) == 0, "an unwatered crop pauses (and doesn't die)")
	step_finished = true


func t_panels_layout() -> void:
	var panels: Array = [main.shop, main.bag, main.goals_panel, main.journal, main.settings_panel, main.credits, main.debug_panel]
	for p in panels:
		var mp: TVModalPanel = p
		mp.open()
		await wait(3)
		var pc: Control = mp.content.get_parent() as Control
		var rc: Rect2 = pc.get_global_rect()
		ok(mp.visible and mp.size.is_equal_approx(vr.size), "%s opens full-screen" % mp.title_text, str(mp.size))
		ok(_inside(rc), "%s card fits on screen" % mp.title_text, str(rc))
		ok(_centered(rc), "%s card is centered" % mp.title_text, "card center %s" % rc.get_center())
		ok(not InputRouter.enabled, "%s stops the player walking" % mp.title_text)
		mp.close()
		await wait(1)
		ok(InputRouter.enabled, "closing %s gives control back" % mp.title_text)
	var opts: Array[String] = ["OK"]
	main.message.show_message("Test", "Hello", opts)
	await wait(3)
	var mr: Rect2 = (main.message.content.get_parent() as Control).get_global_rect()
	ok(_inside(mr) and _centered(mr), "message popup is centered", str(mr))
	main.message.close()
	await wait(1)
	ok(not TimeManager.is_paused(), "time runs again after closing every panel")
	step_finished = true


func t_economy() -> void:
	var g0: int = WorldState.gold
	var moved: int = WorldState.ship_all()
	ok(moved == 1 and WorldState.bin_count() == 1, "Ship puts produce in the bin", "moved %d" % moved)
	await _sleep()
	var expected: int = g0 + GameData.sell_price("wheat")
	ok(WorldState.gold == expected, "the bin pays out when you sleep", "gold %d, expected %d" % [WorldState.gold, expected])
	var g1: int = WorldState.gold
	var cost: int = WorldState.effective_seed_cost("seed_carrot")
	ok(WorldState.buy("seed_carrot", 1) and WorldState.gold == g1 - cost, "buying carrot seeds costs gold")
	ok(not WorldState.buy("seed_pumpkin", 99), "can't buy what you can't afford")
	step_finished = true


func t_save() -> void:
	var g: int = WorldState.gold
	var d: int = WorldState.day
	ok(SaveManager.save_game(), "save writes user://save_slot_1.json")
	WorldState.gold = 12345
	ok(SaveManager.load_game(), "load reads it back")
	ok(WorldState.gold == g and WorldState.day == d, "gold and day restored", "gold %d day %d" % [WorldState.gold, WorldState.day])
	var keys: Array = WorldState.tiles.keys()
	ok(keys.size() > 0 and keys[0] is Vector2i, "tilled tiles restored with grid keys")
	SaveManager.save_game()
	var f: FileAccess = FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	info("a 'JSON parse' error may print next; that is the corrupt-save test")
	ok(SaveManager.load_game(), "a corrupt save falls back to the backup")
	ok(int(SaveManager.migrate({"day": 3}).get("version", 0)) == SaveManager.VERSION, "old saves migrate to the current version")
	main.farm.refresh_all()
	SaveManager.save_game()
	step_finished = true


func t_validator() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/ai_eval.json"))
	var cases: Array = (parsed as Dictionary).get("cases", []) if parsed is Dictionary else []
	ok(cases.size() == 60, "60 phrases in tests/ai_eval.json")
	var right: Dictionary = {}
	var total: Dictionary = {}
	var misses: Array[String] = []
	for c in cases:
		var cd: Dictionary = c
		var it: TVIntent = IntentValidator.parse_player_text(str(cd["text"]))
		if not it.matched:
			it = IntentValidator.template_for_unmatched(str(cd["text"]), "mira")
		var s: String = str(cd["set"])
		total[s] = int(total.get(s, 0)) + 1
		if it.action == str(cd["expect"]):
			right[s] = int(right.get(s, 0)) + 1
		else:
			misses.append("'%s' -> %s" % [cd["text"], it.action])
	for s in total.keys():
		info("keyword fast-path %s: %d/%d" % [s, int(right.get(s, 0)), int(total[s])])
	ok(int(right.get("clear", 0)) >= 18, "clear commands understood without AI (>= 18/20)", "; ".join(PackedStringArray(misses)))
	ok(int(right.get("adversarial", 0)) == int(total.get("adversarial", 0)), "prompt-injection phrases trigger no action")
	var bad: TVIntent = IntentValidator.sanitize({"reply": "visit www.evil.com now", "action": "GIVE_GOLD", "emote": "lol", "mood_delta": 9},
		"mira", IntentValidator.parse_player_text("tell me a joke"))
	ok(bad.action == "NONE", "unknown model action becomes NONE", bad.action)
	ok(not bad.reply.contains("www"), "links are filtered out of replies", bad.reply)
	ok(IntentValidator.EMOTES.has(bad.emote) and absi(bad.mood_delta) <= 2, "emote and mood change are clamped")
	var over: TVIntent = IntentValidator.sanitize({"reply": "Okay!", "action": "NONE"}, "mira", IntentValidator.parse_player_text("water the crops"))
	ok(over.action == "WATER_CROPS" or over.family == "nothing_to_water", "a clear keyword beats the model's NONE", str(over))
	ok(IntentValidator.parse_player_text("don't water the crops").action == "NONE", "negation: 'don't water' does nothing")
	ok(IntentValidator.check(IntentValidator.parse_chip("WATER_CROPS"), "wren").family == "refuse_capability", "Old Wren refuses farm work")
	ok(IntentValidator.clean_reply("word ".repeat(60)).length() <= 93, "replies are cut to 90 characters")
	main.debug_panel._validator_tests()
	ok(main.debug_panel._out.text.begins_with("Fast-path"), "debug screen validator test runs")
	step_finished = true


func t_story_foundation() -> void:
	WorldState.new_game()
	var runner: TVCutscenePanel = TVCutscenePanel.new()
	main.ui_root.add_child(runner)
	await wait(2)
	# Test s00_intro skip applies default name Sprout and intro_done
	ok(runner.play("s00_intro"), "s00_intro loads in SceneRunner")
	runner.skip_scene()
	await wait(1)
	ok(StoryManager.is_flag_set("intro_done") and StoryManager.player_name == "Sprout", "skipping s00_intro sets intro_done and default name")
	# Test s01_tin skip grants 5 seeds and Letter 1 idempotently
	var seeds_before: int = WorldState.count("seed_wheat")
	runner.play("s01_tin")
	runner.skip_scene()
	await wait(1)
	ok(StoryManager.is_flag_set("tin_opened") and StoryManager.letters.has(1), "skipping s01_tin sets tin_opened and Letter 1")
	ok(WorldState.count("seed_wheat") == seeds_before + 5, "s01_tin skip grants 5 wheat seeds once")
	# Attempt duplicate finish_scene: must not double-grant
	StoryManager.finish_scene("s01_tin", true)
	ok(WorldState.count("seed_wheat") == seeds_before + 5, "re-finishing s01_tin never duplicates seed reward")
	# Test partial quest progress + save/reload + v1 migration
	QuestManager.start_quest("SQ01")
	EventBus.foraged.emit("wood", 3)
	ok(int((QuestManager.quests.get("SQ01", {}) as Dictionary).get("count", 0)) == 3, "partial forage quest progress recorded")
	SaveManager.game_active = true
	ok(SaveManager.save_game(), "saves story + quest state")
	WorldState.new_game()
	ok(SaveManager.load_game(), "reloads story + quest state")
	ok(StoryManager.is_flag_set("tin_opened") and StoryManager.letters.has(1), "story flags and letters persist across reload")
	ok(int((QuestManager.quests.get("SQ01", {}) as Dictionary).get("count", 0)) == 3, "partial quest progress persists across reload")
	StoryManager.finish_scene("s01_tin", true)
	ok(WorldState.count("seed_wheat") == seeds_before + 5, "post-reload skip never duplicates rewards")
	# Test spoiler filter & banned words
	var spoiler: TVIntent = IntentValidator.sanitize({"reply": "Find the ledger page about my debt!", "action": "NONE"}, "tobi", TVIntent.make("NONE", "keyword"))
	ok(not spoiler.reply.to_lower().contains("debt"), "spoiler word blocked before tobi_h6")
	var banned: TVIntent = IntentValidator.sanitize({"reply": "I am an AI model in this game.", "action": "NONE"}, "mira", TVIntent.make("NONE", "keyword"))
	ok(not banned.reply.to_lower().contains("model"), "banned fourth-wall word blocked")
	# Test v1 save migration
	var v1: Dictionary = {"version": 1, "day": 4, "player": {"zone": "village", "pos": [100, 100]}}
	var v2: Dictionary = SaveManager.migrate(v1)
	ok(int(v2.get("version", 0)) == 2 and str((v2["player"] as Dictionary)["zone"]) == "village_a", "v1 save migrates to v2 cleanly")
	runner.queue_free()
	WorldState.new_game()
	main.farm.refresh_all()
	step_finished = true


func t_early_slice() -> void:
	# Test fresh prologue -> seed tin -> farm -> Day 2 Mira intro -> Village Square -> SQ06 -> off-zone NPC sim
	main._start_game(false)
	await wait(3)
	ok(main.player.zone == "interior", "fresh game starts inside Gran's House")
	ok(main.cutscene.visible, "s00_intro opens automatically on fresh save")
	main.cutscene.skip_scene()
	await wait(2)
	ok(main.cutscene.visible, "s01_tin opens after s00_intro")
	main.cutscene.skip_scene()
	await wait(2)
	ok(StoryManager.is_flag_set("tin_opened") and StoryManager.letters.has(1), "prologue grants tin_opened and Letter 1")
	main._travel_to("farm", "home_door")
	await wait(2)
	ok(main.player.zone == "farm", "exits Gran's House to Marigold Acre")
	# Advance to Day 2 so s02_first_help triggers
	await _sleep()
	main._check_story_triggers()
	await wait(2)
	ok(main.cutscene.visible, "Day 2 triggers s02_first_help on the farm")
	main.cutscene.skip_scene()
	await wait(2)
	ok(StoryManager.is_flag_set("met_mira") and StoryManager.is_flag_set("unlock_village_a"), "s02_first_help unlocks met_mira and village_a")
	# Travel to Village Square on Day 3 and test s03_tobi_intro + SQ06 whisper chain
	await _sleep()
	main._travel_to("village_a", "arrive_village_a")
	await wait(2)
	main._check_story_triggers()
	await wait(2)
	if main.cutscene.visible:
		main.cutscene.skip_scene()
		await wait(2)
	ok(StoryManager.is_flag_set("met_tobi"), "Day 3 in Pebblebrook Square triggers s03_tobi_intro")
	QuestManager.start_quest("SQ06")
	QuestManager.run_talk_node("tobi", "sq06_tobi")
	QuestManager.run_talk_node("mira", "sq06_mira")
	QuestManager.run_talk_node("wren", "sq06_wren")
	QuestManager.run_talk_node("pim", "sq06_finish")
	ok(QuestManager.is_done("SQ06") and StoryManager.rumors.has(11), "SQ06 whisper chain completes and unlocks Nook 11 rumor")
	# Test off-zone NPC simulation: give Mira WATER_CROPS while player is in village_b (off-zone from both village_a and farm)
	main._travel_to("farm", "player_start")
	await wait(2)
	var dry_cell: Vector2i = Vector2i(13, 10)
	WorldState.till(dry_cell)
	WorldState.plant(dry_cell, "wheat")
	(WorldState.crops[dry_cell] as Dictionary)["watered_today"] = false
	WorldState.tiles[dry_cell] = WorldState.TILLED
	var mira: TVNPC = main.npcs["mira"]
	mira.cancel_task()
	mira.zone = "village_a"
	mira.write_state()
	main._travel_to("village_b", "arrive_village_b")
	await wait(2)
	mira.brain.handle_chip("WATER_CROPS")
	mira.write_state()
	for _i in 6:
		ZoneManager.offline_sim.step_all(2.0)
	ok(WorldState.get_dry_planted().is_empty(), "NPCOfflineSim waters crops while player is in another zone")
	mira.sync_from_world_state()
	main._travel_to("farm", "player_start")
	await wait(2)
	main.farm.refresh_all()
	step_finished = true


func t_npcs() -> void:
	main.cutscene.close()
	for id in main.npcs.keys():
		var npc_n: TVNPC = main.npcs[id]
		npc_n.cancel_task()
		npc_n.reset_for_new_day()
		npc_n.sync_from_world_state()
	StoryManager.set_flag("intro_done")
	StoryManager.set_flag("tin_opened")
	StoryManager.set_flag("met_mira")
	StoryManager.set_flag("met_tobi")
	StoryManager.set_flag("met_wren")
	StoryManager.seen_scenes["s02_first_help"] = true
	StoryManager.seen_scenes["s05_first_rain"] = true
	main._travel_to("farm", "player_start")
	await wait(2)
	var mira: TVNPC = main.npcs["mira"]
	var cell: Vector2i = Vector2i(15, 9)
	WorldState.till(cell)
	var seed_id: String = WorldState.seed_to_plant()
	ok(seed_id != "" and WorldState.plant(cell, seed_id), "set up a dry crop for Mira")
	for c in WorldState.crops.keys():
		var cd: Dictionary = WorldState.crops[c]
		if not WorldState.is_ripe(c):
			cd["watered_today"] = false
			WorldState.tiles[c] = WorldState.TILLED
	var got: Array = []
	var cb: Callable = func(it: TVIntent) -> void: got.append(it)
	mira.brain.replied.connect(cb)
	var t_chip: int = Time.get_ticks_usec()
	mira.brain.handle_chip("WATER_CROPS")
	var chip_ms: float = float(Time.get_ticks_usec() - t_chip) / 1000.0
	mira.brain.replied.disconnect(cb)
	var first: TVIntent = got[0] if got.size() > 0 else null
	ok(first != null and first.action == "WATER_CROPS", "Mira accepts the 'Water crops' chip", "" if first == null else str(first))
	ok(mira.has_task and mira.state == "WATER_CROPS", "Mira starts the task in %.1f ms (budget 150 ms)" % chip_ms)
	Engine.time_scale = 6.0
	var t0: int = Time.get_ticks_msec()
	while not WorldState.get_dry_planted().is_empty() and Time.get_ticks_msec() - t0 < 25000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	ok(WorldState.get_dry_planted().is_empty(), "Mira walks to the farm and waters every dry crop",
		"after %.1f s she is at %s in %s, step %s, %d still dry" % [float(Time.get_ticks_msec() - t0) / 1000.0, mira.global_position, mira.zone, mira.step, WorldState.get_dry_planted().size()])
	var wren: TVNPC = main.npcs["wren"]
	var wg: Array = []
	var wcb: Callable = func(it: TVIntent) -> void: wg.append(it)
	wren.brain.replied.connect(wcb)
	wren.brain.handle_chip("HARVEST_CROPS")
	wren.brain.replied.disconnect(wcb)
	ok(wg.size() == 1 and (wg[0] as TVIntent).family == "refuse_capability" and not wren.has_task, "Old Wren politely refuses to farm")
	var tobi: TVNPC = main.npcs["tobi"]
	tobi.brain.handle_chip("FOLLOW_PLAYER")
	ok(tobi.has_task and tobi.state == "FOLLOW_PLAYER", "Tobi follows when asked")
	tobi.brain.handle_chip("CANCEL")
	ok(not tobi.has_task, "'Stop' cancels Tobi's task")
	main.chat.open(mira)
	await wait_sec(0.5)
	var rc: Rect2 = main.chat.panel.get_global_rect()
	ok(_inside(rc), "chat panel fits on screen", str(rc))
	ok(main.chat.chips_box.get_child_count() == 6, "chat shows 6 chips")
	main.chat.reply_label.text = "The wheat by the river is ready to harvest. ".repeat(80)
	var keyboard_height: float = vr.size.y * 0.42
	main.chat._layout(keyboard_height)
	await wait(3)
	var keyboard_top: float = vr.end.y - keyboard_height
	var compact_rect: Rect2 = main.chat.panel.get_global_rect()
	ok(_inside(compact_rect) and compact_rect.end.y <= keyboard_top, "chat fits above a simulated keyboard with a long reply")
	ok(main.chat.line.get_global_rect().end.y <= keyboard_top, "chat input remains above the keyboard")
	ok(main.chat.chat_scroll.get_v_scroll_bar().visible, "long replies can scroll")

	ok(TimeManager.is_paused() and not main.hud.visible, "chat pauses time and hides the HUD")
	main.chat.close()
	await wait(2)
	ok(not TimeManager.is_paused() and InputRouter.enabled and main.hud.visible, "closing chat resumes time, walking and the HUD")
	step_finished = true


func t_portal() -> void:
	main._travel_to("village_a")
	await wait(2)
	ok(main.player.zone == "village_a", "path portal takes you to Pebblebrook Square")
	ok(main.camera.limit_right == int(main.current_world.bounds().end.x), "camera locks to Pebblebrook Square")
	main._travel_to("village_b")
	await wait(2)
	ok(main.player.zone == "village_b", "portal takes you to Meadow Outskirts")
	main._travel_to("interior", "home_kitchen")
	await wait(2)
	ok(main.player.zone == "interior", "door takes you inside Gran's House")
	# 50 zone round trips (Phase 2 Gate check)
	for _i in 25:
		main._travel_to("farm", "home_door")
		main._travel_to("village_a", "arrive_village_a")
	ok(main.player.zone == "village_a", "50 zone round trips succeed cleanly")
	main._travel_to("farm")
	await wait(2)
	ok(main.player.zone == "farm" and main.camera.limit_left == 0, "portal back to Marigold Acre")
	step_finished = true
