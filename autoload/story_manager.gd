extends Node
## Deterministic, data-driven story state, flags, letters, nooks, keepsakes, perks, and scene runner state (08/09/10).
## Never modified by LLM free chat. All rewards and scene completions are idempotent.

var player_name: String = "Sprout"
var flags: Dictionary = {}
var flag_days: Dictionary = {}
var seen_scenes: Dictionary = {}
var pending_scenes: Array[String] = []
var active_scene: Dictionary = {}
var letters: Array[int] = []
var nooks: Array[int] = []
var rumors: Array[int] = []
var keepsakes: Array[String] = []
var perks: Array[String] = []
var granted_rewards: Dictionary = {}
var tone_counts: Dictionary = {"warm": 0, "playful": 0, "honest": 0}
var journal_story: Array[String] = []
var event_counts: Dictionary = {}
var active_event: String = ""
var last_event_day: int = 0
var last_heart_day: int = -10
var epilogue_focus: String = ""
var prev_weather: String = "sunny"
var tomorrow_weather: String = ""
var pending_reactions: Dictionary = {}
var foraged_today: Array[String] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	EventBus.day_started.connect(_on_day_started)
	reset()


func reset() -> void:
	player_name = "Sprout"
	flags = GameData.flags_default.duplicate(true)
	flag_days = {}
	seen_scenes = {}
	pending_scenes = []
	active_scene = {}
	letters = []
	nooks = []
	rumors = []
	keepsakes = []
	perks = []
	granted_rewards = {}
	tone_counts = {"warm": 0, "playful": 0, "honest": 0}
	journal_story = []
	event_counts = {}
	active_event = ""
	last_event_day = 0
	last_heart_day = -10
	epilogue_focus = ""
	prev_weather = "sunny"
	tomorrow_weather = "sunny"
	pending_reactions = {}
	foraged_today = []


func _on_day_started(day_num: int) -> void:
	foraged_today.clear()
	if is_flag_set("post_game") and day_num >= 29 and day_num % 28 == 0:
		EventBus.toast.emit("Tonight the Wayfinder Lantern shines for another annual Lantern Night!")


func is_foraged_today(forage_id: String) -> bool:
	return foraged_today.has(forage_id)


func mark_foraged_today(forage_id: String) -> void:
	if forage_id != "" and not foraged_today.has(forage_id):
		foraged_today.append(forage_id)


func set_player_name(raw_name: String) -> void:
	var cleaned: String = raw_name.strip_edges().left(12)
	player_name = cleaned if cleaned != "" else "Sprout"


func format_text(text: String) -> String:
	return text.replace("{player}", player_name)


# ---------------------------------------------------------------- flags & perks
func is_flag_set(flag_id: String) -> bool:
	return bool(flags.get(flag_id, false))


func set_flag(flag_id: String) -> void:
	if flag_id == "":
		return
	var was: bool = is_flag_set(flag_id)
	flags[flag_id] = true
	if not flag_days.has(flag_id):
		flag_days[flag_id] = WorldState.day
	if not was:
		EventBus.flag_changed.emit(flag_id, true)
	if flag_id in ["shard_hearth", "shard_ledger", "shard_riddle"]:
		recheck_shards()


func clear_flag(flag_id: String) -> void:
	if flag_id == "":
		return
	var was: bool = is_flag_set(flag_id)
	flags[flag_id] = false
	if was:
		EventBus.flag_changed.emit(flag_id, false)


func days_since_flag(flag_id: String) -> int:
	if not is_flag_set(flag_id):
		return -1
	return WorldState.day - int(flag_days.get(flag_id, WorldState.day))


func recheck_shards() -> void:
	if is_flag_set("shard_hearth") and is_flag_set("shard_ledger") and is_flag_set("shard_riddle"):
		if not is_flag_set("shards_all"):
			set_flag("shards_all")


func has_perk(perk_id: String) -> bool:
	return perks.has(perk_id)


func unlock_perk(perk_id: String) -> void:
	if perk_id == "" or perks.has(perk_id):
		return
	perks.append(perk_id)
	set_flag("perk_" + perk_id)
	EventBus.perk_unlocked.emit(perk_id)
	EventBus.toast.emit("Unlocked perk: " + perk_id.replace("_", " ").capitalize())


func has_keepsake(kid: String) -> bool:
	return keepsakes.has(kid)


func grant_keepsake(kid: String) -> void:
	if kid == "" or keepsakes.has(kid):
		return
	keepsakes.append(kid)
	EventBus.keepsake_added.emit(kid)
	var kd: Dictionary = GameData.keepsakes.get(kid, {})
	EventBus.toast.emit("Keepsake saved: " + str(kd.get("name", kid)))
	_check_cozy_log_completion()


func grant_letter(lid: int) -> void:
	if lid < 1 or lid > 8:
		return
	if not letters.has(lid):
		letters.append(lid)
		letters.sort()
		set_flag("letter_%d" % lid)
		EventBus.letter_found.emit(lid)
		var ld: Dictionary = GameData.letters.get(str(lid), {})
		var linked: String = str(ld.get("linked_npc", ""))
		if linked != "":
			queue_reaction(linked, "You found Gran's letter! She wrote for both of us.")
		EventBus.toast.emit("Letter %d saved to Journal!" % lid)
		_check_cozy_log_completion()


