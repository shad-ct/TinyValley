class_name TVNPCBrain
extends Node
## Villager Brain: routes player input through the validator, optionally through the LLM, and back to the Body.
## Chips and clear keywords act immediately (Backend C path). Only unclear free text is sent to the model.

signal replied(intent: TVIntent)

var npc: TVNPC
var _pending_id: int = -1
var _pending_fast: TVIntent = null
var _pending_text: String = ""
var _pending_chat_only: bool = false
var _fallback_timer: float = -1.0
var _fallback_used: bool = false
var _idle_id: int = -1


func _ready() -> void:
	LLMBridge.response_ready.connect(_on_response)
	LLMBridge.request_failed.connect(_on_failed)


func greeting() -> String:
	var reaction: String = StoryManager.pop_reaction(npc.id)
	if reaction != "":
		return StoryManager.format_text(reaction)
	var cc: int = int((WorldState.stats.get("chat_count_today", {}) as Dictionary).get(npc.id, 0))
	if cc > 6:
		var spam: Dictionary = GameData.dialogue_extra.get("repetition", {}).get("chat_spam_6", {})
		if spam.has(npc.id):
			return str(spam[npc.id])
	if npc.id == "tobi" and StoryManager.has_perk("tobi_poem_of_day") and TimeManager.time_minutes < 720.0 and randf() < 0.35:
		var poems: Array = GameData.dialogue_extra.get("tobi_poems", [])
		if not poems.is_empty():
			return GameData.pick_no_repeat("tobi_poem", poems)
	if StoryManager.is_flag_set("post_game") and randf() < 0.45:
		var pg: Array = (GameData.dialogue_extra.get("post_game", {}) as Dictionary).get(npc.id, [])
		if not pg.is_empty():
			return StoryManager.format_text(GameData.pick_no_repeat("post_game:" + npc.id, pg))
	var t: float = TimeManager.time_minutes
	var tb: String = "morning" if t < 720.0 else ("day" if t < 1020.0 else ("evening" if t < 1260.0 else "night"))
	var aff: int = int(WorldState.npc(npc.id).get("affinity", 0))
	var tier: String = WorldState.affinity_tier(aff)
	var pool: Array = ((GameData.dialogue_extra.get("greetings", {}) as Dictionary).get(npc.id, {}) as Dictionary).get(tier, {}).get(tb, [])
	var g: String = ""
	if not pool.is_empty():
		g = StoryManager.format_text(GameData.pick_no_repeat("greet:%s:%s:%s" % [npc.id, tier, tb], pool))
	else:
		var fam: String = "greeting_morning" if t < 720.0 else ("greeting_afternoon" if t < 1020.0 else "greeting_evening")
		g = StoryManager.format_text(GameData.line(npc.id, fam))
	if randf() < 0.35:
		g += " " + GameData.line(npc.id, "weather_rainy" if WorldState.weather == "rainy" else "weather_sunny")
	return g


func handle_chip(action: String) -> void:
	_cancel_pending()
	if npc.has_task and npc.state == action and action != "CANCEL":
		var aoi: Dictionary = GameData.dialogue_extra.get("repetition", {}).get("already_on_it", {})
		var it_same: TVIntent = TVIntent.make("NONE", "chip")
		it_same.reply = str(aoi.get(npc.id, "Already on it."))
		it_same.emote = "none"
		EventBus.npc_said.emit(npc.id, it_same.reply, it_same.emote)
		replied.emit(it_same)
		return
	var checked: TVIntent = IntentValidator.check(IntentValidator.parse_chip(action), npc.id)
	if checked.action != "NONE":
		var streaks: Dictionary = WorldState.stats.get("task_streak", {})
		var prev: Dictionary = streaks.get(npc.id, {"act": "", "n": 0})
		var cnt: int = int(prev.get("n", 0)) + 1 if str(prev.get("act", "")) == checked.action else 1
		streaks[npc.id] = {"act": checked.action, "n": cnt}
		WorldState.stats["task_streak"] = streaks
		if cnt == 3:
			var st3: Dictionary = GameData.dialogue_extra.get("repetition", {}).get("same_task_3", {})
			if st3.has(npc.id):
				checked.reply = str(st3[npc.id])
	_apply(checked)


func handle_text(text: String, chat_only: bool = false) -> void:
	_cancel_pending()
	_pending_chat_only = chat_only
	if chat_only:
		var rid_chat: int = LLMBridge.request(npc.id, LLMBridge.build_chat_prompt(npc.id, text, true), LLMBridge.PRIORITY_HIGH, text)
		if rid_chat < 0:
			_apply(IntentValidator.reply_in_character(text, npc.id, false))
			return
		_pending_id = rid_chat
		_pending_fast = TVIntent.make("NONE", "chat")
		_pending_text = text
		_fallback_used = false
		_fallback_timer = float(GameData.model_cfg.get("fallback_sec", 6.0))
		EventBus.npc_thinking.emit(npc.id, true)
		return
	var fast: TVIntent = IntentValidator.parse_player_text(text)
	if fast.matched:
		_apply(IntentValidator.check(fast, npc.id))
		return
	var rid: int = LLMBridge.request(npc.id, LLMBridge.build_chat_prompt(npc.id, text, false), LLMBridge.PRIORITY_HIGH, text)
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
	if not _pending_chat_only and fast != null and fast.matched:
		return IntentValidator.check(fast, npc.id)
	return IntentValidator.reply_in_character(text, npc.id, false)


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
	_apply(IntentValidator.sanitize(data, npc.id, fast, _pending_chat_only))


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
