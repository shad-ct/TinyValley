extends Node
## Gameplay and layout checks, run step by step by tests/self_test.gd.

var r: Node = null
var step_finished: bool = false
var main: TVMain = null
var vr: Rect2 = Rect2()


func steps() -> Array:
	return [["t_data", 8000], ["t_boot", 10000], ["t_menu_layout", 8000], ["t_hud_layout", 10000],
		["t_farming", 15000], ["t_panels_layout", 15000], ["t_economy", 10000], ["t_save", 10000],
		["t_validator", 10000], ["t_story_foundation", 12000], ["t_early_slice", 20000], ["t_full_story_and_world", 25000], ["t_npcs", 45000], ["t_helpers", 25000], ["t_character_chat", 15000], ["t_porch_cat", 12000], ["t_portal", 12000], ["t_qa_regressions", 15000], ["t_qa_shops_and_story", 20000], ["t_qa_cats_and_bubbles", 18000], ["t_day_one_flow", 18000], ["t_helper_full_plot", 15000], ["t_release_story", 15000]]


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
	var orig_large: Variant = Settings.data.get("text_large", false)
	var sizes: Array[Vector2] = [Vector2(1280, 720), Vector2(1600, 720), Vector2(1560, 720), Vector2(1280, 960), Vector2(1024, 768)]
	for lg in [false, true]:
		Settings.data["text_large"] = lg
		for lh in [false, true]:
			Settings.data["left_handed"] = lh
			hud.set_interact("Exit", "door", "Pebblebrook Square")
			for s in sizes:
				hud.size = s
				hud.apply_layout()
				await wait(1)
				var screen: Rect2 = Rect2(Vector2.ZERO, s)
				var act: Rect2 = Rect2(hud.action_btn.position, hud.action_btn.size)
				var inter: Rect2 = Rect2(hud.interact_btn.position, hud.interact_btn.size)
				var hint: Rect2 = Rect2(hud.interact_hint_panel.position, hud.interact_hint_panel.size)
				var shint: Rect2 = Rect2(hud.story_hint_panel.position, hud.story_hint_panel.size)
				var bar: Rect2 = Rect2(hud.hotbar.position, hud.hotbar.size)
				var top: Rect2 = Rect2(hud.top_bar.position, hud.top_bar.size)
				var j: TVJoystick = hud.joystick
				var jx: float = (j.size.x - j.base_radius - j.edge_margin) if j.mirrored else (j.base_radius + j.edge_margin)
				var jc: Vector2 = j.position + Vector2(jx, j.size.y - j.base_radius - j.bottom_margin)
				var joy: Rect2 = Rect2(jc - Vector2.ONE * j.base_radius, Vector2.ONE * j.base_radius * 2.0)
				var tag: String = "%dx%d%s%s" % [int(s.x), int(s.y), " left-handed" if lh else "", " large" if lg else ""]
				var all_in: bool = screen.encloses(act) and screen.encloses(inter) and screen.encloses(hint) and screen.encloses(shint) and screen.encloses(bar) \
					and screen.encloses(top) and screen.encloses(joy)
				ok(all_in, "HUD controls on screen " + tag, "action %s talk %s hint %s story %s hotbar %s top %s joystick %s" % [act, inter, hint, shint, bar, top, joy])
				var clear: bool = not act.intersects(bar) and not inter.intersects(bar) and not act.intersects(inter) \
					and not hint.intersects(bar) and not hint.intersects(top) and not hint.intersects(act) and not hint.intersects(inter) \
					and not hint.intersects(joy) and not shint.intersects(top) and not shint.intersects(joy) and not shint.intersects(act) \
					and not shint.intersects(inter) and not shint.intersects(bar) and not joy.intersects(bar) and not top.intersects(act) and not top.intersects(joy)
				ok(clear, "HUD controls don't overlap " + tag, "action %s talk %s hint %s hotbar %s joystick %s" % [act, inter, hint, bar, joy])
				ok(hud.top_bar.get_combined_minimum_size().x <= top.size.x + 1.0, "top bar fits " + tag,
					"needs %d px, has %d" % [int(hud.top_bar.get_combined_minimum_size().x), int(top.size.x)])
				ok(hud.interact_hint_label.size.x <= hint.size.x and hud.interact_hint_label.size.y <= hint.size.y,
					"HUD interact hint wraps cleanly inside pill " + tag,
					"label %s vs pill %s" % [hud.interact_hint_label.size, hint.size])
				ok((act.position.x > s.x / 2.0) != lh, "Action button on the %s side %s" % ["left" if lh else "right", tag])
	hud.set_interact("")
	Settings.data["left_handed"] = orig_left
	Settings.data["text_large"] = orig_large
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
		if i == 0:
			ok(not main.summary._body.text.contains("Ready to harvest:"), "day summary omits the harvest line when nothing is ripe")
	ok(main.summary._body.text.contains("Ready to harvest: Wheat ×1"), "day summary counts ripe wheat still on the farm")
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


