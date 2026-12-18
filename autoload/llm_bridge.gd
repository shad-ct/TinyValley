extends Node
## Priority queue, backend switch (A/B/C), timeouts and circuit breaker (02 section 7, 04 section 9).
## Backend A = godot_llama on device, Backend B = local Ollama over HTTP (editor-only dev), Backend C = templates.

enum Backend { A, B, C }
const PRIORITY_HIGH: int = 0
const PRIORITY_LOW: int = 1

signal response_ready(npc_id: String, request_id: int, data: Dictionary)
signal request_failed(npc_id: String, request_id: int, reason: String)
signal health_changed(health: String)

var health: String = "simple"
var _queue: Array[Dictionary] = []
var _current: Dictionary = {}
var _next_id: int = 1
var _timeouts_in_row: int = 0
var _breaker_until_ms: int = 0
var _last_idle_ms: int = -1000000
var _chat_open: bool = false
var _http: HTTPRequest


func cfg() -> Dictionary:
	return GameData.model_cfg


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = float(cfg().get("timeout_sec", 12.0))
	add_child(_http)
	_http.request_completed.connect(_on_http_done)
	EventBus.chat_opened.connect(_on_chat_opened)
	EventBus.chat_closed.connect(_on_chat_closed)
	ModelManager.state_changed.connect(_on_model_state)


func _on_chat_opened(_id: String) -> void:
	_chat_open = true
	if Settings.b("ai_enabled") and ModelManager.engine_available() and ModelManager.state == ModelManager.State.READY:
		ModelManager.load_model()


func _on_chat_closed(id: String) -> void:
	_chat_open = false
	cancel_for(id)


func _on_model_state(_s: int) -> void:
	_update_health()


func backend() -> int:
	if not Settings.b("ai_enabled"):
		return Backend.C
	if Time.get_ticks_msec() < _breaker_until_ms:
		return Backend.C
	if ModelManager.can_run_llm():
		return Backend.A
	if Settings.b("dev_ollama") and OS.has_feature("editor"):
		return Backend.B
	return Backend.C


func backend_name() -> String:
	return ["A (on-device)", "B (Ollama dev)", "C (simple)"][backend()]


func _update_health() -> void:
	var h: String = "simple"
	if Time.get_ticks_msec() < _breaker_until_ms:
		h = "resting"
	elif backend() != Backend.C:
		h = "healthy"
	if h != health:
		health = h
		health_changed.emit(h)


func can_idle() -> bool:
	if not Settings.b("ai_idle_thoughts") or Settings.b("ai_battery_saver"):
		return false
	if _chat_open or ModelManager.is_hot() or backend() == Backend.C:
		return false
	return Time.get_ticks_msec() - _last_idle_ms >= int(float(cfg().get("idle_interval_sec", 90)) * 1000.0)


## Returns a request id, or -1 when the caller must use Backend C (templates) right away.
func request(npc_id: String, prompt: String, priority: int, player_text: String = "") -> int:
	if backend() == Backend.C:
		return -1
	if priority == PRIORITY_LOW:
		if not can_idle():
			return -1
		_last_idle_ms = Time.get_ticks_msec()
	var req: Dictionary = {"id": _next_id, "npc": npc_id, "prompt": prompt, "priority": priority, "text": player_text, "t0": 0, "backend": Backend.C}
	_next_id += 1
	if priority == PRIORITY_HIGH:
		if not _current.is_empty() and int(_current["priority"]) == PRIORITY_LOW:
			_abort_current("preempted")
		var kept: Array[Dictionary] = []
		for q in _queue:
			if int(q["priority"]) == PRIORITY_HIGH:
				kept.append(q)
		_queue = kept
	_queue.append(req)
	return int(req["id"])


func cancel_for(npc_id: String) -> void:
	var kept: Array[Dictionary] = []
	for q in _queue:
		if str(q["npc"]) != npc_id:
			kept.append(q)
	_queue = kept
	if not _current.is_empty() and str(_current["npc"]) == npc_id:
		_abort_current("cancelled")


func _process(_delta: float) -> void:
	_update_health()
	if _current.is_empty():
		if not _queue.is_empty():
			# A cancelled native decode may need one more tick to release the context.
			if ModelManager.state == ModelManager.State.LOADED and ModelManager.adapter != null and ModelManager.adapter.is_busy():
				return
			_start(_queue.pop_front())
		return
	var elapsed: float = float(Time.get_ticks_msec() - int(_current["t0"])) / 1000.0
	if int(_current["backend"]) == Backend.A:
		var st: Dictionary = ModelManager.poll()
		if not bool(st.get("busy", false)) and elapsed > 0.05:
			_finish(str(st.get("text", "")))
			return
	if elapsed > float(cfg().get("timeout_sec", 12.0)):
		_on_timeout()


