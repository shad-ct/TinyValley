extends Node
## Source of truth for the farm, inventory, gold, weather, day, villager stats and goals (02 section 3).

const PLOT_ORIGIN: Vector2i = Vector2i(12, 9)
const PLOT_SIZE: Vector2i = Vector2i(8, 6)
const MIRA_ROW_ORIGIN: Vector2i = Vector2i(21, 9)
const MIRA_ROW_SIZE: Vector2i = Vector2i(2, 4)
const TILLED: String = "TILLED"
const WATERED: String = "WATERED"
const OVERNIGHT_NPC_TASKS: Array[String] = ["WATER_CROPS", "HARVEST_CROPS", "PLANT_SEEDS"]

var day: int = 1
var weather: String = "sunny"
var gold: int = 0
var inventory: Dictionary = {}
var tiles: Dictionary = {}
var crops: Dictionary = {}
var bin: Dictionary = {}
var stats: Dictionary = {}
var goals: Dictionary = {}
var selected_seed: String = "wheat"
var npcs: Dictionary = {}
var player: Dictionary = {}
var current_interior_room: String = "gran"
## name -> {"zone": String, "pos": Vector2}. Registered by ZoneManager and world scenes.
var markers: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	new_game()


func new_game() -> void:
	day = 1
	weather = "sunny"
	gold = int(GameData.price("start_gold", 50))
	inventory = {}
	var start_items: Dictionary = GameData.prices.get("start_items", {})
	for k in start_items.keys():
		inventory[str(k)] = int(start_items[k])
	tiles = {}
	crops = {}
	bin = {}
	stats = {
		"harvested": 0,
		"shipped": 0,
		"foraged": 0,
		"talked": {},
		"tasked": {},
		"chatted_today": {},
		"chat_count_today": {},
		"refused_today": {},
		"gifted_today": {},
		"gifts_total_today": 0,
		"task_streak": {},
		"last_chat_day": {},
	}
	goals = {}
	selected_seed = "wheat"
	current_interior_room = "gran"
	player = {"zone": "interior", "pos": [88, 128], "tool": 0, "interior_room": "gran"}
	npcs = {}
	for id in GameData.villager_ids():
		var v: Dictionary = GameData.villager(id)
		npcs[id] = {
			"mood": int(v.get("start_mood", 6)),
			"affinity": int(v.get("start_affinity", 0)),
			"memories": ["First met the new farmer (day 1)"],
			"task": "NONE",
			"task_target": "",
			"zone": "village_a",
			"pos": [],
		}
	StoryManager.reset()
	QuestManager.reset()
	HelperManager.reset()
	ZoneManager.reset() if ZoneManager.has_method("reset") else null
	ZoneManager.visited_zones = {"farm": true}
	ZoneManager.current_zone = "farm"
	ZoneManager.register_all_markers()
	_emit_all()


func _emit_all() -> void:
	EventBus.gold_changed.emit(gold)
	EventBus.inventory_changed.emit()
	EventBus.weather_changed.emit(weather)


# ---------------------------------------------------------------- farm rules
func is_farmable(cell: Vector2i) -> bool:
	return cell.x >= PLOT_ORIGIN.x and cell.y >= PLOT_ORIGIN.y \
		and cell.x < PLOT_ORIGIN.x + PLOT_SIZE.x and cell.y < PLOT_ORIGIN.y + PLOT_SIZE.y


func tile_state(cell: Vector2i) -> String:
	return str(tiles.get(cell, ""))


func has_crop(cell: Vector2i) -> bool:
	return crops.has(cell)


func crop_at(cell: Vector2i) -> Dictionary:
	var c: Variant = crops.get(cell, {})
	return c if c is Dictionary else {}


func can_till(cell: Vector2i) -> bool:
	return is_farmable(cell) and not tiles.has(cell)


func can_plant(cell: Vector2i, crop_id: String) -> bool:
	var seed_item: String = str(GameData.crop(crop_id).get("seed_item", ""))
	return tiles.has(cell) and not crops.has(cell) and count(seed_item) > 0


func can_water(cell: Vector2i) -> bool:
	return tiles.has(cell) and tile_state(cell) != WATERED