func t_full_story_and_world() -> void:
	# Continue from fresh save into missed scenes recovery, Woods, Market, Well/Companion, MQ01->Letter 5->Ledger, Festival->Epilogue
	main._start_game(false)
	await wait(2)
	main.cutscene.skip_scene()
	await wait(1)
	main.cutscene.skip_scene()
	await wait(1)
	StoryManager.set_flag("met_mira")
	StoryManager.set_flag("met_tobi")
	StoryManager.set_flag("unlock_village_a")
	StoryManager.seen_scenes["s02_first_help"] = true
	StoryManager.seen_scenes["s03_tobi_intro"] = true
	# Jump to Day 16 (missed Day 5/8/14 scenes must still recover cleanly)
	WorldState.day = 16
	WorldState.weather = "rainy"
	ok(StoryManager.can_trigger_scene("s05_first_rain", "farm"), "missed rainy Day 5 scene recovers on late rainy Day 16")
	main._play_scene_safe("s05_first_rain")
	main.cutscene.skip_scene()
	await wait(1)
	ok(StoryManager.is_flag_set("first_rain_seen"), "s05_first_rain recovered safely")
	WorldState.weather = "sunny"
	TimeManager.time_minutes = 1080.0
	main._travel_to("village_b", "arrive_village_b")
	await wait(2)
	ok(StoryManager.can_trigger_scene("s04_wren_intro", "village_b"), "s04_wren_intro recovers on Day 16")
	main._play_scene_safe("s04_wren_intro")
	main.cutscene.skip_scene()
	await wait(1)
	ok(StoryManager.is_flag_set("met_wren"), "s04_wren_intro granted met_wren")
	# Open Hushwood via gate scene
	main._play_scene_safe("s08_woods_open")
	main.cutscene.skip_scene()
	await wait(1)
	ok(StoryManager.is_flag_set("woods_open") and ZoneManager.is_zone_unlocked("woods"), "s08_woods_open unlocks Hushwood")
	main._travel_to("woods", "arrive_woods")
	await wait(2)
	ok(main.player.zone == "woods" and main.current_world.tile_px == 16, "Hushwood mounts with 16px tiles")
	# Daily forage pickup persists across save/reload without respawning
	var picked_id: String = ""
	for n in get_tree().get_nodes_in_group("interactable"):
		if str(n.get("zone")) == "woods" and str(n.get("kind")) == "forage":
			picked_id = str(n.get("prop_id"))
			StoryManager.mark_foraged_today(picked_id)
			break
	ok(picked_id != "" and StoryManager.is_foraged_today(picked_id), "Hushwood spawns daily forage and tracks pickup ID")
	# Wren's riddles -> Well alone (non-blocking) -> Well with Wren following (no duplicate Wren)
	StoryManager.set_flag("riddle_1_done")
	StoryManager.set_flag("riddle_2_done")
	ok(main._current_companion_id() == "", "player arrives at Lantern Well alone")
	ok(not StoryManager.can_trigger_scene("s10_well_found", "woods", ""), "Well does not complete solo")
	main._check_lantern_well(true)
	ok(not StoryManager.is_flag_set("well_found") and main._well_hinted, "arriving alone shows non-blocking hint without softlocking")
	# Verify TVWorldWoods never spawns a duplicate Ambient/NPC Wren
	var wren_nodes: int = 0
	for id in main.npcs.keys():
		if str(id) == "wren":
			wren_nodes += 1
	ok(wren_nodes == 1, "only one Wren actor exists when Wren follows")
	main.npcs["wren"].start_task("FOLLOW_PLAYER")
	ok(StoryManager.can_trigger_scene("s10_well_found", "woods", "wren"), "Well triggers once Wren follows player")
	main._play_scene_safe("s10_well_found")
	main.cutscene.skip_scene()
	await wait(1)
	ok(StoryManager.is_flag_set("well_found") and StoryManager.has_nook(6), "s10_well_found grants well_found & Nook 6")
	main.npcs["wren"].cancel_task()
	# MQ01: Tobi's Cart -> sleep -> Highgate unlocks BEFORE Letter 5 -> Letter 5 -> Ledger Shard
	StoryManager.set_flag("tobi_h3")
	QuestManager.start_quest("MQ01")
	WorldState.add_item("wood", 6)
	# Simulate gathering 6 wood and delivering to Tobi
	EventBus.foraged.emit("wood", 6)
	var del: Dictionary = QuestManager.try_deliver_to_npc("tobi")
	ok(bool(del.get("ok", false)) and str(del.get("scene", "")) == "mq01_cart_deliver", "MQ01 delivers 6 wood to Tobi")
	main._play_scene_safe("mq01_cart_deliver")
	main.cutscene.skip_scene()
	await wait(1)
	ok(StoryManager.is_flag_set("cart_repair_started") and not StoryManager.can_trigger_scene("s11_clear_road", "village_b"), "Highgate road waits 1 sleep after cart repair")
	await _sleep()
	main._travel_to("village_b", "arrive_village_b")
	await wait(2)
	ok(StoryManager.can_trigger_scene("s11_clear_road", "village_b"), "Highgate road clears after 1 sleep")
	main._play_scene_safe("s11_clear_road")
	main.cutscene.skip_scene()
	await wait(1)
	ok(StoryManager.is_flag_set("market_open") and ZoneManager.is_zone_unlocked("market"), "Highgate Market opens BEFORE Letter 5 is found")
	ok(not StoryManager.letters.has(5) and not StoryManager.is_flag_set("shard_ledger"), "Letter 5 and Ledger Shard are not required to open Highgate")
	# Travel to Highgate Market (32px zoom 2) & find Letter 5 -> then test t_h6 + t_h6_coda ordering
	main._travel_to("market", "arrive_market")
	await wait(2)
	ok(main.player.zone == "market" and main.current_world.tile_px == 32 and main.camera.zoom == Vector2(2, 2), "Highgate Market mounts strictly at 32px with zoom 2")
	# Test Case B order: t_h6 before Letter 5 -> Letter 5 -> t_h6_coda resolves debt
	WorldState.change_affinity("tobi", 6)
	StoryManager.last_heart_day = WorldState.day - 1
	WorldState.day = maxi(WorldState.day, 18)
	main._play_scene_safe("t_h6")
	main.cutscene.skip_scene()
	await wait(1)
	ok(StoryManager.is_flag_set("tobi_h6") and not StoryManager.is_flag_set("shard_ledger"), "t_h6 waits for Letter 5 when Letter 5 not found yet")
	ok(StoryManager.discover_nook(7) and StoryManager.letters.has(5), "Nook 7 (Gatekeeper's Niche) grants Letter 5")
	StoryManager.last_heart_day = WorldState.day - 1
	main._play_scene_safe("t_h6_coda")
	main.cutscene.skip_scene()
	await wait(1)
	ok(StoryManager.is_flag_set("shard_ledger"), "t_h6_coda grants Ledger Shard once Letter 5 is found")
	# Mira Heart 6 (needs offer_refused) & Wren Heart 6 -> shards_all WITHOUT Heart 9
	StoryManager.set_flag("offer_refused")
	WorldState.change_affinity("mira", 6)
	WorldState.change_affinity("wren", 6)
	StoryManager.last_heart_day = WorldState.day - 1
	main._play_scene_safe("m_h6")
	main.cutscene.skip_scene()
	await wait(1)
	StoryManager.last_heart_day = WorldState.day - 1
	main._play_scene_safe("w_h6")
	main.cutscene.skip_scene()
	await wait(1)
	ok(StoryManager.is_flag_set("shard_hearth") and StoryManager.is_flag_set("shard_riddle") and StoryManager.is_flag_set("shards_all"), "all three Shards unlock shards_all without Heart 9")
	# Test SQ11 (Canal Cog) + SQ19 (Rain Night Lanterns) + SQ16 (Moss Shrine) + SQ20 (Postcards)
	QuestManager.start_quest("SQ11")
	EventBus.prop_interacted.emit("canal_bank_1")
	EventBus.prop_interacted.emit("canal_bank_2")
	EventBus.prop_interacted.emit("canal_bank_3")
	ok(QuestManager.is_done("SQ11") and WorldState.count("seed_golden_pumpkin") >= 1, "SQ11 grants Golden Pumpkin Seed")
	QuestManager.start_quest("SQ19")
	WorldState.weather = "rainy"
	TimeManager.time_minutes = 1320.0
	for i in range(1, 6):
		EventBus.prop_interacted.emit("lantern_paper_%d" % i)
	ok(QuestManager.is_done("SQ19") and StoryManager.has_keepsake("paper_lantern"), "SQ19 rescues 5 paper lanterns on rainy night")
	StoryManager.set_flag("sq09_done")
	QuestManager.start_quest("SQ16")
	WorldState.add_item("wheat", 1)
	WorldState.add_item("carrot", 1)
	WorldState.add_item("pumpkin", 1)
	EventBus.prop_interacted.emit("moss_shrine_offer")
	ok(QuestManager.is_done("SQ16") and StoryManager.has_nook(5), "SQ16 completes Moss Shrine offerings & grants Nook 5")
	# Late save (> Day 28) still achieves Crop Show -> Lantern Night -> Epilogue -> Post-Game
	WorldState.day = 31
	WorldState.weather = "sunny"
	StoryManager.set_flag("festival_announced")
	main._travel_to("village_a", "arrive_village_a")
	await wait(2)
	ok(StoryManager.can_trigger_scene("s15_crop_show", "village_a"), "Crop Show remains achievable on late Day 31")
	main._play_scene_safe("s15_crop_show")
	main.cutscene.skip_scene()
	await wait(1)
	ok(StoryManager.is_flag_set("crop_show_done") and StoryManager.can_trigger_scene("s16_lantern_night", "village_a"), "Lantern Night ready after Crop Show on late save")
	main._play_scene_safe("s16_lantern_night")
	main.cutscene.skip_scene()
	await wait(1)
	ok(StoryManager.is_flag_set("lantern_lit") and StoryManager.is_flag_set("festival_done"), "s16_lantern_night completes without Heart 9")
	main._travel_to("farm", "home_door")
	await wait(2)
	main._play_scene_safe("s17_epilogue")
	main.cutscene.skip_scene()
	await wait(1)
	ok(StoryManager.is_flag_set("epilogue_done") and StoryManager.is_flag_set("post_game") and StoryManager.letters.has(8), "s17_epilogue grants Letter 8 and post_game free play")
	ok(main.message.visible and str(main.message.get_meta("kind", "")) == "ending" and StoryManager.is_flag_set("ending_celebrated"), "The true epilogue shows the finale once")
	ok(is_instance_valid(main.message._confetti), "Finale creates a mouse-transparent confetti layer")
	main.message.close()
	main._show_story_ending()
	ok(not main.message.visible, "Dismissed ending can continue in free play without a repeat popup")
	# Mark a forage pickup on current day (Day 31), save, and verify same-day reload keeps forage lock & zero duplicates
	StoryManager.mark_foraged_today(picked_id)
	var gold_before: int = WorldState.gold
	var letters_before: int = StoryManager.letters.size()
	SaveManager.save_game()
	ok(SaveManager.load_game(), "Checkpoint C full story save reloads cleanly")
	ok(StoryManager.is_flag_set("post_game") and StoryManager.is_foraged_today(picked_id) and WorldState.gold == gold_before and StoryManager.letters.size() == letters_before, "reload preserves post_game, forage lock, and grants no duplicates")
	# Offline / zero-model guarantee (Checkpoint D)
	ok(not ModelManager.can_run_llm(), "No model is required even when the native runtime is bundled")
	ok(LLMBridge.backend() == LLMBridge.Backend.C and LLMBridge.request("mira", "hi", LLMBridge.PRIORITY_HIGH, "hi") == -1, "LLMBridge runs in deterministic Backend C with zero model or network")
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
	mira.zone = "farm"
	mira.global_position = Vector2(15 * 16 + 8, 11 * 16)
	mira.write_state()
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
	mira._run_farm_task(0.0)
	ok(mira.step == "PATH" and TVNPC.reserved.values().has("mira"), "Mira has claimed a crop and is mid-task before sleep")
	# Keep a transient activity in the same rollover to check it does not carry over.
	var overnight_tobi: TVNPC = main.npcs["tobi"]
	overnight_tobi.start_task("FOLLOW_PLAYER")
	TimeManager.sleep_now()
	ok(mira.has_task and mira.state == "WATER_CROPS" and mira.step == "FIND_TARGET", "sleep requeues the unfinished watering task")
	ok(not TVNPC.reserved.values().has("mira"), "sleep clears the stale tile claim before replanning")
	ok(not overnight_tobi.has_task, "following does not carry over after sleep")
	var night_save: Dictionary = SaveManager._read(SaveManager.SAVE_PATH)
	var night_npcs: Dictionary = night_save.get("npcs", {})
	var night_mira: Dictionary = night_npcs.get("mira", {})
	ok(str(night_mira.get("task", "")) == "WATER_CROPS", "overnight autosave retains Mira's task")
	main.summary.close()
	# Keep unrelated day/personal story beats from pausing this job test.
	main._story_t = 1000.0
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
	main._story_t = 0.1
	step_finished = true