func _start(req: Dictionary) -> void:
	req["t0"] = Time.get_ticks_msec()
	var be: int = backend()
	req["backend"] = be
	_current = req
	var ok: bool = false
	if be == Backend.A:
		ok = ModelManager.generate(str(req["prompt"]))
	elif be == Backend.B:
		var body: Dictionary = {
			"model": str(cfg().get("dev_ollama_model", "qwen3:0.6b")),
			"prompt": str(req["prompt"]),
			"raw": true,
			"stream": false,
			"options": {"num_predict": int(cfg().get("max_tokens", 45)), "temperature": float(cfg().get("temperature", 0.65)),
				"top_p": float(cfg().get("top_p", 0.9)), "repeat_penalty": float(cfg().get("repeat_penalty", 1.1)),
				"num_ctx": int(cfg().get("n_ctx", 512))},
		}
		ok = _http.request(str(cfg().get("dev_ollama_url", "")), PackedStringArray(["Content-Type: application/json"]),
			HTTPClient.METHOD_POST, JSON.stringify(body)) == OK
	if not ok:
		_fail("backend unavailable")


func _on_http_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _current.is_empty() or int(_current["backend"]) != Backend.B:
		return
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail("http %d/%d" % [result, code])
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	var text: String = ""
	if parsed is Dictionary:
		text = str((parsed as Dictionary).get("response", ""))
	_finish(text)


func _finish(text: String) -> void:
	var req: Dictionary = _current
	_current = {}
	_timeouts_in_row = 0
	var secs: float = float(Time.get_ticks_msec() - int(req["t0"])) / 1000.0
	ModelManager.record_speed(float(text.length()) / 4.0, secs)
	var native_dialogue: bool = int(req["backend"]) == Backend.A and int(req["priority"]) == PRIORITY_HIGH
	var d: Dictionary = _native_dialogue(text, str(req["text"])) if native_dialogue else IntentValidator.parse_llm_text(text)
	if not d.is_empty():
		d["_player_text"] = str(req["text"])
	Log.i("llm", "%s reply in %.2fs json=%s" % [str(req["npc"]), secs, str(not d.is_empty())])
	response_ready.emit(str(req["npc"]), int(req["id"]), d)


## Native player-facing text has no authority to schedule or mutate anything.
func _native_dialogue(text: String, player_text: String = "") -> Dictionary:
	var line: String = text.strip_edges()
	var thought_end: int = line.rfind("</think>")
	if thought_end >= 0:
		line = line.substr(thought_end + 8).strip_edges()
	if line.begins_with("{") or line.begins_with("```"):
		line = str(IntentValidator.parse_llm_text(line).get("reply", ""))
	if line.contains("<think") or line.contains("<|") or line.contains("{") or line.contains("}"):
		return {}
	line = IntentValidator.clean_reply(line)
	if line.is_empty() or line.to_lower() == IntentValidator.clean_reply(player_text).to_lower() or not IntentValidator.is_safe(line) or IntentValidator.has_spoiler_or_banned(line):
		return {}
	return {"reply": line, "action": "NONE"}


func _on_timeout() -> void:
	_timeouts_in_row += 1
	if _timeouts_in_row >= int(cfg().get("breaker_timeouts", 3)):
		_breaker_until_ms = Time.get_ticks_msec() + int(float(cfg().get("breaker_minutes", 5)) * 60000.0)
		_timeouts_in_row = 0
		Log.w("llm", "circuit breaker open: using simple villagers for a few minutes")
	_abort_current("timeout")


func _abort_current(reason: String) -> void:
	if _current.is_empty():
		return
	if int(_current["backend"]) == Backend.A:
		ModelManager.cancel_generation()
	elif int(_current["backend"]) == Backend.B:
		_http.cancel_request()
	_fail(reason)


func _fail(reason: String) -> void:
	var req: Dictionary = _current
	_current = {}
	if req.is_empty():
		return
	Log.w("llm", "request %d failed: %s" % [int(req["id"]), reason])
	request_failed.emit(str(req["npc"]), int(req["id"]), reason)


# ---------------------------------------------------------------- prompt builder (04 section 4)
func _clean_player_text(t: String) -> String:
	return t.replace("<|", "").replace("|>", "").replace("\n", " ").strip_edges().left(60)


