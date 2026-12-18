extends Node
## Source of truth for the farm, inventory, gold, weather, day, villager stats and goals (02 section 3).

const PLOT_ORIGIN: Vector2i = Vector2i(12, 9)
const PLOT_SIZE: Vector2i = Vector2i(8, 6)
const TILLED: String = "TILLED"
const WATERED: String = "WATERED"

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
## name -> {"zone": String, "pos": Vector2}. Registered by world scenes on build.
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
	stats = {"harvested": 0, "shipped": 0, "talked": {}, "tasked": {}, "chatted_today": {}, "refused_today": {}}
	goals = {}
	selected_seed = "wheat"
	player = {"zone": "farm", "pos": [5 * 16, 11 * 16], "tool": 0}
	npcs = {}
	for id in GameData.villager_ids():
		var v: Dictionary = GameData.villager(id)
		npcs[id] = {
			"mood": int(v.get("start_mood", 6)),
			"affinity": int(v.get("start_affinity", 0)),
			"memories": ["First met the new farmer (day 1)"],
			"task": "NONE",
			"zone": "village",
			"pos": [],
		}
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


func add_item(item: String, n: int) -> void:
	if item == "" or n == 0:
		return
	inventory[item] = mini(99, count(item) + n)
	EventBus.inventory_changed.emit()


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


func buy(seed_item: String, n: int) -> bool:
	var cost: int = GameData.seed_cost(seed_item) * n
	if cost <= 0 or gold < cost:
		return false
	add_gold(-cost)
	add_item(seed_item, n)
	return true


## Moves all produce into the shipping bin. Paid at day end.
func ship_all() -> int:
	var moved: int = 0
	for id in GameData.crop_ids():
		var item: String = str(GameData.crop(id).get("produce_item", ""))
		var n: int = count(item)
		if n > 0:
			remove_item(item, n)
			bin[item] = int(bin.get(item, 0)) + n
			moved += n
	return moved


func bin_count() -> int:
	var n: int = 0
	for k in bin.keys():
		n += int(bin[k])
	return n


# ---------------------------------------------------------------- villagers
func npc(id: String) -> Dictionary:
	var d: Variant = npcs.get(id, {})
	return d if d is Dictionary else {}


func change_affinity(id: String, delta: int) -> void:
	var d: Dictionary = npc(id)
	if d.is_empty():
		return
	d["affinity"] = clampi(int(d.get("affinity", 0)) + delta, 0, 10)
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
	weather = "rainy" if rng.randf() < GameData.price("rain_chance", 0.3) else "sunny"
	if weather == "rainy":
		for cell in crops.keys():
			tiles[cell] = WATERED
			var c2: Dictionary = crops[cell]
			c2["watered_today"] = true
	stats["chatted_today"] = {}
	stats["refused_today"] = {}
	for id in npcs.keys():
		var d: Dictionary = npcs[id]
		d["mood"] = maxi(int(d.get("mood", 5)), 5)
		d["task"] = "NONE"
		if weather == "rainy" and (GameData.villager(str(id)).get("likes", []) as Array).has("rain"):
			d["mood"] = mini(10, int(d["mood"]) + 1)
	if weather == "rainy":
		for id2 in npcs.keys():
			add_memory(str(id2), "Rained on day %d" % day)
	summary["sold"] = sold
	summary["earned"] = earned
	summary["bonus"] = bonus
	summary["grew"] = grew
	summary["weather"] = weather
	gold += earned + bonus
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
			"inventory": inventory.duplicate(), "selected_tool": int(player.get("tool", 0)), "selected_seed": selected_seed},
		"tiles": tl,
		"crops": cl,
		"bin": bin.duplicate(),
		"npcs": npcs.duplicate(true),
		"goals": goals.duplicate(),
		"stats": stats.duplicate(true),
	}


func from_dict(d: Dictionary) -> void:
	new_game()
	day = int(d.get("day", 1))
	weather = str(d.get("weather", "sunny"))
	gold = int(d.get("gold", 0))
	var p: Dictionary = d.get("player", {})
	player = {"zone": str(p.get("zone", "farm")), "pos": p.get("pos", [80, 176]), "tool": int(p.get("selected_tool", 0))}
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
			dst["zone"] = str(src.get("zone", "village"))
			dst["pos"] = src.get("pos", [])
	goals = d.get("goals", {})
	var sd: Dictionary = d.get("stats", {})
	for k in sd.keys():
		stats[k] = sd[k]
	_emit_all()
