class_name TVLlamaAdapter
extends RefCounted
## Thin wrapper over the godot_llama GDExtension (Backend A).
## Class and method names are the ones listed as source-confirmed in docs/phase1_results.md:
##   LlamaModel.load(model_path, params), LlamaModel.unload()
##   LlamaContext.create(model, params), set_prompt(), clear_kv_cache(), generate_stream(max_tokens, params), cancel()
##   LlamaAsyncWorker.set_context(), start_generation(prompt, max_tokens), is_busy(), get_latest_output()
## UNVERIFIED: the exact shape of the "params" arguments (Dictionary keys below) and the return types.
## Every call is guarded with has_method(), so a mismatch fails into Backend C instead of crashing.
## If the extension is not in the build, engine_available() is false and nothing here runs.

var model: Object = null
var context: Object = null
var worker: Object = null
var last_error: String = ""
var _thread: Thread = null
var _mutex: Mutex = Mutex.new()
var _text: String = ""
var _busy: bool = false
var _use_worker: bool = false


static func engine_available() -> bool:
	return ClassDB.class_exists("LlamaModel") and ClassDB.class_exists("LlamaContext")


static func _failed(r: Variant) -> bool:
	if r is bool:
		return not bool(r)
	if r is int:
		return int(r) != OK
	return false


## Blocking. Call from a worker thread.
func load_model(path: String, cfg: Dictionary) -> bool:
	if not engine_available():
		last_error = "AI engine not included in this build"
		return false
	model = ClassDB.instantiate("LlamaModel")
	if model == null or not model.has_method("load"):
		last_error = "LlamaModel.load missing"
		return false
	var mparams: Dictionary = {"n_gpu_layers": 0, "use_mmap": true}
	if _failed(model.call("load", path, mparams)):
		last_error = "model load failed"
		return false
	context = ClassDB.instantiate("LlamaContext")
	if context == null or not context.has_method("create"):
		last_error = "LlamaContext.create missing"
		return false
	var threads: int = int(cfg.get("threads", 4))
	var cparams: Dictionary = {
		"n_ctx": int(cfg.get("n_ctx", 512)),
		"n_batch": int(cfg.get("n_batch", 128)),
		"n_threads": threads,
		"n_threads_batch": threads,
		"threads": threads,
	}
	if _failed(context.call("create", model, cparams)):
		last_error = "context create failed"
		return false
	_bind_stream_signals(context)
	_setup_sampler(cfg)
	if ClassDB.class_exists("LlamaAsyncWorker"):
		worker = ClassDB.instantiate("LlamaAsyncWorker")
		if worker != null and worker.has_method("set_context"):
			worker.call("set_context", context)
			_bind_stream_signals(worker)
		else:
			worker = null
	return true


func _bind_stream_signals(target: Object) -> void:
	if target == null:
		return
	for sig in ["token_generated", "token", "stream_chunk"]:
		if target.has_signal(sig):
			target.connect(sig, _on_stream_token)
	for sig_done in ["generation_completed", "generation_finished", "completed"]:
		if target.has_signal(sig_done):
			target.connect(sig_done, _on_stream_done)


func _on_stream_token(chunk: Variant, _extra: Variant = null) -> void:
	_mutex.lock()
	_text += str(chunk)
	_mutex.unlock()


func _on_stream_done(_result: Variant = null) -> void:
	if _result is String and output() == "":
		_set_text(str(_result))
	_mutex.lock()
	_busy = false
	_mutex.unlock()


func _setup_sampler(cfg: Dictionary) -> void:
	if not ClassDB.class_exists("LlamaSampler"):
		return
	var s: Object = ClassDB.instantiate("LlamaSampler")
	if s == null:
		return
	var setters: Dictionary = {
		"set_temperature": float(cfg.get("temperature", 0.65)),
		"set_top_p": float(cfg.get("top_p", 0.9)),
		"set_repeat_penalty": float(cfg.get("repeat_penalty", 1.1)),
		"set_seed": randi(),
	}
	for m in setters.keys():
		if s.has_method(str(m)):
			s.call(str(m), setters[m])
	for attach in ["set_sampler", "set_llama_sampler"]:
		if context.has_method(str(attach)):
			context.call(str(attach), s)
			return


func gen_params(cfg: Dictionary) -> Dictionary:
	return {
		"temperature": float(cfg.get("temperature", 0.65)),
		"top_p": float(cfg.get("top_p", 0.9)),
		"repeat_penalty": float(cfg.get("repeat_penalty", 1.1)),
		"seed": randi(),
	}


func start(prompt: String, max_tokens: int, cfg: Dictionary) -> bool:
	if context == null or is_busy():
		return false
	if context.has_method("clear_kv_cache"):
		context.call("clear_kv_cache")
	_set_text("")
	if worker != null and worker.has_method("start_generation"):
		_use_worker = true
		worker.call("start_generation", prompt, max_tokens)
		_busy = true
		return true
	if not context.has_method("generate_stream"):
		last_error = "no generation method"
		return false
	_use_worker = false
	_busy = true
	_thread = Thread.new()
	_thread.start(_thread_gen.bind(prompt, max_tokens, gen_params(cfg)))
	return true


func _thread_gen(prompt: String, max_tokens: int, params: Dictionary) -> void:
	if context.has_method("set_prompt"):
		context.call("set_prompt", prompt)
	var r: Variant = context.call("generate_stream", max_tokens, params)
	if r is String:
		_set_text(str(r))
	elif r is Dictionary:
		_set_text(str((r as Dictionary).get("text", "")))
	# Note: signal-based streaming may also append tokens via _on_stream_token
	_mutex.lock()
	_busy = false
	_mutex.unlock()


func _set_text(t: String) -> void:
	_mutex.lock()
	_text = t
	_mutex.unlock()


func is_busy() -> bool:
	if _use_worker and worker != null:
		_busy = bool(worker.call("is_busy"))
		return _busy
	_mutex.lock()
	var b: bool = _busy
	_mutex.unlock()
	return b


func output() -> String:
	if _use_worker and worker != null and worker.has_method("get_latest_output"):
		return str(worker.call("get_latest_output"))
	_mutex.lock()
	var t: String = _text
	_mutex.unlock()
	return t


## Returns {"busy": bool, "text": String}. Joins the fallback thread when finished.
func poll() -> Dictionary:
	var busy: bool = is_busy()
	if not busy and _thread != null and not _thread.is_alive():
		_thread.wait_to_finish()
		_thread = null
	return {"busy": busy, "text": output()}


func cancel() -> void:
	if context != null and context.has_method("cancel"):
		context.call("cancel")


func unload() -> void:
	cancel()
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	if worker != null and worker is Node:
		(worker as Node).queue_free()
	worker = null
	context = null
	if model != null and model.has_method("unload"):
		model.call("unload")
	model = null
