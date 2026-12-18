class_name TVGoodsPanel
extends TVModalPanel
## Reusable non-seed shop & decor counter UI for Hobb's Bakery, Tobi's Home Goods, and Highgate Goods (QA-05).

signal decor_toggled(item_id: String, placed: bool)

var _shop_id: String = "bakery"
var _pending_item: String = ""
var _subtitle_lbl: Label
var _gold_lbl: Label
var _list_box: VBoxContainer
var _confirm_box: PanelContainer
var _confirm_lbl: Label


func _init() -> void:
	title_text = "Goods"
	panel_width = 780.0


func _build() -> void:
	_subtitle_lbl = TVUITheme.label("", 17, TVUITheme.BROWN_SOFT)
	_subtitle_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_subtitle_lbl)
	_gold_lbl = TVUITheme.label("", 22)
	content.add_child(_gold_lbl)
	_list_box = scroll_box(320.0)
	_confirm_box = PanelContainer.new()
	_confirm_box.visible = false
	_confirm_box.add_theme_stylebox_override("panel", TVUITheme.box(TVUITheme.CREAM_DARK, 12, TVUITheme.BROWN, 2, 12))
	content.add_child(_confirm_box)
	var cv: VBoxContainer = VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	_confirm_box.add_child(cv)
	_confirm_lbl = TVUITheme.label("", 18)
	_confirm_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(_confirm_lbl)
	var crow: HBoxContainer = HBoxContainer.new()
	crow.add_theme_constant_override("separation", 10)
	cv.add_child(crow)
	var ok_b: Button = TVUITheme.button("Confirm Purchase", Vector2(210, 48))
	ok_b.pressed.connect(confirm_purchase)
	crow.add_child(ok_b)
	var cancel_b: Button = TVUITheme.button("Cancel", Vector2(130, 48))
	cancel_b.pressed.connect(cancel_purchase)
	crow.add_child(cancel_b)
	add_close_button("Leave")
	EventBus.gold_changed.connect(func(_g: int) -> void:
		if visible:
			refresh())
	EventBus.inventory_changed.connect(func() -> void:
		if visible:
			refresh())


func open_shop(shop_id: String) -> void:
	_shop_id = shop_id
	_pending_item = ""
	open()


func request_buy(item_id: String) -> void:
	var gd: Dictionary = GameData.good_item(item_id)
	if gd.is_empty():
		return
	var price: int = int(gd.get("price", 0))
	if str(gd.get("kind", "")) == "decor" and WorldState.is_good_owned(item_id):
		EventBus.toast.emit("You already own that piece.")
		return
	if WorldState.gold < price:
		EventBus.toast.emit("Need %dg (you have %dg)." % [price, WorldState.gold])
		return
	if str(gd.get("kind", "")) == "consumable" and not WorldState.can_add_item(item_id, 1):
		EventBus.toast.emit("Backpack is full (12 item slots max).")
		return
	_pending_item = item_id
	refresh()


func cancel_purchase() -> void:
	_pending_item = ""
	refresh()


func confirm_purchase() -> Dictionary:
	if _pending_item == "":
		return {"ok": false, "reason": "none"}
	var res: Dictionary = WorldState.buy_good(_pending_item, 1)
	if bool(res.get("ok", false)):
		AudioManager.play_sfx("coin")
		var nm: String = GameData.item_name(_pending_item)
		if str(res.get("kind", "")) == "decor":
			EventBus.toast.emit("Bought %s! Placed for you." % nm)
		else:
			EventBus.toast.emit("Bought %s!" % nm)
		_pending_item = ""
	else:
		var reason: String = str(res.get("reason", ""))
		if reason == "already_owned":
			EventBus.toast.emit("Already owned.")
		elif reason == "bag_full":
			EventBus.toast.emit("Backpack is full!")
		else:
			EventBus.toast.emit("Not enough gold.")
		_pending_item = ""
	refresh()
	return res


func toggle_decor(item_id: String) -> Dictionary:
	var res: Dictionary = WorldState.toggle_decor(item_id)
	if bool(res.get("ok", false)):
		AudioManager.play_sfx("step")
		var placed: bool = bool(res.get("placed", false))
		decor_toggled.emit(item_id, placed)
		EventBus.toast.emit("%s %s." % [GameData.item_name(item_id), "displayed" if placed else "tucked away"])
	refresh()
	return res


func refresh() -> void:
	if _list_box == null:
		return
	var shop: Dictionary = GameData.goods_shop(_shop_id)
	var tl: Label = content.get_child(0) as Label
	if tl != null:
		tl.text = str(shop.get("title", "Goods"))
	_subtitle_lbl.text = str(shop.get("subtitle", ""))
	_gold_lbl.text = "Your gold: %d g" % WorldState.gold
	clear_box(_list_box)
	for raw_id in shop.get("items", []):
		var item_id: String = str(raw_id)
		var gd: Dictionary = GameData.good_item(item_id)
		if gd.is_empty():
			continue
		var row: PanelContainer = PanelContainer.new()
		row.add_theme_stylebox_override("panel", TVUITheme.box(TVUITheme.CREAM_DARK, 12, TVUITheme.BROWN_SOFT, 2, 10))
		_list_box.add_child(row)
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		row.add_child(hb)
		var icon: TextureRect = TextureRect.new()
		icon.texture = GameData.item_icon(item_id)
		icon.custom_minimum_size = Vector2(44, 44)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hb.add_child(icon)
		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)
		var price: int = int(gd.get("price", 0))
		var is_decor: bool = str(gd.get("kind", "")) == "decor"
		var owned: bool = WorldState.is_good_owned(item_id) if is_decor else false
		var placed: bool = WorldState.is_decor_placed(item_id) if owned else false
		var badge: String = ""
		if is_decor:
			badge = ("Owned · Displayed" if placed else "Owned · Tucked away") if owned else "%dg" % price
		else:
			var bag_n: int = WorldState.count(item_id)
			badge = "%dg%s" % [price, " · In bag: %d" % bag_n if bag_n > 0 else ""]
		var top_l: Label = TVUITheme.label("%s  —  %s" % [str(gd.get("name", item_id)), badge], 20)
		vb.add_child(top_l)
		var eff_l: Label = TVUITheme.label(str(gd.get("effect", "")), 16, TVUITheme.BROWN_SOFT)
		eff_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(eff_l)
		if is_decor and owned:
			var tb: Button = TVUITheme.button("Tuck away" if placed else "Display", Vector2(148, 52))
			tb.pressed.connect(toggle_decor.bind(item_id))
			hb.add_child(tb)
		elif is_decor:
			var buy_d: Button = TVUITheme.button("Buy %dg" % price, Vector2(148, 52))
			buy_d.disabled = WorldState.gold < price
			buy_d.pressed.connect(request_buy.bind(item_id))
			hb.add_child(buy_d)
		else:
			var buy_c: Button = TVUITheme.button("Buy %dg" % price, Vector2(148, 52))
			buy_c.disabled = WorldState.gold < price or not WorldState.can_add_item(item_id, 1)
			buy_c.pressed.connect(request_buy.bind(item_id))
			hb.add_child(buy_c)
	_confirm_box.visible = _pending_item != ""
	if _confirm_box.visible:
		var pgd: Dictionary = GameData.good_item(_pending_item)
		_confirm_lbl.text = "Buy %s for %dg? %s" % [str(pgd.get("name", _pending_item)), int(pgd.get("price", 0)), str(pgd.get("effect", ""))]

