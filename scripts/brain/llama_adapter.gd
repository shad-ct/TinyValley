class_name TVLlamaAdapter
extends RefCounted
## Backend A: pinned godot_llama LlamaModel and LlamaContext. The game stays on
## Backend C if the extension isn't installed. One Godot Thread owns decoding.

var model: Object = null
var context: Object = null
var last_error: String = ""
var _thread: Thread = null
var _text: String = ""


static func engine_available() -> bool:
	return ClassDB.class_exists("LlamaModel") and ClassDB.class_exists("LlamaContext")


static func _failed(r: Variant) -> bool:
	if r is bool:
		return not bool(r)
	return not (r is int and int(r) == OK)


## Blocking; called by ModelManager's load thread.
func load_model(path: String, cfg: Dictionary) -> bool:
	if not engine_available():
		last_error = "AI engine not included in this build"
		return false
	model = ClassDB.instantiate("LlamaModel")
	if model == null or _failed(model.call("load", path, {"n_gpu_layers": 0, "use_mmap": true})):
		last_error = "model load failed"
		return false
	context = ClassDB.instantiate("LlamaContext")
	var threads: int = maxi(1, int(cfg.get("threads", 4)))
	var params: Dictionary = {
		"n_ctx": int(cfg.get("n_ctx", 512)),
		"n_batch": int(cfg.get("n_batch", 128)),
		"threads": threads,
		"threads_batch": threads,
	}
	if context == null or _failed(context.call("create", model, params)):
		last_error = "context create failed"
		return false
	return true


func start(prompt: String, max_tokens: int, cfg: Dictionary) -> bool:
	if context == null or is_busy():
		return false
	_reap()
	_text = ""
	var params: Dictionary = {
		"temperature": float(cfg.get("temperature", 0.65)),
		"top_p": float(cfg.get("top_p", 0.9)),
		"repeat_penalty": float(cfg.get("repeat_penalty", 1.1)),
		"seed": randi(),
		"stop": ["<|im_end|>", "<|im_start|>"],
	}
	_thread = Thread.new()
	if _thread.start(_decode.bind(prompt, max_tokens, params)) != OK:
		_thread = null
		last_error = "could not start decoder"
		return false
	return true


func _decode(prompt: String, max_tokens: int, params: Dictionary) -> String:
	context.call("clear_kv_cache")
	context.call("set_prompt", prompt)
	return str(context.call("generate", max_tokens, params))


func is_busy() -> bool:
	return _thread != null and _thread.is_alive()


func _reap() -> void:
	if _thread != null and not _thread.is_alive():
		_text = str(_thread.wait_to_finish())
		_thread = null


func poll() -> Dictionary:
	_reap()
	return {"busy": is_busy(), "text": _text}


func cancel() -> void:
	if context != null and is_busy():
		context.call("cancel")


func unload() -> void:
	cancel()
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	context = null
	if model != null:
		model.call("unload")
	model = null
	_text = ""