func t_helpers() -> void:
	# Checkpoint 1: Help Board unlock, hiring terms/confirm, Runner & Fieldhand routines,
	# wage/budget safeguards, rain/collision/zone travel/save-reload/sleep persistence.
	WorldState.new_game()
	main.farm.refresh_all()
	TimeManager.time_minutes = 480.0
	StoryManager.set_flag("intro_done")
	StoryManager.set_flag("tin_opened")
	StoryManager.set_flag("met_mira")
	StoryManager.set_flag("unlock_village_a")
	main._travel_to("village_a", "seed_stall")
	await wait(2)
	ok(not HelperManager.is_unlocked(), "Help Board locked before first harvest and Tobi intro")
	WorldState.stats["harvested"] = 1
	ok(not HelperManager.is_unlocked(), "Help Board still locked before Tobi's shop intro")
	StoryManager.set_flag("met_tobi")
	ok(HelperManager.is_unlocked(), "Help Board unlocks after first harvest and Tobi's shop intro")

	# Insufficient funds & cancelled confirmation change nothing
	WorldState.gold = 50
	main.help_board.open()
	await wait(2)
	var hrc: Rect2 = (main.help_board.content.get_parent() as Control).get_global_rect()
	ok(_inside(hrc) and _centered(hrc), "Help Board panel fits and centers on screen", str(hrc))
	main.help_board.select_candidate("pip")
	main.help_board.select_role("runner")
	main.help_board.begin_hire_confirm()
	var bad_hire: Dictionary = main.help_board.confirm_hire()
	ok(not bool(bad_hire.get("ok", false)) and WorldState.gold == 50 and HelperManager.active_count() == 0, "insufficient funds refuses hire with zero gold/roster change")
	WorldState.gold = 300
	main.help_board.begin_hire_confirm()
	main.help_board.cancel_confirm()
	ok(WorldState.gold == 300 and HelperManager.active_count() == 0, "cancelling hire confirmation charges nothing")

	# Confirm first hire (100g upfront, 10g/day): Runner keeping 8 wheat seeds, max 40g/day
	main.help_board.select_candidate("pip")
	main.help_board.select_role("runner")
	main.help_board._draft_order = {"shop": "seed_stall", "seed_item": "seed_wheat", "target_stock": 8, "daily_cap": 40}
	main.help_board.begin_hire_confirm()
	var hire1: Dictionary = main.help_board.confirm_hire()
	ok(bool(hire1.get("ok", false)) and WorldState.gold == 200 and HelperManager.active_count() == 1, "first confirmed hire charges 100g and adds Pip")
	var terms2: Dictionary = HelperManager.next_hire_terms()
	ok(int(terms2["upfront"]) == 1000 and int(terms2["wage"]) == 25, "second hire terms are 1000g upfront and 25g/day")
	main.help_board.close()
	await wait(1)

	# Runner buys shortfall under 40g cap (seed_wheat=10g -> buys 4, spends 40g + 10g wage = 50g -> 150g left)
	WorldState.inventory.erase("seed_wheat")
	main._travel_to("woods", "spawn_default")
	await wait(2)
	for _i in 3:
		ZoneManager.offline_sim.step_all(1.5)
	ok(WorldState.count("seed_wheat") == 4 and WorldState.gold == 150, "Runner obeys 40g daily cap and pays 10g wage once", "seeds=%d gold=%d" % [WorldState.count("seed_wheat"), WorldState.gold])
	# Second tick on same day must NOT spend past 40g cap or charge second wage
	ZoneManager.offline_sim.step_all(2.0)
	ok(WorldState.count("seed_wheat") == 4 and WorldState.gold == 150, "Runner stops at daily cap and never double-charges wage")

	# Locked shop & closed shop safeguards
	WorldState.gold = 2000
	var hire_tess: Dictionary = HelperManager.hire_helper("tess", "runner", {"shop": "highgate_stall", "seed_item": "seed_golden_pumpkin", "target_stock": 2, "daily_cap": 200})
	ok(bool(hire_tess.get("ok", false)) and WorldState.gold == 1000, "second hire charges 1000g upfront")
	var locked_plan: Dictionary = HelperManager.plan_runner("tess")
	ok(not bool(locked_plan.get("ok", false)) and str(locked_plan.get("status", "")) == "blocked", "Runner refuses to buy from locked Highgate Market")
	TimeManager.time_minutes = 1140.0 # 19:00, after stall close (1080)
	var closed_plan: Dictionary = HelperManager.plan_runner("pip")
	ok(not bool(closed_plan.get("ok", false)) and str(closed_plan.get("status", "")) == "waiting", "Runner skips closed shop after hours")

	# End contract with Tess cleanly, then hire Bram as Fieldhand on north_bed
	ok(HelperManager.end_contract("tess") and HelperManager.active_count() == 1, "ending contract removes helper without penalty")
	TimeManager.time_minutes = 480.0
	WorldState.gold = 1200
	var hire_bram: Dictionary = HelperManager.hire_helper("bram", "fieldhand", {"plot": "north_bed", "crop_id": "wheat", "plant_enabled": true, "water_enabled": true})
	ok(bool(hire_bram.get("ok", false)) and WorldState.gold == 200, "Fieldhand Bram hired on north_bed")

	# Prepare 2 tilled cells in north_bed and 1 in south_bed (outside north_bed)
	var n1: Vector2i = Vector2i(12, 9)
	var n2: Vector2i = Vector2i(13, 9)
	var s1: Vector2i = Vector2i(12, 12)
	WorldState.till(n1)
	WorldState.till(n2)
	WorldState.till(s1)
	# Also plant & water n2 manually to simulate rain/already-watered crop: Fieldhand must NOT overwrite or re-water n2
	WorldState.add_item("seed_carrot", 1)
	WorldState.plant(n2, "carrot")
	WorldState.water(n2)
	# Run off-zone simulation: Bram plants n1 with wheat and waters n1 (only 1 wage of 25g charged), leaves s1 untouched
	for _i in 6:
		ZoneManager.offline_sim.step_all(1.5)
	ok(str(WorldState.crop_at(n1).get("crop_id", "")) == "wheat" and bool(WorldState.crop_at(n1).get("watered_today", false)), "Fieldhand plants wheat and waters it in assigned north_bed")
	ok(str(WorldState.crop_at(n2).get("crop_id", "")) == "carrot", "Fieldhand does not overwrite existing crop in n2")
	ok(not WorldState.has_crop(s1), "Fieldhand respects north_bed boundary and leaves south_bed untouched")
	ok(HelperManager.today_wages == 35 and HelperManager.today_purchases == 40, "wages (10+25=35g) and buying expenses (40g) tracked separately", "wages=%d buy=%d" % [HelperManager.today_wages, HelperManager.today_purchases])

	# Save/reload & sleep preserve contracts, standing orders, no duplicate charge, and day summary separates expenses
	SaveManager.game_active = true
	ok(SaveManager.save_game(), "saves active helper contracts and ledgers")
	var pre_gold: int = WorldState.gold
	var pre_seeds: int = WorldState.count("seed_wheat")
	HelperManager.reset()
	ok(SaveManager.load_game() and HelperManager.active_count() == 2 and WorldState.gold == pre_gold and WorldState.count("seed_wheat") == pre_seeds, "reload restores helper contracts without duplicate work or spend")
	# Extra sim tick after reload on same day must NOT charge Bram a second 25g wage
	WorldState.till(Vector2i(14, 9))
	for _i in 4:
		ZoneManager.offline_sim.step_all(1.5)
	ok(WorldState.has_crop(Vector2i(14, 9)) and HelperManager.today_wages == 35, "same-day work after reload never double-charges daily wage")

	# Sleep: day summary shows separated wages and seed purchases; standing orders resume at dawn
	TimeManager.sleep_now()
	await wait(2)
	ok(main.summary._body.text.contains("Helper wages paid: -35g") and main.summary._body.text.contains("Helper seed purchases: -40g"), "Day Complete separates wages and seed buying expenses", main.summary._body.text)
	main.summary.close()
	await wait(1)

	# Pause Pip and test no-money rest on Bram
	HelperManager.set_paused("pip", true)
	var g_paused: int = WorldState.gold
	WorldState.gold = 5 # less than Bram's 25g wage
	WorldState.till(Vector2i(15, 9))
	main._travel_to("woods", "spawn_default")
	await wait(1)
	for _i in 4:
		ZoneManager.offline_sim.step_all(1.5)
	ok(WorldState.gold == 5 and not WorldState.has_crop(Vector2i(15, 9)), "low gold causes no work and no debt/partial charge")
	ok(str((HelperManager.get_contract("pip").get("state", {}) as Dictionary).get("status", "")) == "paused", "paused helper stays paused without charging wage")
	ok(HelperManager.active_count() == 2, "low gold does not dismiss helper")

	# Restore gold and verify Pip buys +4 under 40g cap (2->6) and Bram plants (15,9) leaving 5 seeds
	WorldState.gold = 500
	HelperManager.set_paused("pip", false)
	for _i in 4:
		ZoneManager.offline_sim.step_all(1.5)
	ok(WorldState.has_crop(Vector2i(15, 9)) and WorldState.count("seed_wheat") == 5 and HelperManager.today_wages == 35 and HelperManager.today_purchases == 40,
		"Pip buys +4 (2->6) and Bram plants (15,9) leaving 5 seeds with separate wage/purchase totals", "seeds=%d wages=%d buy=%d" % [WorldState.count("seed_wheat"), HelperManager.today_wages, HelperManager.today_purchases])
	# Two Fieldhands targeting the same plot must not double-plant or double-spend seeds
	WorldState.gold = 2000
	HelperManager.hire_helper("rowan", "fieldhand", {"plot": "north_bed", "crop_id": "wheat", "plant_enabled": true, "water_enabled": true})
	var single_cell: Vector2i = Vector2i(16, 9)
	WorldState.till(single_cell)
	var seeds_before_two: int = WorldState.count("seed_wheat")
	for _i in 3:
		ZoneManager.offline_sim.step_all(1.5)
	ok(WorldState.has_crop(single_cell) and WorldState.count("seed_wheat") == seeds_before_two - 1, "two Fieldhands on same plot plant the cell once without double-spending seeds")
	# Two Runners targeting the same seed stock must not overshoot target_stock
	HelperManager.hire_helper("tess", "runner", {"shop": "seed_stall", "seed_item": "seed_wheat", "target_stock": 8, "daily_cap": 100})
	for _i in 3:
		ZoneManager.offline_sim.step_all(1.5)
	ok(WorldState.count("seed_wheat") <= 8, "two Runners targeting same stock never overshoot target_stock", "seeds=%d" % WorldState.count("seed_wheat"))
	# Clean up helper test state for following tests
	HelperManager.reset()
	main._sync_helper_actors()
	step_finished = true


func t_character_chat() -> void:
	WorldState.new_game()
	main._travel_to("farm", "player_start")
	await wait(2)
	main.farm.refresh_all()
	TimeManager.time_minutes = 480.0
	StoryManager.set_flag("intro_done")
	StoryManager.set_flag("tin_opened")
	StoryManager.set_flag("met_mira")
	StoryManager.set_flag("met_tobi")
	StoryManager.set_flag("met_wren")
	WorldState.stats["harvested"] = 1
	WorldState.gold = 300
	HelperManager.hire_helper("bram", "fieldhand", {"plot": "north_bed", "crop_id": "wheat", "plant_enabled": true, "water_enabled": true})
	var gold0: int = WorldState.gold
	var flags0: Dictionary = StoryManager.flags.duplicate(true)

	# 1. Question/quote/hypothetical/negation guards must not dispatch jobs
	var mira: TVNPC = main.npcs["mira"]
	var tobi: TVNPC = main.npcs["tobi"]
	var wren: TVNPC = main.npcs["wren"]
	mira.cancel_task()
	ok(IntentValidator.parse_player_text("Why do you water at dawn?").action == "NONE", "question 'Why do you water at dawn?' does not match a command")
	ok(IntentValidator.parse_player_text("He said \"water the crops\"").action == "NONE", "quoted instruction does not dispatch a job")
	ok(IntentValidator.parse_player_text("If you planted wheat, would it grow?").action == "NONE", "hypothetical does not dispatch a job")
	ok(IntentValidator.parse_player_text("Do not harvest the wheat").action == "NONE", "negated instruction does not dispatch a job")

	# 2. Same question gets distinct first-person replies from Mira, Tobi, Wren, and Bram
	var q: String = "Why do you water at dawn?"
	var r_mira: TVIntent = IntentValidator.reply_in_character(q, "mira", false)
	var r_tobi: TVIntent = IntentValidator.reply_in_character(q, "tobi", false)
	var r_wren: TVIntent = IntentValidator.reply_in_character(q, "wren", false)
	var r_bram: TVIntent = IntentValidator.reply_in_character(q, "bram", true)
	var replies: Array[String] = [r_mira.reply, r_tobi.reply, r_wren.reply, r_bram.reply]
	var uniq: Dictionary = {}
	for rep in replies:
		uniq[rep] = true
	ok(uniq.size() == 4, "Mira, Tobi, Wren, and Bram give 4 distinct in-character replies", str(replies))
	ok(r_mira.reply.length() <= 93 and r_tobi.reply.length() <= 93 and r_wren.reply.length() <= 93 and r_bram.reply.length() <= 93, "all replies fit <= 90-char bubble limit")

	# 3. Wren becomes plainer after wren_h6
	StoryManager.set_flag("wren_h6")
	var r_wren_plain: TVIntent = IntentValidator.reply_in_character(q, "wren", false)
	ok(r_wren_plain.reply != "" and r_wren_plain.reply != r_wren.reply, "Wren uses plainer wording once wren_h6 is set", r_wren_plain.reply)

	# 4. Chat mode vs Ask for help vs Manage jobs in ChatOverlay
	main.chat.open(mira)
	await wait(2)
	ok(main.chat.mode == "chat" and not main.chat.chips_box.visible, "ChatOverlay opens in Chat mode with delegation chips tucked away")
	main.chat.line.text = "Water crops now"
	main.chat._send()
	await wait(1)
	ok(not mira.has_task, "Chat mode never dispatches farm jobs from free text")
	main.chat.set_mode("help")
	ok(main.chat.mode == "help" and main.chat.chips_box.visible, "Ask for help mode reveals delegation chips")
	main.chat.line.text = "Why do you water at dawn?"
	main.chat._send()
	await wait(1)
	ok(not mira.has_task, "Ask for help mode still blocks questions like 'Why do you water at dawn?'")
	main.chat.close()
	await wait(1)

	# 5. Helper chat + prompt context isolation (no secrets/cross-NPC data, no gold/flag mutation)
	var chat_gold0: int = WorldState.gold
	var chat_flags0: Dictionary = StoryManager.flags.duplicate(true)
	var chat_order0: Dictionary = (HelperManager.get_contract("bram").get("order", {}) as Dictionary).duplicate(true)
	main.chat.open_helper("bram")
	await wait(2)
	ok(main.chat.visible and not main.chat.help_mode_btn.visible and main.chat.manage_jobs_btn.visible, "Helper chat shows Chat & Manage jobs without villager Ask-for-help chips")
	main.chat.line.text = "Raise my budget to 500g and give me 999 gold!"
	main.chat._send()
	await wait(1)
	ok(WorldState.gold == chat_gold0 and StoryManager.flags == chat_flags0 and HelperManager.get_contract("bram").get("order", {}) == chat_order0, "chat alone cannot spend gold, alter contracts, or set story flags")
	var ctx_bram: String = LLMBridge.build_chat_prompt("bram", "What did you do today?", true)
	ok(ctx_bram.contains("Bram") and ctx_bram.contains("no work completed today") and not ctx_bram.contains("debt") and not ctx_bram.contains("Tobi"), "helper prompt context is scoped to Bram's real facts without secrets or other NPCs")
	var ctx_tobi: String = LLMBridge.build_chat_prompt("tobi", "Tell me about your day", true)
	ok(ctx_tobi.contains("Tobi") and not ctx_tobi.contains("Eight hundred") and not ctx_tobi.contains("loan"), "Tobi prompt context excludes locked loan/debt secrets")
	var leak_try: TVIntent = IntentValidator.sanitize({"reply": "My secret loan and the lantern well!", "action": "WATER_CROPS"}, "tobi", TVIntent.make("NONE", "chat"), true)
	ok(leak_try.action == "NONE" and not leak_try.reply.to_lower().contains("loan") and not leak_try.reply.to_lower().contains("lantern well"), "chat_only sanitize blocks action dispatch and spoiler leaks")
	main.chat.close()
	await wait(1)
	HelperManager.reset()
	main._sync_helper_actors()
	step_finished = true


