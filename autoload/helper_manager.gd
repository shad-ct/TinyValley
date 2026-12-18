extends Node
## Hired helpers, contracts, standing orders, atomic budgets/wages, and deterministic execution (doc 11).

var contracts: Dictionary = {}
var today_wages: int = 0
var today_purchases: int = 0
var reserved_cells: Dictionary = {} # Vector2i -> helper_id
var in_flight_runner: Dictionary = {} # helper_id -> {"seed_item": String, "qty": int}
var _sim_progress: Dictionary = {}


func reset() -> void:
	contracts = {}
	today_wages = 0
	today_purchases = 0
	reserved_cells.clear()
	in_flight_runner.clear()
	_sim_progress.clear()
	EventBus.helpers_changed.emit()


func cfg() -> Dictionary:
	return GameData.helpers_cfg


func max_active() -> int:
	return int(cfg().get("max_active", 3))


func storage_cap() -> int:
	return int(cfg().get("storage_cap", 99))


func active_count() -> int:
	return contracts.size()


func is_unlocked() -> bool:
	return int(WorldState.stats.get("harvested", 0)) >= 1 and StoryManager.is_flag_set("met_tobi")


func unlock_reason() -> String:
	var has_harvest: bool = int(WorldState.stats.get("harvested", 0)) >= 1
	var met_tobi: bool = StoryManager.is_flag_set("met_tobi")
	if not has_harvest and not met_tobi:
		return "Help Board unlocks after your first harvest and Tobi's shop intro."
	if not has_harvest:
		return "Help Board unlocks after your first harvest."
	if not met_tobi:
		return "Help Board unlocks after Tobi's shop intro."
	return ""


func is_in_shift() -> bool:
	var t: float = TimeManager.time_minutes
	var t0: float = float(cfg().get("shift_start_min", 360))
	var t1: float = float(cfg().get("shift_end_min", 1200))
	return t >= t0 and t < t1


func next_hire_terms() -> Dictionary:
	var tiers: Array = cfg().get("hire_tiers", [{"upfront": 100, "wage": 10}, {"upfront": 1000, "wage": 25}])
	var cnt: int = active_count()
	var idx: int = mini(cnt, maxi(0, tiers.size() - 1))
	var td: Dictionary = tiers[idx] if idx < tiers.size() else {"upfront": 1000, "wage": 25}
	var upfront: int = int(td.get("upfront", 100))
	var wage: int = int(td.get("wage", 10))
	return {
		"tier": idx,
		"upfront": upfront,
		"wage": wage,
		"active_count": cnt,
		"max_active": max_active(),
		"slots_full": cnt >= max_active(),
		"can_afford": WorldState.gold >= upfront,
	}


func get_contract(helper_id: String) -> Dictionary:
	var d: Variant = contracts.get(helper_id, {})
	return d if d is Dictionary else {}


func get_all_contracts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var keys: Array = contracts.keys()
	keys.sort()
	for k in keys:
		var d: Variant = contracts[k]
		if d is Dictionary:
			out.append(d as Dictionary)
	return out


func default_order(role_id: String) -> Dictionary:
	var defs: Dictionary = cfg().get("defaults", {})
	var base: Variant = defs.get(role_id, {})
	return (base as Dictionary).duplicate(true) if base is Dictionary else {}


func sanitize_order(role_id: String, raw: Dictionary) -> Dictionary:
	var base: Dictionary = default_order(role_id)
	if role_id == "runner":
		var shops: Dictionary = cfg().get("shop_hours", {})
		var shop_id: String = str(raw.get("shop", base.get("shop", "seed_stall")))
		if not shops.has(shop_id):
			shop_id = "seed_stall"
		var seed_item: String = str(raw.get("seed_item", base.get("seed_item", "seed_wheat")))
		if GameData.crop_for_item(seed_item) == "" or not seed_item.begins_with("seed_"):
			seed_item = "seed_wheat"
		var target_stock: int = clampi(int(raw.get("target_stock", base.get("target_stock", 8))), 1, storage_cap())
		var daily_cap: int = maxi(0, int(raw.get("daily_cap", base.get("daily_cap", 40))))
		return {
			"shop": shop_id,
			"seed_item": seed_item,
			"target_stock": target_stock,
			"daily_cap": daily_cap,
		}
	var plots: Dictionary = cfg().get("plots", {})
	var plot_id: String = str(raw.get("plot", base.get("plot", "main_plot")))
	if not plots.has(plot_id):
		plot_id = "main_plot"
	var crop_id: String = str(raw.get("crop_id", base.get("crop_id", "wheat")))
	if GameData.crop(crop_id).is_empty():
		crop_id = "wheat"
	var plant_enabled: bool = bool(raw.get("plant_enabled", base.get("plant_enabled", true)))
	var water_enabled: bool = bool(raw.get("water_enabled", base.get("water_enabled", true)))
	var daily_plant_cap: int = maxi(0, int(raw.get("daily_plant_cap", base.get("daily_plant_cap", 0))))
	return {
		"plot": plot_id,
		"crop_id": crop_id,
		"plant_enabled": plant_enabled,
		"water_enabled": water_enabled,
		"harvest_enabled": bool(raw.get("harvest_enabled", false)),
		"daily_plant_cap": daily_plant_cap,
	}