func add_rumor(nook_id: int) -> void:
	if nook_id < 1 or nook_id > 12 or rumors.has(nook_id):
		return
	rumors.append(nook_id)
	rumors.sort()


func has_nook(nook_id: int) -> bool:
	return nooks.has(nook_id)


func discover_nook(nook_id: int) -> bool:
	if nook_id < 1 or nook_id > 12 or nooks.has(nook_id):
		return false
	nooks.append(nook_id)
	nooks.sort()
	set_flag("nook_%02d" % nook_id)
	var nd: Dictionary = get_nook_data(nook_id)
	var key: String = "nook:%d" % nook_id
	if not granted_rewards.has(key):
		granted_rewards[key] = true
		apply_effects(nd.get("rewards", []), "")
	var linked: String = str(nd.get("linked_npc", ""))
	if linked != "":
		WorldState.change_affinity(linked, 1)
		queue_reaction(linked, "You found %s! One of Mari's quiet corners." % str(nd.get("name", "a nook")))
	EventBus.nook_found.emit(nook_id)
	EventBus.toast.emit("Discovered Nook: " + str(nd.get("name", "")))
	# Progress milestones (10 section 3.3)
	if nooks.size() >= 4 and not granted_rewards.has("milestone:nooks_4"):
		granted_rewards["milestone:nooks_4"] = true
		grant_keepsake("nosy_neighbor_badge")
	if nooks.size() >= 8 and not granted_rewards.has("milestone:nooks_8"):
		granted_rewards["milestone:nooks_8"] = true
		unlock_perk("nook_map")
	_check_cozy_log_completion()
	return true


func get_nook_data(nook_id: int) -> Dictionary:
	for entry in GameData.hidden_places:
		var d: Dictionary = entry
		if int(d.get("id", 0)) == nook_id:
			return d
	return {}


func add_journal_story(text: String) -> void:
	if text == "" or journal_story.has(text):
		return
	journal_story.append(text)


func queue_reaction(npc_id: String, text: String) -> void:
	if npc_id == "" or text == "":
		return
	if not pending_reactions.has(npc_id):
		pending_reactions[npc_id] = text


func pop_reaction(npc_id: String) -> String:
	var r: String = str(pending_reactions.get(npc_id, ""))
	if r != "":
		pending_reactions.erase(npc_id)
	return r


func _check_cozy_log_completion() -> void:
	if granted_rewards.has("milestone:cozy_100"):
		return
	if nooks.size() < 12 or letters.size() < 8 or keepsakes.size() < 15:
		return
	for i in range(1, 21):
		if not is_flag_set("sq%02d_done" % i):
			return
	for id in GameData.villager_ids():
		if int(WorldState.npc(id).get("affinity", 0)) < 10:
			return
	granted_rewards["milestone:cozy_100"] = true
	grant_keepsake("tin_bell_charm")
	add_journal_story("Cozy Log 100%: The valley kept showing up.")


# ---------------------------------------------------------------- scenes & idempotent rewards
func is_scene_seen(scene_id: String) -> bool:
	return bool(seen_scenes.get(scene_id, false))


func queue_scene(scene_id: String) -> void:
	if scene_id == "" or is_scene_seen(scene_id) or pending_scenes.has(scene_id):
		return
	pending_scenes.append(scene_id)


func can_trigger_scene(scene_id: String, current_zone: String, companion_id: String = "") -> bool:
	var sc: Dictionary = GameData.scenes.get(scene_id, {})
	if sc.is_empty() or is_scene_seen(scene_id):
		return false
	var z: String = str(sc.get("zone", "any"))
	if z != "any" and z != current_zone:
		return false
	if bool(sc.get("is_heart", false)) and WorldState.day <= last_heart_day:
		return false
	var w: Dictionary = sc.get("when", {})
	if WorldState.day < int(w.get("day_min", 1)):
		return false
	if w.has("time_min") and TimeManager.time_minutes < float(w["time_min"]):
		return false
	if w.has("time_max") and TimeManager.time_minutes > float(w["time_max"]):
		return false
	if w.has("weather") and WorldState.weather != str(w["weather"]):
		return false
	for fl in w.get("flags", []):
		if not is_flag_set(str(fl)):
			return false
	for nfl in w.get("not_flags", []):
		if is_flag_set(str(nfl)):
			return false
	var aff_req: Dictionary = w.get("min_affinity", {})
	for nid in aff_req.keys():
		if int(WorldState.npc(str(nid)).get("affinity", 0)) < int(aff_req[nid]):
			return false
	if scene_id == "s10_well_found" and companion_id == "":
		return false
	if scene_id == "s11_clear_road" and days_since_flag("cart_repair_started") < 1:
		return false
	if scene_id == "mq01_cart_deliver" and WorldState.count("wood") < 6:
		return false
	return true