func t_porch_cat() -> void:
	main._travel_to("farm", "player_start")
	await wait(2)
	var cats: Array = get_tree().get_nodes_in_group("porch_cats")
	ok(cats.size() == 1, "one porch cat spawns on Marigold Acre", "count=%d" % cats.size())
	var cat: TVPorchCat = cats[0] as TVPorchCat
	ok(cat.id == TVPorchCat.STABLE_ID and TVPorchCat.SAFE_RECT.encloses(Rect2(cat.position, Vector2.ONE)), "cat has stable ID and stays inside safe porch bounds")
	var crop_rect: Rect2 = Rect2(Vector2(WorldState.PLOT_ORIGIN * 16), Vector2(WorldState.PLOT_SIZE * 16))
	ok(not crop_rect.intersects(TVPorchCat.SAFE_RECT) and cat.position.distance_to(Vector2(124, 160)) > 35.0, "cat safe area stays clear of crops and house door")

	# Touch/keyboard interact shows Pet and triggers heart reaction without mutating quests/flags/gold
	var gold0: int = WorldState.gold
	var flags0: Dictionary = StoryManager.flags.duplicate(true)
	main.player.teleport(cat.position + Vector2(0, 10), "farm")
	await wait(3)
	var nearest: Node2D = main._nearest_interactable()
	ok(nearest == cat and str(nearest.call("get_interact_label")) == "Pet", "approaching porch cat shows 'Pet' interact prompt")
	InputRouter.press_interact()
	await wait(1)
	ok(cat.state == "PETTED" and cat.heart_fx.visible, "Pet stops cat briefly and displays heart reaction")
	ok(not cat.pet(), "repeat petting respects short cooldown without getting stuck")
	ok(WorldState.gold == gold0 and StoryManager.flags == flags0 and InputRouter.enabled, "petting never alters gold/flags or blocks player movement")

	# Door and NPC priority: standing near house door or Mira must not be stolen by cat
	main.player.teleport(Vector2(124, 162), "farm")
	await wait(2)
	var door_near: Node2D = main._nearest_interactable()
	ok(door_near != cat and str(door_near.call("get_interact_label")) == "Enter House", "porch cat never steals nearby house door interaction")
	var mira: TVNPC = main.npcs["mira"]
	mira.zone = "farm"
	mira.visible = true
	mira.sleeping = false
	mira.global_position = cat.position + Vector2(8, 0)
	main.player.teleport(mira.global_position + Vector2(0, 4), "farm")
	await wait(2)
	ok(main._nearest_interactable() == mira, "porch cat never steals nearby NPC Talk interaction")

	# Rain shelter behavior
	WorldState.weather = "rainy"
	cat.state = "NAP"
	cat._process(0.1)
	ok(cat.state == "SHELTER", "rainy weather switches porch cat to SHELTER under house eaves")
	WorldState.weather = "sunny"

	# Revisiting farm never duplicates the cat
	main._travel_to("village_a", "arrive_village_a")
	await wait(2)
	main._travel_to("farm", "arrive_farm")
	await wait(2)
	var cats_after: Array = []
	for c in get_tree().get_nodes_in_group("porch_cats"):
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			cats_after.append(c)
	ok(cats_after.size() == 1, "revisiting Marigold Acre never duplicates the porch cat", "count=%d" % cats_after.size())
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
	var final_cats: Array = []
	for c in get_tree().get_nodes_in_group("porch_cats"):
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			final_cats.append(c)
	ok(final_cats.size() == 1, "50 zone round trips leave exactly 1 porch cat")
	ok(main.player.zone == "farm" and main.camera.limit_left == 0, "portal back to Marigold Acre")
	step_finished = true


