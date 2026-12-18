class_name TVCutscenePanel
extends TVModalPanel
## Deterministic Story SceneRunner UI (08 section 7, 09 section 12.2).
## Supports cards, name entry, speaker boxes, [Warm]/[Playful]/[Honest] choices, letters, and idempotent Skip.

signal letter_opened(letter_id: int)
signal scene_done(scene_id: String, skipped: bool)

var _scene_id: String = ""
var _steps: Array = []
var _idx: int = 0
var _companion_id: String = ""
var _portrait: TextureRect
var _speaker_lbl: Label
var _body_lbl: Label
var _name_row: HBoxContainer
var _name_edit: LineEdit
var _choices_box: VBoxContainer
var _next_btn: Button
var _skip_btn: Button
var _pending_reply: Dictionary = {}


func _init() -> void:
	title_text = "Story"
	panel_width = 820.0
	pause_reason = "scene"


func _build() -> void:
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	content.add_child(head)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(64, 96)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(_portrait)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	head.add_child(col)
	_speaker_lbl = TVUITheme.label("", 24, TVUITheme.BROWN_SOFT)
	col.add_child(_speaker_lbl)
	_body_lbl = TVUITheme.label("", 24)
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.custom_minimum_size = Vector2(0, 100)
	col.add_child(_body_lbl)

	_name_row = HBoxContainer.new()
	_name_row.add_theme_constant_override("separation", 10)
	_name_row.visible = false
	content.add_child(_name_row)
	_name_edit = LineEdit.new()
	_name_edit.max_length = 12
	_name_edit.placeholder_text = "Sprout"
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.custom_minimum_size = Vector2(0, 56)
	_name_row.add_child(_name_edit)
	var name_ok: Button = TVUITheme.button("Confirm", Vector2(140, 56))
	name_ok.pressed.connect(_on_name_confirm)
	_name_row.add_child(name_ok)

	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 8)
	_choices_box.visible = false
	content.add_child(_choices_box)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 12)
	content.add_child(footer)
	_skip_btn = TVUITheme.button("Skip", Vector2(140, 56))
	_skip_btn.pressed.connect(skip_scene)
	footer.add_child(_skip_btn)
	_next_btn = TVUITheme.button("Continue", Vector2(180, 56))
	_next_btn.pressed.connect(_advance)
	footer.add_child(_next_btn)


func play(scene_id: String, companion_id: String = "", resume_idx: int = 0) -> bool:
	var sc: Dictionary = GameData.scenes.get(scene_id, {})
	if sc.is_empty():
		return false
	_scene_id = scene_id
	_companion_id = companion_id
	_pending_reply = {}
	_steps = _expand_steps(sc.get("steps", []))
	_idx = clampi(resume_idx, 0, maxi(0, _steps.size()))
	var title_lbl: Label = content.get_child(0) as Label
	if title_lbl != null:
		title_lbl.text = str(sc.get("title", "Story"))
	if StoryManager.active_scene.get("id", "") != scene_id:
		StoryManager.active_scene = {"id": scene_id, "index": _idx, "chosen": {}, "branch": ""}
	_skip_btn.visible = bool(sc.get("skippable", true))
	open()
	EventBus.scene_started.emit(scene_id)
	_show_current()
	return true


func _expand_steps(raw_steps: Array) -> Array:
	var out: Array = []
	for s in raw_steps:
		var sd: Dictionary = s
		var t: String = str(sd.get("type", ""))
		if t == "branch_if_flag":
			var fl: String = str(sd.get("flag", ""))
			var branch: Array = sd.get("then", []) if StoryManager.is_flag_set(fl) else sd.get("else", [])
			out.append_array(_expand_steps(branch))
		elif t == "companion_line":
			var lines: Dictionary = sd.get("lines", {})
			var cid: String = _companion_id if lines.has(_companion_id) else "mira"
			if lines.has(cid):
				out.append(lines[cid])
		elif t == "letter":
			var lid: int = int(sd.get("id", 1))
			var ld: Dictionary = GameData.letters.get(str(lid), {})
			var pages: Array = ld.get("pages", [])
			for pi in pages.size():
				out.append({"type": "say", "speaker": "letter", "emote": "none", "title": str(ld.get("title", "Letter")), "text": str(pages[pi])})
		elif t == "epilogue_vignette":
			out.append_array(_build_epilogue_vignette())
		elif t == "completionist_beat":
			if _all_nooks_found():
				out.append({"type": "say", "speaker": "none", "emote": "heart", "text": "A second path glows in the glade. At its end: a small stone bench with two cups."})
				out.append({"type": "say", "speaker": "none", "emote": "heart", "text": "Two cups. One steaming. One waiting."})
				StoryManager.set_flag("ending_two_cups")
				StoryManager.grant_keepsake("two_cups")
		else:
			out.append(sd)
	return out


func _all_nooks_found() -> bool:
	for i in range(1, 13):
		if not StoryManager.has_nook(i):
			return false
	return true