func next_auto_scene(current_zone: String, companion_id: String = "") -> String:
	var candidates: Array[Dictionary] = []
	for sid in GameData.scenes.keys():
		# mq01_cart_deliver and s11_clear_road and s10_well_found trigger from dedicated interactions/markers
		if str(sid) in ["mq01_cart_deliver", "s11_clear_road", "s10_well_found"]:
			continue
		if can_trigger_scene(str(sid), current_zone, companion_id):
			var sc: Dictionary = GameData.scenes[sid]
			candidates.append({"id": str(sid), "prio": int(sc.get("priority", 50))})
	if candidates.is_empty():
		return ""
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["prio"]) > int(b["prio"]))
	return str(candidates[0]["id"])


func record_tone(tone: String) -> void:
	if tone_counts.has(tone):
		tone_counts[tone] = int(tone_counts[tone]) + 1


func finish_scene(scene_id: String, skipped: bool = false) -> void:
	var sc: Dictionary = GameData.scenes.get(scene_id, {})
	if sc.is_empty():
		return
	var reward_key: String = "scene:" + scene_id
	if not is_scene_seen(scene_id) and not granted_rewards.has(reward_key):
		granted_rewards[reward_key] = true
		# If skipped, ensure default choice effects are applied if no choice was recorded yet
		if skipped:
			var chosen: Dictionary = active_scene.get("chosen", {})
			var steps: Array = sc.get("steps", [])
			for idx in steps.size():
				var st: Dictionary = steps[idx]
				if str(st.get("type", "")) == "choice" and not chosen.has(str(idx)):
					var opts: Array = st.get("options", [])
					var pick_idx: int = clampi(int(sc.get("default_choice", 0)), 0, maxi(0, opts.size() - 1))
					if pick_idx < opts.size():
						var opt: Dictionary = opts[pick_idx]
						if opt.has("tone"):
							record_tone(str(opt["tone"]))
						apply_effects(opt.get("effects", []), "")
				elif str(st.get("type", "")) == "name_entry" and player_name == "Sprout":
					set_player_name("Sprout")
		apply_effects(sc.get("on_complete", []), "")
	seen_scenes[scene_id] = true
	pending_scenes.erase(scene_id)
	if bool(sc.get("is_heart", false)):
		last_heart_day = WorldState.day
	var recap: String = str(sc.get("recap", ""))
	if recap != "":
		add_journal_story(recap)
	active_scene = {}
	EventBus.scene_finished.emit(scene_id, skipped)


func apply_effects(effects: Array, unique_key: String = "") -> void:
	if unique_key != "":
		if granted_rewards.has(unique_key):
			return
		granted_rewards[unique_key] = true
	for e in effects:
		var ed: Dictionary = e
		match str(ed.get("type", "")):
			"flag":
				set_flag(str(ed.get("id", "")))
			"clear_flag":
				clear_flag(str(ed.get("id", "")))
			"give_item", "item":
				WorldState.add_item(str(ed.get("id", "")), int(ed.get("n", 1)))
			"take_item":
				WorldState.remove_item(str(ed.get("id", "")), int(ed.get("n", 1)))
			"gold":
				WorldState.add_gold(int(ed.get("n", 0)))
			"give_keepsake", "keepsake":
				grant_keepsake(str(ed.get("id", "")))
			"perk":
				unlock_perk(str(ed.get("id", "")))
			"letter":
				grant_letter(int(ed.get("id", 0)))
			"nook":
				discover_nook(int(ed.get("id", 0)))
			"rumor":
				add_rumor(int(ed.get("nook", 0)))
			"affinity":
				WorldState.change_affinity(str(ed.get("npc", "")), int(ed.get("n", 1)))
			"mood":
				WorldState.change_mood(str(ed.get("npc", "")), int(ed.get("n", 1)))
			"all_mood":
				for id in GameData.villager_ids():
					WorldState.change_mood(id, int(ed.get("n", 1)))
			"memory":
				WorldState.add_memory(str(ed.get("npc", "")), str(ed.get("text", "")))
			"unlock":
				set_flag("unlock_" + str(ed.get("id", "")))
			"start_quest":
				QuestManager.start_quest(str(ed.get("id", "")))
			"complete_quest":
				QuestManager.complete_quest(str(ed.get("id", "")))
			"journal_story":
				add_journal_story(str(ed.get("text", "")))
			"epilogue_focus":
				epilogue_focus = str(ed.get("value", "mira"))
			"set_branch":
				active_scene["branch"] = str(ed.get("value", ""))
			"if_flag":
				var cond_flag: String = str(ed.get("flag", ""))
				if is_flag_set(cond_flag):
					apply_effects(ed.get("then", []), "")
				else:
					apply_effects(ed.get("else", []), "")


# ---------------------------------------------------------------- weather & daily events
func roll_weather_for_day(next_day: int) -> String:
	prev_weather = WorldState.weather
	# Scripted weather days (09 section 2.1): Days 5, 12, 15, 20 rainy; 27, 28 sunny.
	if next_day in [5, 12, 15, 20]:
		tomorrow_weather = "rainy"
	elif next_day in [27, 28]:
		tomorrow_weather = "sunny"
	else:
		tomorrow_weather = "rainy" if _rng.randf() < GameData.price("rain_chance", 0.3) else "sunny"
	return tomorrow_weather


