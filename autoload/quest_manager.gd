extends Node
## Quest state machine, step progress tracking, and idempotent rewards (10 section 1 & 12).

var quests: Dictionary = {}
var whisper_stage: String = ""
var postcards: Array[String] = []
var shrine_offerings: Array[String] = []
var canal_dredged_today: Array[String] = []
var night_lanterns_today: Array[String] = []


func _ready() -> void:
	EventBus.foraged.connect(_on_foraged)
	EventBus.shipped_item.connect(_on_shipped)
	EventBus.planted.connect(_on_planted)
	EventBus.npc_gifted.connect(_on_gifted)
	EventBus.npc_talk_node.connect(_on_talk_node)
	EventBus.npc_task_done.connect(_on_npc_task_done)
	EventBus.prop_interacted.connect(_on_prop_interacted)
	EventBus.visited_marker.connect(_on_visited_marker)
	EventBus.day_started.connect(_on_day_started)
	EventBus.keepsake_added.connect(_on_keepsake_added)
	EventBus.flag_changed.connect(_on_flag_changed)


func reset() -> void:
	quests = {}
	whisper_stage = ""
	postcards = []
	shrine_offerings = []
	canal_dredged_today = []
	night_lanterns_today = []


func _quest_def(qid: String) -> Dictionary:
	for q in GameData.quests:
		var d: Dictionary = q
		if str(d.get("id", "")) == qid:
			return d
	return {}


func is_active(qid: String) -> bool:
	return str((quests.get(qid, {}) as Dictionary).get("state", "")) == "active"


func is_done(qid: String) -> bool:
	return str((quests.get(qid, {}) as Dictionary).get("state", "")) == "done"


func can_offer(qid: String) -> bool:
	if is_active(qid) or is_done(qid):
		return false
	var qd: Dictionary = _quest_def(qid)
	if qd.is_empty():
		return false
	var u: Dictionary = qd.get("unlock", {})
	if WorldState.day < int(u.get("day_min", 1)):
		return false
	for fl in u.get("flags", []):
		if not StoryManager.is_flag_set(str(fl)):
			return false
	for nfl in u.get("not_flags", []):
		if StoryManager.is_flag_set(str(nfl)):
			return false
	var ma: Dictionary = u.get("min_affinity", {})
	for nid in ma.keys():
		if int(WorldState.npc(str(nid)).get("affinity", 0)) < int(ma[nid]):
			return false
	if qd.has("wait_after_flag"):
		var waf: Dictionary = qd["wait_after_flag"]
		var d_since: int = StoryManager.days_since_flag(str(waf.get("flag", "")))
		if d_since < int(waf.get("days", 0)):
			return false
	return true


func available_for_npc(npc_id: String) -> Array[String]:
	var out: Array[String] = []
	for q in GameData.quests:
		var qd: Dictionary = q
		var qid: String = str(qd.get("id", ""))
		if str(qd.get("giver", "")) == npc_id and not bool(qd.get("auto", false)) and can_offer(qid):
			out.append(qid)
	return out


func active_ids() -> Array[String]:
	var out: Array[String] = []
	for q in GameData.quests:
		var qid: String = str((q as Dictionary).get("id", ""))
		if is_active(qid):
			out.append(qid)
	return out


func done_ids() -> Array[String]:
	var out: Array[String] = []
	for q in GameData.quests:
		var qid: String = str((q as Dictionary).get("id", ""))
		if is_done(qid):
			out.append(qid)
	return out


func current_step(qid: String) -> Dictionary:
	var qd: Dictionary = _quest_def(qid)
	var st: Dictionary = quests.get(qid, {})
	if qd.is_empty() or st.is_empty():
		return {}
	var idx: int = int(st.get("step_idx", 0))
	var steps: Array = qd.get("steps", [])
	if idx < 0 or idx >= steps.size():
		return {}
	return steps[idx]


func current_journal_text(qid: String) -> String:
	var st: Dictionary = current_step(qid)
	if st.is_empty():
		return str(_quest_def(qid).get("finish_line", ""))
	return str(st.get("journal", ""))


func start_quest(qid: String) -> bool:
	if is_active(qid) or is_done(qid):
		return false
	var qd: Dictionary = _quest_def(qid)
	if qd.is_empty():
		return false
	quests[qid] = {
		"state": "active",
		"step_idx": 0,
		"count": 0,
		"days": [],
		"started_day": WorldState.day,
		"step_day": WorldState.day,
		"nudge_day": -1,
	}
	if qid == "SQ06":
		whisper_stage = "new_hat"
	_check_passive_step(qid)
	EventBus.quest_updated.emit(qid)
	EventBus.toast.emit("Quest started: " + str(qd.get("title", qid)))
	return true