func hire_helper(profile_id: String, role_id: String, raw_order: Dictionary = {}) -> Dictionary:
	if not is_unlocked():
		return {"ok": false, "reason": unlock_reason()}
	var prof: Dictionary = GameData.helper_profile(profile_id)
	if prof.is_empty():
		return {"ok": false, "reason": "Unknown helper profile."}
	var roles: Dictionary = cfg().get("roles", {})
	if not roles.has(role_id):
		return {"ok": false, "reason": "Unknown role."}
	if contracts.has(profile_id):
		return {"ok": false, "reason": "%s is already hired." % str(prof.get("name", profile_id))}
	var terms: Dictionary = next_hire_terms()
	if bool(terms["slots_full"]):
		return {"ok": false, "reason": "Maximum of %d active helpers reached." % max_active()}
	var upfront: int = int(terms["upfront"])
	var wage: int = int(terms["wage"])
	if WorldState.gold < upfront:
		return {"ok": false, "reason": "Need %dg upfront to hire %s (you have %dg)." % [upfront, str(prof.get("name", profile_id)), WorldState.gold]}
	var order: Dictionary = sanitize_order(role_id, raw_order)
	WorldState.add_gold(-upfront)
	var start_zone: String = "village_a" if role_id == "runner" else "farm"
	var start_marker: String = "seed_stall" if role_id == "runner" else "farm"
	var m: Dictionary = WorldState.markers.get(start_marker, {})
	var start_pos: Array = [float((m["pos"] as Vector2).x), float((m["pos"] as Vector2).y)] if not m.is_empty() else [220.0, 180.0]
	var role_name: String = str((roles[role_id] as Dictionary).get("name", role_id.capitalize()))
	contracts[profile_id] = {
		"id": profile_id,
		"role": role_id,
		"hire_tier": int(terms["tier"]),
		"upfront_paid": upfront,
		"daily_wage": wage,
		"paused": false,
		"hired_day": WorldState.day,
		"order": order,
		"state": {
			"status": "ready",
			"status_reason": "Standing order active",
			"last_action": "Hired today",
			"next_action": next_action_label(role_id, order),
			"wage_paid_day": -1,
			"day_spent_day": WorldState.day,
			"day_spent_gold": 0,
			"day_planted_day": WorldState.day,
			"day_planted_count": 0,
			"worked_today": false,
			"zone": start_zone,
			"pos": start_pos,
			"memories": ["Hired on day %d as %s." % [WorldState.day, role_name]],
		},
	}
	EventBus.helpers_changed.emit()
	EventBus.toast.emit("Hired %s (%s) for %dg!" % [str(prof.get("name", profile_id)), role_name, upfront])
	return {"ok": true, "contract": contracts[profile_id]}


func update_order(helper_id: String, raw_order: Dictionary) -> Dictionary:
	var c: Dictionary = get_contract(helper_id)
	if c.is_empty():
		return {"ok": false, "reason": "Helper not hired."}
	release_worker(helper_id)
	in_flight_runner.erase(helper_id)
	var role_id: String = str(c.get("role", "fieldhand"))
	var order: Dictionary = sanitize_order(role_id, raw_order)
	c["order"] = order
	var st: Dictionary = c.get("state", {})
	st["next_action"] = next_action_label(role_id, order)
	if not bool(c.get("paused", false)):
		st["status"] = "ready"
		st["status_reason"] = "Order updated"
	EventBus.helpers_changed.emit()
	return {"ok": true}