func roll_daily_event() -> String:
	active_event = ""
	if WorldState.day <= 1 or WorldState.day == last_event_day:
		return ""
	for ev in GameData.events:
		var ed: Dictionary = ev
		var eid: String = str(ed.get("id", ""))
		if int(event_counts.get(eid, 0)) >= int(ed.get("max_triggers", 3)):
			continue
		if WorldState.day < int(ed.get("day_min", 1)):
			continue
		if bool(ed.get("market_day", false)) and WorldState.day % 7 != 0:
			continue
		if bool(ed.get("non_festival", false)) and WorldState.day >= 27 and not is_flag_set("festival_done"):
			continue
		if bool(ed.get("after_rain", false)) and prev_weather != "rainy":
			continue
		var wreq: String = str(ed.get("weather", "any"))
		if wreq != "any" and WorldState.weather != wreq:
			continue
		var ok: bool = true
		for fl in ed.get("req_flags", []):
			if not is_flag_set(str(fl)):
				ok = false
				break
		if not ok:
			continue
		if ed.has("req_keepsake") and not has_keepsake(str(ed["req_keepsake"])):
			continue
		var ma: Dictionary = ed.get("min_affinity", {})
		for nid in ma.keys():
			if int(WorldState.npc(str(nid)).get("affinity", 0)) < int(ma[nid]):
				ok = false
				break
		if not ok:
			continue
		if _rng.randf() < float(ed.get("odds", 0.1)):
			active_event = eid
			event_counts[eid] = int(event_counts.get(eid, 0)) + 1
			last_event_day = WorldState.day
			_apply_daily_event_effect(ed)
			EventBus.event_triggered.emit(eid)
			return eid
	return ""


func _apply_daily_event_effect(ed: Dictionary) -> void:
	match str(ed.get("effect", "")):
		"all_mood_1":
			for id in GameData.villager_ids():
				WorldState.change_mood(id, 1)
		"mailbox_cake":
			set_flag("mailbox_has_cake")
		"flash_sale":
			set_flag("today_flash_sale")
		"pim_rumor":
			for entry in GameData.hidden_places:
				var nid: int = int((entry as Dictionary).get("id", 0))
				if not has_nook(nid) and not rumors.has(nid):
					add_rumor(nid)
					break


func tone_summary() -> String:
	return "Your style: Warm %d / Playful %d / Honest %d" % [
		int(tone_counts.get("warm", 0)), int(tone_counts.get("playful", 0)), int(tone_counts.get("honest", 0))]


func _objective_dict(id: String, stage: String, hud_text: String, happened: String, now_txt: String, who_where: String, cond: String = "") -> Dictionary:
	return {
		"id": id,
		"stage": stage,
		"hud_text": hud_text,
		"what_happened": happened,
		"what_now": now_txt,
		"who_where": who_where,
		"condition": cond,
	}


func _mq01_objective() -> Dictionary:
	var mq: Dictionary = QuestManager.quests.get("MQ01", {})
	var step_idx: int = int(mq.get("step_idx", 0))
	var wait_left: int = int(mq.get("wait_left", 0))
	if not is_flag_set("mq01_started"):
		if not is_flag_set("tobi_h3"):
			var tobi_aff: int = int(WorldState.npc("tobi").get("affinity", 0))
			return _objective_dict(
				"befriend_tobi_highgate",
				"Act III: Opening the Valley",
				"Befriend Tobi for Highgate road",
				"The Hushwood trail is open, and brambles still block the eastern road past Meadow Outskirts.",
				"Chat and gift Tobi to 3 Hearts, then meet him in the evening to start fixing his cart.",
				"Tobi · Pebblebrook Square",
				"Need Tobi Hearts %d/3 · Day 6+ after 17:00" % tobi_aff
			)
		return _objective_dict(
			"start_mq01",
			"Act III: Opening the Valley",
			"Help Tobi repair his cart",
			"Tobi is ready to fix his delivery cart for the eastern bramble road.",
			"Talk to Tobi in Pebblebrook Square and accept his cart-repair quest.",
			"Tobi · Pebblebrook Square"
		)
	if is_flag_set("cart_repair_started") and not is_flag_set("market_open"):
		var days_since_repair: int = days_since_flag("cart_repair_started")
		# Recovery for stuck saves: if at least 1 night has passed since repair started,
		# the wait is complete even if step_idx/wait_left haven't been updated properly
		if days_since_repair >= 1:
			return _objective_dict(
				"mq01_clear_road",
				"Act III: Opening the Valley",
				"Clear the Highgate road with Tobi",
				"Tobi's cart axle finished setting overnight.",
				"Walk to the eastern bramble road in Meadow Outskirts to clear the path into Highgate Market.",
				"Tobi · East road, Meadow Outskirts"
			)
		# Normal flow: show "Sleep 1 night" if wait is still active
		if wait_left > 0 or step_idx <= 2:
			return _objective_dict(
				"mq01_wait",
				"Act III: Opening the Valley",
				"Sleep 1 night for Tobi's cart",
				"You delivered six Hushwood timber pieces to brace Tobi's cart axle.",
				"Rest in Gran's bed overnight so the repaired axle can set.",
				"Gran's House bed → Highgate road tomorrow",
				"Axle sets after sleeping overnight (%d night%s left)" % [maxi(1, wait_left), "s" if maxi(1, wait_left) > 1 else ""]
			)
		return _objective_dict(
			"mq01_clear_road",
			"Act III: Opening the Valley",
			"Clear the Highgate road with Tobi",
			"Tobi's cart axle finished setting overnight.",
			"Walk to the eastern bramble road in Meadow Outskirts to clear the path into Highgate Market.",
			"Tobi · East road, Meadow Outskirts"
		)
	var wood_have: int = WorldState.count("wood")
	if wood_have < 6 and step_idx == 0:
		return _objective_dict(
			"mq01_wood",
			"Act III: Opening the Valley",
			"Gather wood for Tobi's cart (%d/6)" % wood_have,
			"Tobi needs six pieces of fallen wood to brace his broken cart wheel.",
			"Forage fallen branches in The Hushwood north of Meadow Outskirts (%d/6 gathered)." % wood_have,
			"The Hushwood forest floor → Tobi"
		)
	return _objective_dict(
		"mq01_deliver",
		"Act III: Opening the Valley",
		"Bring 6 wood to Tobi",
		"You gathered all six pieces of wood needed for Tobi's cart.",
		"Visit Tobi in Pebblebrook Square and deliver the wood so he can mend the axle.",
		"Tobi · Pebblebrook Square"
	)


