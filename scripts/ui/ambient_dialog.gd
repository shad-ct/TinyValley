class_name TVAmbientDialog
extends TVModalPanel
## Template-only Talk dialog for ambient villagers and travelers (08 section 6, 10 section 5).

signal open_goods_shop(shop_id: String)

var _npc: TVAmbientNPC = null
var _portrait: TextureRect
var _name_lbl: Label
var _body_lbl: Label
var _actions_box: HFlowContainer


func _init() -> void:
	title_text = "Neighbor"
	panel_width = 760.0
	pause_reason = "ambient_chat"


func _build() -> void:
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	content.add_child(head)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(64, 80)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(_portrait)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	head.add_child(vb)
	_name_lbl = TVUITheme.label("", 22, TVUITheme.BROWN_SOFT)
	vb.add_child(_name_lbl)
	_body_lbl = TVUITheme.label("", 22)
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.custom_minimum_size = Vector2(0, 88)
	vb.add_child(_body_lbl)

	_actions_box = HFlowContainer.new()
	_actions_box.add_theme_constant_override("h_separation", 10)
	_actions_box.add_theme_constant_override("v_separation", 8)
	content.add_child(_actions_box)
	add_close_button("Goodbye")


func open_npc(npc: TVAmbientNPC) -> void:
	_npc = npc
	var tl: Label = content.get_child(0) as Label
	if tl != null:
		tl.text = npc.display_name()
	_name_lbl.text = npc.role_name()
	if npc.def.has("tile32"):
		var c: Array = npc.def["tile32"]
		_portrait.texture = TVArt.region(str(npc.def.get("sheet", "")), Rect2(int(c[0]) * 32, int(c[1]) * 32, 32, 32))
	elif bool(npc.def.get("merchant_strip", false)):
		_portrait.texture = TVArt.region(str(npc.def.get("sheet", "")), Rect2(0, 0, 44, 50))
	else:
		_portrait.texture = TVArt.portrait(str(npc.def.get("sheet", "")))
	var nudge: String = QuestManager.nudge_for_npc(npc.id)
	_body_lbl.text = "\"" + (nudge if nudge != "" else npc.pick_greeting()) + "\""
	_rebuild_buttons()
	open()


func _rebuild_buttons() -> void:
	clear_box(_actions_box)
	if _npc == null:
		return
	var news_btn: Button = TVUITheme.button("Any news?", Vector2(0, 52))
	news_btn.pressed.connect(_on_news)
	_actions_box.add_child(news_btn)

	# Offer available quests
	for qid in QuestManager.available_for_npc(_npc.id):
		var qd: Dictionary = _quest_def(qid)
		var qb: Button = TVUITheme.button("Quest: " + str(qd.get("title", qid)), Vector2(0, 52))
		qb.pressed.connect(_on_offer_quest.bind(qid))
		_actions_box.add_child(qb)

	# Active deliver step
	var del: Dictionary = QuestManager.active_deliver_info(_npc.id)
	if not del.is_empty():
		var item_nm: String = GameData.item_name(str(del["item"]))
		var db: Button = TVUITheme.button("Deliver %s (%d/%d)" % [item_nm, int(del["have"]), int(del["need"])], Vector2(0, 52))
		db.pressed.connect(_on_deliver)
		_actions_box.add_child(db)

	# Active talk node
	var tn: Dictionary = QuestManager.active_talk_node_for(_npc.id)
	if not tn.is_empty():
		var tb: Button = TVUITheme.button("Talk about quest", Vector2(0, 52))
		tb.pressed.connect(_on_talk_node.bind(str(tn["node"])))
		_actions_box.add_child(tb)

	# Hobb's Bakery (early affordable non-seed treats, keeps quests separate)
	if _npc.id == "hobb":
		var bb: Button = TVUITheme.button("Bakery Treats", Vector2(0, 52))
		bb.pressed.connect(_on_open_goods.bind("bakery"))
		_actions_box.add_child(bb)

	# Highgate market sell bonus & optional porch decor counter if in market and npc is marn/juniper
	if ZoneManager.current_zone == "market" and _npc.id in ["marn", "juniper"]:
		var sb: Button = TVUITheme.button("Sell crops (+10%)" if not StoryManager.has_perk("market_discount") else "Sell crops (+20%)", Vector2(0, 52))
		sb.pressed.connect(_on_market_sell)
		_actions_box.add_child(sb)
		var db: Button = TVUITheme.button("Porch Goods", Vector2(0, 52))
		db.pressed.connect(_on_open_goods.bind("highgate_decor"))
		_actions_box.add_child(db)


func _quest_def(qid: String) -> Dictionary:
	for q in GameData.quests:
		if str((q as Dictionary).get("id", "")) == qid:
			return q
	return {}


func _on_news() -> void:
	if _npc != null:
		_body_lbl.text = "\"" + _npc.get_rumor_line() + "\""


func _on_offer_quest(qid: String) -> void:
	QuestManager.start_quest(qid)
	var qd: Dictionary = _quest_def(qid)
	_body_lbl.text = "\"" + str(qd.get("start_line", "Thank you!")) + "\""
	_rebuild_buttons()


func _on_deliver() -> void:
	if _npc == null:
		return
	var res: Dictionary = QuestManager.try_deliver_to_npc(_npc.id)
	if res.is_empty():
		return
	if not bool(res.get("ok", false)):
		_body_lbl.text = "\"Still need %d more %s.\"" % [int(res["need"]) - int(res["have"]), GameData.item_name(str(res["item"]))]
		return
	var qd: Dictionary = _quest_def(str(res["quest"]))
	_body_lbl.text = "\"" + (str(qd.get("finish_line", "Thank you!")) if bool(res.get("done", false)) else "Thank you! Keep going.") + "\""
	_rebuild_buttons()


func _on_talk_node(node_id: String) -> void:
	if _npc == null:
		return
	var reply: String = QuestManager.run_talk_node(_npc.id, node_id)
	_body_lbl.text = "\"" + reply + "\""
	_rebuild_buttons()


func _on_open_goods(shop_id: String) -> void:
	close()
	open_goods_shop.emit(shop_id)


func _on_market_sell() -> void:
	var earned: int = 0
	var count_sold: int = 0
	for item_k in (GameData.prices.get("sell", {}) as Dictionary).keys():
		var item: String = str(item_k)
		var n: int = WorldState.count(item)
		if n > 0:
			earned += WorldState.sell_at_market(item, n)
			count_sold += n
	if count_sold > 0:
		AudioManager.play_sfx("coin")
		_body_lbl.text = "\"Pleasure doing Highgate business! Earned %dg for %d items.\"" % [earned, count_sold]
	else:
		_body_lbl.text = "\"Bring any crops or forage items and I'll pay top coin!\""

