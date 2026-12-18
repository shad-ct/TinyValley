class_name TVChatOverlay
extends Control
## Talk to a villager (03 section 4): chips act instantly, free text goes through validator -> (optional) LLM.

signal closed_chat

const CHIPS: Array = [["Water crops", "WATER_CROPS"], ["Harvest", "HARVEST_CROPS"], ["Plant seeds", "PLANT_SEEDS"],
	["Follow me", "FOLLOW_PLAYER"], ["Rest", "SLEEP"], ["Stop", "CANCEL"]]

var npc: TVNPC = null
var panel: PanelContainer
var portrait: TextureRect
var name_label: Label
var stats_label: Label
var reply_label: Label
var status_label: Label
var report_btn: Button
var line: LineEdit
var chips_box: HFlowContainer
var chat_scroll: ScrollContainer
var _last_reply: String = ""
var _close_timer: float = -1.0
var _panel_h: float = 400.0
var _dots_t: float = 0.0
var _thinking: bool = false
var _kb_last: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = PanelContainer.new()
	add_child(panel)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	chat_scroll = ScrollContainer.new()
	chat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(chat_scroll)
	var conversation: VBoxContainer = VBoxContainer.new()
	conversation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conversation.add_theme_constant_override("separation", 10)
	chat_scroll.add_child(conversation)
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	conversation.add_child(head)
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(64, 96)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(portrait)
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(info)
	var nrow: HBoxContainer = HBoxContainer.new()
	info.add_child(nrow)
	name_label = TVUITheme.label("", 28)
	nrow.add_child(name_label)
	stats_label = TVUITheme.label("", 18, TVUITheme.BROWN_SOFT)
	stats_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(stats_label)
	report_btn = TVUITheme.button("Report", Vector2(100, 48))
	report_btn.tooltip_text = "Report this reply"
	report_btn.pressed.connect(_report)
	nrow.add_child(report_btn)
	var close_btn: Button = TVUITheme.button("X", Vector2(56, 48))
	close_btn.pressed.connect(close)
	nrow.add_child(close_btn)
	reply_label = TVUITheme.label("", 24)
	reply_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reply_label.custom_minimum_size = Vector2(0, 64)
	info.add_child(reply_label)
	status_label = TVUITheme.label("", 16, TVUITheme.BROWN_SOFT)
	info.add_child(status_label)
	chips_box = HFlowContainer.new()
	chips_box.add_theme_constant_override("h_separation", 10)
	chips_box.add_theme_constant_override("v_separation", 8)
	conversation.add_child(chips_box)
	for c in CHIPS:
		var b: Button = TVUITheme.button(str(c[0]), Vector2(0, 56))
		b.pressed.connect(_on_chip.bind(str(c[1])))
		chips_box.add_child(b)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)
	line = LineEdit.new()
	line.max_length = 60
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.custom_minimum_size = Vector2(0, 56)
	line.text_submitted.connect(func(_t: String) -> void: _send())
	row.add_child(line)
	var send: Button = TVUITheme.button("Send", Vector2(110, 56))
	send.pressed.connect(_send)
	row.add_child(send)
	EventBus.npc_thinking.connect(_on_thinking)
	_layout(0.0)
	resized.connect(_on_resized)


func _on_resized() -> void:
	if visible:
		_layout(_kb_last)


func _layout(kb_px: float) -> void:
	var vs: Vector2 = get_viewport_rect().size
	var ins: Dictionary = TVUITheme.safe_insets(vs)
	var m: float = 36.0
	var ml: float = m + float(ins["left"])
	var mr: float = m + float(ins["right"])
	var top: float = 8.0 + float(ins["top"])
	var min_h: float = panel.get_combined_minimum_size().y
	var bottom: float = maxf(top + min_h, vs.y - m * 0.5 - float(ins["bottom"]) - kb_px)
	var h: float = clampf(_panel_h, min_h, bottom - top)
	panel.size = Vector2(maxf(vs.x - ml - mr, 1.0), h)
	panel.position = Vector2(ml, bottom - h)


