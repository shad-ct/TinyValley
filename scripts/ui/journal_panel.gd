class_name TVJournalPanel
extends TVModalPanel
## 5-tab Journal UI (08 section 11, 10 section 7): Story, Quests, Letters, Nooks, Cast + Keepsakes.

var _tabs: HBoxContainer
var _body: VBoxContainer
var _tab: String = "story"
var _selected_letter: int = 0


func _init() -> void:
	title_text = "Journal"
	panel_width = 880.0


func _build() -> void:
	_tabs = HBoxContainer.new()
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	_tabs.add_theme_constant_override("separation", 8)
	content.add_child(_tabs)
	for t in [["story", "Story"], ["quests", "Quests"], ["letters", "Letters"], ["nooks", "Nooks"], ["cast", "Cast"]]:
		var b: Button = TVUITheme.button(str(t[1]), Vector2(130, 48))
		b.pressed.connect(_select_tab.bind(str(t[0])))
		_tabs.add_child(b)
	_body = scroll_box(390.0)
	add_close_button()


func _select_tab(tab_id: String) -> void:
	_tab = tab_id
	_selected_letter = 0
	refresh()


func refresh() -> void:
	if _body == null:
		return
	clear_box(_body)
	match _tab:
		"story":
			_render_story()
		"quests":
			_render_quests()
		"letters":
			_render_letters()
		"nooks":
			_render_nooks()
		"cast":
			_render_cast()