func is_ripe(cell: Vector2i) -> bool:
	if not crops.has(cell):
		return false
	var c: Dictionary = crops[cell]
	return int(c.get("stage", 0)) >= int(c.get("max_stage", 1))


func till(cell: Vector2i) -> bool:
	if not can_till(cell):
		return false
	tiles[cell] = TILLED
	EventBus.tile_changed.emit(cell)
	return true


func plant(cell: Vector2i, crop_id: String) -> bool:
	if not can_plant(cell, crop_id):
		return false
	var cd: Dictionary = GameData.crop(crop_id)
	remove_item(str(cd.get("seed_item", "")), 1)
	crops[cell] = {
		"crop_id": crop_id,
		"stage": 0,
		"max_stage": int(cd.get("days", 3)),
		"watered_today": tile_state(cell) == WATERED,
	}
	EventBus.crop_changed.emit(cell)
	EventBus.planted.emit(crop_id)
	return true


func water(cell: Vector2i) -> bool:
	if not can_water(cell):
		return false
	tiles[cell] = WATERED
	if crops.has(cell):
		var c: Dictionary = crops[cell]
		c["watered_today"] = true
	EventBus.tile_changed.emit(cell)
	return true


## Returns the produce item id, or "" if nothing ripe here.
func harvest(cell: Vector2i) -> String:
	if not is_ripe(cell):
		return ""
	var c: Dictionary = crops[cell]
	var cd: Dictionary = GameData.crop(str(c.get("crop_id", "")))
	var item: String = str(cd.get("produce_item", ""))
	crops.erase(cell)
	add_item(item, 1)
	stats["harvested"] = int(stats.get("harvested", 0)) + 1
	EventBus.crop_changed.emit(cell)
	check_goals()
	return item


func get_dry_planted() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell in crops.keys():
		var c: Dictionary = crops[cell]
		if not bool(c.get("watered_today", false)) and not is_ripe(cell):
			out.append(cell)
	return out


func get_ripe() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell in crops.keys():
		if is_ripe(cell):
			out.append(cell)
	return out


func get_plantable() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell in tiles.keys():
		if not crops.has(cell):
			out.append(cell)
	return out


## Picks the seed a helper should plant: the selected one if owned, else any owned seed.
func seed_to_plant() -> String:
	var sel: String = str(GameData.crop(selected_seed).get("seed_item", ""))
	if count(sel) > 0:
		return selected_seed
	for id in GameData.crop_ids():
		if count(str(GameData.crop(id).get("seed_item", ""))) > 0:
			return id
	return ""


# ---------------------------------------------------------------- inventory
func count(item: String) -> int:
	return int(inventory.get(item, 0))


func can_add_item(item: String, n: int = 1) -> bool:
	if item == "" or n <= 0:
		return false
	if not inventory.has(item) and inventory.size() >= 12:
		return false
	return count(item) + n <= 99


func add_item(item: String, n: int) -> void:
	if item == "" or n == 0:
		return
	inventory[item] = mini(99, count(item) + n)
	EventBus.inventory_changed.emit()


func is_good_owned(item_id: String) -> bool:
	var gd: Dictionary = GameData.good_item(item_id)
	var fo: String = str(gd.get("flag_owned", ""))
	return fo != "" and StoryManager.is_flag_set(fo)


func is_decor_placed(item_id: String) -> bool:
	var gd: Dictionary = GameData.good_item(item_id)
	var fp: String = str(gd.get("flag_placed", ""))
	return is_good_owned(item_id) and fp != "" and StoryManager.is_flag_set(fp)