func _advance_step(qid: String) -> void:
	var qd: Dictionary = _quest_def(qid)
	var st: Dictionary = quests.get(qid, {})
	if qd.is_empty() or st.is_empty() or str(st.get("state", "")) != "active":
		return
	var steps: Array = qd.get("steps", [])
	var next_idx: int = int(st.get("step_idx", 0)) + 1
	if next_idx >= steps.size():
		complete_quest(qid)
		return
	st["step_idx"] = next_idx
	st["count"] = 0
	st["days"] = []
	st["step_day"] = WorldState.day
	_check_passive_step(qid)
	EventBus.quest_updated.emit(qid)


func complete_quest(qid: String) -> void:
	var qd: Dictionary = _quest_def(qid)
	if qd.is_empty():
		return
	if not quests.has(qid):
		quests[qid] = {"state": "done", "step_idx": (qd.get("steps", []) as Array).size()}
	var st: Dictionary = quests[qid]
	st["state"] = "done"
	st["step_idx"] = (qd.get("steps", []) as Array).size()
	var df: String = str(qd.get("done_flag", ""))
	if df != "":
		StoryManager.set_flag(df)
	StoryManager.apply_effects(qd.get("rewards", []), "quest:" + qid)
	EventBus.quest_updated.emit(qid)
	EventBus.toast.emit("Quest complete: " + str(qd.get("title", qid)))


func _check_passive_step(qid: String) -> void:
	while is_active(qid):
		var s: Dictionary = current_step(qid)
		if s.is_empty():
			break
		var t: String = str(s.get("type", ""))
		if t == "keepsake" and StoryManager.has_keepsake(str(s.get("id", ""))):
			_advance_step(qid)
		elif t == "flag" and StoryManager.is_flag_set(str(s.get("flag", ""))):
			_advance_step(qid)
		else:
			break


func try_deliver_to_npc(npc_id: String) -> Dictionary:
	# Checks if any active quest has a deliver step for this npc_id
	for qid in active_ids():
		var s: Dictionary = current_step(qid)
		if str(s.get("type", "")) == "deliver" and str(s.get("npc", "")) == npc_id:
			var item: String = str(s.get("item", ""))
			var need: int = int(s.get("n", 1))
			var have: int = WorldState.count(item)
			if have < need:
				return {"ok": false, "quest": qid, "need": need, "have": have, "item": item}
			WorldState.remove_item(item, need)
			var scene_id: String = str(s.get("scene", ""))
			_advance_step(qid)
			return {"ok": true, "quest": qid, "scene": scene_id, "done": is_done(qid)}
	return {}


func active_deliver_info(npc_id: String) -> Dictionary:
	for qid in active_ids():
		var s: Dictionary = current_step(qid)
		if str(s.get("type", "")) == "deliver" and str(s.get("npc", "")) == npc_id:
			var item: String = str(s.get("item", ""))
			var need: int = int(s.get("n", 1))
			return {"quest": qid, "item": item, "need": need, "have": WorldState.count(item)}
	return {}


func active_talk_node_for(npc_id: String) -> Dictionary:
	for qid in active_ids():
		var s: Dictionary = current_step(qid)
		if str(s.get("type", "")) == "talk" and str(s.get("npc", "")) == npc_id:
			return {"quest": qid, "node": str(s.get("node", ""))}
	return {}


func run_talk_node(npc_id: String, node_id: String) -> String:
	var line: String = ""
	match node_id:
		"sq06_tobi":
			whisper_stage = "hat_with_feathers"
			line = "A new hat? Excellent. Hats have a strong resale value."
		"sq06_mira":
			whisper_stage = "bird_on_hat"
			line = "A bird on a hat? I hope it has a dry place to stand."
		"sq06_wren":
			whisper_stage = "dragon_in_woods"
			line = "A dragon in the wood? Perhaps a very large hush-sprite."
		"sq06_finish":
			line = "Well. If you see it, ask whether it likes hats."
		"sq07_deliver":
			if StoryManager.is_flag_set("wren_h6"):
				line = "Stop hiding words in riddles, you old stone. I'll understand you anyway. — M."
			else:
				line = "...Mari. From before. I will read it when the light is soft."
				WorldState.change_mood("wren", 1)
			WorldState.remove_item("lost_letter_mari", 1)
		"sq10_read":
			line = "Pay attention—especially when you are resting. ...I think I'll finish the chapter."
		"sq12_deliver":
			if WorldState.count("herb") >= 1 and WorldState.count("berry") >= 1 and WorldState.count("mushroom") >= 1:
				WorldState.remove_item("herb", 1)
				WorldState.remove_item("berry", 1)
				WorldState.remove_item("mushroom", 1)
				line = "Come. The roof. I show it to no one. I will show it to you."
			else:
				return "The watch tea needs one herb, one berry, and one mushroom. ...and so it is."
		"sq13_mira":
			line = "Work is easier when someone knows you did it."
		"sq13_tobi":
			line = "I'm better at counting than at saying. But I'm learning."
		"sq13_wren":
			line = "Light is just company that stayed."
		"sq13_finish":
			line = "That's it. That's the bridge. I'll sing it when it matters."
	EventBus.npc_talk_node.emit(npc_id, node_id)
	return line


