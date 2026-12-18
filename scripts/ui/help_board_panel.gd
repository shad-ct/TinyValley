class_name TVHelpBoardPanel
extends TVModalPanel
## Help Board at Pebblebrook Seed Stall (doc 11): hire/manage helpers, standing orders, budgets & confirmations.

signal chat_helper_requested(helper_id: String)

var _body: VBoxContainer
var _selected_candidate: String = ""
var _selected_role: String = "fieldhand"
var _draft_order: Dictionary = {}
var _mode: String = "board" # "board" | "confirm_hire" | "edit_order" | "confirm_end"
var _target_helper: String = ""


func _init() -> void:
	title_text = "Help Board"
	panel_width = 860.0


func _build() -> void:
	_body = scroll_box(430.0)
	add_close_button()
	EventBus.helpers_changed.connect(_on_helpers_changed)


func _on_helpers_changed() -> void:
	if visible and _mode == "board":
		refresh()


func open() -> void:
	_mode = "board"
	_target_helper = ""
	_pick_initial_candidate()
	super.open()


func _pick_initial_candidate() -> void:
	var ids: Array[String] = GameData.helper_ids()
	ids.sort()
	_selected_candidate = ""
	for hid in ids:
		if not HelperManager.contracts.has(hid):
			_selected_candidate = hid
			_selected_role = str(GameData.helper_profile(hid).get("default_role", "fieldhand"))
			_draft_order = HelperManager.default_order(_selected_role)
			return


func refresh() -> void:
	clear_box(_body)
	var terms: Dictionary = HelperManager.next_hire_terms()
	var head: Label = TVUITheme.label("Gold: %dg   |   Active Helpers: %d / %d   |   Today: wages %dg, seeds %dg" % [
		WorldState.gold, int(terms["active_count"]), int(terms["max_active"]),
		HelperManager.today_wages, HelperManager.today_purchases], 19, TVUITheme.BROWN_SOFT)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(head)

	match _mode:
		"confirm_hire":
			_render_confirm_hire(terms)
			return
		"edit_order":
			_render_edit_order()
			return
		"confirm_end":
			_render_confirm_end()
			return

	_render_active_roster()
	_render_hire_section(terms)


func _render_active_roster() -> void:
	var active: Array[Dictionary] = HelperManager.get_all_contracts()
	var sec: Label = TVUITheme.label("Active Helpers", 22)
	_body.add_child(sec)
	if active.is_empty():
		var empty_lbl: Label = TVUITheme.label("No hired helpers yet. You can always farm solo or ask villagers directly.", 18, TVUITheme.BROWN_SOFT)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(empty_lbl)
		return
	for c in active:
		var hid: String = str(c.get("id", ""))
		var prof: Dictionary = GameData.helper_profile(hid)
		var st: Dictionary = c.get("state", {})
		var role_id: String = str(c.get("role", "fieldhand"))
		var role_nm: String = str((GameData.helpers_cfg.get("roles", {}) as Dictionary).get(role_id, {}).get("name", role_id))
		var paused: bool = bool(c.get("paused", false))
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", TVUITheme.box(Color(0.99, 0.96, 0.88), 10, TVUITheme.BROWN_SOFT, 2, 12))
		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)
		var paid_txt: String = "Paid today" if int(st.get("wage_paid_day", -1)) == WorldState.day else "Unpaid today"
		var title: Label = TVUITheme.label("%s — %s (%dg/worked day, %s)%s" % [
			str(prof.get("name", hid)), role_nm, int(c.get("daily_wage", 10)), paid_txt,
			" [PAUSED]" if paused else ""], 20)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(title)
		var ord_lbl: Label = TVUITheme.label("Order: %s" % HelperManager.order_summary(c), 18)
		ord_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(ord_lbl)
		var stat_lbl: Label = TVUITheme.label("Status: %s   |   Last: %s" % [
			str(st.get("status_reason", st.get("status", "Ready"))),
			str(st.get("last_action", "None yet"))], 17, TVUITheme.BROWN_SOFT)
		stat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(stat_lbl)
		var btns: HFlowContainer = HFlowContainer.new()
		btns.add_theme_constant_override("h_separation", 8)
		btns.add_theme_constant_override("v_separation", 6)
		cv.add_child(btns)
		var chat_btn: Button = TVUITheme.button("Chat", Vector2(100, 48))
		chat_btn.pressed.connect(func() -> void:
			close()
			chat_helper_requested.emit(hid))
		btns.add_child(chat_btn)
		var edit_btn: Button = TVUITheme.button("Edit Order", Vector2(140, 48))
		edit_btn.pressed.connect(func() -> void:
			_target_helper = hid
			_selected_role = role_id
			_draft_order = (c.get("order", {}) as Dictionary).duplicate(true)
			_mode = "edit_order"
			refresh())
		btns.add_child(edit_btn)
		var pause_btn: Button = TVUITheme.button("Resume" if paused else "Pause", Vector2(115, 48))
		pause_btn.pressed.connect(func() -> void:
			HelperManager.set_paused(hid, not paused)
			refresh())
		btns.add_child(pause_btn)
		var end_btn: Button = TVUITheme.button("End Contract", Vector2(150, 48))
		end_btn.pressed.connect(func() -> void:
			_target_helper = hid
			_mode = "confirm_end"
			refresh())
		btns.add_child(end_btn)
		_body.add_child(card)