## State-driven main story guidance strictly following real flags, scenes, and MQ01 state (QA-06).
func current_objective() -> Dictionary:
	if is_flag_set("epilogue_done") or is_flag_set("post_game"):
		return _objective_dict(
			"post_game",
			"Epilogue: Quiet Valley Days",
			"Farm, hire helpers & explore",
			"You restored Gran Mari's Marigold Acre, opened Pebblebrook's valley roads, and celebrated Lantern Night together.",
			"Main story complete! Keep growing crops, hiring helpers, finding all 12 Hidden Places, or taking optional Side Quests.",
			"Optional Free Play · All Pebblebrook Valley",
			"No deadline — play at your own pace"
		)
	if is_flag_set("festival_done"):
		return _objective_dict(
			"s17_epilogue",
			"Act V: Dawn After Lantern Night",
			"Read morning notes on Marigold Acre",
			"Everyone gathered in Pebblebrook Square to light the Wayfinder Lantern.",
			"Step out onto Marigold Acre in the morning glow to finish this chapter.",
			"Marigold Acre"
		)
	if is_flag_set("shards_all") and is_flag_set("crop_show_done"):
		var wait_d: String = "" if WorldState.day >= 28 else "Begins Day 28+ (currently Day %d)" % WorldState.day
		return _objective_dict(
			"s16_lantern_night",
			"Act IV: Lantern Night",
			"Gather for Lantern Night",
			"All three Wayfinder Shards hum together and Pebblebrook's Crop Show is done.",
			"Come to Pebblebrook Square or Marigold Acre once Day 28 arrives for Lantern Night.",
			"Pebblebrook Square / Marigold Acre",
			wait_d
		)
	if is_flag_set("festival_announced") and not is_flag_set("crop_show_done"):
		var wait_cs: String = "" if WorldState.day >= 27 else "Held Day 27+ in Pebblebrook Square (currently Day %d)" % WorldState.day
		return _objective_dict(
			"s15_crop_show",
			"Act IV: Before Lantern Night",
			"Attend Pebblebrook Crop Show",
			"Mira announced the autumn festival and upcoming Lantern Night.",
			"Visit Pebblebrook Square on Day 27+ for the Crop Show.",
			"Pebblebrook Square",
			wait_cs
		)
	if is_flag_set("shards_all") and not is_flag_set("festival_announced"):
		var wait_fa: String = "" if WorldState.day >= 22 else "Festival preparations begin Day 22+ (currently Day %d)" % WorldState.day
		return _objective_dict(
			"s13_festival_announce",
			"Act IV: Waiting for the Festival",
			"Return for festival announcement",
			"All three Wayfinder Shards have been found and set in motion.",
			"Check in around Marigold Acre or Pebblebrook Square on Day 22+.",
			"Mira · Marigold Acre / Pebblebrook Square",
			wait_fa
		)
	if not is_flag_set("intro_done"):
		return _objective_dict(
			"s00_intro",
			"Prologue: Inherited Farm",
			"Read Gran Mari's welcome note",
			"You inherited Gran Mari's farm, Marigold Acre.",
			"Finish reading Gran's opening letter inside Gran's House.",
			"Gran's House · Marigold Acre"
		)
	if not is_flag_set("tin_opened"):
		return _objective_dict(
			"s01_tin",
			"Prologue: Plant First",
			"Open Gran's starter seed tin",
			"You arrived at Marigold Acre to get Gran Mari's farm growing and meet the neighbors.",
			"Check the kitchen table inside Gran's House to open her seed tin.",
			"Gran's House · Marigold Acre"
		)
	if not is_flag_set("met_mira"):
		var has_watered_crop: bool = int(WorldState.stats.get("harvested", 0)) > 0
		if not has_watered_crop:
			for c_cell in WorldState.crops.keys():
				if bool((WorldState.crops[c_cell] as Dictionary).get("watered_today", false)):
					has_watered_crop = true
					break
		if WorldState.day < 2:
			if not has_watered_crop:
				if not WorldState.crops.is_empty():
					return _objective_dict(
						"first_wheat",
						"Act I: First Sprouts",
						"Water your planted wheat",
						"You planted Wheat in the Marigold Acre garden plot, and it needs water to grow overnight.",
						"Select Water in the hotbar, face your planted Wheat, and press Action until the soil turns dark.",
						"Garden plot east of Gran's House · Marigold Acre",
						"Only watered crops grow overnight when you sleep"
					)
				var indoors_now: bool = ZoneManager.current_zone == "interior"
				return _objective_dict(
					"first_wheat",
					"Act I: First Sprouts",
					"Exit house & plant wheat" if indoors_now else "Plant & water your first wheat",
					"You inherited Gran Mari's farm and opened her starter seed tin (5 Wheat seeds).",
					"Exit through the bottom doorway of Gran's House, then use Hoe, Seeds, and Water on the garden plot east of the house." if indoors_now else "Select Hoe on the outlined garden plot east of Gran's House, plant Wheat seeds with Seeds, and water them with Water.",
					"Gran's House doorway → Marigold Acre garden plot" if indoors_now else "Garden plot east of Gran's House · Marigold Acre",
					"Plant and water at least 1 Wheat tile before sleeping"
				)
			return _objective_dict(
				"sleep_day2",
				"Act I: First Sprouts",
				"Sleep in Gran's House bed",
				"Your first wheat patch is planted and watered on Marigold Acre.",
				"Enter Gran's House (Enter at the front door) and interact with the bed (Sleep) in the northwest corner.",
				"Gran's House bed · Marigold Acre",
				"Sleep overnight to grow watered wheat and meet Mira on Day 2"
			)
		return _objective_dict(
			"s02_first_help",
			"Act I: First Sprouts",
			"Meet Mira on Marigold Acre",
			"Morning light has reached Day 2 on Marigold Acre.",
			"Step outside onto Marigold Acre to meet Mira, your next-door farmer.",
			"Mira · Marigold Acre"
		)
	if not is_flag_set("met_tobi"):
		var day3_ready: bool = WorldState.day >= 3
		return _objective_dict(
			"s03_tobi_intro",
			"Act I: Meeting the Square",
			"Visit Tobi's seed stall" if day3_ready else "Visit Tobi in Square (Day 3+)",
			"Mira showed you how neighbors lend a hand on Marigold Acre.",
			"Walk east along the farm path past the pond into Pebblebrook Square to meet Tobi at his seed stall." if day3_ready else "Ask Mira for help (Talk → Ask for help), water Day 2 crops, explore Pebblebrook Square east of the pond, and sleep until Day 3 to meet Tobi.",
			"Tobi · Pebblebrook Square",
			"" if day3_ready else "Tobi's story welcome unlocks on Day 3+ (currently Day %d)" % WorldState.day
		)
	if not is_flag_set("met_wren"):
		var ready_wren: bool = WorldState.day >= 4 and TimeManager.time_minutes >= 1050.0
		var cond_wren: String = ""
		if WorldState.day < 4:
			cond_wren = "Wait for Day 4+ after 5:30 PM (17:30)"
		elif TimeManager.time_minutes < 1050.0:
			cond_wren = "Visit after 5:30 PM (17:30) — currently %s" % TimeManager.clock_string()
		return _objective_dict(
			"s04_wren_intro",
			"Act I: Edge of the Woods",
			"Meet Wren at Meadow bench" if ready_wren else "Meet Wren at Meadow bench (5:30 PM+)",
			"You met Mira and visited Tobi's seed stall in Pebblebrook Square.",
			"Follow the road east of Pebblebrook Square to Meadow Outskirts and visit the wooden bench at dusk.",
			"Wren · Meadow Outskirts bench",
			cond_wren
		)
	if not is_flag_set("woods_open"):
		return _objective_dict(
			"s08_woods_open",
			"Act II: The Northern Trail",
			"Open The Hushwood gate with Wren",
			"You met Old Wren on the Meadow Outskirts bench.",
			"Cross Whistling Bridge in Meadow Outskirts, then turn north just past the bridge. Follow the stream up to Wren’s gate. The east road leads to Highgate instead.",
			"Wren · North gate, Meadow Outskirts",
			"" if WorldState.day >= 8 else "Available Day 8+ (currently Day %d)" % WorldState.day
		)
	if is_flag_set("mq01_started") and not is_flag_set("market_open"):
		return _mq01_objective()
	if not is_flag_set("riddle_1_done"):
		return _objective_dict(
			"riddle_1",
			"Act III: Gran's Clues",
			"Listen at Whistling Bridge at dusk",
			"The Hushwood gate is open, and Wren shared hints about dusk landmarks.",
			"Stand on Whistling Bridge in Meadow Outskirts at dusk (17:00+) and Listen.",
			"Whistling Bridge · Meadow Outskirts",
			"" if TimeManager.time_minutes >= 1020.0 else "Requires dusk (17:00+) — currently %s" % TimeManager.clock_string()
		)
	if not is_flag_set("riddle_2_done"):
		var wren_aff: int = int(WorldState.npc("wren").get("affinity", 0))
		return _objective_dict(
			"riddle_2",
			"Act III: Gran's Clues",
			"Visit Three Stones in The Hushwood",
			"Whistling Bridge revealed Gran's fourth letter and first meadow riddle.",
			"Investigate Three Stones deep in The Hushwood at dusk (or talk with Wren at 3+ Hearts on Day 9+ dusk).",
			"Three Stones · The Hushwood (Wren Hearts %d/3)" % wren_aff,
			"" if TimeManager.time_minutes >= 1020.0 else "Best investigated at dusk (17:00+)"
		)
	if not is_flag_set("well_found"):
		return _objective_dict(
			"s10_well_found",
			"Act III: Company at the Well",
			"Bring a friend to Lantern Well",
			"Both meadow and forest riddles pointed deeper into The Hushwood.",
			"Ask Mira, Tobi, or Wren to follow you via Chat, then approach Lantern Well together.",
			"Lantern Well · North Hushwood (needs 1 companion)",
			"" if WorldState.day >= 16 else "Unlocks Day 16+ (currently Day %d)" % WorldState.day
		)
	if not is_flag_set("market_open"):
		return _mq01_objective()
	if not is_flag_set("shard_ledger") and is_flag_set("tobi_h6_coda_pending"):
		if not is_flag_set("letter_5"):
			return _objective_dict(
				"highgate_letter_5",
				"Act IV: Highgate & the Ledger",
				"Search Highgate Gatekeeper's Niche",
				"Highgate Market is open, and Tobi needs proof from Gran's past records.",
				"Inspect Gatekeeper's Niche near the Highgate gatehouse wall to recover Gran's fifth letter.",
				"Gatekeeper's Niche · Highgate Market"
			)
		return _objective_dict(
			"tobi_coda",
			"Act IV: Highgate & the Ledger",
			"Show Gran's Letter 5 to Tobi",
			"You found Gran Mari's fifth letter in Highgate's Gatekeeper Niche.",
			"Open Chat with Tobi and choose 'Show Gran's Letter 5'.",
			"Tobi · Pebblebrook Square"
		)
	# Resolve the next scene, not just the friendship score.
	var next_steps: Array[Dictionary] = []
	if not is_flag_set("shard_ledger"):
		if not is_flag_set("tobi_h3"):
			next_steps.append(_shard_step("tobi", "t_h3", "Meet Tobi at closing time", "Pebblebrook Square"))
		elif not is_flag_set("tobi_h6"):
			next_steps.append(_shard_step("tobi", "t_h6", "Visit Tobi's back room", "Tobi's shop back room · Pebblebrook Square"))
		else:
			next_steps.append({"hint": "Check in with Tobi", "detail": "Check Tobi's Chat about Gran's ledger in Pebblebrook Square.", "ready": true})
	if not is_flag_set("shard_hearth"):
		if not is_flag_set("mira_h3"):
			next_steps.append(_shard_step("mira", "m_h3", "Meet Mira on the farm", "Marigold Acre"))
		elif not is_flag_set("offer_refused"):
			next_steps.append({"hint": "Hear Quill's offer", "detail": "Look for Quill in Pebblebrook, then check Marigold Acre for his offer from Day 14 onward.", "ready": WorldState.day >= 14})
		else:
			next_steps.append(_shard_step("mira", "m_h6", "Visit Mira's cottage", "Mira's cottage · Pebblebrook Square"))
	if not is_flag_set("shard_riddle"):
		if not is_flag_set("wren_h3"):
			next_steps.append(_shard_step("wren", "w_h3", "Meet Wren at Three Stones", "Three Stones · The Hushwood"))
		else:
			next_steps.append(_shard_step("wren", "w_h6", "Visit Wren's cottage", "Wren's cottage · Pebblebrook Square"))
	var chosen: Dictionary = next_steps[0] if not next_steps.is_empty() else {"hint": "Return to Gran's House"}
	var details: PackedStringArray = []
	for item in next_steps:
		if bool(item.get("ready", false)) and not bool(chosen.get("ready", false)):
			chosen = item
		details.append(str(item.get("detail", "")))
	return _objective_dict(
		"gather_shards", "Act IV: Three Living Shards", str(chosen["hint"]),
		"The lantern won't light with an empty hook. Mira, Tobi and Wren each carry part of what Gran left behind.",
		"\n".join(details) if not details.is_empty() else "Take the three shards back to Gran's House.",
		"Pebblebrook Valley"
	)