func set_paused(helper_id: String, paused: bool) -> bool:
	var c: Dictionary = get_contract(helper_id)
	if c.is_empty():
		return false
	c["paused"] = paused
	release_worker(helper_id)
	in_flight_runner.erase(helper_id)
	var st: Dictionary = c.get("state", {})
	if paused:
		st["status"] = "paused"
		st["status_reason"] = "Contract paused (no wage on future days)"
	else:
		st["status"] = "ready"
		st["status_reason"] = "Resumed standing order"
	EventBus.helpers_changed.emit()
	return true


func end_contract(helper_id: String) -> bool:
	if not contracts.has(helper_id):
		return false
	release_worker(helper_id)
	in_flight_runner.erase(helper_id)
	_sim_progress.erase(helper_id)
	contracts.erase(helper_id)
	EventBus.helpers_changed.emit()
	return true


func add_memory(helper_id: String, text: String) -> void:
	var c: Dictionary = get_contract(helper_id)
	if c.is_empty() or text.strip_edges() == "":
		return
	var st: Dictionary = c.get("state", {})
	var mems: Array = st.get("memories", [])
	var clean: String = text.strip_edges().left(60)
	if not mems.is_empty() and str(mems[mems.size() - 1]) == clean:
		return
	mems.append(clean)
	while mems.size() > 4:
		mems.remove_at(1)
	st["memories"] = mems


# ---------------------------------------------------------------- reservations & plots
func is_cell_claimed(cell: Vector2i, worker_id: String) -> bool:
	if TVNPC.reserved.has(cell) and str(TVNPC.reserved[cell]) != worker_id:
		return true
	if reserved_cells.has(cell) and str(reserved_cells[cell]) != worker_id:
		return true
	return false


func reserve_cell(cell: Vector2i, worker_id: String) -> bool:
	if is_cell_claimed(cell, worker_id):
		return false
	reserved_cells[cell] = worker_id
	return true


func release_worker(worker_id: String) -> void:
	for cell in reserved_cells.keys():
		if str(reserved_cells[cell]) == worker_id:
			reserved_cells.erase(cell)


func release_all() -> void:
	reserved_cells.clear()
	in_flight_runner.clear()


func available_plots() -> Array[String]:
	var out: Array[String] = []
	var plots: Dictionary = cfg().get("plots", {})
	for pid in ["main_plot", "north_bed", "south_bed", "mira_row"]:
		if not plots.has(pid):
			continue
		var pd: Dictionary = plots[pid]
		var fl: String = str(pd.get("flag", ""))
		if fl == "" or StoryManager.is_flag_set(fl):
			out.append(pid)
	return out


func plot_cells(plot_id: String) -> Array[Vector2i]:
	var plots: Dictionary = cfg().get("plots", {})
	var pd: Dictionary = plots.get(plot_id, plots.get("main_plot", {}))
	var fl: String = str(pd.get("flag", ""))
	if fl != "" and not StoryManager.is_flag_set(fl):
		return []
	var org: Array = pd.get("origin", [12, 9])
	var sz: Array = pd.get("size", [8, 6])
	var ox: int = int(org[0]) if org.size() >= 2 else 12
	var oy: int = int(org[1]) if org.size() >= 2 else 9
	var sx: int = int(sz[0]) if sz.size() >= 2 else 8
	var sy: int = int(sz[1]) if sz.size() >= 2 else 6
	var out: Array[Vector2i] = []
	for y in range(oy, oy + sy):
		for i in range(sx):
			var x: int = ox + (i if (y - oy) % 2 == 0 else sx - 1 - i)
			out.append(Vector2i(x, y))
	return out


func plot_name(plot_id: String) -> String:
	var plots: Dictionary = cfg().get("plots", {})
	return str((plots.get(plot_id, {}) as Dictionary).get("name", plot_id.replace("_", " ").capitalize()))


func shop_name(shop_id: String) -> String:
	var shops: Dictionary = cfg().get("shop_hours", {})
	return str((shops.get(shop_id, {}) as Dictionary).get("name", shop_id.replace("_", " ").capitalize()))