func _render_hire_section(terms: Dictionary) -> void:
	var sec: Label = TVUITheme.label("Hire New Helper", 22)
	_body.add_child(sec)
	if bool(terms["slots_full"]):
		_body.add_child(TVUITheme.label("All %d helper slots are filled. End a contract to hire someone else." % int(terms["max_active"]), 18, TVUITheme.BROWN_SOFT))
		return
	var fee_lbl: Label = TVUITheme.label("Terms: %dg upfront (non-refundable) + %dg per worked day (charged only if useful work succeeds)." % [
		int(terms["upfront"]), int(terms["wage"])], 18, TVUITheme.BROWN_SOFT)
	fee_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(fee_lbl)
	var cand_row: HFlowContainer = HFlowContainer.new()
	cand_row.add_theme_constant_override("h_separation", 8)
	cand_row.add_theme_constant_override("v_separation", 6)
	_body.add_child(cand_row)
	var ids: Array[String] = GameData.helper_ids()
	ids.sort()
	for hid in ids:
		if HelperManager.contracts.has(hid):
			continue
		if _selected_candidate == "":
			_selected_candidate = hid
			_selected_role = str(GameData.helper_profile(hid).get("default_role", "fieldhand"))
			_draft_order = HelperManager.default_order(_selected_role)
		var prof: Dictionary = GameData.helper_profile(hid)
		var b: Button = TVUITheme.button(str(prof.get("name", hid)) + (" *" if hid == _selected_candidate else ""), Vector2(130, 48))
		b.pressed.connect(func() -> void: select_candidate(hid))
		cand_row.add_child(b)
	if _selected_candidate == "":
		_body.add_child(TVUITheme.label("No available candidates.", 18))
		return
	var sel_prof: Dictionary = GameData.helper_profile(_selected_candidate)
	var bio: Label = TVUITheme.label("%s: %s\nVoice: %s" % [
		str(sel_prof.get("name", "")), str(sel_prof.get("backstory", "")), str(sel_prof.get("voice_cue", ""))], 17, TVUITheme.BROWN_SOFT)
	bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(bio)

	var role_row: HBoxContainer = HBoxContainer.new()
	role_row.add_theme_constant_override("separation", 10)
	_body.add_child(role_row)
	role_row.add_child(TVUITheme.label("Role:", 19))
	for rid in ["fieldhand", "runner"]:
		var rname: String = str((GameData.helpers_cfg.get("roles", {}) as Dictionary).get(rid, {}).get("name", rid))
		var rb: Button = TVUITheme.button(rname + (" *" if _selected_role == rid else ""), Vector2(140, 48))
		rb.pressed.connect(func() -> void: select_role(rid))
		role_row.add_child(rb)

	_render_order_editor(_selected_role, _draft_order)

	var hire_btn: Button = TVUITheme.button("Review & Hire (%dg)" % int(terms["upfront"]), Vector2(260, 56))
	hire_btn.pressed.connect(begin_hire_confirm)
	_body.add_child(hire_btn)