func _state_line(npc_id: String) -> String:
	var hp: Dictionary = GameData.helper_profile(npc_id)
	if not hp.is_empty():
		var c: Dictionary = HelperManager.get_contract(npc_id)
		var st: Dictionary = c.get("state", {})
		var role_nm: String = str(c.get("role", hp.get("default_role", "fieldhand")))
		var ord_str: String = HelperManager.order_summary(c) if not c.is_empty() else "unassigned"
		var did_str: String = str(st.get("last_action", "no work completed today")) if bool(st.get("worked_today", false)) else "no work completed today"
		return "State: %s, %s, zone %s, role %s, order '%s', did today: %s." % [
			TimeManager.clock_string(), WorldState.weather, ZoneManager.display_name(ZoneManager.current_zone),
			role_nm, ord_str, did_str]
	var st_v: Dictionary = WorldState.npc(npc_id)
	var tier: String = WorldState.affinity_tier(int(st_v.get("affinity", 0)))
	return "State: %s, %s, zone %s, %d dry crops, %d ripe, mood %d/10, relation %s." % [
		TimeManager.clock_string(), WorldState.weather, ZoneManager.display_name(ZoneManager.current_zone),
		WorldState.get_dry_planted().size(), WorldState.get_ripe().size(), int(st_v.get("mood", 5)), tier]


func _knowledge_line(npc_id: String) -> String:
	var hp: Dictionary = GameData.helper_profile(npc_id)
	if not hp.is_empty():
		var lk: Array = hp.get("local_knowledge", [])
		if not lk.is_empty():
			return "Known: " + str(lk[0]).left(80)
		return "Known: Pebblebrook Valley and Marigold Acre."
	if npc_id == "mira":
		return "Known: Marigold Acre crops; %s." % ("the Hushwood is open" if StoryManager.is_flag_set("woods_open") else "Pebblebrook is east")
	if npc_id == "tobi":
		return "Known: Tobi's Seed Stall; %s." % ("Highgate Market road is open" if StoryManager.is_flag_set("market_open") else "Highgate road is overgrown")
	if npc_id == "wren":
		if StoryManager.is_flag_set("wren_h6"):
			return "Known: speaks plainly when needed; watches the valley stones."
		return "Known: speaks softly in nature images and short riddles."
	return ""


func _memory_line(npc_id: String) -> String:
	var hp: Dictionary = GameData.helper_profile(npc_id)
	var mems: Array = []
	if not hp.is_empty():
		mems = (HelperManager.get_contract(npc_id).get("state", {}) as Dictionary).get("memories", [])
	else:
		mems = WorldState.npc(npc_id).get("memories", [])
	var a: String = str(mems[mems.size() - 1]) if mems.size() >= 1 else "none"
	var b: String = str(mems[mems.size() - 2]) if mems.size() >= 2 else "none"
	return "Memory: %s | %s" % [b, a]


func _wrap(system: String, user: String) -> String:
	# Qwen3 ChatML with an empty think block = non-thinking mode.
	return "<|im_start|>system\n" + system + "<|im_end|>\n<|im_start|>user\n" + user + " /no_think<|im_end|>\n<|im_start|>assistant\n<think>\n\n</think>\n\n"


func build_chat_prompt(npc_id: String, player_text: String, chat_only: bool = false) -> String:
	var hp: Dictionary = GameData.helper_profile(npc_id)
	var persona: String = str(hp.get("persona", "")) if not hp.is_empty() else str(GameData.villager(npc_id).get("persona", "a villager."))
	var system: String = "You are %s Reply in first person as JSON only: {\"reply\":\"...\"}. Keep reply under 80 characters. Never invent work or reveal secrets.\n" % persona
	if backend() == Backend.A:
		system = "You are %s Answer the player directly in one short first-person sentence. Do not repeat the question, use labels, promise to do work, or reveal secrets.\n" % persona
	var kl: String = _knowledge_line(npc_id)
	system += _state_line(npc_id) + "\n" + (kl + "\n" if kl != "" else "") + _memory_line(npc_id) + "\n"
	if backend() == Backend.A or chat_only or not hp.is_empty():
		system += "You are talking only; you are not doing a task."
	else:
		system += "Allowed actions: WATER_CROPS, HARVEST_CROPS, PLANT_SEEDS, FOLLOW_PLAYER, GO_TO, WANDER, SLEEP, NONE"
	return _wrap(system, _clean_player_text(player_text) if backend() == Backend.A else "Player: " + _clean_player_text(player_text))


func build_idle_prompt(npc_id: String) -> String:
	var persona: String = str(GameData.villager(npc_id).get("persona", "a villager."))
	var system: String = "You are %s Reply as JSON only: {\"reply\":\"short mutter\",\"action\":\"WANDER\",\"target\":\"\",\"mood_delta\":0,\"emote\":\"none\"}. Keep reply under 50 characters.\n" % persona
	system += _state_line(npc_id) + "\nAllowed actions: WANDER, GO_TO, NONE"
	return _wrap(system, "Mutter something to yourself.")