func nudge_for_npc(npc_id: String) -> String:
	for qid in active_ids():
		var qd: Dictionary = _quest_def(qid)
		if str(qd.get("giver", "")) != npc_id:
			continue
		var st: Dictionary = quests[qid]
		if WorldState.day - int(st.get("step_day", WorldState.day)) >= 2 and int(st.get("nudge_day", -1)) < WorldState.day:
			st["nudge_day"] = WorldState.day
			return str(qd.get("nudge_line", ""))
	return ""


func window_matches(window: String) -> bool:
	match window:
		"", "any":
			return true
		"dusk":
			return TimeManager.time_minutes >= 1020.0
		"night":
			return TimeManager.time_minutes >= 1260.0
		"rain":
			return WorldState.weather == "rainy"
		"rain_night":
			return WorldState.weather == "rainy" and TimeManager.time_minutes >= 1080.0
	return true


func on_companion_at_marker(marker_id: String) -> void:
	for qid in active_ids():
		var s: Dictionary = current_step(qid)
		if str(s.get("type", "")) == "follow" and str(s.get("marker", "")) == marker_id:
			_advance_step(qid)


func add_sit_progress(seconds: float) -> Dictionary:
	if not is_active("SQ09"):
		return {"active": false}
	var st: Dictionary = quests["SQ09"]
	var need: float = float(current_step("SQ09").get("seconds", 60))
	st["count"] = minf(need, float(st.get("count", 0)) + seconds)
	var done_now: bool = float(st["count"]) >= need
	if done_now:
		_advance_step("SQ09")
	return {"active": true, "have": float(st["count"]), "need": need, "done": done_now}


# ---------------------------------------------------------------- signal handlers
func _on_foraged(item_id: String, n: int) -> void:
	for qid in active_ids():
		var s: Dictionary = current_step(qid)
		if str(s.get("type", "")) == "forage" and str(s.get("item", "")) == item_id:
			var st: Dictionary = quests[qid]
			st["count"] = int(st.get("count", 0)) + n
			EventBus.quest_updated.emit(qid)
			if int(st["count"]) >= int(s.get("n", 1)):
				_advance_step(qid)


func _on_shipped(item_id: String, n: int) -> void:
	for qid in active_ids():
		var s: Dictionary = current_step(qid)
		if str(s.get("type", "")) == "ship" and str(s.get("item", "")) == item_id:
			var st: Dictionary = quests[qid]
			if bool(s.get("distinct_days", false)):
				var days_arr: Array = st.get("days", [])
				if not days_arr.has(WorldState.day):
					days_arr.append(WorldState.day)
					st["days"] = days_arr
					st["count"] = days_arr.size()
			else:
				st["count"] = int(st.get("count", 0)) + n
			EventBus.quest_updated.emit(qid)
			if int(st["count"]) >= int(s.get("n", 1)):
				_advance_step(qid)


func _on_planted(crop_id: String) -> void:
	for qid in active_ids():
		var s: Dictionary = current_step(qid)
		if str(s.get("type", "")) == "plant" and str(s.get("crop", "")) == crop_id:
			var st: Dictionary = quests[qid]
			st["count"] = int(st.get("count", 0)) + 1
			if int(st["count"]) >= int(s.get("n", 1)):
				_advance_step(qid)


func _on_gifted(npc_id: String, item_id: String) -> void:
	for qid in active_ids():
		var s: Dictionary = current_step(qid)
		if str(s.get("type", "")) == "gift" and str(s.get("npc", "")) == npc_id and str(s.get("item", "")) == item_id:
			_advance_step(qid)


func _on_talk_node(npc_id: String, node_id: String) -> void:
	for qid in active_ids():
		var s: Dictionary = current_step(qid)
		if str(s.get("type", "")) == "talk" and str(s.get("npc", "")) == npc_id and str(s.get("node", "")) == node_id:
			_advance_step(qid)