func buy_good(item_id: String, n: int = 1) -> Dictionary:
	var gd: Dictionary = GameData.good_item(item_id)
	if gd.is_empty():
		return {"ok": false, "reason": "unknown"}
	var price: int = int(gd.get("price", 0)) * maxi(1, n)
	var kind: String = str(gd.get("kind", "consumable"))
	if kind == "decor":
		var fo: String = str(gd.get("flag_owned", ""))
		var fp: String = str(gd.get("flag_placed", ""))
		if fo != "" and StoryManager.is_flag_set(fo):
			return {"ok": false, "reason": "already_owned"}
		if price <= 0 or gold < price:
			return {"ok": false, "reason": "no_gold"}
		add_gold(-price)
		if fo != "":
			StoryManager.set_flag(fo)
		if fp != "":
			StoryManager.set_flag(fp)
		EventBus.inventory_changed.emit()
		return {"ok": true, "kind": "decor", "spent": price, "item": item_id}
	if n <= 0 or not can_add_item(item_id, n):
		return {"ok": false, "reason": "bag_full"}
	if price <= 0 or gold < price:
		return {"ok": false, "reason": "no_gold"}
	add_gold(-price)
	add_item(item_id, n)
	return {"ok": true, "kind": "consumable", "spent": price, "item": item_id, "count": n}


func toggle_decor(item_id: String) -> Dictionary:
	var gd: Dictionary = GameData.good_item(item_id)
	if gd.is_empty() or not is_good_owned(item_id):
		return {"ok": false, "placed": false}
	var fp: String = str(gd.get("flag_placed", ""))
	if fp == "":
		return {"ok": false, "placed": false}
	var was: bool = StoryManager.is_flag_set(fp)
	if was:
		StoryManager.clear_flag(fp)
	else:
		StoryManager.set_flag(fp)
	return {"ok": true, "placed": not was}


func is_consumable(item_id: String) -> bool:
	if GameData.good_item(item_id).get("kind", "") == "consumable":
		return true
	return item_id in ["cake_slice", "smoky_pie"]


func use_consumable(item_id: String) -> Dictionary:
	if not is_consumable(item_id) or count(item_id) <= 0:
		return {"ok": false, "reason": "missing"}
	var gd: Dictionary = GameData.good_item(item_id)
	var power: int = int(gd.get("power", 2 if item_id in ["cake_slice", "smoky_pie"] else 1))
	if not remove_item(item_id, 1):
		return {"ok": false, "reason": "missing"}
	for id in GameData.villager_ids():
		change_mood(id, power)
	var nm: String = GameData.item_name(item_id)
	return {"ok": true, "item": item_id, "power": power, "message": "Enjoyed %s! Neighbors feel +%d cheer." % [nm, power]}


func remove_item(item: String, n: int) -> bool:
	if count(item) < n:
		return false
	inventory[item] = count(item) - n
	if int(inventory[item]) <= 0:
		inventory.erase(item)
	EventBus.inventory_changed.emit()
	return true


func add_gold(n: int) -> void:
	gold = maxi(0, gold + n)
	EventBus.gold_changed.emit(gold)
	check_goals()


func effective_seed_cost(seed_item: String) -> int:
	var base: int = GameData.seed_cost(seed_item)
	if base <= 0:
		return 0
	var mult: float = 1.0
	if StoryManager.has_perk("tobi_discount"):
		mult -= 0.1
	if StoryManager.is_flag_set("today_flash_sale"):
		mult -= 0.1
	return maxi(1, int(round(float(base) * mult)))


func buy(seed_item: String, n: int) -> bool:
	var cost: int = effective_seed_cost(seed_item) * n
	if cost <= 0 or gold < cost:
		return false
	add_gold(-cost)
	add_item(seed_item, n)
	return true


## Moves all shippable produce & forage items into the shipping bin. Paid at day end.
func ship_all() -> int:
	var moved: int = 0
	var sell_tbl: Dictionary = GameData.prices.get("sell", {})
	for item_k in sell_tbl.keys():
		var item: String = str(item_k)
		var n: int = count(item)
		if n > 0:
			remove_item(item, n)
			bin[item] = int(bin.get(item, 0)) + n
			EventBus.shipped_item.emit(item, n)
			moved += n
	return moved


func sell_at_market(item: String, n: int) -> int:
	var base: int = GameData.sell_price(item)
	if base <= 0 or count(item) < n or n <= 0:
		return 0
	remove_item(item, n)
	var mult: float = 1.2 if StoryManager.has_perk("market_discount") else 1.1
	var earned: int = int(round(float(base * n) * mult))
	add_gold(earned)
	return earned


