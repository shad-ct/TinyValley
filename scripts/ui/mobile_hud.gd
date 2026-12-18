class_name TVMobileHUD
extends Control
## Gameplay HUD (03 section 3): top bar, joystick, Action, Interact, hotbar, toasts.

signal menu_pressed
signal bag_pressed
signal goals_pressed
signal journal_pressed
signal story_hint_pressed
signal sit_toggled(active: bool)

const TOOL_NAMES: Array = ["Hoe", "Water", "Seeds", "Pick"]

var joystick: TVJoystick
var action_btn: TVTouchButton
var interact_btn: TVTouchButton
var interact_hint_panel: PanelContainer
var interact_hint_label: Label
var hotbar: HBoxContainer
var slots: Array[TVTouchButton] = []
var day_label: Label
var gold_label: Label
var forecast_label: Label
var toast_label: Label
var top_bar: HBoxContainer
var story_hint_panel: PanelContainer
var story_hint_btn: Button
var story_hide_btn: Button
var sit_btn: Button
var sit_active: bool = false
var selected_tool: int = 0
var _toasts: Array[String] = []
var _toast_time: float = 0.0
var _refresh_t: float = 0.0
var _toast_y: float = 84.0
var _interact_verb: String = ""
var _interact_kind: String = ""
var _interact_full: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick = TVJoystick.new()
	add_child(joystick)
	_build_top_bar()
	action_btn = TVTouchButton.new()
	action_btn.custom_minimum_size = Vector2(116, 116)
	action_btn.size = Vector2(116, 116)
	action_btn.font_size = 22
	add_child(action_btn)
	action_btn.pressed_down.connect(InputRouter.press_action)
	action_btn.released.connect(InputRouter.release_action)
	interact_btn = TVTouchButton.new()
	interact_btn.custom_minimum_size = Vector2(96, 96)
	interact_btn.size = Vector2(96, 96)
	interact_btn.base_color = TVUITheme.GREEN.lightened(0.25)
	interact_btn.font_size = 20
	add_child(interact_btn)
	interact_btn.pressed_down.connect(InputRouter.press_interact)
	interact_btn.visible = false
	interact_hint_panel = PanelContainer.new()
	interact_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interact_hint_panel.add_theme_stylebox_override("panel", TVUITheme.box(Color(0.99, 0.96, 0.86, 0.96), 12, TVUITheme.BROWN_SOFT, 2, 10))
	interact_hint_panel.visible = false
	add_child(interact_hint_panel)
	interact_hint_label = TVUITheme.label("", 18)
	interact_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interact_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interact_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	interact_hint_panel.add_child(interact_hint_label)
	hotbar = HBoxContainer.new()
	hotbar.add_theme_constant_override("separation", 8)
	hotbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hotbar)
	for i in 4:
		var s: TVTouchButton = TVTouchButton.new()
		s.round_shape = false
		s.custom_minimum_size = Vector2(72, 72)
		s.base_color = TVUITheme.CREAM
		s.font_size = 15
		hotbar.add_child(s)
		s.pressed_down.connect(InputRouter.select_hotbar.bind(i))
		slots.append(s)
	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tsb: StyleBoxFlat = TVUITheme.box(Color(0.2, 0.14, 0.09, 0.85), 22, Color(0, 0, 0, 0), 0, 16)
	toast_label.add_theme_stylebox_override("normal", tsb)
	toast_label.add_theme_color_override("font_color", TVUITheme.CREAM)
	toast_label.visible = false
	add_child(toast_label)
	EventBus.toast.connect(show_toast)
	EventBus.inventory_changed.connect(refresh_hotbar)
	EventBus.gold_changed.connect(func(_g: int) -> void: _refresh_top())
	EventBus.flag_changed.connect(func(_f: String, _v: bool) -> void: refresh_story_hint())
	EventBus.scene_finished.connect(func(_s: String, _sk: bool) -> void: refresh_story_hint())
	EventBus.quest_updated.connect(func(_q: String) -> void: refresh_story_hint())
	EventBus.planted.connect(func(_c: String) -> void: refresh_story_hint())
	EventBus.crop_changed.connect(func(_cell: Vector2i) -> void: refresh_story_hint())
	EventBus.tile_changed.connect(func(_cell: Vector2i) -> void: refresh_story_hint())
	EventBus.day_started.connect(func(_d: int) -> void: refresh_story_hint())
	EventBus.zone_changed.connect(func(_z: String) -> void:
		clear_interact()
		refresh_story_hint())
	EventBus.chat_opened.connect(func(_id: String) -> void: clear_interact())
	EventBus.settings_changed.connect(apply_layout)
	resized.connect(apply_layout)
	refresh_hotbar()
	refresh_story_hint()
	apply_layout()
	call_deferred("apply_layout")
	get_viewport().size_changed.connect(apply_layout)