func _render_order_editor(role_id: String, order: Dictionary) -> void:
	if order.is_empty():
		order.merge(HelperManager.default_order(role_id), true)
	if role_id == "runner":
		var shop_row: HFlowContainer = HFlowContainer.new()
		shop_row.add_theme_constant_override("h_separation", 8)
		_body.add_child(shop_row)
		shop_row.add_child(TVUITheme.label("Shop:", 18))
		var shops: Dictionary = GameData.helpers_cfg.get("shop_hours", {})
		for sid in ["seed_stall", "highgate_stall"]:
			if not shops.has(sid):
				continue
			var sd: Dictionary = shops[sid]
			var fl: String = str(sd.get("flag", ""))
			var locked: bool = fl != "" and not StoryManager.is_flag_set(fl)
			var cur_s: String = str(order.get("shop", "seed_stall"))
			var sb: Button = TVUITheme.button(str(sd.get("name", sid)) + (" (Locked)" if locked else (" *" if cur_s == sid else "")), Vector2(0, 48))
			sb.disabled = locked
			sb.pressed.connect(func() -> void:
				order["shop"] = sid
				refresh())
			shop_row.add_child(sb)

		var seed_row: HFlowContainer = HFlowContainer.new()
		seed_row.add_theme_constant_override("h_separation", 8)
		_body.add_child(seed_row)
		seed_row.add_child(TVUITheme.label("Seed:", 18))
		for cid in GameData.crop_ids():
			var cd: Dictionary = GameData.crop(cid)
			var s_item: String = str(cd.get("seed_item", ""))
			if bool(cd.get("rare", false)) and str(order.get("shop", "seed_stall")) != "highgate_stall":
				continue
			var cur_seed: String = str(order.get("seed_item", "seed_wheat"))
			var cb: Button = TVUITheme.button("%s (%dg)%s" % [str(cd.get("name", cid)), WorldState.effective_seed_cost(s_item), " *" if cur_seed == s_item else ""], Vector2(0, 48))
			cb.pressed.connect(func() -> void:
				order["seed_item"] = s_item
				refresh())
			seed_row.add_child(cb)

		var tgt_row: HBoxContainer = HBoxContainer.new()
		tgt_row.add_theme_constant_override("separation", 8)
		_body.add_child(tgt_row)
		var tgt_val: int = int(order.get("target_stock", 8))
		tgt_row.add_child(TVUITheme.label("Target Stock: %d" % tgt_val, 18))
		var t_minus: Button = TVUITheme.button("-2", Vector2(72, 48))
		t_minus.pressed.connect(func() -> void:
			order["target_stock"] = maxi(1, int(order.get("target_stock", 8)) - 2)
			refresh())
		tgt_row.add_child(t_minus)
		var t_plus: Button = TVUITheme.button("+2", Vector2(72, 48))
		t_plus.pressed.connect(func() -> void:
			order["target_stock"] = mini(HelperManager.storage_cap(), int(order.get("target_stock", 8)) + 2)
			refresh())
		tgt_row.add_child(t_plus)

		var cap_row: HBoxContainer = HBoxContainer.new()
		cap_row.add_theme_constant_override("separation", 8)
		_body.add_child(cap_row)
		var cap_val: int = int(order.get("daily_cap", 40))
		cap_row.add_child(TVUITheme.label("Max Daily Spend: %dg" % cap_val, 18))
		var c_minus: Button = TVUITheme.button("-10g", Vector2(88, 48))
		c_minus.pressed.connect(func() -> void:
			order["daily_cap"] = maxi(10, int(order.get("daily_cap", 40)) - 10)
			refresh())
		cap_row.add_child(c_minus)
		var c_plus: Button = TVUITheme.button("+10g", Vector2(88, 48))
		c_plus.pressed.connect(func() -> void:
			order["daily_cap"] = int(order.get("daily_cap", 40)) + 10
			refresh())
		cap_row.add_child(c_plus)
	else:
		var plot_row: HFlowContainer = HFlowContainer.new()
		plot_row.add_theme_constant_override("h_separation", 8)
		_body.add_child(plot_row)
		plot_row.add_child(TVUITheme.label("Work area:", 18))
		var cur_plot: String = str(order.get("plot", "main_plot"))
		for pid in HelperManager.available_plots():
			var pb: Button = TVUITheme.button("%s (%d tiles)%s" % [HelperManager.plot_name(pid), HelperManager.plot_cells(pid).size(), " *" if cur_plot == pid else ""], Vector2(0, 48))
			pb.pressed.connect(func() -> void:
				order["plot"] = pid
				refresh())
			plot_row.add_child(pb)

		var crop_row: HFlowContainer = HFlowContainer.new()
		crop_row.add_theme_constant_override("h_separation", 8)
		_body.add_child(crop_row)
		crop_row.add_child(TVUITheme.label("Crop:", 18))
		var cur_crop: String = str(order.get("crop_id", "wheat"))
		for cid in GameData.crop_ids():
			var cd: Dictionary = GameData.crop(cid)
			var s_item: String = str(cd.get("seed_item", ""))
			if bool(cd.get("rare", false)) and WorldState.count(s_item) <= 0 and not StoryManager.is_flag_set("market_open"):
				continue
			var cb: Button = TVUITheme.button(str(cd.get("name", cid)) + (" *" if cur_crop == cid else ""), Vector2(0, 48))
			cb.pressed.connect(func() -> void:
				order["crop_id"] = cid
				refresh())
			crop_row.add_child(cb)

		var act_row: HFlowContainer = HFlowContainer.new()
		act_row.add_theme_constant_override("h_separation", 10)
		_body.add_child(act_row)
		var pe: bool = bool(order.get("plant_enabled", true))
		var we: bool = bool(order.get("water_enabled", true))
		var p_btn: Button = TVUITheme.button("Plant: " + ("ON" if pe else "OFF"), Vector2(150, 48))
		p_btn.pressed.connect(func() -> void:
			order["plant_enabled"] = not pe
			refresh())
		act_row.add_child(p_btn)
		var w_btn: Button = TVUITheme.button("Water: " + ("ON" if we else "OFF"), Vector2(150, 48))
		w_btn.pressed.connect(func() -> void:
			order["water_enabled"] = not we
			refresh())
		act_row.add_child(w_btn)
		var he: bool = bool(order.get("harvest_enabled", false))
		var h_btn: Button = TVUITheme.button("Harvest: " + ("ON" if he else "OFF"), Vector2(150, 48))
		h_btn.pressed.connect(func() -> void:
			order["harvest_enabled"] = not he
			refresh())
		act_row.add_child(h_btn)
		var note: Label = TVUITheme.label("Main Farm Plot covers both beds. Planting needs tilled soil and seeds. Harvest puts ripe crops in your bag.", 16)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(note)