func bin_count() -> int:
	var n: int = 0
	for k in bin.keys():
		n += int(bin[k])
	return n


func record_forage(item_id: String, n: int = 1) -> void:
	add_item(item_id, n)
	stats["foraged"] = int(stats.get("foraged", 0)) + n
	EventBus.foraged.emit(item_id, n)
	check_goals()


# ---------------------------------------------------------------- villagers
func npc(id: String) -> Dictionary:
	var d: Variant = npcs.get(id, {})
	return d if d is Dictionary else {}


func affinity_tier(aff: int) -> String:
	if aff >= 9:
		return "best"
	if aff >= 6:
		return "close"
	if aff >= 3:
		return "friendly"
	return "stranger"


func _tier_floor(aff: int) -> int:
	if aff >= 9:
		return 9
	if aff >= 6:
		return 6
	if aff >= 3:
		return 3
	return 0


func change_affinity(id: String, delta: int) -> void:
	var d: Dictionary = npc(id)
	if d.is_empty():
		return
	var cur: int = int(d.get("affinity", 0))
	var flr: int = _tier_floor(cur) if delta < 0 else 0
	d["affinity"] = clampi(cur + delta, flr, 10)
	check_goals()


func change_mood(id: String, delta: int) -> void:
	var d: Dictionary = npc(id)
	if d.is_empty():
		return
	d["mood"] = clampi(int(d.get("mood", 5)) + delta, 0, 10)


## Code-written memories: keep the pinned first-meeting memory plus the newest ones (04 section 7).
func add_memory(id: String, text: String) -> void:
	var d: Dictionary = npc(id)
	if d.is_empty():
		return
	var mems: Array = d.get("memories", [])
	var cap: int = int(GameData.price("max_memories", 4))
	mems.append(text.left(60))
	while mems.size() > cap:
		mems.remove_at(1)
	d["memories"] = mems


func daily_chat(id: String) -> void:
	var talked: Dictionary = stats.get("talked", {})
	talked[id] = true
	stats["talked"] = talked
	var lcd: Dictionary = stats.get("last_chat_day", {})
	lcd[id] = day
	stats["last_chat_day"] = lcd
	var cc: Dictionary = stats.get("chat_count_today", {})
	cc[id] = int(cc.get(id, 0)) + 1
	stats["chat_count_today"] = cc
	var today: Dictionary = stats.get("chatted_today", {})
	if not today.has(id):
		today[id] = true
		stats["chatted_today"] = today
		change_affinity(id, int(GameData.price("affinity_daily_chat", 1)))
	check_goals()


func mark_tasked(id: String) -> void:
	var t: Dictionary = stats.get("tasked", {})
	t[id] = true
	stats["tasked"] = t
	check_goals()


func give_gift(npc_id: String, item_id: String) -> Dictionary:
	var gt: Dictionary = stats.get("gifted_today", {})
	if gt.has(npc_id):
		return {"ok": false, "reason": "already_today"}
	if int(stats.get("gifts_total_today", 0)) >= 3:
		return {"ok": false, "reason": "max_today"}
	if not remove_item(item_id, 1):
		return {"ok": false, "reason": "missing"}
	gt[npc_id] = true
	stats["gifted_today"] = gt
	stats["gifts_total_today"] = int(stats.get("gifts_total_today", 0)) + 1
	var tastes: Dictionary = (GameData.dialogue_extra.get("gifts", {}) as Dictionary).get("tastes", {}).get(npc_id, {})
	var bucket: String = "neutral"
	var aff_d: int = 1
	var mood_d: int = 0
	if (tastes.get("love", []) as Array).has(item_id):
		bucket = "love"
		aff_d = 3
		mood_d = 2
	elif (tastes.get("like", []) as Array).has(item_id):
		bucket = "like"
		aff_d = 2
		mood_d = 1
	elif (tastes.get("dislike", []) as Array).has(item_id):
		bucket = "dislike"
		aff_d = -1
		mood_d = -1
	change_affinity(npc_id, aff_d)
	change_mood(npc_id, mood_d)
	add_memory(npc_id, "You gave me %s (day %d)" % [GameData.item_name(item_id), day])
	var lines_tbl: Dictionary = (GameData.dialogue_extra.get("gifts", {}) as Dictionary).get("lines", {}).get(npc_id, {})
	var reply: String = StoryManager.format_text(GameData.pick_no_repeat("gift:" + npc_id + ":" + bucket, lines_tbl.get(bucket, ["Thank you!"])))
	EventBus.npc_gifted.emit(npc_id, item_id)
	return {"ok": true, "bucket": bucket, "reply": reply, "emote": "heart" if bucket == "love" else ("sweat" if bucket == "dislike" else "happy")}


