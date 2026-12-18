class_name TVNPC
extends Node2D
## Villager Body: deterministic action executor + daily schedule (02 section 6, 01 section 3.8).
## Tasks run an inner step machine FIND_TARGET -> PATH -> ACT -> repeat or DONE.
## Villagers do not collide with each other, so crowding can never deadlock them.

const ARRIVE_DIST: float = 2.0
const TASK_LIMIT_SEC: float = 30.0

static var reserved: Dictionary = {}

var id: String = ""
var def: Dictionary = {}
var zone: String = "village_a"
var radius: float = 28.0
var speed: float = 55.0
var player: TVPlayer
var brain: TVNPCBrain
var sprite: AnimatedSprite2D
var task_icon: Sprite2D

var state: String = "IDLE"
var step: String = ""
var has_task: bool = false
var in_chat: bool = false
var sleeping: bool = false
var task_target: String = ""

var _dest: Vector2 = Vector2.ZERO
var _dest_zone: String = ""
var _cell: Vector2i = Vector2i(-1, -1)
var _act_timer: float = 0.0
var _wait: float = 0.0
var _path_time: float = 0.0
var _task_end_min: float = -1.0
var _sched_key: String = ""
var _sched_do: String = ""
var _anchor: Vector2 = Vector2.ZERO
var _anchor_zone: String = ""
var _dir: String = "down"
var _mutter_timer: float = 30.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(p_id: String, p_player: TVPlayer) -> void:
	id = p_id
	player = p_player
	def = GameData.villager(id)
	speed = float(def.get("walk_speed", 55))
	name = id.capitalize()


func _ready() -> void:
	add_to_group("persist")
	add_to_group("npcs")
	_rng.seed = hash(id)
	_mutter_timer = _rng.randf_range(20.0, 60.0)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = TVArt.character_frames(str(def.get("sheet", "")))
	sprite.offset = Vector2(0, -12)
	add_child(sprite)
	sprite.play("idle_down")
	task_icon = Sprite2D.new()
	task_icon.position = Vector2(0, -30)
	task_icon.visible = false
	add_child(task_icon)
	brain = TVNPCBrain.new()
	brain.npc = self
	add_child(brain)


func display_name() -> String:
	return str(def.get("name", id))


func get_interact_label() -> String:
	return "Talk"


func _interior_room() -> String:
	if has_task and state == "FOLLOW_PLAYER":
		return WorldState.current_interior_room
	if id == "mira" and (QuestManager.is_active("SQ10") or StoryManager.active_scene.get("id", "") == "m_h6"):
		return "gran"
	if id == "tobi" and (StoryManager.active_scene.get("id", "") in ["t_h6", "mq01_cart_deliver"]):
		return "tobi_back"
	match id:
		"mira":
			return "mira"
		"tobi":
			return "tobi_front"
		"wren":
			return "wren"
	return "gran"


func can_interact() -> bool:
	if zone == "interior" and _interior_room() != WorldState.current_interior_room:
		return false
	return not sleeping and visible


func work_speed() -> float:
	return maxf(0.3, float(def.get("work_speed", 1.0)))


# ---------------------------------------------------------------- public API (called by NPCBrain / Main)
func start_task(action: String, target: String = "") -> void:
	_release()
	has_task = true
	state = action
	task_target = target
	step = "FIND_TARGET"
	in_chat = false
	sleeping = false
	visible = true
	sprite.visible = true
	_task_end_min = -1.0
	_path_time = 0.0
	var _st: Dictionary = WorldState.npc(id)
	_st["task"] = action
	_st["task_target"] = target
	EventBus.npc_task_changed.emit(id, action)
	_set_icon(action)
	Log.i("npc", "%s starts %s %s" % [id, action, target])


func cancel_task() -> void:
	if not has_task:
		return
	_release()
	has_task = false
	state = "IDLE"
	_sched_key = ""
	_set_icon("")
	var _st: Dictionary = WorldState.npc(id)
	_st["task"] = "NONE"
	EventBus.npc_task_changed.emit(id, "NONE")


func reset_for_new_day(keep_farm_task: bool = false) -> void:
	# Read WorldState, not the actor queue: the off-zone simulator may have finished the job.
	var saved: Dictionary = WorldState.npc(id)
	var pending: String = str(saved.get("task", "NONE"))
	var target: String = str(saved.get("task_target", ""))
	_release()
	has_task = false
	in_chat = false
	state = "IDLE"
	_sched_key = ""
	_set_icon("")
	if keep_farm_task and pending in WorldState.OVERNIGHT_NPC_TASKS:
		# Keep the job location and replan at dawn; avoid sending an active worker
		# home and routing them back through unrelated zones.
		var saved_zone: String = ZoneManager.normalize_zone(str(saved.get("zone", zone)))
		var saved_pos: Array = saved.get("pos", [])
		if saved_zone != zone and saved_pos.size() >= 2:
			global_position = Vector2(float(saved_pos[0]), float(saved_pos[1]))
			zone = saved_zone
		start_task(pending, target)
		return
	var home: Dictionary = WorldState.markers.get(str(def.get("home", "")), {})
	if not home.is_empty():
		global_position = home["pos"]
		zone = str(home["zone"])