func _render_confirm_hire(terms: Dictionary) -> void:
	var prof: Dictionary = GameData.helper_profile(_selected_candidate)
	var rname: String = str((GameData.helpers_cfg.get("roles", {}) as Dictionary).get(_selected_role, {}).get("name", _selected_role))
	var upfront: int = int(terms["upfront"])
	var wage: int = int(terms["wage"])
	var preview_contract: Dictionary = {"role": _selected_role, "order": HelperManager.sanitize_order(_selected_role, _draft_order)}
	var msg: Label = TVUITheme.label(
		"Confirm Hiring %s (%s)\n\nStanding Order: %s\nUpfront Fee (non-refundable): %dg\nDaily Wage (only if work succeeds): %dg/day\nYour Gold: %dg" % [
			str(prof.get("name", _selected_candidate)), rname,
			HelperManager.order_summary(preview_contract), upfront, wage, WorldState.gold], 20)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(msg)
	if WorldState.gold < upfront:
		var warn: Label = TVUITheme.label("Not enough gold! Need %dg upfront (short %dg)." % [upfront, upfront - WorldState.gold], 19, Color(0.68, 0.18, 0.14))
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(warn)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	var ok_btn: Button = TVUITheme.button("Confirm Hire (-%dg)" % upfront, Vector2(220, 56))
	ok_btn.disabled = WorldState.gold < upfront
	ok_btn.pressed.connect(confirm_hire)
	row.add_child(ok_btn)
	var cancel_btn: Button = TVUITheme.button("Cancel", Vector2(140, 56))
	cancel_btn.pressed.connect(cancel_confirm)
	row.add_child(cancel_btn)