func order_summary(contract: Dictionary) -> String:
	var role_id: String = str(contract.get("role", "fieldhand"))
	var order: Dictionary = contract.get("order", {})
	if role_id == "runner":
		var seed_nm: String = GameData.item_name(str(order.get("seed_item", "seed_wheat")))
		return "Keep %d %s from %s (max %dg/day)" % [
			int(order.get("target_stock", 8)), seed_nm,
			shop_name(str(order.get("shop", "seed_stall"))), int(order.get("daily_cap", 40))]
	var crop_nm: String = str(GameData.crop(str(order.get("crop_id", "wheat"))).get("name", "Wheat"))
	var acts: Array[String] = []
	if bool(order.get("harvest_enabled", false)):
		acts.append("harvest ripe crops")
	if bool(order.get("plant_enabled", true)):
		acts.append("plant %s" % crop_nm.to_lower())
	if bool(order.get("water_enabled", true)):
		acts.append("water dry crops")
	if acts.is_empty():
		acts.append("stand by")
	return "%s on %s" % [", ".join(PackedStringArray(acts)).capitalize(), plot_name(str(order.get("plot", "main_plot")))]


func next_action_label(role_id: String, order: Dictionary) -> String:
	if role_id == "runner":
		return "Buy %s up to %d" % [GameData.item_name(str(order.get("seed_item", "seed_wheat"))), int(order.get("target_stock", 8))]
	if bool(order.get("harvest_enabled", false)):
		return order_summary({"role": role_id, "order": order})
	if bool(order.get("plant_enabled", true)) and bool(order.get("water_enabled", true)):
		return "Plant & water %s" % plot_name(str(order.get("plot", "main_plot")))
	if bool(order.get("plant_enabled", true)):
		return "Plant %s" % plot_name(str(order.get("plot", "main_plot")))
	if bool(order.get("water_enabled", true)):
		return "Water %s" % plot_name(str(order.get("plot", "main_plot")))
	return "Waiting for orders"


# ---------------------------------------------------------------- atomic daily reset
func on_day_ending() -> Dictionary:
	var out: Dictionary = {"wages": today_wages, "purchases": today_purchases}
	today_wages = 0
	today_purchases = 0
	release_all()
	_sim_progress.clear()
	for id in contracts.keys():
		var c: Dictionary = contracts[id]
		var st: Dictionary = c.get("state", {})
		st["day_spent_gold"] = 0
		st["day_planted_count"] = 0
		st["worked_today"] = false
		if bool(c.get("paused", false)):
			st["status"] = "paused"
			st["status_reason"] = "Paused"
		else:
			st["status"] = "sleeping"
			st["status_reason"] = "Resting until dawn"
	EventBus.helpers_changed.emit()
	return out


func on_day_started(day_num: int) -> void:
	release_all()
	_sim_progress.clear()
	for id in contracts.keys():
		var c: Dictionary = contracts[id]
		var st: Dictionary = c.get("state", {})
		if int(st.get("day_spent_day", -1)) != day_num:
			st["day_spent_day"] = day_num
			st["day_spent_gold"] = 0
		if int(st.get("day_planted_day", -1)) != day_num:
			st["day_planted_day"] = day_num
			st["day_planted_count"] = 0
		st["worked_today"] = false
		if bool(c.get("paused", false)):
			st["status"] = "paused"
			st["status_reason"] = "Paused"
		else:
			st["status"] = "ready"
			st["status_reason"] = "Replanning at dawn"
	EventBus.helpers_changed.emit()


func _ensure_day_counters(st: Dictionary) -> void:
	if int(st.get("day_spent_day", -1)) != WorldState.day:
		st["day_spent_day"] = WorldState.day
		st["day_spent_gold"] = 0
	if int(st.get("day_planted_day", -1)) != WorldState.day:
		st["day_planted_day"] = WorldState.day
		st["day_planted_count"] = 0


func _needs_wage(c: Dictionary) -> int:
	var st: Dictionary = c.get("state", {})
	if int(st.get("wage_paid_day", -1)) == WorldState.day:
		return 0
	return maxi(0, int(c.get("daily_wage", 10)))


func _charge_wage_once(c: Dictionary) -> bool:
	var st: Dictionary = c.get("state", {})
	if int(st.get("wage_paid_day", -1)) == WorldState.day:
		return true
	var wage: int = maxi(0, int(c.get("daily_wage", 10)))
	if WorldState.gold < wage:
		return false
	if wage > 0:
		WorldState.add_gold(-wage)
		today_wages += wage
	st["wage_paid_day"] = WorldState.day
	return true


# ---------------------------------------------------------------- runner routine
func _in_flight_other(helper_id: String, seed_item: String) -> int:
	var sum: int = 0
	for k in in_flight_runner.keys():
		if str(k) == helper_id:
			continue
		var d: Dictionary = in_flight_runner[k]
		if str(d.get("seed_item", "")) == seed_item:
			sum += int(d.get("qty", 0))
	return sum