func _build_top_bar() -> void:
	top_bar = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 14)
	add_child(top_bar)
	var menu: Button = TVUITheme.button("Menu", Vector2(96, 56))
	menu.pressed.connect(func() -> void:
		clear_interact()
		menu_pressed.emit())
	top_bar.add_child(menu)
	var info: PanelContainer = PanelContainer.new()
	info.add_theme_stylebox_override("panel", TVUITheme.box(Color(0.99, 0.95, 0.84, 0.9), 14, TVUITheme.BROWN_SOFT, 3, 12))
	top_bar.add_child(info)
	var ib: HBoxContainer = HBoxContainer.new()
	ib.add_theme_constant_override("separation", 18)
	info.add_child(ib)
	day_label = TVUITheme.label("Day 1", 22)
	ib.add_child(day_label)
	var coin: TextureRect = TextureRect.new()
	coin.texture = TVArt.tex("res://assets/icons/coin.png")
	coin.custom_minimum_size = Vector2(28, 28)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ib.add_child(coin)
	gold_label = TVUITheme.label("0", 22)
	ib.add_child(gold_label)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(spacer)
	var bag: Button = TVUITheme.button("Bag", Vector2(80, 56))
	bag.pressed.connect(func() -> void:
		clear_interact()
		bag_pressed.emit())
	top_bar.add_child(bag)
	var journal: Button = TVUITheme.button("Journal", Vector2(104, 56))
	journal.pressed.connect(func() -> void:
		clear_interact()
		journal_pressed.emit())
	top_bar.add_child(journal)
	var goals: Button = TVUITheme.button("Goals", Vector2(88, 56))
	goals.pressed.connect(func() -> void:
		clear_interact()
		goals_pressed.emit())
	top_bar.add_child(goals)
	forecast_label = TVUITheme.label("", 16, TVUITheme.BROWN_SOFT)
	forecast_label.visible = false
	ib.add_child(forecast_label)
	sit_btn = TVUITheme.button("Sit Still", Vector2(140, 52))
	sit_btn.visible = false
	sit_btn.pressed.connect(func() -> void:
		sit_active = not sit_active
		sit_btn.text = "Sitting..." if sit_active else "Sit Still"
		sit_toggled.emit(sit_active))
	add_child(sit_btn)
	story_hint_panel = PanelContainer.new()
	story_hint_panel.add_theme_stylebox_override("panel", TVUITheme.box(Color(0.99, 0.96, 0.86, 0.92), 12, TVUITheme.BROWN_SOFT, 2, 6))
	add_child(story_hint_panel)
	var sh_row: HBoxContainer = HBoxContainer.new()
	sh_row.add_theme_constant_override("separation", 6)
	story_hint_panel.add_child(sh_row)
	story_hint_btn = TVUITheme.button("Main Story · Loading...", Vector2(0, 34))
	story_hint_btn.flat = true
	story_hint_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	story_hint_btn.add_theme_font_size_override("font_size", 16)
	story_hint_btn.pressed.connect(func() -> void: story_hint_pressed.emit())
	sh_row.add_child(story_hint_btn)
	story_hide_btn = TVUITheme.button("×", Vector2(32, 32))
	story_hide_btn.add_theme_font_size_override("font_size", 16)
	story_hide_btn.pressed.connect(func() -> void:
		Settings.set_value("hud_story_hint", false)
		refresh_story_hint()
		EventBus.toast.emit("Story hint hidden — view anytime in Journal → Story."))
	sh_row.add_child(story_hide_btn)


