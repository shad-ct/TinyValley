extends Node
## Model download (resumable, SHA-256 verified), RAM/thermal gating and load state (02 section 8).

enum State { ABSENT, DOWNLOADING, VERIFYING, READY, LOADING, LOADED, FAILED, UNSUPPORTED }
const STATE_NAMES: Array = ["ABSENT", "DOWNLOADING", "VERIFYING", "READY", "LOADING", "LOADED", "FAILED", "UNSUPPORTED"]
const DIR: String = "user://models/"

signal state_changed(state: int)
signal progress_changed(done_bytes: int, total_bytes: int)

var state: int = State.ABSENT
var fail_reason: String = ""
var device_ram: int = 0
var adapter: TVLlamaAdapter = null
var done_bytes: int = 0
var total_bytes: int = 0
var _thread: Thread = null
var _cancel: bool = false
var _discard_load: bool = false
var _tps_baseline: float = 0.0
var _tps_avg: float = 0.0
var _hot_until_ms: int = 0


func cfg() -> Dictionary:
	return GameData.model_cfg


func _ready() -> void:
	var mem: Dictionary = OS.get_memory_info()
	device_ram = int(mem.get("physical", 0))
	total_bytes = int(cfg().get("size_bytes", 0))
	if not ram_ok():
		_set_state(State.UNSUPPORTED)
	elif _final_file_ok():
		_set_state(State.READY)
	else:
		_set_state(State.ABSENT)
	Log.i("model", "ram=%d MiB engine=%s state=%s" % [device_ram / 1048576, str(engine_available()), state_name()])


func state_name() -> String:
	return STATE_NAMES[state]


func model_path() -> String:
	return DIR + str(cfg().get("file_name", "model.gguf"))


func part_path() -> String:
	return model_path() + ".part"


func ram_ok() -> bool:
	var need: int = int(cfg().get("min_ram_bytes", 0))
	return device_ram <= 0 or device_ram >= need


func engine_available() -> bool:
	return TVLlamaAdapter.engine_available()


func can_run_llm() -> bool:
	return state == State.LOADED and ram_ok()


func is_hot() -> bool:
	return Time.get_ticks_msec() < _hot_until_ms


func _final_file_ok() -> bool:
	if not FileAccess.file_exists(model_path()):
		return false
	var fa: FileAccess = FileAccess.open(model_path(), FileAccess.READ)
	if fa == null:
		return false
	var n: int = fa.get_length()
	fa.close()
	return n == int(cfg().get("size_bytes", n))


func _set_state(s: int) -> void:
	state = s
	state_changed.emit(s)


func size_mb() -> int:
	return int(round(float(cfg().get("size_bytes", 0)) / 1000000.0))


func status_text() -> String:
	match state:
		State.UNSUPPORTED:
			return "Model file: unsupported (device memory too low).\nAI engine: %s — villagers use simple replies." % ("available" if engine_available() else "not bundled")
		State.ABSENT:
			var eng_s: String = "ready to run once downloaded." if engine_available() else "not bundled in this build (villagers still use simple replies)."
			return "Model file: not downloaded (~%d MB).\nAI engine: %s" % [size_mb(), eng_s]
		State.DOWNLOADING:
			var pct: float = 0.0 if total_bytes <= 0 else 100.0 * float(done_bytes) / float(total_bytes)
			return "Model file: downloading... %d%% (%d / %d MB)\nAI engine: %s" % [int(pct), int(done_bytes / 1048576), maxi(1, int(total_bytes / 1048576)), "available" if engine_available() else "not bundled"]
		State.VERIFYING:
			return "Model file: verifying SHA-256 checksum...\nAI engine: %s" % ("available" if engine_available() else "not bundled")
		State.READY:
			if not engine_available():
				return "Model file: downloaded and verified on disk.\nAI engine: not bundled in this build — NPCs still use simple replies."
			return "Model file: downloaded and ready.\nAI engine: available (loads when needed)."
		State.LOADING:
			return "Model file: downloaded.\nAI engine: waking up..."
		State.LOADED:
			return "Model file: downloaded.\nAI engine: active offline on this device."
		State.FAILED:
			return "Model file: download failed (%s).\nAI engine: %s — simple replies stay active." % [fail_reason, "available" if engine_available() else "not bundled"]
	return ""


func refresh_state() -> void:
	if not ram_ok():
		_set_state(State.UNSUPPORTED)
	elif state == State.DOWNLOADING or state == State.VERIFYING or state == State.LOADING:
		return
	elif _final_file_ok():
		if state != State.LOADED:
			_set_state(State.READY)
	elif state != State.FAILED:
		_set_state(State.ABSENT)


# ---------------------------------------------------------------- download
func ensure_model() -> void:
	match state:
		State.ABSENT, State.FAILED:
			start_download()
		State.READY:
			load_model()


