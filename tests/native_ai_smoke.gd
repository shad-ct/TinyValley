extends Node
## Run from a temporary XDG profile containing the independently verified model.

var _responses: Dictionary = {}
var _errors: Dictionary = {}


func _ready() -> void:
	LLMBridge.response_ready.connect(func(_npc: String, id: int, value: Dictionary) -> void: _responses[id] = value)
	LLMBridge.request_failed.connect(func(_npc: String, id: int, reason: String) -> void: _errors[id] = reason)
	call_deferred("_run")


func _run() -> void:
	if not ModelManager.engine_available() or ModelManager.state != ModelManager.State.READY:
		_fail("expected a native runtime and verified model file")
		return
	EventBus.chat_opened.emit("mira")
	var deadline: int = Time.get_ticks_msec() + 18000
	while ModelManager.state == ModelManager.State.LOADING and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if LLMBridge.backend() != LLMBridge.Backend.A:
		_fail("native load failed: " + ModelManager.fail_reason)
		return
	for who in ["mira", "tobi", "wren"]:
		var questions: Dictionary = {"mira": "What do you like about farming?", "tobi": "What do you like about running your stall?", "wren": "What do you like about the woods?"}
		var question: String = str(questions[who])
		var nid: int = LLMBridge.request(who, LLMBridge.build_chat_prompt(who, question, true), LLMBridge.PRIORITY_HIGH, question)
		deadline = Time.get_ticks_msec() + 21000
		while not _responses.has(nid) and not _errors.has(nid) and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
		var result: Dictionary = _responses.get(nid, {})
		if str(result.get("reply", "")).strip_edges().is_empty():
			_fail("%s gave no native JSON reply (%s)" % [who, str(_errors.get(nid, "invalid or empty output"))])
			return
		var checked: TVIntent = IntentValidator.sanitize(result, who, TVIntent.make("NONE", "chat"), true)
		if checked.action != "NONE" or not IntentValidator.is_safe(checked.reply):
			_fail("chat output was not safely isolated from game actions")
			return
		print("NATIVE PASS ", who, ": ", checked.reply)
	EventBus.chat_closed.emit("mira")
	ModelManager.unload()
	if LLMBridge.backend() != LLMBridge.Backend.C:
		_fail("fallback not available after unload")
		return
	print("NATIVE PASS offline fallback")
	get_tree().quit()


func _fail(reason: String) -> void:
	push_error("NATIVE FAIL " + reason)
	get_tree().quit(1)