func apply_layout() -> void:
	var vs: Vector2 = size
	if vs.x <= 0.0 or vs.y <= 0.0:
		return
	var ins: Dictionary = TVUITheme.safe_insets(vs)
	var ml: float = float(ins["left"]) + 24.0
	var mr: float = float(ins["right"]) + 24.0
	var mt: float = float(ins["top"]) + 12.0
	var mb: float = float(ins["bottom"]) + 16.0
	var left: bool = Settings.b("left_handed")
	top_bar.position = Vector2(ml, mt)
	top_bar.size = Vector2(vs.x - ml - mr, 56)
	_toast_y = mt + 70.0
	joystick.fixed = Settings.b("joystick_fixed")
	joystick.mirrored = left
	joystick.size = Vector2(vs.x * 0.38, vs.y * 0.7)
	joystick.position = Vector2(vs.x - joystick.size.x, vs.y * 0.3) if left else Vector2(0, vs.y * 0.3)
	joystick.edge_margin = (mr if left else ml) + 24.0
	joystick.bottom_margin = mb + 24.0
	joystick.reset_center()
	var ax: float = ml + 8.0 if left else vs.x - mr - 8.0 - action_btn.size.x
	action_btn.position = Vector2(ax, vs.y - mb - action_btn.size.y)
	var ix: float = ax + action_btn.size.x + 10.0 if left else ax - interact_btn.size.x - 10.0
	interact_btn.position = Vector2(ix, action_btn.position.y - interact_btn.size.y * 0.75)
	var hb_w: float = 4.0 * 72.0 + 3.0 * 8.0
	hotbar.position = Vector2((vs.x - hb_w) / 2.0, vs.y - mb - 72.0)
	hotbar.size = Vector2(hb_w, 72)
	if sit_btn != null:
		sit_btn.position = Vector2((vs.x - sit_btn.size.x) / 2.0, hotbar.position.y - 62.0)
	_layout_story_hint()
	_layout_interact_hint()
	_layout_toast()


func _layout_story_hint() -> void:
	if story_hint_panel == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var vs: Vector2 = size
	var ins: Dictionary = TVUITheme.safe_insets(vs)
	var ml: float = float(ins["left"]) + 24.0
	var mr: float = float(ins["right"]) + 24.0
	var max_w: float = clampf(vs.x * 0.44, 240.0, 460.0)
	max_w = minf(max_w, maxf(180.0, vs.x - ml - mr))
	var fs: int = int(15 * Settings.text_scale())
	story_hint_btn.add_theme_font_size_override("font_size", fs)
	story_hint_btn.custom_minimum_size = Vector2(0, 30)
	story_hint_panel.custom_minimum_size = Vector2(0, 0)
	story_hint_panel.reset_size()
	if story_hint_panel.size.x > max_w:
		story_hint_btn.custom_minimum_size = Vector2(max_w - 52.0, 30)
		story_hint_btn.clip_text = true
		story_hint_panel.size = Vector2(max_w, story_hint_panel.size.y)
	else:
		story_hint_btn.clip_text = false
	story_hint_panel.position = Vector2(ml, top_bar.position.y + top_bar.size.y + 6.0)
	story_hint_panel.visible = Settings.b("hud_story_hint")


func refresh_story_hint() -> void:
	if story_hint_btn == null:
		return
	var obj: Dictionary = StoryManager.current_objective()
	var prefix: String = "Optional · " if str(obj.get("id", "")) == "post_game" else "Main Story · "
	story_hint_btn.text = prefix + str(obj.get("hud_text", ""))
	_layout_story_hint()