func start_download() -> void:
	if state == State.UNSUPPORTED or state == State.DOWNLOADING or _thread != null:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var have: int = 0
	if FileAccess.file_exists(part_path()):
		var fr: FileAccess = FileAccess.open(part_path(), FileAccess.READ)
		if fr != null:
			have = fr.get_length()
			fr.close()
	var da: DirAccess = DirAccess.open(DIR)
	var need: int = int(cfg().get("size_bytes", 0)) - have + 50 * 1048576
	if da != null and da.get_space_left() > 0 and da.get_space_left() < need:
		fail_reason = "not enough storage"
		_set_state(State.FAILED)
		EventBus.toast.emit("Not enough storage for the AI brain.")
		return
	_cancel = false
	done_bytes = have
	_set_state(State.DOWNLOADING)
	_thread = Thread.new()
	_thread.start(_download_worker.bind(str(cfg().get("url", "")), str(cfg().get("mirror_url", ""))))


func cancel_download() -> void:
	_cancel = true


func _split_url(url: String) -> Dictionary:
	var tls: bool = url.begins_with("https://")
	var rest: String = url.substr(8 if tls else 7)
	var slash: int = rest.find("/")
	var hostport: String = rest if slash < 0 else rest.left(slash)
	var path: String = "/" if slash < 0 else rest.substr(slash)
	var port: int = 443 if tls else 80
	var colon: int = hostport.find(":")
	if colon >= 0:
		port = int(hostport.substr(colon + 1))
		hostport = hostport.left(colon)
	return {"tls": tls, "host": hostport, "port": port, "path": path, "origin": ("https://" if tls else "http://") + hostport}


func _download_worker(url: String, mirror: String) -> void:
	var err: String = _download_from(url)
	if err != "" and err != "cancelled" and mirror != "":
		Log.w("model", "primary failed (%s), trying mirror" % err)
		err = _download_from(mirror)
	if err != "":
		call_deferred("_on_download_done", false, err)
		return
	call_deferred("_set_state", State.VERIFYING)
	var ok: bool = _verify_sha256(part_path())
	if not ok:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(part_path()))
		call_deferred("_on_download_done", false, "checksum mismatch")
		return
	if FileAccess.file_exists(model_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(model_path()))
	DirAccess.rename_absolute(ProjectSettings.globalize_path(part_path()), ProjectSettings.globalize_path(model_path()))
	call_deferred("_on_download_done", true, "")


func _download_from(start_url: String) -> String:
	var url: String = start_url
	var redirects: int = 0
	while redirects < 8:
		if url == "" or not (url.begins_with("http://") or url.begins_with("https://")):
			return "bad url"
		var have: int = 0
		if FileAccess.file_exists(part_path()):
			var fr: FileAccess = FileAccess.open(part_path(), FileAccess.READ)
			if fr != null:
				have = fr.get_length()
				fr.close()
		var u: Dictionary = _split_url(url)
		var client: HTTPClient = HTTPClient.new()
		var tls_opts: TLSOptions = TLSOptions.client() if bool(u["tls"]) else null
		if client.connect_to_host(str(u["host"]), int(u["port"]), tls_opts) != OK:
			return "no network"
		var waited: int = 0
		while client.get_status() == HTTPClient.STATUS_CONNECTING or client.get_status() == HTTPClient.STATUS_RESOLVING:
			client.poll()
			OS.delay_msec(50)
			waited += 50
			if _cancel:
				return "cancelled"
			if waited > 20000:
				return "connection timeout"
		if client.get_status() != HTTPClient.STATUS_CONNECTED:
			return "no network"
		var headers: PackedStringArray = PackedStringArray(["User-Agent: TinyValley/1.0", "Accept: */*"])
		if have > 0:
			headers.append("Range: bytes=%d-" % have)
		if client.request(HTTPClient.METHOD_GET, str(u["path"]), headers) != OK:
			return "request failed"
		while client.get_status() == HTTPClient.STATUS_REQUESTING:
			client.poll()
			OS.delay_msec(20)
			if _cancel:
				return "cancelled"
		if not client.has_response():
			return "no response"
		var code: int = client.get_response_code()
		if code in [301, 302, 303, 307, 308]:
			var loc: String = ""
			var hd: Dictionary = client.get_response_headers_as_dictionary()
			for k in hd.keys():
				if str(k).to_lower() == "location":
					loc = str(hd[k])
			client.close()
			if loc == "":
				return "redirect without location"
			url = loc if loc.begins_with("http") else str(u["origin"]) + loc
			redirects += 1
			continue
		if code == 416:
			client.close()
			return ""
		if code != 200 and code != 206:
			client.close()
			return "http %d" % code
		var append: bool = code == 206 and have > 0
		var fa: FileAccess = FileAccess.open(part_path(), FileAccess.READ_WRITE if append else FileAccess.WRITE)
		if fa == null:
			client.close()
			return "cannot write file"
		if append:
			fa.seek_end()
		var got: int = have if append else 0
		var body_len: int = client.get_response_body_length()
		var total: int = (got + body_len) if body_len > 0 else int(cfg().get("size_bytes", 0))
		var last_report: int = 0
		while client.get_status() == HTTPClient.STATUS_BODY:
			client.poll()
			var chunk: PackedByteArray = client.read_response_body_chunk()
			if chunk.size() == 0:
				OS.delay_msec(5)
			else:
				fa.store_buffer(chunk)
				got += chunk.size()
				if got - last_report > 1048576:
					last_report = got
					call_deferred("_emit_progress", got, total)
			if _cancel:
				fa.close()
				client.close()
				return "cancelled"
		fa.close()
		client.close()
		call_deferred("_emit_progress", got, total)
		if total > 0 and got < total:
			return "connection dropped"
		return ""
	return "too many redirects"


