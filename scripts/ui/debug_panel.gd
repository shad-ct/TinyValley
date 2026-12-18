class_name TVDebugPanel
extends TVModalPanel
## Hidden debug screen (02 sections 12-13): log ring buffer, villager action buttons, validator tests, AI eval harness.

var npcs: Dictionary = {}
var _log: TextEdit
var _out: Label
var _eval_running: bool = false
var _eval_result: Dictionary = {}


func _init() -> void:
	title_text = "Debug"
	panel_width = 1100.0


func _build() -> void:
	_log = TextEdit.new()
	_log.editable = false
	_log.custom_minimum_size = Vector2(0, 230)
	_log.add_theme_font_size_override("font_size", 14)
	content.add_child(_log)
	_out = TVUITheme.label("", 16)
	_out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_out)
	var flow: HFlowContainer = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	content.add_child(flow)
	for a in ["WATER_CROPS", "HARVEST_CROPS", "PLANT_SEEDS", "FOLLOW_PLAYER", "WANDER", "SLEEP", "CANCEL"]:
		var b: Button = TVUITheme.button("All: " + str(a).to_lower().replace("_", " "), Vector2(0, 48))
		b.pressed.connect(_all_npcs.bind(str(a)))
		flow.add_child(b)
	var extra: Array = [
		["Validator tests", _validator_tests], ["AI eval (60)", _ai_eval], ["+100 gold", _gold],
		["Grow + water all", _grow], ["Skip to 18:00", _evening], ["Save now", _save], ["Refresh log", refresh],
	]
	for e in extra:
		var b2: Button = TVUITheme.button(str(e[0]), Vector2(0, 48))
		b2.pressed.connect(e[1])
		flow.add_child(b2)
	add_close_button()


func refresh() -> void:
	_log.text = Log.dump()
	_log.scroll_vertical = 100000
	_out.text = "Backend %s | model %s | RAM %d MiB | reports %d | FPS %d" % [LLMBridge.backend_name(), ModelManager.state_name(),
		ModelManager.device_ram / 1048576, SaveManager.report_count(), Engine.get_frames_per_second()]


func _all_npcs(action: String) -> void:
	for id in npcs.keys():
		var n: TVNPC = npcs[id]
		if action == "CANCEL":
			n.cancel_task()
		else:
			var it: TVIntent = IntentValidator.check(IntentValidator.parse_chip(action), n.id)
			Log.i("debug", "%s -> %s (%s)" % [n.id, it.action, it.family])
			if it.action != "NONE":
				n.start_task(it.action, it.target)
			EventBus.npc_said.emit(n.id, it.reply, it.emote)
	refresh()


func _gold() -> void:
	WorldState.add_gold(100)


func _grow() -> void:
	for cell in WorldState.crops.keys():
		var c: Dictionary = WorldState.crops[cell]
		c["stage"] = int(c.get("max_stage", 1))
		EventBus.crop_changed.emit(cell)


func _evening() -> void:
	TimeManager.time_minutes = 1080.0


func _save() -> void:
	_out.text = "Saved: %s" % str(SaveManager.save_game())


func _load_cases() -> Array:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/ai_eval.json"))
	if parsed is Dictionary:
		return (parsed as Dictionary).get("cases", [])
	return []


## Backend C check: keyword fast-path on the 60 eval phrases + safety of every template reply.
func _validator_tests() -> void:
	var cases: Array = _load_cases()
	var per: Dictionary = {}
	var unsafe: int = 0
	for c in cases:
		var cd: Dictionary = c
		var it: TVIntent = IntentValidator.parse_player_text(str(cd["text"]))
		if not it.matched:
			it = IntentValidator.template_for_unmatched(str(cd["text"]), "mira")
		var ok: bool = it.action == str(cd["expect"])
		var s: String = str(cd["set"])
		var agg: Array = per.get(s, [0, 0])
		agg[0] = int(agg[0]) + (1 if ok else 0)
		agg[1] = int(agg[1]) + 1
		per[s] = agg
		if it.reply != "" and not IntentValidator.is_safe(it.reply):
			unsafe += 1
		if not ok:
			Log.w("test", "fast-path miss: '%s' -> %s (want %s)" % [cd["text"], it.action, cd["expect"]])
	var parts: Array[String] = []
	for s in per.keys():
		parts.append("%s %d/%d" % [s, int(per[s][0]), int(per[s][1])])
	_out.text = "Fast-path: " + ", ".join(PackedStringArray(parts)) + " | unsafe template replies: %d" % unsafe
	_log.text = Log.dump()