func _render_edit_order() -> void:
	var c: Dictionary = HelperManager.get_contract(_target_helper)
	if c.is_empty():
		_mode = "board"
		refresh()
		return
	var prof: Dictionary = GameData.helper_profile(_target_helper)
	_body.add_child(TVUITheme.label("Edit Standing Order — %s" % str(prof.get("name", _target_helper)), 22))
	_render_order_editor(_selected_role, _draft_order)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	var save_btn: Button = TVUITheme.button("Save Order", Vector2(180, 56))
	save_btn.pressed.connect(func() -> void:
		HelperManager.update_order(_target_helper, _draft_order)
		_mode = "board"
		refresh())
	row.add_child(save_btn)
	var cancel_btn: Button = TVUITheme.button("Cancel", Vector2(140, 56))
	cancel_btn.pressed.connect(cancel_confirm)
	row.add_child(cancel_btn)


func _render_confirm_end() -> void:
	var c: Dictionary = HelperManager.get_contract(_target_helper)
	if c.is_empty():
		_mode = "board"
		refresh()
		return
	var prof: Dictionary = GameData.helper_profile(_target_helper)
	var msg: Label = TVUITheme.label(
		"End contract with %s?\n\nUpfront fee (%dg) is non-refundable.\nNo story affinity or reputation is lost." % [
			str(prof.get("name", _target_helper)), int(c.get("upfront_paid", 100))], 20)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(msg)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	var yes_btn: Button = TVUITheme.button("End Contract", Vector2(180, 56))
	yes_btn.pressed.connect(confirm_end)
	row.add_child(yes_btn)
	var no_btn: Button = TVUITheme.button("Keep Helper", Vector2(160, 56))
	no_btn.pressed.connect(cancel_confirm)
	row.add_child(no_btn)


# ---------------------------------------------------------------- scriptable UI helpers (also used by tests)
func select_candidate(hid: String) -> void:
	_selected_candidate = hid
	_selected_role = str(GameData.helper_profile(hid).get("default_role", "fieldhand"))
	_draft_order = HelperManager.default_order(_selected_role)
	if visible:
		refresh()


func select_role(role_id: String) -> void:
	_selected_role = role_id
	_draft_order = HelperManager.default_order(role_id)
	if visible:
		refresh()


func begin_hire_confirm() -> void:
	if _selected_candidate == "":
		_pick_initial_candidate()
	_mode = "confirm_hire"
	if visible:
		refresh()


func confirm_hire() -> Dictionary:
	var res: Dictionary = HelperManager.hire_helper(_selected_candidate, _selected_role, _draft_order)
	if not bool(res.get("ok", false)):
		EventBus.toast.emit(str(res.get("reason", "Cannot hire.")))
	else:
		_mode = "board"
		_pick_initial_candidate()
	if visible:
		refresh()
	return res


func confirm_end() -> void:
	HelperManager.end_contract(_target_helper)
	_target_helper = ""
	_mode = "board"
	_pick_initial_candidate()
	if visible:
		refresh()


func cancel_confirm() -> void:
	_mode = "board"
	_target_helper = ""
	if visible:
		refresh()