# ---------------------------------------------------------------- day cycle
func end_day() -> Dictionary:
	var summary: Dictionary = {"day": day, "sold": {}, "earned": 0, "bonus": 0, "grew": 0}
	var earned: int = 0
	var sold: Dictionary = {}
	var shipped_now: int = 0
	for item in bin.keys():
		var n: int = int(bin[item])
		sold[item] = n
		shipped_now += n
		earned += n * GameData.sell_price(str(item))
	var bonus: int = 0
	var tobi: Dictionary = npc("tobi")
	if earned > 0 and int(tobi.get("affinity", 0)) >= int(GameData.price("tobi_bonus_affinity", 5)):
		bonus = int(round(earned * (GameData.price("tobi_bonus_mult", 1.1) - 1.0)))
	bin = {}
	stats["shipped"] = int(stats.get("shipped", 0)) + shipped_now
	var grew: int = 0
	for cell in crops.keys():
		var c: Dictionary = crops[cell]
		if bool(c.get("watered_today", false)) and int(c.get("stage", 0)) < int(c.get("max_stage", 1)):
			c["stage"] = int(c.get("stage", 0)) + 1
			grew += 1
		c["watered_today"] = false
	for cell in tiles.keys():
		tiles[cell] = TILLED
	day += 1
	StoryManager.clear_flag("today_flash_sale")
	if StoryManager.tomorrow_weather != "":
		StoryManager.prev_weather = weather
		weather = StoryManager.tomorrow_weather
		StoryManager.roll_weather_for_day(day + 1)
	else:
		weather = StoryManager.roll_weather_for_day(day)
		StoryManager.roll_weather_for_day(day + 1)
	if weather == "rainy":
		for cell in crops.keys():
			tiles[cell] = WATERED
			var c2: Dictionary = crops[cell]
			c2["watered_today"] = true
	elif StoryManager.has_perk("old_pump"):
		# Old pump auto-waters up to 6 dry planted tiles each morning (10 section 1.3)
		var dry: Array[Vector2i] = get_dry_planted()
		for i in mini(6, dry.size()):
			tiles[dry[i]] = WATERED
			var pc: Dictionary = crops[dry[i]]
			pc["watered_today"] = true
	# Mira's Row perk: shares 1 carrot on harvest days
	if StoryManager.has_perk("mira_row") and day % 3 == 0:
		add_item("carrot", 1)
		summary["mira_row_carrot"] = 1
	# Mailbox perk: small daily gift (seed or 10-30 gold)
	if StoryManager.has_perk("mailbox"):
		if day % 2 == 0:
			var g_gift: int = rng.randi_range(10, 30)
			add_gold(g_gift)
			summary["mail_gift"] = "%dg" % g_gift
		else:
			add_item("seed_carrot", 1)
			summary["mail_gift"] = "1 Carrot seed"
	stats["chatted_today"] = {}
	stats["chat_count_today"] = {}
	stats["refused_today"] = {}
	stats["gifted_today"] = {}
	stats["gifts_total_today"] = 0
	var lcd: Dictionary = stats.get("last_chat_day", {})
	for id in npcs.keys():
		var d: Dictionary = npcs[id]
		var m: int = int(d.get("mood", 6))
		if m < 6:
			m = mini(6, m + 2)
		elif m > 6:
			m = maxi(6, m - 2)
		d["mood"] = m
		if str(d.get("task", "NONE")) not in OVERNIGHT_NPC_TASKS:
			d["task"] = "NONE"
			d["task_target"] = ""
		if day - int(lcd.get(id, day)) >= 5:
			change_affinity(str(id), -1)
			lcd[id] = day
		if weather == "rainy" and (GameData.villager(str(id)).get("likes", []) as Array).has("rain"):
			d["mood"] = mini(10, int(d["mood"]) + 1)
	if weather == "rainy":
		for id2 in npcs.keys():
			add_memory(str(id2), "Rained on day %d" % day)
	summary["sold"] = sold
	summary["earned"] = earned
	summary["bonus"] = bonus
	summary["grew"] = grew
	var harvest_ready: Dictionary = {}
	for ripe_cell in get_ripe():
		var crop_id: String = str((crops[ripe_cell] as Dictionary).get("crop_id", ""))
		if not crop_id.is_empty():
			harvest_ready[crop_id] = int(harvest_ready.get(crop_id, 0)) + 1
	summary["harvest_ready"] = harvest_ready
	summary["weather"] = weather
	var helper_day: Dictionary = HelperManager.on_day_ending()
	summary["helper_wages"] = int(helper_day.get("wages", 0))
	summary["helper_purchases"] = int(helper_day.get("purchases", 0))
	gold += earned + bonus
	HelperManager.on_day_started(day)
	StoryManager.roll_daily_event()
	_emit_all()
	check_goals()
	for cell in crops.keys():
		EventBus.crop_changed.emit(cell)
	for cell in tiles.keys():
		EventBus.tile_changed.emit(cell)
	return summary