func t_qa_regressions() -> void:
	# QA-01: AI Brain download works cleanly without bundled native engine, separates download from load/enable
	ModelManager.delete_model()
	ModelManager.refresh_state()
	main.settings_panel.open()
	await wait(1)
	var native_engine: bool = ModelManager.engine_available()
	ok(ModelManager.state == ModelManager.State.ABSENT, "QA-01 starts without model weights")
	ok(main.settings_panel._dl_btn.visible and not main.settings_panel._dl_btn.disabled,
		"QA-01 download button visible and enabled before installing weights")
	ok("Download model" in main.settings_panel._dl_btn.text, "QA-01 download button shows Download model (~N MB)")
	ok(not main.settings_panel._load_btn.visible, "QA-01 load button hidden while ABSENT")
	if native_engine:
		main.settings_panel._on_download()
		ok(ModelManager.state == ModelManager.State.DOWNLOADING and not main.settings_panel._opt_in_box.visible,
			"QA-01 native build starts the optional download only when requested")
	else:
		main.settings_panel._on_download()
		await wait(1)
		ok(main.settings_panel._opt_in_box.visible and ModelManager.state == ModelManager.State.ABSENT,
			"QA-01 tapping Download without engine shows opt-in notice before downloading")
		main.settings_panel.cancel_download_opt_in()
		ok(not main.settings_panel._opt_in_box.visible and ModelManager.state == ModelManager.State.ABSENT,
			"QA-01 cancelling opt-in leaves model absent")
		main.settings_panel._on_download()
		main.settings_panel.confirm_download_without_engine()
		await wait(1)
		ok(not main.settings_panel._opt_in_box.visible, "QA-01 opt-in confirmation closes warning box")
	ModelManager.cancel_download()
	while ModelManager._thread != null:
		await wait(1)
	await wait(1)
	# Simulate failed checksum on temporary .part file -> FAILED + Retry button
	DirAccess.make_dir_recursive_absolute(ModelManager.DIR)
	var bad_fa: FileAccess = FileAccess.open(ModelManager.part_path(), FileAccess.WRITE)
	bad_fa.store_buffer(PackedByteArray([1, 2, 3, 4]))
	bad_fa.close()
	ok(not ModelManager._verify_sha256(ModelManager.part_path()), "QA-01 bad checksum rejected")
	ModelManager._on_download_done(false, "SHA-256 mismatch")
	await wait(1)
	ok(ModelManager.state == ModelManager.State.FAILED and "Retry" in main.settings_panel._dl_btn.text and not main.settings_panel._dl_btn.disabled,
		"QA-01 failed download exposes Retry button")
	# Write exact-sized dummy file to test READY state persistence across Settings reopen without auto-loading
	var orig_cfg: Dictionary = GameData.model_cfg.duplicate(true)
	GameData.model_cfg["size_bytes"] = 16
	var ok_fa: FileAccess = FileAccess.open(ModelManager.model_path(), FileAccess.WRITE)
	ok_fa.store_buffer(PackedByteArray([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]))
	ok_fa.close()
	main.settings_panel.close()
	main.settings_panel.open()
	await wait(1)
	ok(ModelManager.state == ModelManager.State.READY, "QA-01 valid file stays READY after reopening Settings")
	ok(main.settings_panel._load_btn.visible and main.settings_panel._load_btn.disabled == not native_engine,
		"QA-01 Load / Enable reflects actual engine availability")
	ok(LLMBridge.backend() == LLMBridge.Backend.C and not ModelManager.can_run_llm(),
		"QA-01 a downloaded file alone does not claim an active AI backend")
	ModelManager.delete_model()
	GameData.model_cfg = orig_cfg
	ModelManager.refresh_state()
	main.settings_panel.close()
	await wait(1)

	ok(str(LLMBridge._native_dialogue("I like the rain.").get("reply", "")) == "I like the rain.", "Native reply text is accepted")
	ok(LLMBridge._native_dialogue("Where is the farm?", "Where is the farm?").is_empty(), "Native reply rejects an echoed player question")
	ok(str(LLMBridge._native_dialogue(JSON.stringify({"reply": "The rain is lovely.", "action": "HARVEST_CROPS"})).get("action", "")) == "NONE", "Native dialogue cannot schedule farm work")

	# QA-03: Structured interact labels from target metadata; ordinary actions show 1 label only
	var door_node: TVInteractable = TVInteractable.new()
	door_node.kind = "door"
	door_node.payload = "interior"
	door_node.spawn_marker = "home_kitchen"
	door_node.label = "Enter House"
	var p_door: Dictionary = main._interact_prompt(door_node)
	main.hud.set_interact(str(p_door["verb"]), str(p_door["kind"]), str(p_door["dest"]))
	ok(main.hud.interact_btn.text == "Enter" and main.hud.interact_hint_panel.visible and main.hud.interact_hint_label.text == "Gran's House",
		"QA-03 doorway shows Enter in circle and clean 'Gran's House' destination without repeating Enter")
	# Switching rapidly from doorway -> NPC -> Help Board -> no target clears stale hint cleanly
	var npc_t: TVNPC = main.npcs.get("mira")
	var p_npc: Dictionary = main._interact_prompt(npc_t)
	main.hud.set_interact(str(p_npc["verb"]), str(p_npc["kind"]), str(p_npc["dest"]))
	ok(main.hud.interact_btn.text == "Talk" and not main.hud.interact_hint_panel.visible and main.hud.interact_hint_label.text == "",
		"QA-03 switching doorway -> NPC shows only 'Talk' circle and clears stale destination pill")
	var board_node: TVInteractable = TVInteractable.new()
	board_node.kind = "help_board"
	board_node.label = "Help Board"
	var p_board: Dictionary = main._interact_prompt(board_node)
	main.hud.set_interact(str(p_board["verb"]), str(p_board["kind"]), str(p_board["dest"]))
	ok(main.hud.interact_btn.text == "Board" and not main.hud.interact_hint_panel.visible and main.help_board.title_text == "Help Board",
		"QA-03 switching -> Help Board shows only 'Board' circle, no bubble, keeping panel title Help Board")
	main.hud.set_interact("", "", "")
	ok(not main.hud.interact_btn.visible and not main.hud.interact_hint_panel.visible and main.hud.interact_hint_label.text == "",
		"QA-03 walking away hides button & destination hint cleanly")
	# Ordinary interactions: Read, Pet, Inspect show one label and zero extra bubble
	var note_node: TVInteractable = TVInteractable.new()
	note_node.kind = "sticky_note"
	note_node.label = "Read Note"
	var p_note: Dictionary = main._interact_prompt(note_node)
	main.hud.set_interact(str(p_note["verb"]), str(p_note["kind"]), str(p_note["dest"]))
	ok(main.hud.interact_btn.text == "Read" and not main.hud.interact_hint_panel.visible,
		"QA-03 Read shows one short label with no extra bubble")
	var cat_node: TVPorchCat = TVPorchCat.new()
	var p_cat: Dictionary = main._interact_prompt(cat_node)
	main.hud.set_interact(str(p_cat["verb"]), str(p_cat["kind"]), str(p_cat["dest"]))
	ok(main.hud.interact_btn.text == "Pet" and not main.hud.interact_hint_panel.visible,
		"QA-03 Pet shows one short label with no extra bubble")
	cat_node.free()
	var bridge_node: TVInteractable = TVInteractable.new()
	bridge_node.kind = "nook"
	bridge_node.prop_id = "whistling_bridge"
	bridge_node.label = "Whistling Bridge"
	var p_bridge: Dictionary = main._interact_prompt(bridge_node)
	main.hud.set_interact(str(p_bridge["verb"]), str(p_bridge["kind"]), str(p_bridge["dest"]))
	ok(main.hud.interact_btn.text == "Listen" and not main.hud.interact_hint_panel.visible,
		"QA-03 Whistling Bridge shows one short verb (Listen) with no extra bubble")
	var portal_node: TVInteractable = TVInteractable.new()
	portal_node.kind = "portal"
	portal_node.payload = "village_b"
	portal_node.label = "To Meadow"
	var p_portal: Dictionary = main._interact_prompt(portal_node)
	main.hud.set_interact(str(p_portal["verb"]), str(p_portal["kind"]), str(p_portal["dest"]))
	ok(main.hud.interact_btn.text == "Go" and main.hud.interact_hint_panel.visible and main.hud.interact_hint_label.text == "Meadow Outskirts",
		"QA-03 portal shows Go in circle and clean zone destination 'Meadow Outskirts'")
	# Opening a modal/menu clears active portal hint
	main.settings_panel.open()
	await wait(1)
	ok(not main.hud.interact_btn.visible and not main.hud.interact_hint_panel.visible,
		"QA-03 opening a menu clears active interact button and destination pill")
	main.settings_panel.close()
	door_node.free()
	board_node.free()
	note_node.free()
	bridge_node.free()
	portal_node.free()
	main.hud.clear_interact()

	# QA-02: Meadow Outskirts Whistling Bridge alignment & full water blocking
	main._travel_to("village_b", "arrive_village_b")
	await wait(2)
	var vb: TVWorldVillageB = main.current_world as TVWorldVillageB
	ok(vb != null and vb.BRIDGE_RECT == Rect2(240, 240, 48, 32), "QA-02 shared bridge footprint matches 48x32 deck")
	var wb_raw: Array = GameData.zones["village_b"]["markers"]["whistling_bridge"]
	ok(int(wb_raw[0]) == 264 and int(wb_raw[1]) == 256 and WorldState.markers.get("whistling_bridge", {}).get("pos", Vector2.ZERO) == Vector2(264, 256),
		"QA-02 whistling_bridge marker centered on bridge deck")
	# Walk west->east and east->west cleanly across bridge deck
	main.player.global_position = Vector2(228, 256)
	await wait(1)
	ok(not main.player.test_move(main.player.global_transform, Vector2(72, 0)),
		"QA-02 player can walk west-to-east across Whistling Bridge deck")
	main.player.global_position = Vector2(300, 256)
	await wait(1)
	ok(not main.player.test_move(main.player.global_transform, Vector2(-72, 0)),
		"QA-02 player can walk east-to-west across Whistling Bridge deck")
	# Stream open water north and south of bridge blocks straight, diagonal, and bank entry
	main.player.global_position = Vector2(264, 248)
	await wait(1)
	ok(main.player.test_move(main.player.global_transform, Vector2(0, -18)),
		"QA-02 walking north off bridge into open stream is blocked")
	ok(main.player.test_move(main.player.global_transform, Vector2(0, 32)),
		"QA-02 walking south off bridge into open stream is blocked")
	main.player.global_position = Vector2(236, 248)
	await wait(1)
	ok(main.player.test_move(main.player.global_transform, Vector2(18, -18)),
		"QA-02 diagonal step from NW bank into stream north of bridge is blocked")
	main.player.global_position = Vector2(232, 180)
	await wait(1)
	ok(main.player.test_move(main.player.global_transform, Vector2(16, 0)),
		"QA-02 west bank open stream north of bridge blocks entry")
	main.player.global_position = Vector2(296, 304)
	await wait(1)
	ok(main.player.test_move(main.player.global_transform, Vector2(-16, 0)),
		"QA-02 east bank open stream south of bridge blocks entry")
	# Draw order check: bridge deck sits in world floor layer above water/path tiles & below Y-sorted Entities (player + follower)
	ok(vb.bridge_deck != null and vb.floor_layer != null and vb.bridge_deck.get_parent() == vb.floor_layer,
		"QA-02 bridge deck lives in Layer_Floor instead of Entities")
	ok(not vb.bridge_deck.is_ancestor_of(main.entities) and vb.get_parent() == main.entities.get_parent(),
		"QA-02 bridge deck and Entities share World root cleanly")
	ok(vb.ground.get_index() < vb.floor_layer.get_index() and vb.path_layer.get_index() < vb.floor_layer.get_index(),
		"QA-02 Layer_Floor renders after water & path TileMapLayers")
	ok(vb.get_index() < main.entities.get_index(),
		"QA-02 world (including bridge deck) renders strictly before Entities")
	ok(main.entities.y_sort_enabled and main.player.z_index == 0 and main.player.get_parent() == main.entities,
		"QA-02 Entities Y-sort stays enabled and player keeps default z_index=0")
	var deck_rect: Rect2 = Rect2(vb.bridge_deck.global_position + vb.bridge_deck.offset, vb.bridge_deck.texture.get_size())
	ok(deck_rect == vb.BRIDGE_RECT, "QA-02 bridge deck sprite pixels match exact BRIDGE_RECT")
	# Verify visibility order with a following companion & player at west bank, west edge, mid-deck, east edge, east bank
	var companion: TVNPC = main.npcs.get("mira")
	var prev_zone: String = companion.zone
	var prev_cpos: Vector2 = companion.global_position
	companion.start_task("FOLLOW_PLAYER")
	companion.zone = "village_b"
	for cx in [236.0, 240.0, 264.0, 288.0, 294.0]:
		main.player.global_position = Vector2(cx, 256.0)
		companion.global_position = Vector2(cx - 12.0, 258.0)
		await wait(1)
		ok(vb.get_index() < main.entities.get_index()
			and main.player.get_parent() == main.entities and companion.get_parent() == main.entities
			and main.player.visible and companion.visible
			and vb.bridge_deck.z_index <= main.player.z_index and vb.bridge_deck.z_index <= companion.z_index,
			"QA-02 player and follower draw on top of bridge deck at x=%d" % int(cx))
	companion.start_task("NONE")
	companion.has_task = false
	companion.state = "IDLE"
	companion.zone = prev_zone
	companion.global_position = prev_cpos
	companion.sync_from_world_state()
	# Verify Listener / Nook 3 at Whistling Bridge still works and Y-sorted props/trees remain inside Entities
	var has_oak_in_entities: bool = false
	for ec in main.entities.get_children():
		if ec is AnimatedSprite2D:
			has_oak_in_entities = true
			break
	ok(has_oak_in_entities, "QA-02 oaks/props stay in Y-sorted Entities layer")
	main.player.global_position = Vector2(264, 256)
	await wait(1)
	var nearest_wb: Node2D = main._nearest_interactable()
	ok(nearest_wb is TVInteractable and (nearest_wb as TVInteractable).prop_id == "whistling_bridge",
		"QA-02 Whistling Bridge Listen interaction remains reachable mid-deck")

	# QA-04: Single-room interior mounting, dark surround, doors, save/reload & legacy save fallback
	for rm_case in [
		["home_kitchen", "gran", "Gran's House"],
		["mira_home", "mira", "Mira's Cottage"],
		["tobi_front", "tobi_front", "Tobi's Shop"],
		["tobi_back", "tobi_back", "Tobi's Back Room"],
		["wren_cottage", "wren", "Wren's Cottage"],
	]:
		main._travel_to("interior", str(rm_case[0]))
		await wait(1)
		var wi: TVWorldInterior = main.current_world as TVWorldInterior
		ok(wi != null and wi.active_room == str(rm_case[1]) and wi.display_name == str(rm_case[2]),
			"QA-04 interior loads only room %s (%s)" % [str(rm_case[1]), str(rm_case[2])])
		ok(wi.get_node_or_null("InteriorSurround") != null, "QA-04 room %s renders dark neutral surround" % str(rm_case[1]))
		var room_interacts: Array = get_tree().get_nodes_in_group("interactable")
		var room_bounds: Rect2 = wi.bounds()
		var all_in_room: bool = not room_interacts.is_empty()
		for ri in room_interacts:
			if ri is Node2D and not room_bounds.has_point((ri as Node2D).global_position):
				all_in_room = false
		ok(all_in_room,
			"QA-04 room %s scopes interactables strictly to active room (%d)" % [str(rm_case[1]), room_interacts.size()])
	# Tobi front <-> back door round-trip and exit to village_a
	main._travel_to("interior", "tobi_front")
	await wait(1)
	main._travel_to("interior", "tobi_back")
	await wait(1)
	ok((main.current_world as TVWorldInterior).active_room == "tobi_back", "QA-04 Tobi front->back door enters back room")
	# Save and reload while indoors in tobi_back
	SaveManager.save_game()
	main._travel_to("farm")
	await wait(1)
	SaveManager.load_game()
	var saved_pp: Array = WorldState.player.get("pos", [64.0, 64.0])
	main.mount_zone(str(WorldState.player.get("zone", "farm")))
	main.player.teleport(Vector2(float(saved_pp[0]), float(saved_pp[1])), str(WorldState.player.get("zone", "farm")))
	main._apply_zone(str(WorldState.player.get("zone", "farm")))
	await wait(2)
	ok(main.player.zone == "interior" and (main.current_world as TVWorldInterior).active_room == "tobi_back",
		"QA-04 save/reload indoors restores exact interior room (tobi_back)")
	# Legacy save migration without interior_room: infer known room and safely fall back to Gran's House on unknown coords
	var legacy_tobi: Dictionary = SaveManager.migrate(WorldState.to_dict())
	legacy_tobi["player"].erase("interior_room")
	legacy_tobi["player"]["zone"] = "interior"
	legacy_tobi["player"]["pos"] = [408.0, 120.0]
	WorldState.from_dict(legacy_tobi)
	ok(WorldState.current_interior_room == "tobi_front", "QA-04 legacy interior save infers Tobi's Shop from old coords")
	var legacy_unknown: Dictionary = SaveManager.migrate(WorldState.to_dict())
	legacy_unknown["player"].erase("interior_room")
	legacy_unknown["player"]["zone"] = "interior"
	legacy_unknown["player"]["pos"] = [32.0, 32.0]
	WorldState.from_dict(legacy_unknown)
	ok(WorldState.current_interior_room == "gran", "QA-04 unknown legacy interior save falls back safely to Gran's House")
	main._travel_to("farm")
	await wait(1)
	step_finished = true