func _shard_step(npc_id: String, scene_id: String, hint: String, where: String) -> Dictionary:
	var rules: Dictionary = (GameData.scenes.get(scene_id, {}) as Dictionary).get("when", {})
	var name_text: String = npc_id.capitalize()
	var minimum: int = int((rules.get("min_affinity", {}) as Dictionary).get(npc_id, 0))
	var affinity: int = int(WorldState.npc(npc_id).get("affinity", 0))
	var min_day: int = int(rules.get("day_min", 1))
	var from_min: int = int(rules.get("time_min", 0))
	var until_min: int = int(rules.get("time_max", 1440))
	var timing: String = " after %02d:%02d" % [from_min / 60, from_min % 60] if from_min > 0 else ""
	if until_min < 1440:
		timing += " before %02d:%02d" % [until_min / 60, until_min % 60]
	var detail: String = "%s: %s%s." % [name_text, where, timing]
	if affinity < minimum:
		return {"hint": "Reach %d hearts with %s" % [minimum, name_text], "detail": "%s Reach %d hearts first (%d/%d)." % [detail, minimum, affinity, minimum], "ready": false}
	if WorldState.day < min_day:
		return {"hint": "Meet %s from Day %d" % [name_text, min_day], "detail": "%s Available Day %d onward." % [detail, min_day], "ready": false}
	if WorldState.day <= last_heart_day or TimeManager.time_minutes > until_min:
		return {"hint": "Meet %s tomorrow" % name_text, "detail": "%s Come back tomorrow." % detail, "ready": false}
	return {"hint": hint, "detail": detail, "ready": TimeManager.time_minutes >= from_min}