# ---------------------------------------------------------------- goals
func goal_progress(goal: Dictionary) -> Dictionary:
	var req: Dictionary = goal.get("req", {})
	var parts: Array[String] = []
	var done: bool = true
	for k in req.keys():
		var need: int = int(req[k])
		var have: int = 0
		match str(k):
			"harvested":
				have = int(stats.get("harvested", 0))
			"shipped":
				have = int(stats.get("shipped", 0))
			"gold":
				have = gold
			"talked":
				have = (stats.get("talked", {}) as Dictionary).size()
			"tasked":
				have = (stats.get("tasked", {}) as Dictionary).size()
			"zones":
				have = ZoneManager.visited_count()
			"foraged":
				have = int(stats.get("foraged", 0))
		if have < need:
			done = false
		parts.append("%s %d/%d" % [str(k).capitalize(), mini(have, need), need])
	return {"done": done, "text": ", ".join(PackedStringArray(parts))}


func check_goals() -> void:
	var newly: bool = false
	for g in GameData.goals:
		var goal: Dictionary = g
		var id: String = str(goal.get("id", ""))
		if bool(goals.get(id, false)):
			continue
		if bool(goal_progress(goal).get("done", false)):
			goals[id] = true
			newly = true
			EventBus.goal_completed.emit(id)
	if newly and all_goals_done():
		EventBus.all_goals_completed.emit()


func all_goals_done() -> bool:
	for g in GameData.goals:
		if not bool(goals.get(str((g as Dictionary).get("id", "")), false)):
			return false
	return GameData.goals.size() > 0


# ---------------------------------------------------------------- persistence
static func _cell_arr(c: Vector2i) -> Array:
	return [c.x, c.y]


static func _arr_cell(a: Variant) -> Vector2i:
	if a is Array and (a as Array).size() >= 2:
		return Vector2i(int((a as Array)[0]), int((a as Array)[1]))
	return Vector2i.ZERO


func to_dict() -> Dictionary:
	var tl: Array = []
	for cell in tiles.keys():
		tl.append({"cell": _cell_arr(cell), "state": tiles[cell]})
	var cl: Array = []
	for cell in crops.keys():
		var c: Dictionary = (crops[cell] as Dictionary).duplicate()
		c["cell"] = _cell_arr(cell)
		cl.append(c)
	return {
		"day": day,
		"weather": weather,
		"gold": gold,
		"player": {"zone": player.get("zone", "farm"), "pos": player.get("pos", [0, 0]),
			"inventory": inventory.duplicate(), "selected_tool": int(player.get("tool", 0)), "selected_seed": selected_seed,
			"interior_room": current_interior_room},
		"tiles": tl,
		"crops": cl,
		"bin": bin.duplicate(),
		"npcs": npcs.duplicate(true),
		"goals": goals.duplicate(),
		"stats": stats.duplicate(true),
		"story": StoryManager.to_dict(),
		"quests": QuestManager.to_dict(),
		"zones": ZoneManager.to_dict(),
		"helpers": HelperManager.to_dict(),
	}