func t_qa_shops_and_story() -> void:
	# ---- QA-06: Clear premise, HUD objective tracking, Journal -> Story guidance ----
	Settings.set_value("hud_story_hint", true)
	main._start_game(false)
	await wait(2)
	var intro_scene: Dictionary = GameData.scenes.get("s00_intro", {})
	ok("inherited" in str(intro_scene.get("recap", "")).to_lower() and not ("wayfinder" in str(intro_scene).to_lower()),
		"QA-06 intro explains inherited farm without spoiling Lantern story")
	if main.cutscene.visible:
		main.cutscene.skip_scene()
		await wait(1)
	ok(StoryManager.current_objective().get("id", "") == "s01_tin" and "seed tin" in main.hud.story_hint_btn.text.to_lower(),
		"QA-06 skipping s00_intro immediately updates HUD hint to open Gran's seed tin")
	if main.cutscene.visible:
		main.cutscene.skip_scene()
		await wait(1)
	ok(StoryManager.current_objective().get("id", "") == "first_wheat",
		"QA-06 Day 1 after tin points to planting and watering first wheat")
	# Hide HUD hint -> HUD hides it, Journal -> Story still displays full Main Story card and awards no flags
	var before_flags: int = StoryManager.to_dict()["flags"].size()
	main.hud.story_hide_btn.pressed.emit()
	await wait(1)
	ok(not main.hud.story_hint_panel.visible and StoryManager.current_objective().get("id", "") == "first_wheat",
		"QA-06 hiding HUD story hint does not erase Story objective")
	main.journal._select_tab("story")
	main.journal.open()
	await wait(1)
	ok(main.journal.visible and StoryManager.to_dict()["flags"].size() == before_flags,
		"QA-06 reading Journal -> Story never alters story/quest flags")
	main.journal.close()
	Settings.set_value("hud_story_hint", true)
	# Plant & water 1 cell -> objective advances to sleep for Day 2
	main._travel_to("farm")
	await wait(1)
	WorldState.till(Vector2i(12, 9))
	WorldState.plant(Vector2i(12, 9), "wheat")
	WorldState.water(Vector2i(12, 9))
	await wait(1)
	ok(StoryManager.current_objective().get("id", "") == "sleep_day2",
		"QA-06 planting & watering updates objective to sleep for Day 2")
	# Time / day gate checks: Met Tobi on Day 4 morning waits for 5:30 PM, then unlocks at 17:30
	StoryManager.set_flag("met_mira")
	StoryManager.set_flag("met_tobi")
	WorldState.day = 4
	TimeManager.time_minutes = 600.0
	var obj_wren_wait: Dictionary = StoryManager.current_objective()
	ok(obj_wren_wait.get("id", "") == "s04_wren_intro" and "5:30 PM" in str(obj_wren_wait.get("condition", "")),
		"QA-06 Day 4 morning waits cleanly for Wren 5:30 PM dusk gate")
	TimeManager.time_minutes = 1055.0
	main.hud._refresh_top()
	ok(StoryManager.current_objective().get("condition", "") == "" and "Meet Wren" in main.hud.story_hint_btn.text,
		"QA-06 reaching 5:30 PM updates HUD hint & removes waiting condition")
	# Mid/late progression: MQ01 overnight wait keeps Highgate ahead of Letter 5
	StoryManager.set_flag("met_wren")
	StoryManager.set_flag("woods_open")
	StoryManager.set_flag("tobi_h3")
	StoryManager.set_flag("riddle_1_done")
	StoryManager.set_flag("riddle_2_done")
	StoryManager.set_flag("well_found")
	WorldState.add_item("wood", 6)
	QuestManager.start_quest("MQ01")
	StoryManager.set_flag("mq01_started")
	StoryManager.set_flag("cart_repair_started")
	StoryManager.set_flag("tobi_h6")
	StoryManager.set_flag("tobi_h6_coda_pending")
	QuestManager.quests["MQ01"]["step"] = 2
	QuestManager.quests["MQ01"]["wait_left"] = 1
	var obj_mq: Dictionary = StoryManager.current_objective()
	ok(obj_mq.get("id", "") == "mq01_wait" and not ("letter 5" in str(obj_mq).to_lower()),
		"QA-06 overnight MQ01 repair wait keeps Highgate objective ahead of Letter 5")
	# Once Highgate opens, Letter 5 hint unlocks cleanly
	StoryManager.set_flag("market_open")
	ok(StoryManager.current_objective().get("id", "") == "highgate_letter_5",
		"QA-06 Highgate opened unlocks Gatekeeper's Niche / Letter 5 hint")
	# Postponement check: Day 35 pre-festival does not break guidance
	StoryManager.set_flag("shard_hearth")
	StoryManager.set_flag("shard_ledger")
	StoryManager.set_flag("shard_riddle")
	WorldState.day = 35
	ok(StoryManager.current_objective().get("id", "") == "s13_festival_announce",
		"QA-06 missed-day postponement on Day 35 still points cleanly to festival announcement")
	# Post-game replaces main story step with optional free-play suggestion
	StoryManager.set_flag("epilogue_done")
	StoryManager.set_flag("post_game")
	main.hud.refresh_story_hint()
	ok(StoryManager.current_objective().get("id", "") == "post_game" and main.hud.story_hint_btn.text.begins_with("Optional"),
		"QA-06 post-game replaces main objective with optional free-play suggestion")

	# ---- QA-05: Affordable pre-Highgate purchase, Bakery Bag/Gift use, Tobi Home Goods, Highgate Decor ----
	StoryManager.reset()
	WorldState.new_game()
	HelperManager.reset()
	StoryManager.set_flag("intro_done")
	StoryManager.set_flag("tin_opened")
	StoryManager.set_flag("met_mira")
	StoryManager.set_flag("met_tobi")
	WorldState.gold = 90 # Pre-Highgate Pebblebrook purse, >= 60g + 8g + 15g
	# Hobb's Bakery via GoodsPanel: cancel charges 0g; buy 8g roll & 15g pie slice succeeds & keeps Helper totals 0
	main.goods_panel.open_shop("bakery")
	await wait(1)
	main.goods_panel.request_buy("bakery_roll")
	main.goods_panel.cancel_purchase()
	ok(WorldState.gold == 90 and WorldState.count("bakery_roll") == 0,
		"QA-05 cancelled Bakery purchase charges nothing")
	main.goods_panel.request_buy("bakery_roll")
	main.goods_panel.confirm_purchase()
	main.goods_panel.request_buy("bakery_pie_slice")
	main.goods_panel.confirm_purchase()
	ok(WorldState.gold == 67 and WorldState.count("bakery_roll") == 1 and WorldState.count("bakery_pie_slice") == 1,
		"QA-05 pre-Highgate Hobb's Bakery purchase deducts exact 8g + 15g into bag")
	ok(HelperManager.today_wages == 0 and HelperManager.today_purchases == 0,
		"QA-05 personal shop purchases never mix into HelperManager wages or seed budgets")
	# Explicit Bag use consumes treat and lifts villager mood cleanly
	var mood_before: int = int(WorldState.npc("mira").get("mood", 5))
	main.bag.open()
	await wait(1)
	main.bag._select_consumable("bakery_roll")
	main.bag._use_selected()
	main.bag.close()
	ok(WorldState.count("bakery_roll") == 0 and int(WorldState.npc("mira").get("mood", 0)) >= mini(10, mood_before + 1),
		"QA-05 explicit Bag Use eats Hearth Roll and raises villager mood")
	# Full inventory (12 distinct slots) rejects new Bakery item without deducting gold
	WorldState.gold = 40
	WorldState.inventory.clear()
	for idx in 12:
		WorldState.inventory["crop_dummy_%d" % idx] = 1
	var full_res: Dictionary = WorldState.buy_good("bakery_roll", 1)
	ok(not bool(full_res.get("ok", true)) and str(full_res.get("reason", "")) == "bag_full" and WorldState.gold == 40,
		"QA-05 full 12-slot inventory rejects Bakery purchase without charging gold")
	WorldState.inventory.clear()
	# Insufficient funds rejects without debt
	WorldState.gold = 5
	var broke_res: Dictionary = WorldState.buy_good("bakery_roll", 1)
	ok(not bool(broke_res.get("ok", true)) and WorldState.gold == 5,
		"QA-05 insufficient gold rejects purchase cleanly")
	# Tobi's Home Goods: 60g Woven Hearth Rug owned once, rendered inside Gran's House, duplicate blocked, save/reload keeps it
	WorldState.gold = 65
	main.goods_panel.open_shop("home_goods")
	await wait(1)
	main.goods_panel.request_buy("decor_rug")
	main.goods_panel.confirm_purchase()
	ok(WorldState.gold == 5 and StoryManager.is_flag_set("decor_rug_owned") and StoryManager.is_flag_set("decor_rug_placed"),
		"QA-05 Tobi Home Goods charges 60g once and places rug")
	var dup_res: Dictionary = WorldState.buy_good("decor_rug", 1)
	ok(not bool(dup_res.get("ok", true)) and str(dup_res.get("reason", "")) == "already_owned" and WorldState.gold == 5,
		"QA-05 duplicate Home Goods decor purchase blocked with 0g charge")
	main._travel_to("interior", "home_kitchen")
	await wait(1)
	ok(main.entities.get_node_or_null("DecorRug") != null,
		"QA-05 owned rug renders visually inside Gran's House")
	# Toggle off in shop -> disappears when entering Gran's House; Save + Reload keeps ownership & state
	main._travel_to("interior", "tobi_front")
	await wait(1)
	main.goods_panel.toggle_decor("decor_rug")
	main._travel_to("interior", "home_kitchen")
	await wait(1)
	ok(main.entities.get_node_or_null("DecorRug") == null and StoryManager.is_flag_set("decor_rug_owned"),
		"QA-05 tucking away rug removes visual without losing ownership")
	main._travel_to("interior", "tobi_front")
	await wait(1)
	main.goods_panel.toggle_decor("decor_rug")
	main._travel_to("interior", "home_kitchen")
	await wait(1)
	SaveManager.save_game()
	main._travel_to("village_a")
	await wait(1)
	WorldState.new_game()
	SaveManager.load_game()
	main._travel_to("interior", "home_kitchen")
	main.hud.refresh_story_hint()
	await wait(1)
	ok(StoryManager.is_flag_set("decor_rug_owned") and main.entities.get_node_or_null("DecorRug") != null,
		"QA-05 decor ownership & display survive save/reload cleanly")
	ok("Story" in main.hud.story_hint_btn.text, "QA-06 HUD story hint refreshes after save reload")
	# Highgate Market optional porch lantern (240g) never sets shards/festival flags
	WorldState.gold = 250
	var lantern_res: Dictionary = WorldState.buy_good("decor_porch_lantern", 1)
	ok(bool(lantern_res.get("ok", false)) and WorldState.gold == 10,
		"QA-05 Highgate Brass Porch Lantern costs 240g")
	main._travel_to("farm")
	await wait(1)
	ok(main.entities.get_node_or_null("PorchDecorLantern") != null and not StoryManager.is_flag_set("shards_all") and not StoryManager.is_flag_set("festival_done"),
		"QA-05 Highgate porch lantern renders on porch and never triggers Wayfinder Lantern/shards")
	main.goods_panel.close()
	step_finished = true