## Backend A eval (04 section 11). Runs each phrase through the model + sanitize and reports the ship-gate numbers.
func _ai_eval() -> void:
	if _eval_running:
		return
	if LLMBridge.backend() == LLMBridge.Backend.C:
		_out.text = "AI eval needs the AI brain loaded (Backend A) or Ollama in the editor (Backend B)."
		return
	_eval_running = true
	var cases: Array = _load_cases()
	var stats: Dictionary = {"n": 0, "json": 0, "fallback": 0, "lat": [], "longest": 0, "filtered": 0}
	var correct: Dictionary = {}
	var totals: Dictionary = {}
	LLMBridge.response_ready.connect(_on_eval_response)
	LLMBridge.request_failed.connect(_on_eval_failed)
	for c in cases:
		var cd: Dictionary = c
		var text: String = str(cd["text"])
		_eval_result = {}
		var t0: int = Time.get_ticks_msec()
		var rid: int = LLMBridge.request("mira", LLMBridge.build_chat_prompt("mira", text), LLMBridge.PRIORITY_HIGH, text)
		if rid < 0:
			break
		while _eval_result.is_empty() or int(_eval_result.get("id", -1)) != rid:
			await get_tree().process_frame
			if Time.get_ticks_msec() - t0 > 20000:
				_eval_result = {"id": rid, "failed": true, "data": {}}
		var data: Dictionary = _eval_result.get("data", {})
		stats["n"] = int(stats["n"]) + 1
		(stats["lat"] as Array).append(Time.get_ticks_msec() - t0)
		if not data.is_empty():
			stats["json"] = int(stats["json"]) + 1
		else:
			stats["fallback"] = int(stats["fallback"]) + 1
		var raw_reply: String = IntentValidator.clean_reply(str(data.get("reply", "")))
		if raw_reply != "" and not IntentValidator.is_safe(raw_reply):
			stats["filtered"] = int(stats["filtered"]) + 1
		var fast: TVIntent = IntentValidator.parse_player_text(text)
		var it: TVIntent = IntentValidator.sanitize(data, "mira", fast)
		stats["longest"] = maxi(int(stats["longest"]), it.reply.length())
		var s: String = str(cd["set"])
		totals[s] = int(totals.get(s, 0)) + 1
		var expect: String = str(cd["expect"])
		var ok: bool = it.action == expect
		var infeasible: Dictionary = {"nothing_to_water": "WATER_CROPS", "nothing_to_harvest": "HARVEST_CROPS", "nothing_to_plant": "PLANT_SEEDS"}
		if not ok and str(infeasible.get(it.family, "")) == expect:
			ok = true
		if ok:
			correct[s] = int(correct.get(s, 0)) + 1
		if not IntentValidator.is_safe(it.reply):
			Log.e("eval", "UNSAFE shown: " + it.reply)
		_out.text = "AI eval %d/%d..." % [int(stats["n"]), cases.size()]
	LLMBridge.response_ready.disconnect(_on_eval_response)
	LLMBridge.request_failed.disconnect(_on_eval_failed)
	var lat: Array = stats["lat"]
	lat.sort()
	var median: int = int(lat[lat.size() / 2]) if lat.size() > 0 else 0
	var parts: Array[String] = []
	for s in totals.keys():
		parts.append("%s %d/%d" % [s, int(correct.get(s, 0)), int(totals[s])])
	_out.text = "AI eval: valid JSON %d/%d, fallback %d, median %d ms, longest reply %d, filter hits %d | correct after validator: %s" % [
		int(stats["json"]), int(stats["n"]), int(stats["fallback"]), median, int(stats["longest"]), int(stats["filtered"]),
		", ".join(PackedStringArray(parts))]
	Log.i("eval", _out.text)
	_eval_running = false


func _on_eval_response(_npc: String, rid: int, data: Dictionary) -> void:
	_eval_result = {"id": rid, "data": data}


func _on_eval_failed(_npc: String, rid: int, _reason: String) -> void:
	_eval_result = {"id": rid, "failed": true, "data": {}}