func is_shop_sold_item(shop_id: String, seed_item: String) -> bool:
	var cid: String = GameData.crop_for_item(seed_item)
	if cid == "" or not seed_item.begins_with("seed_"):
		return false
	var cd: Dictionary = GameData.crop(cid)
	if bool(cd.get("rare", false)) and shop_id != "highgate_stall":
		return false
	return true


func plan_runner(helper_id: String) -> Dictionary:
	var c: Dictionary = get_contract(helper_id)
	if c.is_empty() or str(c.get("role", "")) != "runner":
		return {"ok": false, "status": "idle", "reason": "Not a runner"}
	var st: Dictionary = c.get("state", {})
	_ensure_day_counters(st)
	if bool(c.get("paused", false)):
		return {"ok": false, "status": "paused", "reason": "Paused"}
	if not is_in_shift():
		return {"ok": false, "status": "off_shift", "reason": "Off shift (resumes at dawn)"}
	var order: Dictionary = c.get("order", {})
	var shop_id: String = str(order.get("shop", "seed_stall"))
	var shops: Dictionary = cfg().get("shop_hours", {})
	if not shops.has(shop_id):
		return {"ok": false, "status": "blocked", "reason": "Unknown shop"}
	var shop_cfg: Dictionary = shops[shop_id]
	var req_flag: String = str(shop_cfg.get("flag", ""))
	if req_flag != "" and not StoryManager.is_flag_set(req_flag):
		return {"ok": false, "status": "blocked", "reason": "%s is locked" % str(shop_cfg.get("name", shop_id))}
	var t: float = TimeManager.time_minutes
	if t < float(shop_cfg.get("open_min", 360)) or t >= float(shop_cfg.get("close_min", 1080)):
		return {"ok": false, "status": "waiting", "reason": "%s is closed now" % str(shop_cfg.get("name", shop_id))}
	var seed_item: String = str(order.get("seed_item", "seed_wheat"))
	if not is_shop_sold_item(shop_id, seed_item):
		return {"ok": false, "status": "blocked", "reason": "%s doesn't stock %s" % [str(shop_cfg.get("name", shop_id)), GameData.item_name(seed_item)]}
	var have: int = WorldState.count(seed_item) + _in_flight_other(helper_id, seed_item)
	var cap: int = storage_cap()
	if WorldState.count(seed_item) >= cap:
		return {"ok": false, "status": "done", "reason": "Storage full (%d/%d)" % [WorldState.count(seed_item), cap]}
	var target: int = mini(int(order.get("target_stock", 8)), cap)
	var shortfall: int = maxi(0, target - have)
	if shortfall <= 0:
		return {"ok": false, "status": "done", "reason": "Stock target met (%d/%d)" % [WorldState.count(seed_item), target]}
	var daily_cap: int = maxi(0, int(order.get("daily_cap", 40)))
	var spent_today: int = int(st.get("day_spent_gold", 0))
	var rem_budget: int = maxi(0, daily_cap - spent_today)
	var unit_cost: int = WorldState.effective_seed_cost(seed_item)
	if unit_cost <= 0:
		return {"ok": false, "status": "blocked", "reason": "Invalid seed price"}
	if rem_budget < unit_cost:
		return {"ok": false, "status": "done", "reason": "Daily budget reached (%d/%dg)" % [spent_today, daily_cap]}
	var wage_due: int = _needs_wage(c)
	if WorldState.gold < wage_due:
		return {"ok": false, "status": "resting_no_gold", "reason": "Resting (need %dg for daily wage)" % wage_due}
	var avail_gold: int = maxi(0, WorldState.gold - wage_due)
	if avail_gold < unit_cost:
		return {"ok": false, "status": "resting_no_gold", "reason": "Need gold for seeds after %dg wage" % wage_due}
	var qty: int = mini(shortfall, mini(int(rem_budget / unit_cost), int(avail_gold / unit_cost)))
	if qty <= 0:
		return {"ok": false, "status": "resting_no_gold", "reason": "Insufficient funds"}
	return {
		"ok": true,
		"shop": shop_id,
		"shop_zone": str(shop_cfg.get("zone", "village_a")),
		"seed_item": seed_item,
		"qty": qty,
		"unit_cost": unit_cost,
		"total_cost": qty * unit_cost,
		"wage_due": wage_due,
	}