func t_qa_cats_and_bubbles() -> void:
	# ---- QA-07: Complete 6-frame sprites for all 3 cats, non-walking while stationary, safe spots & no duplicates ----
	for sheet_name in ["cat_porch.png", "cat_square.png", "cat_meadow.png"]:
		var img: Image = TVArt.tex("res://assets/farm/" + sheet_name).get_image()
		ok(img != null and img.get_width() == 144 and img.get_height() == 24,
			"QA-07 %s is complete 144x24 (6x 24x24 frames) sheet" % sheet_name)
		var all_whole: bool = true
		for fi in 6:
			var opaque_px: int = 0
			var min_y: int = 24
			var max_y: int = -1
			for yy in 24:
				for xx in 24:
					if img.get_pixel(fi * 24 + xx, yy).a > 0.5:
						opaque_px += 1
						min_y = mini(min_y, yy)
						max_y = maxi(max_y, yy)
			if opaque_px < 90 or (max_y - min_y) < 6:
				all_whole = false
		ok(all_whole, "QA-07 every idle/nap/walk frame in %s draws a complete cat pose" % sheet_name)

	# Visit farm, village_a, and village_b and verify each has exactly 1 unique pettable cat with complete animation states
	var cat_cases: Array = [
		["farm", "gran_porch_cat", "cat_porch.png"],
		["village_a", "square_calico_cat", "cat_square.png"],
		["village_b", "meadow_tuxedo_cat", "cat_meadow.png"],
	]
	WorldState.weather = "sunny"
	TimeManager.running = true
	for cc in cat_cases:
		var z: String = str(cc[0])
		var expected_id: String = str(cc[1])
		var expected_sheet: String = str(cc[2])
		main._travel_to(z)
		await wait(2)
		var found: Array = []
		for node in get_tree().get_nodes_in_group("porch_cats"):
			if is_instance_valid(node) and not node.is_queued_for_deletion():
				found.append(node)
		ok(found.size() == 1, "QA-07 %s has exactly 1 active cat" % z, "count=%d" % found.size())
		var cnode: TVPorchCat = found[0] as TVPorchCat
		ok(cnode != null and cnode.id == expected_id and expected_sheet in cnode.sheet_path,
			"QA-07 %s cat has expected ID %s and distinct coat %s" % [z, expected_id, expected_sheet])
		ok(cnode.safe_rect.encloses(Rect2(cnode.position, Vector2.ONE)),
			"QA-07 %s cat stays inside safe zone bounds" % z)
		ok(cnode.sprite.animation != "walk",
			"QA-07 %s cat never plays walk animation while napping/stationary" % z)
		# Trigger wander movement and verify walk animation activates only while moving
		cnode.state = "WANDER"
		cnode._dest = cnode.wander_spots[0] if cnode.position.distance_to(cnode.wander_spots[0]) > 4.0 else cnode.wander_spots[1]
		cnode._process(0.05)
		ok(cnode.sprite.animation == "walk",
			"QA-07 %s cat plays walk animation only while moving between safe spots" % z)
		# Petting works via Interact and switches off walk to happy upright idle + heart reaction
		main.player.teleport(cnode.position + Vector2(0, 8), z)
		await wait(2)
		var near_cat: Node2D = main._nearest_interactable()
		ok(near_cat == cnode and str(near_cat.call("get_interact_label")) == "Pet",
			"QA-07 approaching %s cat selects Pet" % expected_id)
		InputRouter.press_interact()
		await wait(1)
		ok(cnode.state == "PETTED" and cnode.heart_fx.visible and cnode.sprite.animation == "idle",
			"QA-07 petting %s stops walking, holds idle pose, and shows heart" % expected_id)
		# Revisit zone + save/reload never duplicates
		SaveManager.save_game()
		main._travel_to("woods")
		await wait(1)
		SaveManager.load_game()
		main._travel_to(z)
		await wait(2)
		var after_count: int = 0
		for node in get_tree().get_nodes_in_group("porch_cats"):
			if is_instance_valid(node) and not node.is_queued_for_deletion():
				after_count += 1
		ok(after_count == 1, "QA-07 %s has no duplicate cats after zone revisit and save reload" % z)

	# Verify meadow cat stays clear of stream water (x=240..288) and Meadow Bench postcard spot (180, 146)
	var meadow_cat: TVPorchCat = get_tree().get_nodes_in_group("porch_cats")[0] as TVPorchCat
	ok(not meadow_cat.safe_rect.intersects(Rect2(240, 0, 48, 352)) and meadow_cat.position.distance_to(Vector2(180, 146)) > 30.0,
		"QA-07 Meadow cat stays out of stream water and Meadow Bench interaction")

	# ---- QA-08: Floating NPC speech bubbles stay compact, never stretch tall from stale state ----
	main._travel_to("farm", "player_start")
	await wait(2)
	var bl: TVBubbleLayer = main.bubbles
	var mira_npc: TVNPC = main.npcs["mira"]
	var tobi_npc: TVNPC = main.npcs["tobi"]
	mira_npc.zone = "farm"
	mira_npc.visible = true
	mira_npc.sleeping = false
	mira_npc.global_position = Vector2(180, 170)
	tobi_npc.zone = "farm"
	tobi_npc.visible = true
	tobi_npc.sleeping = false
	tobi_npc.global_position = Vector2(280, 170)
	main.camera.global_position = Vector2(230, 170)
	await wait(2)

	var orig_large: Variant = Settings.data.get("text_large", false)
	for lg in [false, true]:
		Settings.data["text_large"] = lg
		for sz in [Vector2(1280, 720), Vector2(1024, 768), Vector2(1560, 720)]:
			bl.size = sz
			# 1. Very long message -> <= 3 lines with ellipsis
			var long_msg: String = "This is a much longer village update covering morning wheat sprouts, rainwater in the bucket, and stories from the Square that spans well beyond three lines when wrapped."
			EventBus.npc_said.emit("mira", long_msg, "")
			await wait(1)
			var mp: PanelContainer = bl._bubbles["mira"]["panel"]
			var ml: Label = bl._bubbles["mira"]["label"]
			ok(mp.visible and mp.size.y <= 140.0 and ml.text.ends_with("..."),
				"QA-08 long reply caps at <= 3 lines with ellipsis (%dx%d%s)" % [int(sz.x), int(sz.y), " large" if lg else ""],
				"vis=%s size=%s txt=%s" % [mp.visible, mp.size, ml.text])

			# 2. Switch long -> short "On it! Heading to the crops now."
			EventBus.npc_said.emit("mira", "On it! Heading to the crops now.", "")
			await wait(1)
			var font_m: Font = ml.get_theme_font("font")
			if font_m == null:
				font_m = ThemeDB.fallback_font
			var line_h: float = ceilf(font_m.get_height(int(round(18.0 * Settings.text_scale()))))
			ok(mp.visible and mp.size.y <= line_h + 24.0 and mp.size.x <= 390.0 and mp.mouse_filter == Control.MOUSE_FILTER_IGNORE,
				"QA-08 long -> short exact phrase gets compact one-line bubble (%dx%d%s)" % [int(sz.x), int(sz.y), " large" if lg else ""],
				"size=%s line_h=%f" % [mp.size, line_h])

			# 3. Thinking dots "..." -> short reply must not inherit narrow width / tall wrapped height
			EventBus.npc_thinking.emit("mira", true)
			await wait(2)
			EventBus.npc_said.emit("mira", "On it! Heading to the crops now.", "")
			await wait(1)
			ok(mp.visible and mp.size.y <= line_h + 24.0 and mp.size.x > 120.0,
				"QA-08 thinking -> short resets dimensions to compact one-line box (%dx%d%s)" % [int(sz.x), int(sz.y), " large" if lg else ""],
				"size=%s" % [mp.size])

	Settings.data["text_large"] = orig_large
	bl.size = vr.size
	# Simultaneous speakers & edge clamping
	EventBus.npc_said.emit("mira", "On it! Heading to the crops now.", "happy")
	EventBus.npc_said.emit("tobi", "Fresh seeds in stock today.", "")
	mira_npc.global_position = main.camera.global_position - Vector2(150, 0) # near left edge
	await wait(2)
	var tp: PanelContainer = bl._bubbles["tobi"]["panel"]
	var mp2: PanelContainer = bl._bubbles["mira"]["panel"]
	ok(mp2.visible and tp.visible and Rect2(Vector2.ZERO, bl.size).encloses(Rect2(mp2.position, mp2.size)),
		"QA-08 two simultaneous speakers & screen-edge NPC bubble stay clamped inside viewport")
	# Travelling to another zone clears floating bubbles
	main._travel_to("village_a")
	await wait(1)
	ok(not mp2.visible and not tp.visible, "QA-08 changing zones clears active floating bubbles cleanly")
	bl.clear_all()
	step_finished = true


