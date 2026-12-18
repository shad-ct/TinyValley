class_name TVNPCOfflineSim
extends Node
## Simulates NPC tasks and schedules when the NPC is in an unloaded zone (02 section 15).
## Steps every ~1.5 real seconds (approx 5 in-game seconds) and applies farm actions directly to WorldState.

var _accum: float = 0.0
var _progress: Dictionary = {}


func _process(delta: float) -> void:
	if not TimeManager.running or TimeManager.is_hard_paused():
		return
	_accum += delta
	if _accum < 1.5:
		return
	var dt: float = _accum
	_accum = 0.0
	step_all(dt)


func step_all(dt: float) -> void:
	HelperManager.step_offzone(dt)
	var cur_zone: String = ZoneManager.current_zone
	for id in GameData.villager_ids():
		var st: Dictionary = WorldState.npc(id)
		var npc_zone: String = ZoneManager.normalize_zone(str(st.get("zone", "village_a")))
		if npc_zone == cur_zone:
			continue
		var task: String = str(st.get("task", "NONE"))
		if task in ["WATER_CROPS", "HARVEST_CROPS", "PLANT_SEEDS"]:
			_step_farm_task(id, st, task, dt)
		elif task == "GO_TO":
			st["task"] = "NONE"
			EventBus.npc_task_changed.emit(id, "NONE")
		elif task == "NONE":
			_step_schedule(id, st)


func _step_farm_task(id: String, st: Dictionary, task: String, dt: float) -> void:
	# Move NPC to farm logically while working off-zone
	st["zone"] = "farm"
	var farm_m: Dictionary = WorldState.markers.get("farm", {})
	if not farm_m.is_empty():
		var fp: Vector2 = farm_m["pos"]
		st["pos"] = [fp.x, fp.y]
	var spd: float = maxf(0.5, float(GameData.villager(id).get("work_speed", 1.0)))
	var p: float = float(_progress.get(id, 0.0)) + dt * spd
	if p < 1.2:
		_progress[id] = p
		return
	_progress[id] = 0.0
	var acted: bool = false
	match task:
		"WATER_CROPS":
			for c in WorldState.get_dry_planted():
				if not HelperManager.is_cell_claimed(c, id):
					acted = WorldState.water(c)
					break
		"HARVEST_CROPS":
			for c in WorldState.get_ripe():
				if not HelperManager.is_cell_claimed(c, id):
					acted = WorldState.harvest(c) != ""
					break
		"PLANT_SEEDS":
			var sid: String = WorldState.seed_to_plant()
			if sid != "":
				for c in WorldState.get_plantable():
					if not HelperManager.is_cell_claimed(c, id):
						acted = WorldState.plant(c, sid)
						break
	if not acted:
		st["task"] = "NONE"
		WorldState.change_affinity(id, int(GameData.price("affinity_task_done", 1)))
		WorldState.add_memory(id, "Finished %s while you were out (day %d)" % [task.to_lower().replace("_", " "), WorldState.day])
		EventBus.npc_task_changed.emit(id, "NONE")
		EventBus.npc_task_done.emit(id, task)


func _step_schedule(id: String, st: Dictionary) -> void:
	var t: float = TimeManager.time_minutes
	var sched: Array = GameData.villager(id).get("schedule", [])
	for e in sched:
		var ed: Dictionary = e
		if t >= float(ed.get("from", 0)) and t < float(ed.get("to", 1441)):
			var mname: String = str(ed.get("marker", ""))
			var m: Dictionary = WorldState.markers.get(mname, {})
			if not m.is_empty():
				var z: String = str(m["zone"])
				# Never teleport into the currently loaded zone silently; leave at portal or home if off-zone
				if z != ZoneManager.current_zone:
					st["zone"] = z
					var mp: Vector2 = m["pos"]
					st["pos"] = [mp.x, mp.y]
			return