func try_execute_runner(helper_id: String, commit: bool = true) -> Dictionary:
	in_flight_runner.erase(helper_id)
	var plan: Dictionary = plan_runner(helper_id)
	var c: Dictionary = get_contract(helper_id)
	if c.is_empty():
		return plan
	var st: Dictionary = c.get("state", {})
	if not bool(plan.get("ok", false)):
		st["status"] = str(plan.get("status", "idle"))
		st["status_reason"] = str(plan.get("reason", ""))
		return plan
	if not commit:
		return plan
	var qty: int = int(plan["qty"])
	var unit_cost: int = int(plan["unit_cost"])
	var purchase_cost: int = qty * unit_cost
	var seed_item: String = str(plan["seed_item"])
	var wage_due: int = _needs_wage(c)
	if WorldState.gold < wage_due + purchase_cost:
		st["status"] = "resting_no_gold"
		st["status_reason"] = "Need %dg for wage and seeds" % (wage_due + purchase_cost)
		return {"ok": false, "status": "resting_no_gold", "reason": st["status_reason"]}
	if not _charge_wage_once(c):
		st["status"] = "resting_no_gold"
		st["status_reason"] = "Resting (need %dg for daily wage)" % wage_due
		return {"ok": false, "status": "resting_no_gold", "reason": st["status_reason"]}
	WorldState.add_gold(-purchase_cost)
	WorldState.add_item(seed_item, qty)
	today_purchases += purchase_cost
	st["day_spent_gold"] = int(st.get("day_spent_gold", 0)) + purchase_cost
	st["worked_today"] = true
	st["status"] = "done"
	st["status_reason"] = "Delivered %d %s (-%dg)" % [qty, GameData.item_name(seed_item), purchase_cost]
	st["last_action"] = "Bought %d %s (-%dg)" % [qty, GameData.item_name(seed_item), purchase_cost]
	add_memory(helper_id, "Delivered %d %s on day %d" % [qty, GameData.item_name(seed_item), WorldState.day])
	EventBus.helper_action.emit(helper_id, "runner_buy", st["last_action"])
	EventBus.helpers_changed.emit()
	plan["committed"] = true
	return plan


# ---------------------------------------------------------------- fieldhand routine
func next_fieldhand_target(helper_id: String) -> Dictionary:
	var c: Dictionary = get_contract(helper_id)
	if c.is_empty() or str(c.get("role", "")) != "fieldhand":
		return {"ok": false, "status": "idle", "reason": "Not a fieldhand"}
	var st: Dictionary = c.get("state", {})
	_ensure_day_counters(st)
	if bool(c.get("paused", false)):
		return {"ok": false, "status": "paused", "reason": "Paused"}
	if not is_in_shift():
		return {"ok": false, "status": "off_shift", "reason": "Off shift (resumes at dawn)"}
	var wage_due: int = _needs_wage(c)
	if WorldState.gold < wage_due:
		return {"ok": false, "status": "resting_no_gold", "reason": "Resting (need %dg for daily wage)" % wage_due}
	var order: Dictionary = c.get("order", {})
	var plot_id: String = str(order.get("plot", "main_plot"))
	var cells: Array[Vector2i] = plot_cells(plot_id)
	if cells.is_empty():
		return {"ok": false, "status": "blocked", "reason": "%s is locked" % plot_name(plot_id)}
	var crop_id: String = str(order.get("crop_id", "wheat"))
	var seed_item: String = str(GameData.crop(crop_id).get("seed_item", ""))
	var plant_cap: int = maxi(0, int(order.get("daily_plant_cap", 0)))
	var planted_today: int = int(st.get("day_planted_count", 0))
	var plant_blocked_reason: String = ""
	var harvest_blocked: bool = false
	var pending_claims: bool = false
	if bool(order.get("harvest_enabled", false)):
		for cell in cells:
			if not WorldState.is_ripe(cell):
				continue
			if is_cell_claimed(cell, helper_id):
				pending_claims = true
			elif WorldState.can_add_item(_produce_at(cell)):
				return {"ok": true, "action": "harvest", "cell": cell}
			else:
				harvest_blocked = true
	# Water existing crops before using shift time to plant more.
	if bool(order.get("water_enabled", true)):
		var dry: Array[Vector2i] = WorldState.get_dry_planted()
		for cell in cells:
			if not dry.has(cell):
				continue
			if not is_cell_claimed(cell, helper_id):
				return {"ok": true, "action": "water", "cell": cell}
			pending_claims = true
	if bool(order.get("plant_enabled", true)):
		if plant_cap > 0 and planted_today >= plant_cap:
			plant_blocked_reason = "Daily plant cap reached (%d/%d)" % [planted_today, plant_cap]
		elif WorldState.count(seed_item) <= 0:
			plant_blocked_reason = "Out of %s" % GameData.item_name(seed_item)
		else:
			for cell in cells:
				if not WorldState.can_plant(cell, crop_id):
					continue
				if not is_cell_claimed(cell, helper_id):
					return {"ok": true, "action": "plant", "cell": cell, "crop_id": crop_id}
				pending_claims = true
	if pending_claims:
		return {"ok": false, "status": "ready", "reason": "Waiting for another worker"}
	if harvest_blocked:
		return {"ok": false, "status": "blocked", "reason": "Bag full for ripe produce"}
	if plant_blocked_reason != "":
		return {"ok": false, "status": "blocked", "reason": plant_blocked_reason}
	return {"ok": false, "status": "done", "reason": "No more assigned work on %s" % plot_name(plot_id)}


