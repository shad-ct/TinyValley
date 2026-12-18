class_name TVHelperActor
extends Node2D
## Live in-zone representation of a hired helper (Fieldhand or Runner).
## Reuses HelperManager atomic execution so live and off-zone work never double-charge or duplicate.

const ARRIVE_DIST: float = 3.0

var id: String = ""
var zone: String = "farm"
var radius: float = 28.0
var sprite: AnimatedSprite2D
var task_icon: Sprite2D
var in_chat: bool = false

var _dir: String = "down"
var _step: String = "PLAN"
var _target_cell: Vector2i = Vector2i(-1, -1)
var _target_action: String = ""
var _dest: Vector2 = Vector2.ZERO
var _dest_zone: String = ""
var _act_timer: float = 0.0
var _wait_timer: float = 0.0
var _runner_phase: String = "" # "TO_SHOP" | "TO_FARM"


func setup(p_id: String) -> void:
	id = p_id
	name = "Helper_" + id.capitalize()


func _ready() -> void:
	add_to_group("persist")
	add_to_group("helpers")
	add_to_group("interactable")
	var prof: Dictionary = GameData.helper_profile(id)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = TVArt.character_frames(str(prof.get("sheet", "res://assets/original/chars/bram.png")))
	sprite.offset = Vector2(0, -12)
	add_child(sprite)
	sprite.play("idle_down")
	task_icon = Sprite2D.new()
	task_icon.position = Vector2(0, -30)
	task_icon.visible = false
	add_child(task_icon)
	sync_from_manager()


func display_name() -> String:
	return str(GameData.helper_profile(id).get("name", id.capitalize()))


func role_name() -> String:
	var c: Dictionary = HelperManager.get_contract(id)
	var rid: String = str(c.get("role", "fieldhand"))
	var roles: Dictionary = GameData.helpers_cfg.get("roles", {})
	return str((roles.get(rid, {}) as Dictionary).get("name", rid.capitalize()))


func get_interact_label() -> String:
	return "Talk"


func can_interact() -> bool:
	return visible and HelperManager.contracts.has(id)


func face_player(p_pos: Vector2) -> void:
	var d: Vector2 = p_pos - global_position
	_dir = _dir_from(d)
	if sprite != null:
		sprite.play("idle_" + _dir)


func sync_from_manager() -> void:
	var c: Dictionary = HelperManager.get_contract(id)
	if c.is_empty():
		visible = false
		return
	var st: Dictionary = c.get("state", {})
	zone = ZoneManager.normalize_zone(str(st.get("zone", "farm")))
	var pos: Array = st.get("pos", [])
	if pos.size() >= 2:
		global_position = Vector2(float(pos[0]), float(pos[1]))
	_step = "PLAN"
	_runner_phase = ""
	_target_cell = Vector2i(-1, -1)
	_target_action = ""
	_wait_timer = 0.2
	_refresh_visibility()
	_refresh_icon(c)


func write_state() -> void:
	var c: Dictionary = HelperManager.get_contract(id)
	if c.is_empty():
		return
	var st: Dictionary = c.get("state", {})
	st["zone"] = zone
	st["pos"] = [global_position.x, global_position.y]


func _refresh_visibility() -> void:
	visible = HelperManager.contracts.has(id) and zone == ZoneManager.current_zone


func _refresh_icon(c: Dictionary) -> void:
	if task_icon == null:
		return
	if bool(c.get("paused", false)) or not HelperManager.is_in_shift():
		task_icon.visible = false
		return
	var role_id: String = str(c.get("role", ""))
	if _step == "PLAN" and _wait_timer > 0.0:
		task_icon.visible = false
		return
	if role_id == "runner" and _runner_phase != "":
		task_icon.texture = TVArt.tex("res://assets/icons/coin.png")
		task_icon.visible = true
	elif _target_action == "water":
		task_icon.texture = TVArt.tex("res://assets/icons/watering_can.png")
		task_icon.visible = true
	elif _target_action == "harvest":
		task_icon.texture = TVArt.tex("res://assets/icons/basket.png")
		task_icon.visible = true
	elif _target_action == "plant":
		task_icon.texture = TVArt.frame(["sl_plants", 0, 0])
		task_icon.visible = true
	else:
		task_icon.visible = false