func _build_epilogue_vignette() -> Array:
	var focus: String = StoryManager.epilogue_focus
	if focus == "":
		focus = "mira"
	match focus:
		"tobi":
			var arr: Array = [
				{"type": "say", "speaker": "tobi", "emote": "happy", "text": "I've hired Dill for deliveries. He's still late. It's charming."},
				{"type": "say", "speaker": "tobi", "emote": "none", "text": "Between you and me and the ledger... it's a good ledger now."},
			]
			if StoryManager.is_flag_set("tobi_h9"):
				arr.append({"type": "say", "speaker": "tobi", "emote": "heart", "text": "I wrote a poem about you. It's terrible. Want to hear it?"})
			return arr
		"wren":
			var arr2: Array = [
				{"type": "say", "speaker": "wren", "emote": "none", "text": "I wrote them all down. Mari, Mira, Tobi, you."},
				{"type": "say", "speaker": "wren", "emote": "happy", "text": "Each morning I read the names. And each morning, they are mine again."},
			]
			if StoryManager.is_flag_set("wren_h9"):
				arr2.append({"type": "say", "speaker": "wren", "emote": "heart", "text": "Ask me anything, plainly. I'll answer plainly. I have the time."})
			return arr2
		_:
			var arr3: Array = [
				{"type": "say", "speaker": "mira", "emote": "happy", "text": "I put my name on a sign. A real one. With letters."},
				{"type": "say", "speaker": "mira", "emote": "none", "text": "Rest chip works now. I tested it on myself."},
			]
			if StoryManager.is_flag_set("mira_h9"):
				arr3.append({"type": "say", "speaker": "mira", "emote": "heart", "text": "And the Crop Show ribbon's in the kettle. Where else would I put it?"})
			return arr3


func _show_current() -> void:
	if not _pending_reply.is_empty():
		var r: Dictionary = _pending_reply
		_pending_reply = {}
		_show_say(str(r.get("speaker", "none")), str(r.get("text", "")))
		return
	if _idx >= _steps.size():
		_finish(false)
		return
	StoryManager.active_scene["index"] = _idx
	var st: Dictionary = _steps[_idx]
	var t: String = str(st.get("type", "say"))
	_name_row.visible = false
	_choices_box.visible = false
	_next_btn.visible = true
	match t:
		"beat":
			_idx += 1
			_show_current()
		"card":
			_show_say("none", str(st.get("text", "")))
		"name_entry":
			_show_say("none", str(st.get("prompt", "What do they call you?")))
			_name_edit.text = ""
			_name_edit.placeholder_text = str(st.get("default", "Sprout"))
			_name_row.visible = true
			_next_btn.visible = false
		"choice":
			_show_choice(st)
		_:
			_show_say(str(st.get("speaker", "none")), str(st.get("text", "")), str(st.get("title", "")))


func _show_say(speaker: String, text: String, custom_title: String = "") -> void:
	_speaker_lbl.text = _speaker_name(speaker, custom_title)
	_body_lbl.text = StoryManager.format_text(text)
	var sheet: String = _speaker_sheet(speaker)
	if sheet != "":
		_portrait.texture = TVArt.portrait(sheet)
		_portrait.visible = true
	elif speaker == "letter":
		_portrait.texture = TVArt.tex("res://assets/verified/icon_letter.png")
		_portrait.visible = true
	else:
		_portrait.visible = false


func _speaker_name(speaker: String, custom_title: String = "") -> String:
	if custom_title != "":
		return custom_title
	if speaker == "none" or speaker == "":
		return "Marigold Acre"
	if speaker == "letter":
		return "Gran Mari's Letter"
	if GameData.villagers.has(speaker):
		return str(GameData.villager(speaker).get("name", speaker.capitalize()))
	if GameData.ambient.has(speaker):
		return str((GameData.ambient[speaker] as Dictionary).get("name", speaker.capitalize()))
	return speaker.capitalize()


func _speaker_sheet(speaker: String) -> String:
	if GameData.villagers.has(speaker):
		return str(GameData.villager(speaker).get("sheet", ""))
	if GameData.ambient.has(speaker):
		var ad: Dictionary = GameData.ambient[speaker]
		var s: String = str(ad.get("sheet", ""))
		if not ad.has("tile32") and not bool(ad.get("merchant_strip", false)):
			return s
	return ""


func _show_choice(st: Dictionary) -> void:
	clear_box(_choices_box)
	_choices_box.visible = true
	_next_btn.visible = false
	var opts: Array = st.get("options", [])
	for i in opts.size():
		var opt: Dictionary = opts[i]
		if opt.has("req_flag") and not StoryManager.is_flag_set(str(opt["req_flag"])):
			continue
		if opt.has("hide_if_flag") and StoryManager.is_flag_set(str(opt["hide_if_flag"])):
			continue
		var label_txt: String = "[%s] %s" % [str(opt.get("tag", "Warm")), str(opt.get("text", ""))]
		var b: Button = TVUITheme.button(label_txt, Vector2(0, 52))
		b.pressed.connect(_pick_choice.bind(opt))
		_choices_box.add_child(b)


func _pick_choice(opt: Dictionary) -> void:
	var chosen: Dictionary = StoryManager.active_scene.get("chosen", {})
	chosen[str(_idx)] = true
	StoryManager.active_scene["chosen"] = chosen
	if opt.has("tone"):
		StoryManager.record_tone(str(opt["tone"]))
	StoryManager.apply_effects(opt.get("effects", []), "")
	_choices_box.visible = false
	_next_btn.visible = true
	_idx += 1
	var rep: Variant = opt.get("reply", {})
	if rep is Dictionary and not (rep as Dictionary).is_empty():
		_pending_reply = rep as Dictionary
	_show_current()


func _on_name_confirm() -> void:
	StoryManager.set_player_name(_name_edit.text)
	_idx += 1
	_show_current()


func _advance() -> void:
	if not _pending_reply.is_empty():
		_show_current()
		return
	_idx += 1
	_show_current()


func skip_scene() -> void:
	if _scene_id == "":
		return
	_finish(true)


func _finish(skipped: bool) -> void:
	var sid: String = _scene_id
	_scene_id = ""
	close()
	StoryManager.finish_scene(sid, skipped)
	scene_done.emit(sid, skipped)