func _layout_interact_hint() -> void:
	if interact_hint_panel == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var vs: Vector2 = size
	var ins: Dictionary = TVUITheme.safe_insets(vs)
	var ml: float = float(ins["left"]) + 16.0
	var mr: float = float(ins["right"]) + 16.0
	var min_y: float = top_bar.position.y + top_bar.size.y + 8.0
	var max_w: float = clampf(vs.x * 0.32, 180.0, 300.0)
	max_w = minf(max_w, maxf(120.0, vs.x - ml - mr))
	interact_hint_label.add_theme_font_size_override("font_size", int(18 * Settings.text_scale()))
	var font: Font = interact_hint_label.get_theme_default_font()
	var fs: int = int(18 * Settings.text_scale())
	var raw_w: float = font.get_string_size(_interact_full, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 6.0 if font != null else max_w
	interact_hint_label.custom_minimum_size = Vector2(minf(raw_w, max_w - 20.0), 0.0)
	interact_hint_panel.reset_size()
	var ps: Vector2 = interact_hint_panel.size
	var cx: float = interact_btn.position.x + interact_btn.size.x * 0.5
	var px: float = clampf(cx - ps.x * 0.5, ml, vs.x - mr - ps.x)
	var py: float = maxf(min_y, interact_btn.position.y - ps.y - 8.0)
	interact_hint_panel.position = Vector2(px, py)


func _layout_toast() -> void:
	toast_label.reset_size()
	toast_label.position = Vector2((size.x - toast_label.size.x) / 2.0, _toast_y)


func set_tool(i: int) -> void:
	selected_tool = i
	for k in slots.size():
		slots[k].selected = k == i
		slots[k].queue_redraw()
	_refresh_action_label()


func _refresh_action_label() -> void:
	action_btn.set_props(TOOL_NAMES[selected_tool], slots[selected_tool].icon)


func refresh_hotbar() -> void:
	var seed_cd: Dictionary = GameData.crop(WorldState.selected_seed)
	var seed_item: String = str(seed_cd.get("seed_item", "seed_wheat"))
	var icons: Array[Texture2D] = [
		TVArt.tex("res://assets/icons/hoe.png"), TVArt.tex("res://assets/icons/watering_can.png"),
		GameData.item_icon(seed_item), TVArt.tex("res://assets/icons/basket.png"),
	]
	for i in slots.size():
		slots[i].icon = icons[i]
		slots[i].text = TOOL_NAMES[i]
		slots[i].corner_text = str(WorldState.count(seed_item)) if i == 2 else ""
		slots[i].selected = i == selected_tool
		slots[i].queue_redraw()
	_refresh_action_label()
	_refresh_top()


func pulse_slot(i: int) -> void:
	for k in slots.size():
		slots[k].pulse = k == i
		slots[k].queue_redraw()


func clear_interact() -> void:
	set_interact("", "", "")


## Updates the circular interact button with one short verb, showing a separate destination
## hint pill ONLY for navigation targets (`door` / `portal`) that carry a non-empty destination (QA-03).
func set_interact(verb_text: String, kind: String = "", destination: String = "") -> void:
	var verb: String = verb_text.strip_edges()
	var dest: String = destination.strip_edges()
	var k: String = kind.strip_edges()
	if verb == "":
		interact_btn.visible = false
		interact_hint_panel.visible = false
		interact_hint_label.text = ""
		_interact_verb = ""
		_interact_kind = ""
		_interact_full = ""
		return
	interact_btn.visible = true
	if _interact_verb != verb:
		_interact_verb = verb
		interact_btn.set_props(verb)
	_interact_kind = k
	var show_dest: bool = k in ["door", "portal"] and dest != ""
	interact_hint_panel.visible = show_dest
	if show_dest:
		if _interact_full != dest:
			_interact_full = dest
			interact_hint_label.text = dest
		_layout_interact_hint()
	else:
		_interact_full = ""
		interact_hint_label.text = ""


func show_toast(msg: String) -> void:
	if _toasts.size() < 4:
		_toasts.append(msg)


func _process(delta: float) -> void:
	_refresh_t -= delta
	if _refresh_t <= 0.0:
		_refresh_t = 0.25
		_refresh_top()
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			toast_label.visible = false
	elif not _toasts.is_empty():
		toast_label.text = _toasts.pop_front()
		toast_label.add_theme_font_size_override("font_size", int(22 * Settings.text_scale()))
		toast_label.visible = true
		_layout_toast()
		_toast_time = 1.6


func _refresh_top() -> void:
	if day_label == null:
		return
	var w: String = "Rain" if WorldState.weather == "rainy" else "Sunny"
	day_label.text = "Day %d  %s  %s" % [WorldState.day, w, TimeManager.clock_string()]
	gold_label.text = "%d g" % WorldState.gold
	refresh_story_hint()
	if forecast_label != null:
		forecast_label.visible = StoryManager.has_perk("forecast")
		if forecast_label.visible:
			forecast_label.text = "Next: %s" % ("Likely rain" if StoryManager.tomorrow_weather == "rainy" else "Likely sun")