func _process(delta: float) -> void:
	if in_chat or not TimeManager.running or TimeManager.is_hard_paused():
		return
	var c: Dictionary = HelperManager.get_contract(id)
	if c.is_empty():
		visible = false
		return
	var role_id: String = str(c.get("role", "fieldhand"))
	var st: Dictionary = c.get("state", {})
	# Sync from off-zone simulation if we are not in the helper's active view
	var sim_zone: String = ZoneManager.normalize_zone(str(st.get("zone", zone)))
	if sim_zone != zone and sim_zone == ZoneManager.current_zone:
		zone = sim_zone
		var sp: Array = st.get("pos", [])
		if sp.size() >= 2:
			global_position = Vector2(float(sp[0]), float(sp[1]))
	_refresh_visibility()
	if role_id == "fieldhand" and ZoneManager.current_zone != "farm":
		return
	if role_id == "runner" and ZoneManager.current_zone != "farm" and ZoneManager.current_zone != "village_a":
		return
	if bool(c.get("paused", false)) or not HelperManager.is_in_shift():
		_idle_anim()
		HelperManager.release_worker(id)
		HelperManager.in_flight_runner.erase(id)
		_step = "PLAN"
		_runner_phase = ""
		task_icon.visible = false
		return
	if role_id == "runner":
		_step_runner(delta, c)
	else:
		_step_fieldhand(delta, c)
	_refresh_icon(c)


func _walk_speed(role_id: String) -> float:
	var roles: Dictionary = GameData.helpers_cfg.get("roles", {})
	return float((roles.get(role_id, {}) as Dictionary).get("walk_speed", 54.0))


func _work_speed(role_id: String) -> float:
	var roles: Dictionary = GameData.helpers_cfg.get("roles", {})
	return maxf(0.5, float((roles.get(role_id, {}) as Dictionary).get("work_speed", 1.0)))


func _step_runner(delta: float, c: Dictionary) -> void:
	var st: Dictionary = c.get("state", {})
	match _step:
		"PLAN":
			if _wait_timer > 0.0:
				_wait_timer -= delta
				_idle_anim()
				return
			var plan: Dictionary = HelperManager.plan_runner(id)
			if not bool(plan.get("ok", false)):
				st["status"] = str(plan.get("status", "done"))
				st["status_reason"] = str(plan.get("reason", ""))
				_idle_anim()
				_wait_timer = 1.5
				return
			HelperManager.in_flight_runner[id] = {"seed_item": str(plan["seed_item"]), "qty": int(plan["qty"])}
			_runner_phase = "TO_SHOP"
			var m_key: String = "seed_stall" if str(plan["shop"]) == "seed_stall" else "portal_village_b"
			var m: Dictionary = WorldState.markers.get(m_key, WorldState.markers.get("seed_stall", {}))
			_dest = m.get("pos", Vector2(200, 258))
			_dest_zone = str(m.get("zone", "village_a"))
			_step = "WALK"
			st["status"] = "working"
			st["status_reason"] = "Heading to %s" % HelperManager.shop_name(str(plan["shop"]))
		"WALK":
			if _travel(delta, _walk_speed("runner")):
				if _runner_phase == "TO_SHOP":
					_runner_phase = "TO_FARM"
					var fm: Dictionary = WorldState.markers.get("bin", WorldState.markers.get("farm", {}))
					_dest = fm.get("pos", Vector2(344, 170))
					_dest_zone = str(fm.get("zone", "farm"))
					st["status_reason"] = "Delivering seeds to farm stock"
				else:
					HelperManager.try_execute_runner(id, true)
					_runner_phase = ""
					_step = "PLAN"
					_wait_timer = 1.2
					write_state()


