class_name TVChatOverlay
extends Control
## Talk to a villager or hired helper (03 section 4, doc 11):
## Keeps Chat (first-person conversation) distinct from Ask for help (delegation) and Manage jobs (Help Board).

signal closed_chat
signal trigger_scene(scene_id: String)
signal manage_jobs_requested

const CHIPS: Array = [["Water crops", "WATER_CROPS"], ["Harvest", "HARVEST_CROPS"], ["Plant seeds", "PLANT_SEEDS"],
	["Follow me", "FOLLOW_PLAYER"], ["Rest", "SLEEP"], ["Stop", "CANCEL"]]

var npc: TVNPC = null
var mode: String = "chat" # "chat" | "help"
var panel: PanelContainer
var portrait: TextureRect
var name_label: Label
var stats_label: Label
var reply_label: Label
var status_label: Label
var report_btn: Button
var chat_mode_btn: Button
var help_mode_btn: Button
var manage_jobs_btn: Button
var mode_bar: HBoxContainer
var line: LineEdit
var chips_box: HFlowContainer
var story_chips_box: HFlowContainer
var gift_box: HFlowContainer
var chat_scroll: ScrollContainer
var _last_reply: String = ""
var _close_timer: float = -1.0
var _panel_h: float = 420.0
var _dots_t: float = 0.0
var _thinking: bool = false
var _kb_last: float = 0.0
var _helper_id: String = ""
var _helper_req_id: int = -1
var _helper_last_text: String = ""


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
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(status_label)

	mode_bar = HBoxContainer.new()
	mode_bar.add_theme_constant_override("separation", 8)
	conversation.add_child(mode_bar)
	chat_mode_btn = TVUITheme.button("Chat", Vector2(110, 46))
	chat_mode_btn.pressed.connect(func() -> void: set_mode("chat"))
	mode_bar.add_child(chat_mode_btn)
	help_mode_btn = TVUITheme.button("Ask for help", Vector2(160, 46))
	help_mode_btn.pressed.connect(func() -> void: set_mode("help"))
	mode_bar.add_child(help_mode_btn)
	manage_jobs_btn = TVUITheme.button("Manage jobs", Vector2(160, 46))
	manage_jobs_btn.pressed.connect(_on_manage_jobs)
	mode_bar.add_child(manage_jobs_btn)

	chips_box = HFlowContainer.new()
	chips_box.add_theme_constant_override("h_separation", 10)
	chips_box.add_theme_constant_override("v_separation", 8)
	conversation.add_child(chips_box)
	for c in CHIPS:
		var b: Button = TVUITheme.button(str(c[0]), Vector2(0, 56))
		b.pressed.connect(_on_chip.bind(str(c[1])))
		chips_box.add_child(b)
	story_chips_box = HFlowContainer.new()
	story_chips_box.add_theme_constant_override("h_separation", 8)
	story_chips_box.add_theme_constant_override("v_separation", 6)
	conversation.add_child(story_chips_box)
	gift_box = HFlowContainer.new()
	gift_box.add_theme_constant_override("h_separation", 8)
	gift_box.add_theme_constant_override("v_separation", 6)
	gift_box.visible = false
	conversation.add_child(gift_box)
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
	LLMBridge.response_ready.connect(_on_helper_llm_response)
	LLMBridge.request_failed.connect(_on_helper_llm_failed)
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


func set_mode(new_mode: String) -> void:
	mode = "help" if (new_mode == "help" and _helper_id == "") else "chat"
	chat_mode_btn.text = "Chat *" if mode == "chat" else "Chat"
	help_mode_btn.text = "Ask for help *" if mode == "help" else "Ask for help"
	chips_box.visible = (mode == "help" and _helper_id == "")
	_refresh_status()


func open(p_npc: TVNPC) -> void:
	_helper_id = ""
	_helper_req_id = -1
	npc = p_npc
	npc.in_chat = true
	npc.face_player()
	if not npc.brain.replied.is_connected(_on_replied):
		npc.brain.replied.connect(_on_replied)
	portrait.texture = TVArt.portrait(str(npc.def.get("sheet", "")))
	name_label.text = npc.display_name()
	line.placeholder_text = "Chat with %s..." % npc.display_name()
	line.text = ""
	_close_timer = -1.0
	_thinking = false
	help_mode_btn.visible = true
	manage_jobs_btn.visible = true
	story_chips_box.visible = true
	WorldState.daily_chat(npc.id)
	_refresh_stats()
	_refresh_story_chips()
	gift_box.visible = false
	var nudge: String = QuestManager.nudge_for_npc(npc.id)
	_show_reply(nudge if nudge != "" else npc.brain.greeting())
	set_mode("chat")
	_present_panel(npc.id, "talk")