func _produce_at(cell: Vector2i) -> String:
	return str(GameData.crop(str(WorldState.crop_at(cell).get("crop_id", ""))).get("produce_item", ""))


func commit_fieldhand_action(helper_id: String, action: String, cell: Vector2i) -> bool:
	var claimed_by_other: bool = is_cell_claimed(cell, helper_id)
	release_worker(helper_id)
	if claimed_by_other:
		return false
	var c: Dictionary = get_contract(helper_id)
	if c.is_empty() or bool(c.get("paused", false)) or not is_in_shift():
		return false
	var st: Dictionary = c.get("state", {})
	_ensure_day_counters(st)
	var wage_due: int = _needs_wage(c)
	if WorldState.gold < wage_due:
		st["status"] = "resting_no_gold"
		st["status_reason"] = "Resting (need %dg for daily wage)" % wage_due
		return false
	var order: Dictionary = c.get("order", {})
	var allowed: Array[Vector2i] = plot_cells(str(order.get("plot", "main_plot")))
	if not allowed.has(cell):
		return false
	var acted: bool = false
	var desc: String = ""
	if action == "plant" and bool(order.get("plant_enabled", true)):
		var plant_cap: int = maxi(0, int(order.get("daily_plant_cap", 0)))
		if plant_cap > 0 and int(st.get("day_planted_count", 0)) >= plant_cap:
			return false
		var crop_id: String = str(order.get("crop_id", "wheat"))
		if WorldState.can_plant(cell, crop_id):
			acted = WorldState.plant(cell, crop_id)
			if acted:
				st["day_planted_count"] = int(st.get("day_planted_count", 0)) + 1
				desc = "Planted %s at (%d,%d)" % [str(GameData.crop(crop_id).get("name", crop_id)), cell.x, cell.y]
	elif action == "water" and bool(order.get("water_enabled", true)):
		var dry_list: Array[Vector2i] = WorldState.get_dry_planted()
		if dry_list.has(cell):
			acted = WorldState.water(cell)
			if acted:
				desc = "Watered crop at (%d,%d)" % [cell.x, cell.y]
	elif action == "harvest" and bool(order.get("harvest_enabled", false)):
		if WorldState.is_ripe(cell) and WorldState.can_add_item(_produce_at(cell)):
			var produce: String = WorldState.harvest(cell)
			acted = produce != ""
			desc = "Harvested %s at (%d,%d)" % [GameData.item_name(produce), cell.x, cell.y]
	if not acted:
		return false
	if not _charge_wage_once(c):
		return false
	var was_worked: bool = bool(st.get("worked_today", false))
	st["worked_today"] = true
	st["status"] = "working"
	st["status_reason"] = desc
	st["last_action"] = desc
	if not was_worked:
		add_memory(helper_id, "Worked %s on day %d" % [plot_name(str(order.get("plot", "main_plot"))), WorldState.day])
	EventBus.helper_action.emit(helper_id, action, desc)
	EventBus.helpers_changed.emit()
	return true