func _verify_sha256(path: String) -> bool:
	var expected: String = str(cfg().get("sha256", "")).to_lower()
	var fa: FileAccess = FileAccess.open(path, FileAccess.READ)
	if fa == null:
		return false
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	while fa.get_position() < fa.get_length():
		ctx.update(fa.get_buffer(1048576))
	fa.close()
	var got: String = ctx.finish().hex_encode()
	Log.i("model", "sha256 " + got)
	return expected == "" or got == expected


func _emit_progress(got: int, total: int) -> void:
	done_bytes = got
	total_bytes = total
	progress_changed.emit(got, total)


func _on_download_done(ok: bool, reason: String) -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	if ok:
		Log.i("model", "download verified")
		fail_reason = ""
		_set_state(State.READY)
		EventBus.toast.emit("AI model file downloaded!")
		if engine_available():
			load_model()
	else:
		fail_reason = reason
		Log.w("model", "download failed: " + reason)
		if reason == "cancelled":
			_set_state(State.ABSENT)
		else:
			_set_state(State.FAILED)
			EventBus.toast.emit("AI brain download failed. You can retry in Settings.")


func delete_model() -> void:
	if state == State.DOWNLOADING:
		cancel_download()
		return
	unload()
	for p in [model_path(), part_path()]:
		if FileAccess.file_exists(str(p)):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(str(p)))
	_set_state(State.ABSENT if ram_ok() else State.UNSUPPORTED)


# ---------------------------------------------------------------- load / generate
func load_model() -> void:
	if state != State.READY or _thread != null:
		return
	if not engine_available():
		fail_reason = "AI engine not included in this build"
		return
	_set_state(State.LOADING)
	_discard_load = false
	adapter = TVLlamaAdapter.new()
	_thread = Thread.new()
	if _thread.start(_load_worker.bind(ProjectSettings.globalize_path(model_path()))) != OK:
		_thread = null
		adapter = null
		fail_reason = "could not start model loader"
		_set_state(State.FAILED)


func _load_worker(path: String) -> void:
	var ok: bool = adapter.load_model(path, cfg())
	call_deferred("_on_loaded", ok)


func _on_loaded(ok: bool) -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	if _discard_load:
		adapter.unload()
		adapter = null
		_set_state(State.READY)
		return
	if ok:
		_set_state(State.LOADED)
		Log.i("model", "loaded")
	else:
		fail_reason = adapter.last_error
		Log.w("model", "load failed: " + fail_reason)
		adapter = null
		_set_state(State.FAILED)


func unload() -> void:
	if state == State.LOADING:
		_discard_load = true
		return
	if adapter != null:
		adapter.unload()
		adapter = null
	if state == State.LOADED or state == State.LOADING:
		_set_state(State.READY)


func generate(prompt: String) -> bool:
	if adapter == null or state != State.LOADED:
		return false
	return adapter.start(prompt, int(cfg().get("max_tokens", 45)), cfg())


func poll() -> Dictionary:
	if adapter == null:
		return {"busy": false, "text": ""}
	return adapter.poll()


func cancel_generation() -> void:
	if adapter != null:
		adapter.cancel()


## Thermal guard (04 section 13): if throughput drops under half the baseline, pause idle thoughts for 2 minutes.
func record_speed(tokens: float, secs: float) -> void:
	if secs <= 0.05 or tokens <= 1.0:
		return
	var tps: float = tokens / secs
	_tps_avg = tps if _tps_avg <= 0.0 else lerpf(_tps_avg, tps, 0.3)
	if _tps_baseline <= 0.0:
		_tps_baseline = tps
	if _tps_avg < _tps_baseline * 0.5:
		_hot_until_ms = Time.get_ticks_msec() + 120000
		Log.w("model", "throughput dropped, pausing idle thoughts")


func _notification(what: int) -> void:
	if what == NOTIFICATION_OS_MEMORY_WARNING:
		Log.w("model", "low memory, unloading model")
		unload()



func _exit_tree() -> void:
	_cancel = true
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	if adapter != null:
		adapter.unload()
		adapter = null
