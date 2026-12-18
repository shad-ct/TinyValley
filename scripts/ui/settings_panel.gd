class_name TVSettingsPanel
extends TVModalPanel
## Pause/Settings + AI Brain screen (03 section 9). Triple-tap the version label for the hidden debug log.

signal open_debug
signal open_credits
signal new_game_requested
signal main_menu_requested

var _ai_status: Label
var _ai_bar: ProgressBar
var _dl_btn: Button
var _load_btn: Button
var _del_btn: Button
var _opt_in_box: VBoxContainer
var _opt_in_label: Label
var _opt_in_pending: bool = false
var _delete_save_btn: Button
var _delete_armed: bool = false
var _taps: int = 0
var _tap_time: float = 0.0
var _checks: Dictionary = {}


func _init() -> void:
	title_text = "Settings"
	panel_width = 820.0


func _build() -> void:
	var box: VBoxContainer = scroll_box(470.0)
	box.add_child(TVUITheme.label("Sound", 24))
	_slider(box, "Music", "music")
	_slider(box, "Sound effects", "sfx")
	box.add_child(TVUITheme.label("Controls", 24))
	_check(box, "Fixed joystick (off = appears under your thumb)", "joystick_fixed")
	_check(box, "Left-handed layout", "left_handed")
	_check(box, "Vibration on taps", "haptics")
	_check(box, "Large text", "text_large")
	box.add_child(TVUITheme.label("AI villagers", 24))
	_check(box, "AI villagers on (off = simple replies, everything still works)", "ai_enabled")
	_check(box, "Battery saver for AI (no idle chatter)", "ai_battery_saver")
	_check(box, "Villagers think out loud (idle thoughts)", "ai_idle_thoughts")
	if OS.has_feature("editor"):
		_check(box, "Dev: use local Ollama (editor only)", "dev_ollama")
	var ai: PanelContainer = PanelContainer.new()
	ai.add_theme_stylebox_override("panel", TVUITheme.box(TVUITheme.CREAM_DARK, 12, TVUITheme.BROWN_SOFT, 2, 14))
	box.add_child(ai)
	var aiv: VBoxContainer = VBoxContainer.new()
	ai.add_child(aiv)
	aiv.add_child(TVUITheme.label("AI brain", 22))
	_ai_status = TVUITheme.label("", 18)
	_ai_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aiv.add_child(_ai_status)
	_ai_bar = ProgressBar.new()
	_ai_bar.custom_minimum_size = Vector2(0, 26)
	_ai_bar.max_value = 1.0
	aiv.add_child(_ai_bar)
	var row: HFlowContainer = HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	aiv.add_child(row)
	_dl_btn = TVUITheme.button("Download model", Vector2(240, 56))
	_dl_btn.pressed.connect(_on_download)
	row.add_child(_dl_btn)
	_load_btn = TVUITheme.button("Load / Enable", Vector2(200, 56))
	_load_btn.pressed.connect(_on_load_model)
	row.add_child(_load_btn)
	_del_btn = TVUITheme.button("Delete", Vector2(140, 56))
	_del_btn.pressed.connect(_on_delete_model)
	row.add_child(_del_btn)
	_opt_in_box = VBoxContainer.new()
	_opt_in_box.add_theme_constant_override("separation", 8)
	_opt_in_box.visible = false
	aiv.add_child(_opt_in_box)
	_opt_in_label = TVUITheme.label("", 17)
	_opt_in_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_opt_in_box.add_child(_opt_in_label)
	var opt_row: HBoxContainer = HBoxContainer.new()
	opt_row.add_theme_constant_override("separation", 10)
	_opt_in_box.add_child(opt_row)
	var opt_ok: Button = TVUITheme.button("Download anyway", Vector2(210, 48))
	opt_ok.pressed.connect(confirm_download_without_engine)
	opt_row.add_child(opt_ok)
	var opt_cancel: Button = TVUITheme.button("Cancel", Vector2(130, 48))
	opt_cancel.pressed.connect(cancel_download_opt_in)
	opt_row.add_child(opt_cancel)
	var note: Label = TVUITheme.label("Wi-Fi recommended. The download is about %d MB and is stored only on this phone. AI replies are generated on your device, may be imperfect, and can be reported with the Report button." % ModelManager.size_mb(), 16, TVUITheme.BROWN_SOFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aiv.add_child(note)
	box.add_child(TVUITheme.label("Game", 24))
	var g1: HBoxContainer = HBoxContainer.new()
	g1.add_theme_constant_override("separation", 10)
	box.add_child(g1)
	var rt: Button = TVUITheme.button("Replay tutorial", Vector2(220, 56))
	rt.pressed.connect(_on_replay_tutorial)
	g1.add_child(rt)
	var credits: Button = TVUITheme.button("Credits", Vector2(160, 56))
	credits.pressed.connect(func() -> void: open_credits.emit())
	g1.add_child(credits)
	var menu: Button = TVUITheme.button("Main menu", Vector2(180, 56))
	menu.pressed.connect(_on_main_menu)
	g1.add_child(menu)
	_delete_save_btn = TVUITheme.button("Delete save", Vector2(260, 56))
	_delete_save_btn.pressed.connect(_on_delete_save)
	box.add_child(_delete_save_btn)
	var ver: Label = TVUITheme.label("TinyValley v%s  -  Offline. No ads. Your chats stay on this phone." % str(ProjectSettings.get_setting("application/config/version", "1.0")), 16, TVUITheme.BROWN_SOFT)
	ver.mouse_filter = Control.MOUSE_FILTER_STOP
	ver.gui_input.connect(_on_version_input)
	box.add_child(ver)
	add_close_button()
	ModelManager.state_changed.connect(func(_s: int) -> void: refresh())
	ModelManager.progress_changed.connect(func(_a: int, _b: int) -> void: refresh())


func _slider(box: VBoxContainer, text: String, key: String) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var l: Label = TVUITheme.label(text, 20)
	l.custom_minimum_size = Vector2(220, 0)
	row.add_child(l)
	var s: HSlider = HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = Settings.f(key)
	s.custom_minimum_size = Vector2(360, 48)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(func(v: float) -> void: Settings.set_value(key, v))
	row.add_child(s)
	box.add_child(row)


func _check(box: VBoxContainer, text: String, key: String) -> void:
	var c: CheckButton = CheckButton.new()
	c.text = text
	c.button_pressed = Settings.b(key)
	c.focus_mode = Control.FOCUS_NONE
	c.custom_minimum_size = Vector2(0, 52)
	c.toggled.connect(func(on: bool) -> void: Settings.set_value(key, on))
	box.add_child(c)
	_checks[key] = c


func open() -> void:
	_opt_in_pending = false
	ModelManager.refresh_state()
	super.open()


func refresh() -> void:
	if _ai_status == null:
		return
	for k in _checks.keys():
		(_checks[k] as CheckButton).set_pressed_no_signal(Settings.b(str(k)))
	_ai_status.text = ModelManager.status_text() + "\nActive chat backend: " + LLMBridge.backend_name()
	var st: int = ModelManager.state
	var eng: bool = ModelManager.engine_available()
	_ai_bar.visible = st == ModelManager.State.DOWNLOADING or st == ModelManager.State.VERIFYING
	if ModelManager.total_bytes > 0:
		_ai_bar.value = float(ModelManager.done_bytes) / float(ModelManager.total_bytes)
	_dl_btn.visible = st in [ModelManager.State.ABSENT, ModelManager.State.DOWNLOADING, ModelManager.State.VERIFYING, ModelManager.State.FAILED]
	if st == ModelManager.State.DOWNLOADING:
		_dl_btn.text = "Cancel"
		_dl_btn.disabled = false
	elif st == ModelManager.State.VERIFYING:
		_dl_btn.text = "Verifying..."
		_dl_btn.disabled = true
	elif st == ModelManager.State.FAILED:
		_dl_btn.text = "Retry download (%d MB)" % ModelManager.size_mb()
		_dl_btn.disabled = false
	else:
		_dl_btn.text = "Download model (%d MB)" % ModelManager.size_mb()
		_dl_btn.disabled = st == ModelManager.State.UNSUPPORTED
	_load_btn.visible = st in [ModelManager.State.READY, ModelManager.State.LOADING, ModelManager.State.LOADED]
	if st == ModelManager.State.LOADED:
		_load_btn.text = "Unload model"
		_load_btn.disabled = false
	elif st == ModelManager.State.LOADING:
		_load_btn.text = "Loading..."
		_load_btn.disabled = true
	elif not eng:
		_load_btn.text = "Load / Enable (needs AI engine)"
		_load_btn.disabled = true
	else:
		_load_btn.text = "Load / Enable"
		_load_btn.disabled = false
	_opt_in_box.visible = _opt_in_pending and st in [ModelManager.State.ABSENT, ModelManager.State.FAILED]
	if _opt_in_box.visible:
		_opt_in_label.text = "This build has no native AI engine. Downloading prepares the ~%d MB model file on disk, and NPCs will still use simple replies until an AI-engine build is installed. Download anyway?" % ModelManager.size_mb()
	_del_btn.visible = st in [ModelManager.State.READY, ModelManager.State.LOADED, ModelManager.State.FAILED, ModelManager.State.DOWNLOADING]
	_delete_armed = false
	_delete_save_btn.text = "Delete save"


func _on_delete_model() -> void:
	_opt_in_pending = false
	ModelManager.delete_model()
	refresh()


func _on_load_model() -> void:
	if ModelManager.state == ModelManager.State.LOADED:
		ModelManager.unload()
	elif ModelManager.state == ModelManager.State.READY and ModelManager.engine_available():
		ModelManager.load_model()
	refresh()


func _on_replay_tutorial() -> void:
	Settings.set_value("tutorial_done", false)
	EventBus.toast.emit("Tutorial will replay.")


func _on_main_menu() -> void:
	close()
	main_menu_requested.emit()


func _on_download() -> void:
	if ModelManager.state == ModelManager.State.DOWNLOADING:
		_opt_in_pending = false
		ModelManager.cancel_download()
	elif not ModelManager.engine_available():
		_opt_in_pending = true
	else:
		Settings.set_value("model_declined", false)
		ModelManager.start_download()
	refresh()


func confirm_download_without_engine() -> void:
	_opt_in_pending = false
	Settings.set_value("model_declined", false)
	ModelManager.start_download()
	refresh()


func cancel_download_opt_in() -> void:
	_opt_in_pending = false
	refresh()


func _on_delete_save() -> void:
	if not _delete_armed:
		_delete_armed = true
		_delete_save_btn.text = "Tap again to delete for good"
		return
	_delete_armed = false
	SaveManager.delete_save()
	close()
	new_game_requested.emit()


func _on_version_input(event: InputEvent) -> void:
	var st: InputEventScreenTouch = event as InputEventScreenTouch
	if st == null or not st.pressed:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _tap_time > 0.6:
		_taps = 0
	_tap_time = now
	_taps += 1
	if _taps >= 3:
		_taps = 0
		open_debug.emit()


func _process(_delta: float) -> void:
	if visible and ModelManager.state == ModelManager.State.DOWNLOADING and Engine.get_process_frames() % 30 == 0:
		refresh()