func restore(d: Dictionary) -> void:
	var pos: Array = d.get("pos", [])
	if pos.size() >= 2:
		global_position = Vector2(float(pos[0]), float(pos[1]))
		zone = ZoneManager.normalize_zone(str(d.get("zone", zone)))
	else:
		reset_for_new_day()
	var task: String = str(d.get("task", "NONE"))
	if task in WorldState.OVERNIGHT_NPC_TASKS:
		start_task(task, str(d.get("task_target", "")))


func write_state() -> void:
	var d: Dictionary = WorldState.npc(id)
	d["pos"] = [global_position.x, global_position.y]
	d["zone"] = zone
	d["task"] = state if has_task else "NONE"
	d["task_target"] = task_target if has_task else ""


func face_player() -> void:
	if player == null:
		return
	var d: Vector2 = player.global_position - global_position
	_dir = _dir_from(d)
	sprite.play("idle_" + _dir)


# ---------------------------------------------------------------- frame loop
func _process(delta: float) -> void:
	if in_chat or not TimeManager.running or TimeManager.is_hard_paused():
		return
	var st: Dictionary = WorldState.npc(id)
	if zone != ZoneManager.current_zone:
		# Sync from NPCOfflineSim if off-zone simulation moved this NPC
		var sim_zone: String = ZoneManager.normalize_zone(str(st.get("zone", zone)))
		if sim_zone == ZoneManager.current_zone:
			zone = sim_zone
			var sp: Array = st.get("pos", [])
			if sp.size() >= 2:
				global_position = Vector2(float(sp[0]), float(sp[1]))
		visible = false
		if not has_task:
			_run_schedule(delta)
			return
		# If task targets current zone (e.g. player in farm asked Mira in village_a to water), walk in via portal
		if state in ["WATER_CROPS", "HARVEST_CROPS", "PLANT_SEEDS"] and ZoneManager.current_zone == "farm":
			_run_task(delta)
		return
	visible = not sleeping and (zone != "interior" or _interior_room() == WorldState.current_interior_room)
	if has_task:
		_run_task(delta)
	else:
		_run_schedule(delta)
	_maybe_mutter(delta)


func _run_task(delta: float) -> void:
	match state:
		"WATER_CROPS", "HARVEST_CROPS", "PLANT_SEEDS":
			_run_farm_task(delta)
		"FOLLOW_PLAYER":
			_run_follow(delta)
		"GO_TO":
			if step == "FIND_TARGET":
				var m: Dictionary = WorldState.markers.get(task_target, {})
				if m.is_empty():
					_task_fail()
					return
				_go(m["pos"], str(m["zone"]))
				step = "PATH"
			elif step == "PATH":
				if _travel(delta):
					step = "STAY"
					_task_end_min = TimeManager.time_minutes + 60.0
					_idle_anim()
				elif _path_time > TASK_LIMIT_SEC * 2.0:
					_task_fail()
			elif step == "STAY":
				_wander_step(delta, 24.0)
				if TimeManager.time_minutes >= _task_end_min:
					_task_done(true)
		"SLEEP", "WANDER":
			if step == "FIND_TARGET":
				_anchor = global_position
				_anchor_zone = zone
				_task_end_min = TimeManager.time_minutes + 60.0
				step = "STAY"
				if state == "SLEEP":
					EventBus.npc_emote.emit(id, "sleep")
					_idle_anim()
			elif step == "STAY":
				if state == "WANDER":
					_wander_step(delta, 40.0)
				if TimeManager.time_minutes >= _task_end_min:
					_task_done(true)
		_:
			_task_done(false)


func _run_farm_task(delta: float) -> void:
	match step:
		"FIND_TARGET":
			var cells: Array[Vector2i] = _candidates()
			if cells.is_empty():
				_task_done(true)
				return
			_cell = _nearest(cells)
			reserved[_cell] = id
			_go(_stand_pos(_cell), "farm")
			_path_time = 0.0
			step = "PATH"
		"PATH":
			if _travel(delta):
				step = "ACT"
				_act_timer = 0.9 / work_speed()
				_dir = "up"
				sprite.play("idle_up")
			elif _path_time > TASK_LIMIT_SEC:
				_task_fail()
		"ACT":
			_act_timer -= delta
			if _act_timer <= 0.0:
				_do_act(_cell)
				_release()
				step = "FIND_TARGET"