# ---------------------------------------------------------------- persistence
func to_dict() -> Dictionary:
	var set_flags: Array[String] = []
	for k in flags.keys():
		if bool(flags[k]):
			set_flags.append(str(k))
	set_flags.sort()
	return {
		"player_name": player_name,
		"flags": set_flags,
		"flag_days": flag_days.duplicate(),
		"seen_scenes": seen_scenes.keys(),
		"pending_scenes": pending_scenes.duplicate(),
		"active_scene": active_scene.duplicate(true),
		"letters": letters.duplicate(),
		"nooks": nooks.duplicate(),
		"rumors": rumors.duplicate(),
		"keepsakes": keepsakes.duplicate(),
		"perks": perks.duplicate(),
		"granted_rewards": granted_rewards.keys(),
		"tone_counts": tone_counts.duplicate(),
		"journal_story": journal_story.duplicate(),
		"event_counts": event_counts.duplicate(),
		"active_event": active_event,
		"last_event_day": last_event_day,
		"last_heart_day": last_heart_day,
		"epilogue_focus": epilogue_focus,
		"prev_weather": prev_weather,
		"tomorrow_weather": tomorrow_weather,
		"pending_reactions": pending_reactions.duplicate(),
		"foraged_today": foraged_today.duplicate(),
	}


