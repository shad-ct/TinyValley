class_name TVNPCBrain
extends Node
## Villager Brain: routes player input through the validator, optionally through the LLM, and back to the Body.
## Chips and clear keywords act immediately (Backend C path). Only unclear free text is sent to the model.

signal replied(intent: TVIntent)

var npc: TVNPC
var _pending_id: int = -1
var _pending_fast: TVIntent = null
var _pending_text: String = ""
var _fallback_timer: float = -1.0
var _fallback_used: bool = false
var _idle_id: int = -1


func _ready() -> void:
	LLMBridge.response_ready.connect(_on_response)
	LLMBridge.request_failed.connect(_on_failed)


func greeting() -> String:
	var t: float = TimeManager.time_minutes
	var fam: String = "greeting_morning" if t < 720.0 else ("greeting_afternoon" if t < 1020.0 else "greeting_evening")
	var g: String = GameData.line(npc.id, fam)
	if randf() < 0.4:
		g += " " + GameData.line(npc.id, "weather_rainy" if WorldState.weather == "rainy" else "weather_sunny")
	return g


func handle_chip(action: String) -> void:
	_cancel_pending()
	_apply(IntentValidator.check(IntentValidator.parse_chip(action), npc.id))


func handle_text(text: String) -> void:
	_cancel_pending()
	var fast: TVIntent = IntentValidator.parse_player_text(text)
	if fast.matched:
		_apply(IntentValidator.check(fast, npc.id))
		return
	var rid: int = LLMBridge.request(npc.id, LLMBridge.build_chat_prompt(npc.id, text), LLMBridge.PRIORITY_HIGH, text)
	if rid < 0:
		_apply(IntentValidator.template_for_unmatched(text, npc.id))
		return
	_pending_id = rid
	_pending_fast = fast
	_pending_text = text
	_fallback_used = false
	_fallback_timer = float(GameData.model_cfg.get("fallback_sec", 6.0))
	EventBus.npc_thinking.emit(npc.id, true)


func is_thinking() -> bool:
	return _pending_id >= 0 and not _fallback_used


func _cancel_pending() -> void:
	if _pending_id >= 0:
		EventBus.npc_thinking.emit(npc.id, false)
	_pending_id = -1
	_fallback_timer = -1.0
	LLMBridge.cancel_for(npc.id)


func _process(delta: float) -> void:
	if _fallback_timer > 0.0:
		_fallback_timer -= delta
		if _fallback_timer <= 0.0 and _pending_id >= 0 and not _fallback_used:
			_fallback_used = true
			EventBus.npc_thinking.emit(npc.id, false)
			_apply(_template(_pending_fast, _pending_text))


func _template(fast: TVIntent, text: String) -> TVIntent:
	if fast != null and fast.matched:
		return IntentValidator.check(fast, npc.id)
	return IntentValidator.template_for_unmatched(text, npc.id)


func _on_response(npc_id: String, request_id: int, data: Dictionary) -> void:
	if npc_id != npc.id:
		return
	if request_id == _idle_id:
		_idle_id = -1
		_apply_idle(data)
		return
	if request_id != _pending_id:
		return
	_pending_id = -1
	_fallback_timer = -1.0
	if _fallback_used:
		Log.i("brain", "late LLM reply for %s dropped" % npc.id)
		return
	EventBus.npc_thinking.emit(npc.id, false)
	var fast: TVIntent = _pending_fast if _pending_fast != null else TVIntent.make("NONE", "keyword")
	_apply(IntentValidator.sanitize(data, npc.id, fast))


func _on_failed(npc_id: String, request_id: int, _reason: String) -> void:
	if npc_id != npc.id:
		return
	if request_id == _idle_id:
		_idle_id = -1
		return
	if request_id != _pending_id:
		return
	_pending_id = -1
	_fallback_timer = -1.0
	if not _fallback_used:
		_fallback_used = true
		EventBus.npc_thinking.emit(npc.id, false)
		_apply(_template(_pending_fast, _pending_text))


func _apply(it: TVIntent) -> void:
	if it.mood_delta != 0:
		WorldState.change_mood(npc.id, it.mood_delta)
	var reply: String = it.reply if it.reply != "" else "..."
	EventBus.npc_said.emit(npc.id, reply, it.emote)
	replied.emit(it)
	if it.action == "NONE":
		if it.target == "cancel":
			npc.cancel_task()
		return
	WorldState.mark_tasked(npc.id)
	WorldState.add_memory(npc.id, "Player asked me to %s (day %d)" % [it.action.to_lower().replace("_", " "), WorldState.day])
	npc.start_task(it.action, it.target)


## Optional P2 idle thought (04 section 8): throttled, model only, dropped silently if late. Template mutter otherwise.
func idle_thought() -> void:
	if _pending_id >= 0 or _idle_id >= 0:
		return
	var rid: int = LLMBridge.request(npc.id, LLMBridge.build_idle_prompt(npc.id), LLMBridge.PRIORITY_LOW)
	if rid >= 0:
		_idle_id = rid
		return
	if randf() < 0.6:
		EventBus.npc_said.emit(npc.id, GameData.line(npc.id, "idle"), "none")


func _apply_idle(data: Dictionary) -> void:
	if data.is_empty() or npc.has_task or npc.in_chat:
		return
	var it: TVIntent = IntentValidator.sanitize(data, npc.id, TVIntent.make("NONE", "keyword"))
	if it.reply != "" and IntentValidator.is_safe(it.reply):
		EventBus.npc_said.emit(npc.id, it.reply.left(50), "none")
	if it.action == "GO_TO" and it.target != "":
		npc.idle_go_to(it.target)