func _add_line(txt: String, size: int = 19, col: Color = TVUITheme.BROWN) -> void:
	var l: Label = TVUITheme.label(txt, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(l)


func _render_story() -> void:
	var obj: Dictionary = StoryManager.current_objective()
	_add_line("Heir: %s   |   Day %d   |   %s" % [StoryManager.player_name, WorldState.day, StoryManager.tone_summary()], 18, TVUITheme.BROWN_SOFT)
	var is_post: bool = str(obj.get("id", "")) == "post_game"
	_add_line(("Optional Free Play" if is_post else "Main Story") + " — " + str(obj.get("stage", "Story")), 24)
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", TVUITheme.box(TVUITheme.CREAM_DARK, 12, TVUITheme.BROWN_SOFT, 2, 12))
	_body.add_child(card)
	var cv: VBoxContainer = VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	card.add_child(cv)
	for sec in [
		["What happened", str(obj.get("what_happened", ""))],
		["What to do now", str(obj.get("what_now", ""))],
		["Who / where", str(obj.get("who_where", ""))],
	]:
		var sl: Label = TVUITheme.label("%s: %s" % [str(sec[0]), str(sec[1])], 18)
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(sl)
	var cond: String = str(obj.get("condition", ""))
	if cond != "":
		var cl: Label = TVUITheme.label("Timing / gate: " + cond, 17, TVUITheme.HONEY.darkened(0.45))
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(cl)
	var hud_shown: bool = Settings.b("hud_story_hint")
	var tog: Button = TVUITheme.button("Hide HUD Story Hint" if hud_shown else "Show HUD Story Hint", Vector2(240, 44))
	tog.pressed.connect(func() -> void:
		Settings.set_value("hud_story_hint", not Settings.b("hud_story_hint"))
		refresh())
	cv.add_child(tog)
	_add_line("Side Quests live under the Quests tab; optional Goals live under the HUD Goals button.", 16, TVUITheme.BROWN_SOFT)
	var shards: Array[String] = []
	if StoryManager.is_flag_set("shard_hearth"):
		shards.append("Hearth")
	if StoryManager.is_flag_set("shard_ledger"):
		shards.append("Ledger")
	if StoryManager.is_flag_set("shard_riddle"):
		shards.append("Riddle")
	_add_line("Wayfinder Shards (%d/3): %s" % [shards.size(), ", ".join(PackedStringArray(shards)) if not shards.is_empty() else "None yet"], 19, TVUITheme.GREEN.darkened(0.25))
	_add_line("Story Log", 20)
	if StoryManager.journal_story.is_empty():
		_add_line("Open the seed tin inside Gran's House to begin.", 18, TVUITheme.BROWN_SOFT)
	for entry in StoryManager.journal_story:
		_add_line("• " + str(entry), 18)


func _render_quests() -> void:
	var act: Array[String] = QuestManager.active_ids()
	_add_line("Active Quests (%d)" % act.size(), 22)
	if act.is_empty():
		_add_line("Talk to villagers and neighbors to find small jobs.", 18, TVUITheme.BROWN_SOFT)
	for qid in act:
		var qd: Dictionary = _quest_def(qid)
		_add_line("%s — %s" % [qid, str(qd.get("title", ""))], 20)
		_add_line("  " + QuestManager.current_journal_text(qid), 18, TVUITheme.BROWN_SOFT)
	var done: Array[String] = QuestManager.done_ids()
	_add_line("Completed Quests (%d / %d)" % [done.size(), GameData.quests.size()], 22)
	for qid2 in done:
		var qd2: Dictionary = _quest_def(qid2)
		_add_line("✓ %s — %s" % [qid2, str(qd2.get("title", ""))], 18, TVUITheme.GREEN.darkened(0.3))


func _quest_def(qid: String) -> Dictionary:
	for q in GameData.quests:
		if str((q as Dictionary).get("id", "")) == qid:
			return q
	return {}


func _render_letters() -> void:
	_add_line("Gran Mari's Letters (%d / 8)" % StoryManager.letters.size(), 22)
	if _selected_letter > 0:
		var ld: Dictionary = GameData.letters.get(str(_selected_letter), {})
		_add_line(str(ld.get("title", "")), 22)
		for pg in ld.get("pages", []):
			_add_line(str(pg), 19)
		var back: Button = TVUITheme.button("Back to letter list", Vector2(240, 48))
		back.pressed.connect(func() -> void:
			_selected_letter = 0
			refresh())
		_body.add_child(back)
		return
	for i in range(1, 9):
		var ld2: Dictionary = GameData.letters.get(str(i), {})
		if StoryManager.letters.has(i):
			var b: Button = TVUITheme.button("Read: " + str(ld2.get("title", "Letter %d" % i)), Vector2(0, 48))
			b.pressed.connect(func() -> void:
				_selected_letter = i
				refresh())
			_body.add_child(b)
		else:
			_add_line("Locked — Letter %d (%s)" % [i, str(ld2.get("zone", "?"))], 18, TVUITheme.BROWN_SOFT)


func _render_nooks() -> void:
	_add_line("Hidden Places (%d / 12)" % StoryManager.nooks.size(), 22)
	for entry in GameData.hidden_places:
		var nd: Dictionary = entry
		var nid: int = int(nd.get("id", 0))
		if StoryManager.has_nook(nid):
			_add_line("#%02d %s (%s)" % [nid, str(nd.get("name", "")), str(nd.get("zone", ""))], 20)
			_add_line("  " + str(nd.get("caption", "")), 18, TVUITheme.BROWN_SOFT)
		elif StoryManager.rumors.has(nid):
			_add_line("#%02d Rumor (%s): %s" % [nid, str(nd.get("zone", "")), str(nd.get("rumor_text", ""))], 18, TVUITheme.HONEY.darkened(0.35))
		else:
			_add_line("#%02d ??? (Ask neighbors for news)" % nid, 18, TVUITheme.BROWN_SOFT)


func _render_cast() -> void:
	_add_line("Neighbors & Hearts", 22)
	for id in GameData.villager_ids():
		var vd: Dictionary = GameData.villager(id)
		var st: Dictionary = WorldState.npc(id)
		var aff: int = int(st.get("affinity", 0))
		var tier: String = WorldState.affinity_tier(aff).capitalize()
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var pic: TextureRect = TextureRect.new()
		pic.texture = TVArt.portrait(str(vd.get("sheet", "")))
		pic.custom_minimum_size = Vector2(48, 72)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(pic)
		var info: Label = TVUITheme.label("%s (%s) — Hearts %d/10 [%s], Mood %d/10\nLikes: %s" % [
			str(vd.get("name", id)), str(vd.get("role", "")), aff, tier, int(st.get("mood", 5)),
			", ".join(PackedStringArray(vd.get("likes", [])))], 18)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		_body.add_child(row)
	_add_line("Keepsake Shelf (%d / 15+)" % StoryManager.keepsakes.size(), 22)
	if StoryManager.keepsakes.is_empty():
		_add_line("No keepsakes collected yet.", 18, TVUITheme.BROWN_SOFT)
	else:
		for kid in StoryManager.keepsakes:
			var kd: Dictionary = GameData.keepsakes.get(kid, {})
			_add_line("★ %s — %s" % [str(kd.get("name", kid)), str(kd.get("tooltip", ""))], 18)
	_add_line("Cozy Log: Letters %d/8 | Nooks %d/12 | Quests %d/20 | Perks %d/8" % [
		StoryManager.letters.size(), StoryManager.nooks.size(), QuestManager.done_ids().size(), StoryManager.perks.size()], 18, TVUITheme.BROWN_SOFT)