# ---------------------------------------------------------------- off-zone deterministic simulation
func step_offzone(dt: float) -> void:
	if contracts.is_empty():
		return
	var cur_zone: String = ZoneManager.current_zone
	var ordered: Array[String] = []
	# Priority: runners first (purchase -> delivery), then fieldhands
	for role_pass in ["runner", "fieldhand"]:
		var ids: Array = contracts.keys()
		ids.sort()
		for k in ids:
			var c: Dictionary = contracts[k]
			if str(c.get("role", "")) == role_pass:
				ordered.append(str(k))
	for hid in ordered:
		var c: Dictionary = contracts[hid]
		var st: Dictionary = c.get("state", {})
		var h_zone: String = ZoneManager.normalize_zone(str(st.get("zone", "farm")))
		var role_id: String = str(c.get("role", "fieldhand"))
		# If the player is currently viewing the helper's active work zone, the live TVHelperActor handles stepping.
		if role_id == "fieldhand" and cur_zone == "farm" and h_zone == "farm":
			continue
		if role_id == "runner" and (cur_zone == "farm" or cur_zone == "village_a"):
			continue
		if bool(c.get("paused", false)):
			st["status"] = "paused"
			st["status_reason"] = "Paused"
			continue
		if not is_in_shift():
			st["status"] = "off_shift"
			st["status_reason"] = "Off shift (resumes at dawn)"
			continue
		var roles: Dictionary = cfg().get("roles", {})
		var spd: float = float((roles.get(role_id, {}) as Dictionary).get("work_speed", 1.0))
		var p: float = float(_sim_progress.get(hid, 0.0)) + dt * spd
		if p < 1.2:
			_sim_progress[hid] = p
			continue
		_sim_progress[hid] = 0.0
		if role_id == "runner":
			try_execute_runner(hid, true)
		else:
			var tgt: Dictionary = next_fieldhand_target(hid)
			if not bool(tgt.get("ok", false)):
				st["status"] = str(tgt.get("status", "done"))
				st["status_reason"] = str(tgt.get("reason", ""))
			else:
				var cell: Vector2i = tgt["cell"]
				if reserve_cell(cell, hid):
					commit_fieldhand_action(hid, str(tgt["action"]), cell)


# ---------------------------------------------------------------- persistence
func to_dict() -> Dictionary:
	return {
		"contracts": contracts.duplicate(true),
		"today_wages": today_wages,
		"today_purchases": today_purchases,
	}


func from_dict(d: Dictionary) -> void:
	reset()
	if d.is_empty():
		return
	today_wages = int(d.get("today_wages", 0))
	today_purchases = int(d.get("today_purchases", 0))
	var raw_c: Variant = d.get("contracts", {})
	if not (raw_c is Dictionary):
		return
	for k in (raw_c as Dictionary).keys():
		var hid: String = str(k)
		if GameData.helper_profile(hid).is_empty():
			continue
		var src: Variant = (raw_c as Dictionary)[k]
		if not (src is Dictionary):
			continue
		var sd: Dictionary = src
		var role_id: String = str(sd.get("role", "fieldhand"))
		if role_id != "runner" and role_id != "fieldhand":
			role_id = "fieldhand"
		var order: Dictionary = sanitize_order(role_id, sd.get("order", {}) if sd.get("order", {}) is Dictionary else {})
		var st_in: Dictionary = sd.get("state", {}) if sd.get("state", {}) is Dictionary else {}
		var mems: Array = []
		for m in st_in.get("memories", []):
			mems.append(str(m).left(60))
		contracts[hid] = {
			"id": hid,
			"role": role_id,
			"hire_tier": int(sd.get("hire_tier", 0)),
			"upfront_paid": int(sd.get("upfront_paid", 100)),
			"daily_wage": int(sd.get("daily_wage", 10)),
			"paused": bool(sd.get("paused", false)),
			"hired_day": int(sd.get("hired_day", 1)),
			"order": order,
			"state": {
				"status": str(st_in.get("status", "ready")),
				"status_reason": str(st_in.get("status_reason", "")),
				"last_action": str(st_in.get("last_action", "")),
				"next_action": next_action_label(role_id, order),
				"wage_paid_day": int(st_in.get("wage_paid_day", -1)),
				"day_spent_day": int(st_in.get("day_spent_day", -1)),
				"day_spent_gold": int(st_in.get("day_spent_gold", 0)),
				"day_planted_day": int(st_in.get("day_planted_day", -1)),
				"day_planted_count": int(st_in.get("day_planted_count", 0)),
				"worked_today": bool(st_in.get("worked_today", false)),
				"zone": ZoneManager.normalize_zone(str(st_in.get("zone", "farm"))),
				"pos": st_in.get("pos", [220.0, 180.0]),
				"memories": mems,
			},
		}
	EventBus.helpers_changed.emit()