func _step_fieldhand(delta: float, c: Dictionary) -> void:
	var st: Dictionary = c.get("state", {})
	match _step:
		"PLAN":
			if _wait_timer > 0.0:
				_wait_timer -= delta
				_idle_anim()
				return
			var tgt: Dictionary = HelperManager.next_fieldhand_target(id)
			if not bool(tgt.get("ok", false)):
				st["status"] = str(tgt.get("status", "done"))
				st["status_reason"] = str(tgt.get("reason", ""))
				_target_action = ""
				_idle_anim()
				_wait_timer = 1.5
				return
			var cell: Vector2i = tgt["cell"]
			if not HelperManager.reserve_cell(cell, id):
				_wait_timer = 0.4
				return
			_target_cell = cell
			_target_action = str(tgt["action"])
			_dest = Vector2(cell * 16) + Vector2(8, 22)
			_dest_zone = "farm"
			_step = "WALK"
			st["status"] = "working"
			st["status_reason"] = "%s (%d,%d)" % [str({"plant": "Planting", "water": "Watering", "harvest": "Harvesting"}.get(_target_action, "Tending")), cell.x, cell.y]
		"WALK":
			if _travel(delta, _walk_speed("fieldhand")):
				_step = "ACT"
				_act_timer = 0.85 / _work_speed("fieldhand")
				_dir = "up"
				if sprite != null:
					sprite.play("idle_up")
		"ACT":
			_act_timer -= delta
			if _act_timer <= 0.0:
				var ok: bool = HelperManager.commit_fieldhand_action(id, _target_action, _target_cell)
				if ok:
					var wp: Vector2 = Vector2(_target_cell * 16) + Vector2(8, 4)
					if _target_action == "water":
						AudioManager.play_sfx("water")
						EventBus.float_text.emit(wp, "~", Color(0.6, 0.8, 1.0))
					elif _target_action == "plant":
						AudioManager.play_sfx("plant")
					elif _target_action == "harvest":
						AudioManager.play_sfx("harvest")
						EventBus.float_text.emit(wp, "Picked", Color(1, 0.95, 0.6))
				_target_action = ""
				_step = "PLAN"
				_wait_timer = 0.15
				write_state()


func _travel(delta: float, spd: float) -> bool:
	if _dest_zone != "" and zone != _dest_zone:
		var portal: Dictionary = ZoneManager.portal_between(zone, _dest_zone)
		var arrive: Dictionary = ZoneManager.arrive_in(_dest_zone)
		if portal.is_empty() or arrive.is_empty():
			global_position = _dest
			zone = _dest_zone
			write_state()
			_refresh_visibility()
			return true
		if _step_towards(portal["pos"], delta, spd):
			global_position = arrive["pos"]
			zone = _dest_zone
			write_state()
			_refresh_visibility()
		return false
	return _step_towards(_dest, delta, spd)


func _step_towards(p: Vector2, delta: float, spd: float) -> bool:
	var d: Vector2 = p - global_position
	var dist: float = d.length()
	if dist <= ARRIVE_DIST:
		global_position = p
		return true
	var mv: float = spd * delta
	if mv >= dist:
		global_position = p
		return true
	global_position += d / dist * mv
	_dir = _dir_from(d)
	var anim: String = "walk_" + _dir
	if sprite != null and sprite.animation != anim:
		sprite.play(anim)
	return false


func _idle_anim() -> void:
	var anim: String = "idle_" + _dir
	if sprite != null and sprite.animation != anim:
		sprite.play(anim)


func _dir_from(d: Vector2) -> String:
	if absf(d.x) > absf(d.y):
		return "right" if d.x > 0.0 else "left"
	return "down" if d.y >= 0.0 else "up"