func open(p_npc: TVNPC) -> void:
	npc = p_npc
	npc.in_chat = true
	npc.face_player()
	if not npc.brain.replied.is_connected(_on_replied):
		npc.brain.replied.connect(_on_replied)
	portrait.texture = TVArt.portrait(str(npc.def.get("sheet", "")))
	name_label.text = npc.display_name()
	line.placeholder_text = "Type to %s..." % npc.display_name()
	line.text = ""
	_close_timer = -1.0
	_thinking = false
	WorldState.daily_chat(npc.id)
	_refresh_stats()
	_show_reply(npc.brain.greeting())
	_refresh_status()
	visible = true
	_kb_last = 0.0
	chat_scroll.scroll_vertical = 0
	_layout(0.0)
	var target_y: float = panel.position.y
	panel.position.y = get_viewport_rect().size.y
	create_tween().tween_property(panel, "position:y", target_y, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	TimeManager.pause("chat")
	InputRouter.block("chat")
	EventBus.chat_opened.emit(npc.id)
	EventBus.player_action.emit("talk")


func close() -> void:
	if npc == null:
		visible = false
		return
	var id: String = npc.id
	if npc.brain.replied.is_connected(_on_replied):
		npc.brain.replied.disconnect(_on_replied)
	npc.in_chat = false
	npc = null
	line.release_focus()
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()
	visible = false
	TimeManager.resume("chat")
	InputRouter.unblock("chat")
	EventBus.chat_closed.emit(id)
	closed_chat.emit()


func _refresh_stats() -> void:
	if npc == null:
		return
	var st: Dictionary = WorldState.npc(npc.id)
	stats_label.text = "   %s  -  Friendship %d/10  -  Mood %d/10" % [str(npc.def.get("role", "")), int(st.get("affinity", 0)), int(st.get("mood", 5))]


func _refresh_status() -> void:
	if not Settings.b("ai_enabled"):
		status_label.text = ""
	elif LLMBridge.backend() == LLMBridge.Backend.C:
		status_label.text = GameData.line("common", "keeping_simple", {"name": npc.display_name()})
	else:
		status_label.text = "AI brain on. Replies are made on this phone and may be imperfect."


func _show_reply(text: String) -> void:
	_last_reply = text
	reply_label.add_theme_font_size_override("font_size", int(24 * Settings.text_scale()))
	reply_label.text = "\"" + text + "\""
	report_btn.disabled = text == "" or text == "..."


func _on_chip(action: String) -> void:
	if npc == null:
		return
	EventBus.player_action.emit("chip")
	npc.brain.handle_chip(action)


func _send() -> void:
	if npc == null:
		return
	var t: String = line.text.strip_edges()
	if t == "":
		return
	line.text = ""
	npc.brain.handle_text(t)


func _on_replied(it: TVIntent) -> void:
	_thinking = false
	_show_reply(it.reply)
	_refresh_stats()
	_refresh_status()
	if it.action != "NONE":
		_close_timer = 0.8 if it.source == "chip" else 1.5


func _on_thinking(id: String, on: bool) -> void:
	if npc != null and id == npc.id:
		_thinking = on
		_dots_t = 0.0


func _report() -> void:
	if npc == null or _last_reply == "":
		return
	SaveManager.append_report(npc.id, _last_reply)
	EventBus.reply_reported.emit(npc.id, _last_reply)
	EventBus.toast.emit(GameData.line("common", "report_thanks"))
	report_btn.disabled = true


func _process(delta: float) -> void:
	if not visible:
		return
	if _thinking:
		_dots_t += delta
		reply_label.text = "\"" + ".".repeat(1 + int(_dots_t * 3.0) % 3) + "\""
	var kb: int = 0
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		kb = DisplayServer.virtual_keyboard_get_height()
	var kb_px: float = 0.0
	if kb > 0:
		var win_h: float = float(DisplayServer.window_get_size().y)
		kb_px = float(kb) * get_viewport_rect().size.y / maxf(win_h, 1.0)
	elif line.has_focus() and OS.has_feature("mobile"):
		kb_px = get_viewport_rect().size.y * 0.42
	if absf(kb_px - _kb_last) > 1.0:
		_kb_last = kb_px
		_layout(kb_px)
	if _close_timer > 0.0:
		_close_timer -= delta
		if _close_timer <= 0.0 and not line.has_focus() and line.text == "":
			close()
