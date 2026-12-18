extends Node
## Zone registry, camera zoom/tile contract, marker registration, and off-zone NPC sim (02 sections 14-15).

signal zone_changing(from_zone: String, to_zone: String)

var current_zone: String = "farm"
var visited_zones: Dictionary = {"farm": true}
var offline_sim: TVNPCOfflineSim


func _ready() -> void:
	offline_sim = TVNPCOfflineSim.new()
	offline_sim.name = "NPCOfflineSim"
	add_child(offline_sim)
	register_all_markers()


func normalize_zone(z: String) -> String:
	if z == "village":
		return "village_a"
	return z


func zone_cfg(zone_id: String) -> Dictionary:
	var zid: String = normalize_zone(zone_id)
	var d: Variant = GameData.zones.get(zid, {})
	return d if d is Dictionary else {}


func tile_size(zone_id: String) -> int:
	return int(zone_cfg(zone_id).get("tile", 16))


func camera_zoom(zone_id: String) -> Vector2:
	var z: float = float(zone_cfg(zone_id).get("zoom", 4))
	return Vector2(z, z)


func display_name(zone_id: String) -> String:
	return str(zone_cfg(zone_id).get("display_name", zone_id.capitalize()))


func is_zone_unlocked(zone_id: String) -> bool:
	var zid: String = normalize_zone(zone_id)
	match zid:
		"woods":
			return StoryManager.is_flag_set("woods_open")
		"market":
			return StoryManager.is_flag_set("market_open")
	return true


func register_all_markers() -> void:
	for zid in GameData.zones.keys():
		var cfg: Dictionary = GameData.zones[zid]
		var mk: Dictionary = cfg.get("markers", {})
		for mname in mk.keys():
			var arr: Array = mk[mname]
			if arr.size() >= 2:
				WorldState.markers[str(mname)] = {"zone": str(zid), "pos": Vector2(float(arr[0]), float(arr[1]))}


func mark_visited(zone_id: String) -> void:
	var zid: String = normalize_zone(zone_id)
	current_zone = zid
	if not visited_zones.has(zid):
		visited_zones[zid] = true
		WorldState.check_goals()


func visited_count() -> int:
	return visited_zones.size()


func to_dict() -> Dictionary:
	return {"visited": visited_zones.keys()}


func from_dict(d: Dictionary) -> void:
	visited_zones = {"farm": true}
	for z in d.get("visited", []):
		visited_zones[normalize_zone(str(z))] = true
