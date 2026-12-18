extends Node
## Loads every tunable from data/*.json. No balance numbers live in code (01 section 6).

var crops: Dictionary = {}
var villagers: Dictionary = {}
var prices: Dictionary = {}
var dialogue: Dictionary = {}
var goals: Array = []
var synonyms: Dictionary = {}
var blocklist: Dictionary = {}
var model_cfg: Dictionary = {}
var _last_pick: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	crops = _load_dict("res://data/crops.json")
	villagers = _load_dict("res://data/villagers.json")
	prices = _load_dict("res://data/prices.json")
	dialogue = _load_dict("res://data/dialogue_templates.json")
	synonyms = _load_dict("res://data/synonyms.json")
	blocklist = _load_dict("res://data/blocklist.json")
	model_cfg = _load_dict("res://data/model.json")
	var g: Variant = _load_json("res://data/goals.json")
	if g is Array:
		goals = g
	Log.i("data", "loaded %d crops, %d villagers, %d goals" % [crops.size(), villagers.size(), goals.size()])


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


func price(key: String, default_value: float = 0.0) -> float:
	return float(prices.get(key, default_value))


func seed_cost(seed_item: String) -> int:
	var d: Dictionary = prices.get("seed_cost", {})
	return int(d.get(seed_item, 0))


func sell_price(item: String) -> int:
	var d: Dictionary = prices.get("sell", {})
	return int(d.get(item, 0))


func crop_for_item(item: String) -> String:
	for id in crops.keys():
		var c: Dictionary = crops[id]
		if str(c.get("produce_item", "")) == item or str(c.get("seed_item", "")) == item:
			return str(id)
	return ""


func item_name(item: String) -> String:
	var cid: String = crop_for_item(item)
	if cid == "":
		return item.capitalize()
	var nm: String = str(crop(cid).get("name", cid))
	if item.begins_with("seed_"):
		return nm + " seeds"
	return nm


func item_icon(item: String) -> Texture2D:
	var cid: String = crop_for_item(item)
	if cid == "":
		return TVArt.placeholder_icon()
	var c: Dictionary = crop(cid)
	var spec: Array = c.get("seed_icon", []) if item.begins_with("seed_") else c.get("icon", [])
	return TVArt.frame(spec)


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
	if pool.is_empty():
		return "..."
	var key: String = npc_id + ":" + family
	var idx: int = _rng.randi_range(0, pool.size() - 1)
	if pool.size() > 1 and int(_last_pick.get(key, -1)) == idx:
		idx = (idx + 1) % pool.size()
	_last_pick[key] = idx
	var text: String = str(pool[idx])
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
