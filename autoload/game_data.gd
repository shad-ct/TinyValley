extends Node
## Loads every tunable from data/*.json and data/story/*.json. No balance numbers live in code (01 section 6).

var crops: Dictionary = {}
var villagers: Dictionary = {}
var prices: Dictionary = {}
var dialogue: Dictionary = {}
var dialogue_extra: Dictionary = {}
var goals: Array = []
var synonyms: Dictionary = {}
var blocklist: Dictionary = {}
var model_cfg: Dictionary = {}
var zones: Dictionary = {}
var forage: Dictionary = {}
var flags_default: Dictionary = {}
var letters: Dictionary = {}
var hidden_places: Array = []
var keepsakes: Dictionary = {}
var events: Array = []
var quests: Array = []
var ambient: Dictionary = {}
var scenes: Dictionary = {}
var helpers_cfg: Dictionary = {}
var chat_topics: Dictionary = {}
var goods_cfg: Dictionary = {}

var _last_pick: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	crops = _load_dict("res://data/crops.json")
	villagers = _load_dict("res://data/villagers.json")
	prices = _load_dict("res://data/prices.json")
	dialogue = _load_dict("res://data/dialogue_templates.json")
	dialogue_extra = _load_dict("res://data/story/dialogue_extra.json")
	synonyms = _load_dict("res://data/synonyms.json")
	blocklist = _load_dict("res://data/blocklist.json")
	model_cfg = _load_dict("res://data/model.json")
	zones = _load_dict("res://data/zones.json")
	forage = _load_dict("res://data/forage.json")
	flags_default = _load_dict("res://data/story/flags.json")
	letters = _load_dict("res://data/story/letters.json")
	keepsakes = _load_dict("res://data/story/keepsakes.json")
	ambient = _load_dict("res://data/story/ambient.json")
	helpers_cfg = _load_dict("res://data/helpers.json")
	chat_topics = _load_dict("res://data/chat_topics.json")
	goods_cfg = _load_dict("res://data/goods.json")
	var g: Variant = _load_json("res://data/goals.json")
	if g is Array:
		goals = g
	var hp: Variant = _load_json("res://data/story/hidden_places.json")
	if hp is Array:
		hidden_places = hp
	var ev: Variant = _load_json("res://data/story/events.json")
	if ev is Array:
		events = ev
	var qs: Variant = _load_json("res://data/story/quests.json")
	if qs is Array:
		quests = qs
	var sidx: Variant = _load_json("res://data/story/scenes_index.json")
	if sidx is Array:
		for sid in sidx:
			var sc: Dictionary = _load_dict("res://data/story/scenes/%s.json" % str(sid))
			if not sc.is_empty():
				scenes[str(sid)] = sc
	Log.i("data", "loaded %d crops, %d villagers, %d goals, %d quests, %d scenes" % [
		crops.size(), villagers.size(), goals.size(), quests.size(), scenes.size()])


func _load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		Log.e("data", "missing " + path + " (is *.json in the export include filter?)")
		return null
	var txt: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	if parsed == null:
		Log.e("data", "bad JSON in " + path)
	return parsed


func _load_dict(path: String) -> Dictionary:
	var v: Variant = _load_json(path)
	if v is Dictionary:
		return v
	return {}


func crop_ids() -> Array[String]:
	var out: Array[String] = []
	for k in crops.keys():
		out.append(str(k))
	return out


func crop(id: String) -> Dictionary:
	var c: Variant = crops.get(id, {})
	return c if c is Dictionary else {}


func villager(id: String) -> Dictionary:
	var v: Variant = villagers.get(id, {})
	return v if v is Dictionary else {}


func villager_ids() -> Array[String]:
	var out: Array[String] = []
	for k in villagers.keys():
		out.append(str(k))
	return out


func helper_profiles() -> Dictionary:
	var p: Variant = helpers_cfg.get("profiles", {})
	return p if p is Dictionary else {}


func helper_profile(id: String) -> Dictionary:
	var p: Variant = helper_profiles().get(id, {})
	return p if p is Dictionary else {}


func helper_ids() -> Array[String]:
	var out: Array[String] = []
	for k in helper_profiles().keys():
		out.append(str(k))
	return out


func price(key: String, default_value: float = 0.0) -> float:
	return float(prices.get(key, default_value))


func seed_cost(seed_item: String) -> int:
	var d: Dictionary = prices.get("seed_cost", {})
	return int(d.get(seed_item, 0))


func sell_price(item: String) -> int:
	var d: Dictionary = prices.get("sell", {})
	return int(d.get(item, 0))