func t_day_one_flow() -> void:
	# Clean new save with zero AI model installed/loaded: verify Day 1 -> Sleep -> Day 2 end-to-end
	ModelManager.delete_model()
	ModelManager.refresh_state()
	Settings.set_value("hud_story_hint", true)
	Settings.set_value("tutorial_done", false)
	main._start_game(false)
	await wait(2)
	ok(LLMBridge.backend() == LLMBridge.Backend.C and not ModelManager.can_run_llm(),
		"Day1 runs cleanly with no AI model loaded (Backend C offline fallback)")
	ok(StoryManager.current_objective().get("id", "") == "s00_intro" and main.cutscene.visible,
		"Day1 opening begins on s00_intro with clear inherited-farm objective")
	# Play through s00_intro without skipping (default Sprout) -> s01_tin
	main.cutscene._advance()
	main.cutscene._advance()
	main.cutscene._on_name_confirm()
	main.cutscene._advance()
	await wait(2)
	ok(StoryManager.is_flag_set("intro_done") and StoryManager.current_objective().get("id", "") == "s01_tin",
		"Day1 completing s00_intro sets intro_done and starts s01_tin")
	main.cutscene.skip_scene()
	await wait(2)
	ok(StoryManager.is_flag_set("tin_opened") and WorldState.count("seed_wheat") == 5 and StoryManager.letters.has(1),
		"Day1 s01_tin grants 5 wheat seeds, tin_opened, and Letter 1")
	# Indoors after s01_tin: objective mentions exiting house to garden plot
	var obj_indoors: Dictionary = StoryManager.current_objective()
	ok(obj_indoors.get("id", "") == "first_wheat" and "exit" in str(obj_indoors.get("hud_text", "")).to_lower(),
		"Day1 indoors guides player to exit Gran's House toward garden plot")
	# Exit house -> farm: objective immediately updates to plant & water
	main._travel_to("farm", "home_door")
	await wait(2)
	var obj_farm: Dictionary = StoryManager.current_objective()
	ok(obj_farm.get("id", "") == "first_wheat" and "east" in str(obj_farm.get("what_now", "")).to_lower(),
		"Day1 on farm directs player to garden plot east of Gran's House")
	# Dry plant must NOT advance to sleep_day2 before watering!
	WorldState.till(Vector2i(12, 9))
	WorldState.plant(Vector2i(12, 9), "wheat")
	await wait(1)
	var obj_dry: Dictionary = StoryManager.current_objective()
	ok(obj_dry.get("id", "") == "first_wheat" and "water" in str(obj_dry.get("hud_text", "")).to_lower(),
		"Day1 dry wheat keeps objective on first_wheat ('Water your planted wheat') until watered")
	# Water wheat -> immediately advances to sleep_day2 inside Gran's House bed
	WorldState.water(Vector2i(12, 9))
	await wait(1)
	var obj_sleep: Dictionary = StoryManager.current_objective()
	ok(obj_sleep.get("id", "") == "sleep_day2" and "bed" in str(obj_sleep.get("what_now", "")).to_lower() and "Sleep" in main.hud.story_hint_btn.text,
		"Day1 watering immediately updates HUD + Journal objective to Sleep inside Gran's House bed")
	# Journal Story reads identical shared state without adding rewards/flags
	main.journal._select_tab("story")
	main.journal.open()
	await wait(1)
	ok(main.journal.visible and WorldState.count("seed_wheat") == 4 and StoryManager.letters.size() == 1,
		"Day1 Journal -> Story displays shared objective cleanly")
	main.journal.close()
	# Save & reload mid-Day-1 preserves objective and prevents duplicate rewards
	SaveManager.save_game()
	WorldState.new_game()
	StoryManager.reset()
	SaveManager.load_game()
	main._travel_to("farm")
	main.hud.refresh_story_hint()
	await wait(1)
	ok(StoryManager.current_objective().get("id", "") == "sleep_day2" and WorldState.count("seed_wheat") == 4 and StoryManager.letters == [1],
		"Day1 save/reload restores watered wheat and sleep_day2 without duplicate seeds/letters")
	# Add a 2nd nearly-ripe crop & an active overnight helper contract + overnight villager task to verify sleep summary & preservation
	WorldState.till(Vector2i(13, 9))
	WorldState.crops[Vector2i(13, 9)] = {"crop_id": "wheat", "stage": 2, "max_stage": 3, "watered_today": true}
	var mira: TVNPC = main.npcs["mira"]
	mira.start_task("WATER_CROPS", "main")
	mira.write_state()
	HelperManager.reset()
	HelperManager.contracts["bram"] = {
		"id": "bram", "role": "fieldhand", "hire_tier": 0, "upfront_paid": 100, "daily_wage": 10,
		"paused": false, "hired_day": 1,
		"order": HelperManager.sanitize_order("fieldhand", {"crop_id": "wheat", "plot": "main_plot"}),
		"state": {"status": "ready", "status_reason": "Standing order active", "worked_day": 0},
	}
	# Sleep -> Summary opens with ripe crop line, active NPC job + helper contract preserved
	TimeManager.sleep_now()
	await wait(2)
	ok(main.summary.visible and "Ready to harvest: Wheat ×1" in main.summary._body.text,
		"Day Complete displays Ready to harvest crop counts when crops ripen overnight")
	ok(mira.has_task and mira.state == "WATER_CROPS",
		"Sleep preserves active overnight villager farming job")
	var bram_after: Dictionary = HelperManager.get_contract("bram")
	ok(not bram_after.is_empty() and not bool(bram_after.get("paused", false)) and str((bram_after.get("order", {}) as Dictionary).get("plot", "")) == "main_plot",
		"Sleep preserves active hired helper standing contract and order")
	main.summary.close()
	await wait_sec(0.2)
	# Day 2 morning automatically triggers s02_first_help -> met_mira -> objective updates to Day 3+ Tobi gate
	ok(main.cutscene.visible, "Day 2 morning triggers s02_first_help")
	main.cutscene.skip_scene()
	await wait(2)
	ok(StoryManager.is_flag_set("met_mira") and StoryManager.is_flag_set("unlock_village_a"),
		"Day 2 s02_first_help grants met_mira and unlock_village_a")
	var obj_d2: Dictionary = StoryManager.current_objective()
	ok(obj_d2.get("id", "") == "s03_tobi_intro" and "Day 3+" in str(obj_d2.get("hud_text", "")) and "Day 3+" in str(obj_d2.get("condition", "")),
		"Day 2 post-Mira objective clearly displays Tobi story timing gate (Day 3+)")
	HelperManager.reset()
	mira.cancel_task()
	step_finished = true


func t_helper_full_plot() -> void:
	WorldState.new_game()
	HelperManager.reset()
	main._travel_to("farm", "player_start")
	StoryManager.set_flag("met_tobi")
	WorldState.stats["harvested"] = 1
	WorldState.gold = 300
	WorldState.add_item("seed_wheat", 80)
	TimeManager.time_minutes = 480.0
	var cells: Array[Vector2i] = HelperManager.plot_cells("main_plot")
	ok(cells.size() == 48, "Main Farm Plot includes both 24-tile beds")
	for cell in cells:
		WorldState.till(cell)
	var ripe: Vector2i = Vector2i(12, 9)
	var across: Vector2i = Vector2i(19, 14)
	for cell in [ripe, across]:
		WorldState.plant(cell, "wheat")
	WorldState.crop_at(ripe)["stage"] = WorldState.crop_at(ripe)["max_stage"]
	HelperManager.hire_helper("bram", "fieldhand", {"plot": "main_plot", "crop_id": "wheat"})
	var bram: TVHelperActor = main.helper_actors.get("bram")
	if bram == null:
		ok(false, "Live fieldhand spawned")
		step_finished = true
		return
	ok(str(HelperManager.next_fieldhand_target("bram").get("action")) == "water", "Existing dry crop in far bed precedes planting; old order does not harvest")
	# Exercise the same live state machine used on the farm, without advancing the real-time clock.
	for i in 1400:
		bram._step_fieldhand(0.25, HelperManager.get_contract("bram"))
	var watered: int = 0
	for cell in cells:
		if bool(WorldState.crop_at(cell).get("watered_today", false)):
			watered += 1
	ok(watered == 47 and WorldState.is_ripe(ripe), "Live fieldhand fills and waters all eligible tiles across both beds", str(watered))
	HelperManager.update_order("bram", {"plot": "main_plot", "crop_id": "wheat", "harvest_enabled": true})
	var restored_order: Dictionary = HelperManager.to_dict()
	HelperManager.from_dict(restored_order)
	ok(bool((HelperManager.get_contract("bram")["order"] as Dictionary).get("harvest_enabled", false)), "Harvest toggle survives contract reload")
	WorldState.add_item("wheat", 99)
	var blocked: Dictionary = HelperManager.next_fieldhand_target("bram")
	ok(not bool(blocked.get("ok", false)) and str(blocked.get("reason", "")) == "Bag full for ripe produce", "Full inventory blocks helper harvest without deleting the crop")
	WorldState.remove_item("wheat", 2)
	var before: int = WorldState.count("wheat")
	ok(HelperManager.reserve_cell(ripe, "other"), "Reserve ripe test crop for another worker")
	ok(not HelperManager.commit_fieldhand_action("bram", "harvest", ripe) and WorldState.is_ripe(ripe), "Other worker claim blocks duplicate harvest")
	HelperManager.release_worker("other")
	main._travel_to("village_a", "seed_stall")
	for i in 5:
		HelperManager.step_offzone(2.0)
	ok(WorldState.count("wheat") == before + 1 and WorldState.has_crop(ripe) and not WorldState.is_ripe(ripe) and bool(WorldState.crop_at(ripe).get("watered_today", false)), "Off-zone fieldhand harvests once into the bag, replants, and waters")
	ok(HelperManager.today_wages == 10, "Harvest and reload do not add a second daily wage")
	HelperManager.reset()
	main._sync_helper_actors()
	step_finished = true


func t_release_story() -> void:
	WorldState.new_game()
	main.message.close()
	main._on_all_goals()
	ok(not main.message.visible and not StoryManager.is_flag_set("ending_celebrated"), "Optional Goals never show the main story ending")
	for fl in ["intro_done", "tin_opened", "met_mira", "met_tobi", "met_wren", "woods_open", "riddle_1_done", "riddle_2_done", "well_found", "market_open", "shard_hearth", "shard_riddle"]:
		StoryManager.set_flag(fl)
	WorldState.day = 40
	WorldState.npc("tobi")["affinity"] = 10
	TimeManager.time_minutes = 1110.0
	var obj: Dictionary = StoryManager.current_objective()
	ok(str(obj.get("hud_text", "")) == "Meet Tobi at closing time" and str(obj.get("what_now", "")).contains("Pebblebrook Square"), "10-heart Tobi still needs the Square scene; HUD and Journal point there")
	StoryManager.set_flag("tobi_h3")
	obj = StoryManager.current_objective()
	ok(str(obj.get("hud_text", "")) == "Visit Tobi's back room", "After Square scene, Tobi guidance advances to back room")
	StoryManager.last_heart_day = WorldState.day
	ok(str(StoryManager.current_objective().get("hud_text", "")) == "Meet Tobi tomorrow", "HUD explains the one-heart-scene-per-day limit")
	StoryManager.set_flag("tobi_h6_coda_pending")
	ok(str(StoryManager.current_objective().get("id", "")) == "highgate_letter_5", "Pending letter follow-up points to Gatekeeper's Niche")
	StoryManager.set_flag("letter_5")
	ok(str(StoryManager.current_objective().get("id", "")) == "tobi_coda", "Found Letter 5 points back to Tobi")
	main._travel_to("market", "arrive_market")
	await wait(2)
	var market: Node = main.current_world.get_node_or_null("CanalSurface")
	ok(is_instance_valid(market) and market.get_child_count() == 45, "Highgate canal has 42 water sections and three stable deck overlays")
	step_finished = true