func open_helper(helper_id: String) -> void:
	var prof: Dictionary = GameData.helper_profile(helper_id)
	if prof.is_empty():
		return
	if npc != null:
		if npc.brain.replied.is_connected(_on_replied):
			npc.brain.replied.disconnect(_on_replied)
		npc.in_chat = false
		npc = null
	_helper_id = helper_id
	_helper_req_id = -1
	portrait.texture = TVArt.portrait(str(prof.get("sheet", "")))
	name_label.text = str(prof.get("name", helper_id.capitalize()))
	line.placeholder_text = "Chat with %s..." % name_label.text
	line.text = ""
	_close_timer = -1.0
	_thinking = false
	help_mode_btn.visible = false
	manage_jobs_btn.visible = true
	chips_box.visible = false
	story_chips_box.visible = false
	gift_box.visible = false
	_refresh_stats()
	var samples: Array = (prof.get("sample_lines", {}) as Dictionary).get("greeting", ["Ready when you are."])
	_show_reply(StoryManager.format_text(GameData.pick_no_repeat("helper_greet:" + helper_id, samples)))
	set_mode("chat")
	_present_panel(helper_id, "talk")


func _present_panel(speaker_id: String, action_name: String) -> void:
	visible = true
	_kb_last = 0.0
	chat_scroll.scroll_vertical = 0
	_layout(0.0)
	var target_y: float = panel.position.y
	panel.position.y = get_viewport_rect().size.y
	create_tween().tween_property(panel, "position:y", target_y, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	TimeManager.pause("chat")
	InputRouter.block("chat")
	EventBus.chat_opened.emit(speaker_id)
	EventBus.player_action.emit(action_name)


func close() -> void:
	if npc == null and _helper_id == "":
		visible = false
		return
	var id: String = _helper_id if _helper_id != "" else npc.id
	if _helper_req_id >= 0:
		_helper_req_id = -1
		LLMBridge.cancel_for(_helper_id)
	if npc != null:
		if npc.brain.replied.is_connected(_on_replied):
			npc.brain.replied.disconnect(_on_replied)
		npc.in_chat = false
		npc = null
	_helper_id = ""
	line.release_focus()
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()
	visible = false
	TimeManager.resume("chat")
	InputRouter.unblock("chat")
	EventBus.chat_closed.emit(id)
	closed_chat.emit()


func _active_speaker_name() -> String:
	if _helper_id != "":
		return str(GameData.helper_profile(_helper_id).get("name", _helper_id.capitalize()))
	if npc != null:
		return npc.display_name()
	return ""


func _refresh_stats() -> void:
	if _helper_id != "":
		var c: Dictionary = HelperManager.get_contract(_helper_id)
		if c.is_empty():
			stats_label.text = "   Available Helper"
			return
		var role_id: String = str(c.get("role", "fieldhand"))
		var role_nm: String = str((GameData.helpers_cfg.get("roles", {}) as Dictionary).get(role_id, {}).get("name", role_id.capitalize()))
		var st: Dictionary = c.get("state", {})
		stats_label.text = "   %s (%dg/day)  -  %s" % [role_nm, int(c.get("daily_wage", 10)), str(st.get("status_reason", "Ready"))]
		return
	if npc == null:
		return
	var st: Dictionary = WorldState.npc(npc.id)
	stats_label.text = "   %s  -  Friendship %d/10  -  Mood %d/10" % [str(npc.def.get("role", "")), int(st.get("affinity", 0)), int(st.get("mood", 5))]


func _refresh_status() -> void:
	var nm: String = _active_speaker_name()
	if nm == "":
		status_label.text = ""
		return
	var mode_note: String = ""
	if _helper_id != "":
		mode_note = "Chatting with helper. Use Manage jobs to change orders or pay."
	elif mode == "chat":
		mode_note = "Chat mode: conversation only (use Ask for help for chores)."
	else:
		mode_note = "Ask for help mode: tap a chip or ask for a farm chore."
	if not Settings.b("ai_enabled"):
		status_label.text = mode_note
	elif LLMBridge.backend() == LLMBridge.Backend.C:
		status_label.text = "%s  %s" % [GameData.line("common", "keeping_simple", {"name": nm}), mode_note]
	else:
		status_label.text = "AI brain on (on-device). %s" % mode_note


func _show_reply(text: String) -> void:
	_last_reply = text
	reply_label.add_theme_font_size_override("font_size", int(24 * Settings.text_scale()))
	reply_label.text = "\"" + text + "\""
	report_btn.disabled = text == "" or text == "..."


func _on_chip(action: String) -> void:
	if npc == null or _helper_id != "":
		return
	EventBus.player_action.emit("chip")
	npc.brain.handle_chip(action)


func _on_manage_jobs() -> void:
	close()
	manage_jobs_requested.emit()


func _send() -> void:
	var t: String = line.text.strip_edges()
	if t == "":
		return
	line.text = ""
	if _helper_id != "":
		_send_helper(t)
		return
	if npc == null:
		return
	var is_chat: bool = (mode == "chat")
	npc.brain.handle_text(t, is_chat)
	if is_chat:
		var tip: String = IntentValidator.suggest_order_from_text(t)
		if tip != "":
			status_label.text = tip


func _send_helper(t: String) -> void:
	_helper_last_text = t
	var rid: int = LLMBridge.request(_helper_id, LLMBridge.build_chat_prompt(_helper_id, t, true), LLMBridge.PRIORITY_HIGH, t)
	if rid < 0:
		var it: TVIntent = IntentValidator.reply_in_character(t, _helper_id, true)
		_show_reply(it.reply)
		var tip: String = IntentValidator.suggest_order_from_text(t)
		if tip != "":
			status_label.text = tip
		return
	_helper_req_id = rid
	_thinking = true
	_dots_t = 0.0


func _on_helper_llm_response(speaker_id: String, req_id: int, data: Dictionary) -> void:
	if _helper_id == "" or speaker_id != _helper_id or req_id != _helper_req_id:
		return
	_helper_req_id = -1
	_thinking = false
	var it: TVIntent = IntentValidator.sanitize(data, _helper_id, TVIntent.make("NONE", "chat"), true)
	_show_reply(it.reply)
	var tip: String = IntentValidator.suggest_order_from_text(_helper_last_text)
	if tip != "":
		status_label.text = tip


func _on_helper_llm_failed(speaker_id: String, req_id: int, _reason: String) -> void:
	if _helper_id == "" or speaker_id != _helper_id or req_id != _helper_req_id:
		return
	_helper_req_id = -1
	_thinking = false
	_show_reply(IntentValidator.reply_in_character(_helper_last_text, _helper_id, true).reply)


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
	var speaker_id: String = _helper_id if _helper_id != "" else (npc.id if npc != null else "")
	if speaker_id == "" or _last_reply == "":
		return
	SaveManager.append_report(speaker_id, _last_reply)
	EventBus.reply_reported.emit(speaker_id, _last_reply)
	EventBus.toast.emit(GameData.line("common", "report_thanks"))
	report_btn.disabled = true


func _refresh_story_chips() -> void:
	TVModalPanel.clear_box(story_chips_box)
	if npc == null:
		return
	var gift_btn: Button = TVUITheme.button("Give gift", Vector2(0, 46))
	gift_btn.pressed.connect(_toggle_gift_picker)
	story_chips_box.add_child(gift_btn)
	var news_btn: Button = TVUITheme.button("Any news?", Vector2(0, 46))
	news_btn.pressed.connect(_on_news_chip)
	story_chips_box.add_child(news_btn)
	if npc.id == "wren" and StoryManager.has_perk("plain_chip_wren"):
		var plain_btn: Button = TVUITheme.button("Say it plainly", Vector2(0, 46))
		plain_btn.pressed.connect(_on_plain_chip)
		story_chips_box.add_child(plain_btn)
	if npc.id == "tobi" and StoryManager.is_flag_set("tobi_h6_coda_pending") and StoryManager.is_flag_set("letter_5"):
		var coda_btn: Button = TVUITheme.button("Show Gran's Letter 5", Vector2(0, 46))
		coda_btn.pressed.connect(func() -> void:
			close()
			trigger_scene.emit("t_h6_coda"))
		story_chips_box.add_child(coda_btn)
	for qid in QuestManager.available_for_npc(npc.id):
		var qd: Dictionary = _quest_def(qid)
		var qb: Button = TVUITheme.button("Quest: " + str(qd.get("title", qid)), Vector2(0, 46))
		qb.pressed.connect(_on_offer_quest.bind(qid))
		story_chips_box.add_child(qb)
	var del: Dictionary = QuestManager.active_deliver_info(npc.id)
	if not del.is_empty():
		var item_nm: String = GameData.item_name(str(del["item"]))
		var db: Button = TVUITheme.button("Deliver %s (%d/%d)" % [item_nm, int(del["have"]), int(del["need"])], Vector2(0, 46))
		db.pressed.connect(_on_deliver_chip)
		story_chips_box.add_child(db)
	var tn: Dictionary = QuestManager.active_talk_node_for(npc.id)
	if not tn.is_empty():
		var label_t: String = "Tell me something true" if str(tn["node"]).begins_with("sq13_") else "Talk about quest"
		var tb: Button = TVUITheme.button(label_t, Vector2(0, 46))
		tb.pressed.connect(_on_talk_node_chip.bind(str(tn["node"])))
		story_chips_box.add_child(tb)


func _quest_def(qid: String) -> Dictionary:
	for q in GameData.quests:
		if str((q as Dictionary).get("id", "")) == qid:
			return q
	return {}


func _toggle_gift_picker() -> void:
	gift_box.visible = not gift_box.visible
	if not gift_box.visible:
		return
	TVModalPanel.clear_box(gift_box)
	var any: bool = false
	var keys: Array = WorldState.inventory.keys()
	keys.sort()
	for k in keys:
		var item: String = str(k)
		if item.begins_with("seed_") or item.begins_with("shard_") or item == "lost_letter_mari":
			continue
		any = true
		var b: Button = TVUITheme.button("%s (%d)" % [GameData.item_name(item), WorldState.count(item)], Vector2(0, 44))
		b.pressed.connect(_on_give_gift.bind(item))
		gift_box.add_child(b)
	if not any:
		gift_box.add_child(TVUITheme.label("Nothing giftable in backpack.", 17, TVUITheme.BROWN_SOFT))


func _on_give_gift(item_id: String) -> void:
	if npc == null:
		return
	gift_box.visible = false
	var res: Dictionary = WorldState.give_gift(npc.id, item_id)
	if not bool(res.get("ok", false)):
		var msg: String = "Already gave %s a gift today." % npc.display_name() if str(res.get("reason", "")) == "already_today" else "Three gifts is enough for one day."
		_show_reply(msg)
		return
	_show_reply(str(res["reply"]))
	_refresh_stats()
	EventBus.npc_emote.emit(npc.id, str(res.get("emote", "happy")))


func _on_news_chip() -> void:
	if npc == null:
		return
	for entry in GameData.hidden_places:
		var d: Dictionary = entry
		if str(d.get("rumor_source", "")) == npc.id:
			var nid: int = int(d.get("id", 0))
			if not StoryManager.has_nook(nid):
				if not StoryManager.rumors.has(nid):
					StoryManager.add_rumor(nid)
					_show_reply(str(d.get("rumor_text", "")))
				else:
					_show_reply(str(d.get("rumor_repeat", d.get("rumor_text", ""))))
				return
	_show_reply(npc.brain.greeting())


func _on_plain_chip() -> void:
	if not StoryManager.is_flag_set("riddle_1_done"):
		_show_reply("Walk to the bridge in Meadow Outskirts at dusk (17:00+).")
	elif not StoryManager.is_flag_set("riddle_2_done"):
		_show_reply("Visit the Three Stones in the Hushwood at dusk.")
	elif not StoryManager.is_flag_set("well_found"):
		_show_reply("Ask someone to follow you, then walk to the Lantern Well.")
	else:
		_show_reply("Light is company that stayed. Keep showing up for each other.")


func _on_offer_quest(qid: String) -> void:
	if qid == "MQ01":
		close()
		trigger_scene.emit("mq01_cart_start")
		return
	QuestManager.start_quest(qid)
	_show_reply(str(_quest_def(qid).get("start_line", "Thank you!")))
	_refresh_story_chips()


func _on_deliver_chip() -> void:
	if npc == null:
		return
	var res: Dictionary = QuestManager.try_deliver_to_npc(npc.id)
	if res.is_empty():
		return
	if not bool(res.get("ok", false)):
		_show_reply("Need %d more %s." % [int(res["need"]) - int(res["have"]), GameData.item_name(str(res["item"]))])
		return
	var sc: String = str(res.get("scene", ""))
	if sc != "":
		close()
		trigger_scene.emit(sc)
		return
	var qd: Dictionary = _quest_def(str(res["quest"]))
	_show_reply(str(qd.get("finish_line", "Thank you!")) if bool(res.get("done", false)) else "Thank you! One step closer.")
	_refresh_stats()
	_refresh_story_chips()


func _on_talk_node_chip(node_id: String) -> void:
	if npc == null:
		return
	var rep: String = QuestManager.run_talk_node(npc.id, node_id)
	_show_reply(rep)
	_refresh_story_chips()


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