func from_dict(d: Dictionary) -> void:
	new_game()
	day = int(d.get("day", 1))
	weather = str(d.get("weather", "sunny"))
	gold = int(d.get("gold", 0))
	var p: Dictionary = d.get("player", {})
	var pz: String = ZoneManager.normalize_zone(str(p.get("zone", "farm")))
	var pp: Array = p.get("pos", [88, 128])
	if p.has("interior_room") and str(p["interior_room"]) != "":
		current_interior_room = str(p["interior_room"])
	elif pz == "interior":
		current_interior_room = TVWorldInterior.infer_legacy_room(pp)
		# Old side-by-side interior coords (> 176) would be outside the isolated single-room bounds
		if pp.size() >= 2 and (float(pp[0]) > 176.0 or float(pp[1]) > 176.0):
			var sp_name: String = TVWorldInterior.default_spawn_for_room(current_interior_room)
			var mk: Dictionary = markers.get(sp_name, {})
			if not mk.is_empty():
				var mp: Vector2 = mk["pos"]
				pp = [mp.x, mp.y]
	else:
		current_interior_room = "gran"
	player = {"zone": pz, "pos": pp, "tool": int(p.get("selected_tool", 0)), "interior_room": current_interior_room}
	selected_seed = str(p.get("selected_seed", "wheat"))
	inventory = {}
	var inv: Dictionary = p.get("inventory", {})
	for k in inv.keys():
		inventory[str(k)] = int(inv[k])
	tiles = {}
	for t in d.get("tiles", []):
		var td: Dictionary = t
		tiles[_arr_cell(td.get("cell", []))] = str(td.get("state", TILLED))
	crops = {}
	for c in d.get("crops", []):
		var cd: Dictionary = c
		var cell: Vector2i = _arr_cell(cd.get("cell", []))
		crops[cell] = {
			"crop_id": str(cd.get("crop_id", "wheat")),
			"stage": int(cd.get("stage", 0)),
			"max_stage": int(cd.get("max_stage", 3)),
			"watered_today": bool(cd.get("watered_today", false)),
		}
	bin = {}
	var bd: Dictionary = d.get("bin", {})
	for k in bd.keys():
		bin[str(k)] = int(bd[k])
	var nd: Dictionary = d.get("npcs", {})
	for id in nd.keys():
		if npcs.has(id):
			var src: Dictionary = nd[id]
			var dst: Dictionary = npcs[id]
			dst["mood"] = int(src.get("mood", dst["mood"]))
			dst["affinity"] = int(src.get("affinity", dst["affinity"]))
			dst["memories"] = src.get("memories", dst["memories"])
			dst["task"] = str(src.get("task", "NONE"))
			dst["task_target"] = str(src.get("task_target", ""))
			dst["zone"] = ZoneManager.normalize_zone(str(src.get("zone", "village_a")))
			dst["pos"] = src.get("pos", [])
	goals = d.get("goals", {})
	var sd: Dictionary = d.get("stats", {})
	for k in sd.keys():
		stats[k] = sd[k]
	var st_d: Variant = d.get("story", {})
	if st_d is Dictionary and not (st_d as Dictionary).is_empty():
		StoryManager.from_dict(st_d as Dictionary)
	var q_d: Variant = d.get("quests", {})
	if q_d is Dictionary and not (q_d as Dictionary).is_empty():
		QuestManager.from_dict(q_d as Dictionary)
	var z_d: Variant = d.get("zones", {})
	if z_d is Dictionary and not (z_d as Dictionary).is_empty():
		ZoneManager.from_dict(z_d as Dictionary)
	ZoneManager.current_zone = str(player.get("zone", "farm"))
	var h_d: Variant = d.get("helpers", {})
	if h_d is Dictionary and not (h_d as Dictionary).is_empty():
		HelperManager.from_dict(h_d as Dictionary)
	_emit_all()
