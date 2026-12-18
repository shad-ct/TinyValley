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
var _del_btn: Button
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
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	aiv.add_child(row)
	_dl_btn = TVUITheme.button("Download", Vector2(200, 56))
	_dl_btn.pressed.connect(_on_download)
	row.add_child(_dl_btn)
	_del_btn = TVUITheme.button("Delete", Vector2(160, 56))
	_del_btn.pressed.connect(_on_delete_model)
	row.add_child(_del_btn)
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


func refresh() -> void:
	if _ai_status == null:
		return
	for k in _checks.keys():
		(_checks[k] as CheckButton).set_pressed_no_signal(Settings.b(str(k)))
	_ai_status.text = ModelManager.status_text() + "\nVillager brain: " + LLMBridge.backend_name()
	var st: int = ModelManager.state
	_ai_bar.visible = st == ModelManager.State.DOWNLOADING or st == ModelManager.State.VERIFYING
	if ModelManager.total_bytes > 0:
		_ai_bar.value = float(ModelManager.done_bytes) / float(ModelManager.total_bytes)
	_dl_btn.visible = st != ModelManager.State.UNSUPPORTED and st != ModelManager.State.LOADED
	if st == ModelManager.State.DOWNLOADING:
		_dl_btn.text = "Cancel"
		_dl_btn.disabled = false
	elif st == ModelManager.State.READY:
		_dl_btn.text = "Load now"
		_dl_btn.disabled = not ModelManager.engine_available()
	elif st == ModelManager.State.FAILED:
		_dl_btn.text = "Retry"
		_dl_btn.disabled = false
	else:
		_dl_btn.text = "Download (%d MB)" % ModelManager.size_mb()
		_dl_btn.disabled = st == ModelManager.State.VERIFYING or st == ModelManager.State.LOADING
	if not ModelManager.engine_available() and st != ModelManager.State.READY:
		_dl_btn.text = "Needs the AI engine build"
		_dl_btn.disabled = true
	_del_btn.visible = st in [ModelManager.State.READY, ModelManager.State.LOADED, ModelManager.State.FAILED, ModelManager.State.DOWNLOADING]
	_delete_armed = false
	_delete_save_btn.text = "Delete save"


func _on_delete_model() -> void:
	ModelManager.delete_model()
	refresh()


func _on_replay_tutorial() -> void:
	Settings.set_value("tutorial_done", false)
	EventBus.toast.emit("Tutorial will replay.")


func _on_main_menu() -> void:
	close()
	main_menu_requested.emit()


func _on_download() -> void:
	if ModelManager.state == ModelManager.State.DOWNLOADING:
		ModelManager.cancel_download()
	else:
		Settings.set_value("model_declined", false)
		ModelManager.ensure_model()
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