func _on_npc_task_done(npc_id: String, action: String) -> void:
	for qid in active_ids():
		var s: Dictionary = current_step(qid)
		if str(s.get("type", "")) == "delegate" and str(s.get("npc", "")) == npc_id and str(s.get("action", "")) == action:
			_advance_step(qid)


func _on_prop_interacted(prop_id: String) -> void:
	if prop_id.begins_with("postcard_") and not postcards.has(prop_id):
		postcards.append(prop_id)
		if is_active("SQ20") and postcards.size() >= 6:
			complete_quest("SQ20")
			return
	if prop_id.begins_with("canal_bank_") and is_active("SQ11"):
		if not canal_dredged_today.has(prop_id):
			canal_dredged_today.append(prop_id)
			EventBus.toast.emit("Dredged %s (%d/3)" % [prop_id.replace("_", " "), canal_dredged_today.size()])
			if canal_dredged_today.size() >= 3:
				complete_quest("SQ11")
		return
	if prop_id.begins_with("lantern_paper_") and is_active("SQ19") and window_matches("rain_night"):
		if not night_lanterns_today.has(prop_id):
			night_lanterns_today.append(prop_id)
			EventBus.toast.emit("Rescued paper lantern (%d/5)" % night_lanterns_today.size())
			if night_lanterns_today.size() >= 5:
				complete_quest("SQ19")
		return
	if prop_id == "moss_shrine_offer" and is_active("SQ16"):
		var added: bool = false
		for item in ["wheat", "carrot", "pumpkin"]:
			if not shrine_offerings.has(item) and WorldState.count(item) > 0:
				WorldState.remove_item(item, 1)
				shrine_offerings.append(item)
				added = true
				EventBus.toast.emit("Offered %s at the Moss Shrine (%d/3)" % [GameData.item_name(item), shrine_offerings.size()])
		if not added and shrine_offerings.size() < 3:
			EventBus.toast.emit("Bring wheat, carrot, and pumpkin (%d/3 offered)." % shrine_offerings.size())
		if shrine_offerings.size() >= 3:
			complete_quest("SQ16")
		return
	for qid in active_ids():
		var s: Dictionary = current_step(qid)
		if str(s.get("type", "")) == "interact" and str(s.get("prop_id", "")) == prop_id:
			var win: String = str(s.get("window", "any"))
			if not window_matches(win):
				continue
			var req_item: String = str(s.get("item", ""))
			if req_item != "":
				if WorldState.count(req_item) < 1:
					EventBus.toast.emit("Needs 1 " + GameData.item_name(req_item))
					continue
				WorldState.remove_item(req_item, 1)
			_advance_step(qid)


func _on_visited_marker(marker_id: String) -> void:
	for qid in active_ids():
		var s: Dictionary = current_step(qid)
		if str(s.get("type", "")) == "visit" and str(s.get("marker", "")) == marker_id:
			if window_matches(str(s.get("window", "any"))):
				if qid == "SQ07" and marker_id == "lost_letter_spot":
					WorldState.add_item("lost_letter_mari", 1)
				_advance_step(qid)


func _on_day_started(_day: int) -> void:
	canal_dredged_today.clear()
	night_lanterns_today.clear()
	for qid in active_ids():
		var s: Dictionary = current_step(qid)
		if str(s.get("type", "")) == "wait":
			var st: Dictionary = quests[qid]
			st["count"] = int(st.get("count", 0)) + 1
			if int(st["count"]) >= int(s.get("n", s.get("days", 1))):
				_advance_step(qid)


func _on_keepsake_added(_kid: String) -> void:
	for qid in active_ids():
		_check_passive_step(qid)


func _on_flag_changed(_fid: String, _val: bool) -> void:
	for qid in active_ids():
		_check_passive_step(qid)


# ---------------------------------------------------------------- persistence
func to_dict() -> Dictionary:
	return {
		"quests": quests.duplicate(true),
		"whisper_stage": whisper_stage,
		"postcards": postcards.duplicate(),
		"shrine_offerings": shrine_offerings.duplicate(),
	}


func from_dict(d: Dictionary) -> void:
	reset()
	var qd: Variant = d.get("quests", {})
	if qd is Dictionary:
		quests = (qd as Dictionary).duplicate(true)
	whisper_stage = str(d.get("whisper_stage", ""))
	for p in d.get("postcards", []):
		var ps: String = str(p)
		if not postcards.has(ps):
			postcards.append(ps)
	for sh in d.get("shrine_offerings", []):
		var shs: String = str(sh)
		if not shrine_offerings.has(shs):
			shrine_offerings.append(shs)