func from_dict(d: Dictionary) -> void:
	reset()
	set_player_name(str(d.get("player_name", "Sprout")))
	for fl in d.get("flags", []):
		flags[str(fl)] = true
	var fd: Dictionary = d.get("flag_days", {})
	for k in fd.keys():
		flag_days[str(k)] = int(fd[k])
	for s in d.get("seen_scenes", []):
		seen_scenes[str(s)] = true
	for ps in d.get("pending_scenes", []):
		pending_scenes.append(str(ps))
	var act: Variant = d.get("active_scene", {})
	if act is Dictionary:
		active_scene = (act as Dictionary).duplicate(true)
	for lid in d.get("letters", []):
		var li: int = int(lid)
		if not letters.has(li):
			letters.append(li)
	for nid in d.get("nooks", []):
		var ni: int = int(nid)
		if not nooks.has(ni):
			nooks.append(ni)
	for rid in d.get("rumors", []):
		var ri: int = int(rid)
		if not rumors.has(ri):
			rumors.append(ri)
	for kid in d.get("keepsakes", []):
		var ks: String = str(kid)
		if not keepsakes.has(ks):
			keepsakes.append(ks)
	for pid in d.get("perks", []):
		var ps2: String = str(pid)
		if not perks.has(ps2):
			perks.append(ps2)
	for rk in d.get("granted_rewards", []):
		granted_rewards[str(rk)] = true
	var tc: Dictionary = d.get("tone_counts", {})
	for tk in tone_counts.keys():
		tone_counts[tk] = int(tc.get(tk, 0))
	for jl in d.get("journal_story", []):
		journal_story.append(str(jl))
	var ec: Dictionary = d.get("event_counts", {})
	for ek in ec.keys():
		event_counts[str(ek)] = int(ec[ek])
	active_event = str(d.get("active_event", ""))
	last_event_day = int(d.get("last_event_day", 0))
	last_heart_day = int(d.get("last_heart_day", -10))
	epilogue_focus = str(d.get("epilogue_focus", ""))
	prev_weather = str(d.get("prev_weather", "sunny"))
	tomorrow_weather = str(d.get("tomorrow_weather", "sunny"))
	var pr: Dictionary = d.get("pending_reactions", {})
	for pk in pr.keys():
		pending_reactions[str(pk)] = str(pr[pk])
	for f in d.get("foraged_today", []):
		var fs: String = str(f)
		if not foraged_today.has(fs):
			foraged_today.append(fs)
	recheck_shards()