func _candidates() -> Array[Vector2i]:
	var all: Array[Vector2i] = []
	match state:
		"WATER_CROPS":
			all = WorldState.get_dry_planted()
		"HARVEST_CROPS":
			all = WorldState.get_ripe()
		"PLANT_SEEDS":
			if WorldState.seed_to_plant() != "":
				all = WorldState.get_plantable()
	var out: Array[Vector2i] = []
	for c in all:
		if (not reserved.has(c) or str(reserved[c]) == id) and not HelperManager.is_cell_claimed(c, id):
			out.append(c)
	return out


func _do_act(cell: Vector2i) -> void:
	var world_pos: Vector2 = Vector2(cell * 16) + Vector2(8, 4)
	match state:
		"WATER_CROPS":
			if WorldState.water(cell):
				AudioManager.play_sfx("water")
				EventBus.float_text.emit(world_pos, "~", Color(0.6, 0.8, 1.0))
		"HARVEST_CROPS":
			var item: String = WorldState.harvest(cell)
			if item != "":
				AudioManager.play_sfx("harvest")
				EventBus.float_text.emit(world_pos, "+1 " + GameData.item_name(item), Color(1, 0.95, 0.6))
		"PLANT_SEEDS":
			var seed_id: String = WorldState.seed_to_plant()
			if seed_id != "" and WorldState.plant(cell, seed_id):
				AudioManager.play_sfx("plant")


func _stand_pos(cell: Vector2i) -> Vector2:
	return Vector2(cell * 16) + Vector2(8, 22)


func _nearest(cells: Array[Vector2i]) -> Vector2i:
	var best: Vector2i = cells[0]
	var best_d: float = INF
	var here: Vector2 = global_position
	if zone != "farm":
		var m: Dictionary = WorldState.markers.get("arrive_farm", {})
		if not m.is_empty():
			here = m["pos"]
	for c in cells:
		var d: float = here.distance_squared_to(_stand_pos(c))
		if d < best_d:
			best_d = d
			best = c
	return best


func _run_follow(delta: float) -> void:
	if player == null:
		_task_done(false)
		return
	if TimeManager.time_minutes >= 1260.0:
		EventBus.npc_said.emit(id, GameData.line(id, "busy_done_late"), "sleep")
		_task_done(false)
		return
	var target: Vector2 = player.global_position + Vector2(-14 if player.facing.x >= 0 else 14, 6)
	if zone != player.zone or global_position.distance_to(player.global_position) > 26.0:
		_go(target, player.zone)
		_travel(delta)
	else:
		_idle_anim()


func _task_done(success: bool) -> void:
	var finished: String = state
	_release()
	has_task = false
	state = "IDLE"
	_sched_key = ""
	_set_icon("")
	var _st: Dictionary = WorldState.npc(id)
	_st["task"] = "NONE"
	EventBus.npc_task_changed.emit(id, "NONE")
	if success and finished in ["WATER_CROPS", "HARVEST_CROPS", "PLANT_SEEDS", "GO_TO"]:
		WorldState.change_affinity(id, int(GameData.price("affinity_task_done", 1)))
		WorldState.add_memory(id, "Finished %s for the player (day %d)" % [finished.to_lower().replace("_", " "), WorldState.day])
		EventBus.npc_said.emit(id, GameData.line(id, "done"), "happy")
		EventBus.npc_task_done.emit(id, finished)


func _task_fail() -> void:
	_release()
	has_task = false
	state = "IDLE"
	_sched_key = ""
	_set_icon("")
	var _st: Dictionary = WorldState.npc(id)
	_st["task"] = "NONE"
	EventBus.npc_task_changed.emit(id, "NONE")
	EventBus.npc_said.emit(id, GameData.line(id, "cant_reach"), "sweat")


func _release() -> void:
	for c in reserved.keys():
		if str(reserved[c]) == id:
			reserved.erase(c)


# ---------------------------------------------------------------- schedule
func _current_entry() -> Dictionary:
	var t: float = TimeManager.time_minutes
	var sched: Array = def.get("schedule", [])
	for e in sched:
		var ed: Dictionary = e
		if t >= float(ed.get("from", 0)) and t < float(ed.get("to", 1441)):
			return ed
	return {"from": 0, "do": "sleep", "marker": def.get("home", "")}