func is_shippable(item: String) -> bool:
	return sell_price(item) > 0


func crop_for_item(item: String) -> String:
	for id in crops.keys():
		var c: Dictionary = crops[id]
		if str(c.get("produce_item", "")) == item or str(c.get("seed_item", "")) == item:
			return str(id)
	return ""


func item_name(item: String) -> String:
	var gd: Dictionary = good_item(item)
	if not gd.is_empty():
		return str(gd.get("name", item.capitalize()))
	if forage.has(item):
		return str((forage[item] as Dictionary).get("name", item.capitalize()))
	match item:
		"shard_hearth":
			return "Hearth Shard"
		"shard_ledger":
			return "Ledger Shard"
		"shard_riddle":
			return "Riddle Shard"
		"lost_letter_mari":
			return "Mari's Sealed Letter"
		"cake_slice":
			return "Carrot Cake Slice"
		"smoky_pie":
			return "Smoky Pie"
		"errand_parcel":
			return "Misdelivered Parcel"
	var cid: String = crop_for_item(item)
	if cid == "":
		return item.replace("_", " ").capitalize()
	var nm: String = str(crop(cid).get("name", cid))
	if item.begins_with("seed_"):
		return nm + " seeds"
	return nm


func item_icon(item: String) -> Texture2D:
	var gd: Dictionary = good_item(item)
	if not gd.is_empty() and str(gd.get("icon", "")) != "":
		return TVArt.tex(str(gd["icon"]))
	if forage.has(item):
		return TVArt.tex(str((forage[item] as Dictionary).get("icon", "")))
	match item:
		"shard_hearth":
			return TVArt.tex("res://assets/original/shard_hearth.png")
		"shard_ledger":
			return TVArt.tex("res://assets/original/shard_ledger.png")
		"shard_riddle":
			return TVArt.tex("res://assets/original/shard_riddle.png")
		"lost_letter_mari", "errand_parcel":
			return TVArt.tex("res://assets/verified/icon_letter.png")
		"cake_slice":
			return TVArt.tex("res://assets/verified/icon_cake.png")
		"smoky_pie":
			return TVArt.tex("res://assets/verified/icon_bread.png")
	var cid: String = crop_for_item(item)
	if cid == "":
		return TVArt.placeholder_icon()
	var c: Dictionary = crop(cid)
	var spec: Array = c.get("seed_icon", []) if item.begins_with("seed_") else c.get("icon", [])
	return TVArt.frame(spec)


func pick_no_repeat(key: String, pool: Array) -> String:
	if pool.is_empty():
		return "..."
	var idx: int = _rng.randi_range(0, pool.size() - 1)
	if pool.size() > 1 and int(_last_pick.get(key, -1)) == idx:
		idx = (idx + 1) % pool.size()
	_last_pick[key] = idx
	return str(pool[idx])


## Picks a template line for a villager, avoiding an immediate repeat.
func line(npc_id: String, family: String, vars: Dictionary = {}) -> String:
	var pool: Array = []
	var per: Variant = dialogue.get(npc_id, {})
	if per is Dictionary and (per as Dictionary).has(family):
		pool = (per as Dictionary)[family]
	else:
		var common: Variant = dialogue.get("common", {})
		if common is Dictionary and (common as Dictionary).has(family):
			pool = (common as Dictionary)[family]
	var text: String = pick_no_repeat(npc_id + ":" + family, pool)
	for k in vars.keys():
		text = text.replace("{" + str(k) + "}", str(vars[k]))
	return text


func gossip_line(speaker: String, listener: String, rainy: bool) -> String:
	var g: Variant = dialogue.get("gossip", {})
	if not (g is Dictionary):
		return "..."
	var gd: Dictionary = g
	var pool: Array = []
	if rainy and gd.has("rain") and _rng.randf() < 0.4:
		pool = gd["rain"]
	else:
		pool = gd.get(speaker + ">" + listener, [])
	if pool.is_empty():
		return "..."
	return str(pool[_rng.randi_range(0, pool.size() - 1)])


func goods_shop(shop_id: String) -> Dictionary:
	var shops: Variant = goods_cfg.get("shops", {})
	if shops is Dictionary and (shops as Dictionary).has(shop_id):
		return (shops as Dictionary)[shop_id]
	return {}


func good_item(item_id: String) -> Dictionary:
	var items: Variant = goods_cfg.get("items", {})
	if items is Dictionary and (items as Dictionary).has(item_id):
		return (items as Dictionary)[item_id]
	return {}


func good_price(item_id: String) -> int:
	return int(good_item(item_id).get("price", 0))