func _run_schedule(delta: float) -> void:
	var e: Dictionary = _current_entry()
	var key: String = str(e.get("from", 0))
	if key != _sched_key:
		_sched_key = key
		_sched_do = str(e.get("do", "work"))
		var m: Dictionary = WorldState.markers.get(str(e.get("marker", "")), {})
		if m.is_empty():
			m = {"pos": global_position, "zone": zone}
		_anchor = m["pos"]
		_anchor_zone = str(m["zone"])
		_go(_anchor, _anchor_zone)
		_path_time = 0.0
		step = "PATH"
		if sleeping:
			sleeping = false
			sprite.visible = true
	match step:
		"PATH":
			if _travel(delta) or _path_time > TASK_LIMIT_SEC * 2.0:
				if _path_time > TASK_LIMIT_SEC * 2.0:
					global_position = _anchor
					zone = _anchor_zone
				if _sched_do == "sleep":
					step = "ASLEEP"
					sleeping = true
					sprite.visible = false
				else:
					step = "WANDER"
					_wait = _rng.randf_range(0.5, 2.0)
		"WANDER":
			_wander_step(delta, 44.0)
		"ASLEEP":
			pass


func _wander_step(delta: float, radius_px: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		_idle_anim()
		if _wait <= 0.0:
			var off: Vector2 = Vector2(_rng.randf_range(-radius_px, radius_px), _rng.randf_range(-radius_px * 0.6, radius_px * 0.6))
			var base: Vector2 = _anchor if _anchor_zone == zone else global_position
			_go(base + off, zone)
		return
	if _travel(delta):
		_wait = _rng.randf_range(1.5, 4.5)


## Lets an idle thought move the villager a little without counting as a player task.
func idle_go_to(marker_name: String) -> void:
	var m: Dictionary = WorldState.markers.get(marker_name, {})
	if has_task or m.is_empty() or str(m["zone"]) != zone:
		return
	_anchor = m["pos"]
	_anchor_zone = zone
	_go(_anchor, zone)
	step = "PATH"


# ---------------------------------------------------------------- movement
func _go(p: Vector2, p_zone: String) -> void:
	_dest = p
	_dest_zone = p_zone


## Moves toward _dest, walking to the zone portal first if the destination is in another zone.
func sync_from_world_state() -> void:
	var st: Dictionary = WorldState.npc(id)
	zone = ZoneManager.normalize_zone(str(st.get("zone", zone)))
	var pos: Array = st.get("pos", [])
	if pos.size() >= 2:
		global_position = Vector2(float(pos[0]), float(pos[1]))
	var task_now: String = str(st.get("task", "NONE"))
	if has_task and task_now == "NONE":
		has_task = false
		state = "IDLE"
		_set_icon("")
	visible = not sleeping and zone == ZoneManager.current_zone and (zone != "interior" or _interior_room() == WorldState.current_interior_room)


func _travel(delta: float) -> bool:
	_path_time += delta
	if _dest_zone != "" and zone != _dest_zone:
		var portal: Dictionary = ZoneManager.portal_between(zone, _dest_zone)
		var arrive: Dictionary = ZoneManager.arrive_in(_dest_zone)
		if portal.is_empty() or arrive.is_empty():
			global_position = _dest
			zone = _dest_zone
			write_state()
			return true
		if _step_towards(portal["pos"], delta):
			global_position = arrive["pos"]
			zone = _dest_zone
			write_state()
		return false
	return _step_towards(_dest, delta)


func _step_towards(p: Vector2, delta: float) -> bool:
	var d: Vector2 = p - global_position
	var dist: float = d.length()
	if dist <= ARRIVE_DIST:
		global_position = p
		return true
	var mv: float = speed * delta
	if mv >= dist:
		global_position = p
		return true
	global_position += d / dist * mv
	_dir = _dir_from(d)
	var anim: String = "walk_" + _dir
	if sprite.animation != anim:
		sprite.play(anim)
	return false


func _idle_anim() -> void:
	var anim: String = "idle_" + _dir
	if sprite.animation != anim:
		sprite.play(anim)


func _dir_from(d: Vector2) -> String:
	if absf(d.x) > absf(d.y):
		return "right" if d.x > 0.0 else "left"
	return "down" if d.y >= 0.0 else "up"


func _set_icon(action: String) -> void:
	var path: String = ""
	match action:
		"WATER_CROPS":
			path = "res://assets/icons/watering_can.png"
		"HARVEST_CROPS":
			path = "res://assets/icons/basket.png"
		"PLANT_SEEDS":
			task_icon.texture = TVArt.frame(["sl_plants", 0, 0])
			task_icon.visible = true
			return
		"FOLLOW_PLAYER":
			path = "res://assets/icons/heart.png"
	if path == "":
		task_icon.visible = false
		return
	task_icon.texture = TVArt.tex(path)
	task_icon.visible = true


func _maybe_mutter(delta: float) -> void:
	_mutter_timer -= delta
	if _mutter_timer > 0.0:
		return
	_mutter_timer = _rng.randf_range(45.0, 90.0)
	if has_task or sleeping or player == null or player.zone != zone:
		return
	if global_position.distance_to(player.global_position) > 140.0:
		return
	brain.idle_thought()
