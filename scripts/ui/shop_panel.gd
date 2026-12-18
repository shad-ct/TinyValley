class_name TVShopPanel
extends TVModalPanel
## Seed stall (01 section 3.5). Prices come from data/prices.json.

var _rows: VBoxContainer
var _gold: Label


func _init() -> void:
	title_text = "Seed Stall"
	panel_width = 760.0


func _build() -> void:
	_gold = TVUITheme.label("", 24)
	_gold.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_gold)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 10)
	content.add_child(_rows)
	add_close_button()


func refresh() -> void:
	_gold.text = "You have %d g" % WorldState.gold
	clear_box(_rows)
	for id in GameData.crop_ids():
		var cd: Dictionary = GameData.crop(id)
		if bool(cd.get("rare", false)) and ZoneManager.current_zone != "market":
			continue
		var seed_item: String = str(cd.get("seed_item", ""))
		var cost: int = WorldState.effective_seed_cost(seed_item)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var icon: TextureRect = TextureRect.new()
		icon.texture = GameData.item_icon(seed_item)
		icon.custom_minimum_size = Vector2(48, 48)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(icon)
		var l: Label = TVUITheme.label("%s  %dg\nGrows in %d days, sells for %dg. You have %d." % [
			GameData.item_name(seed_item), cost, int(cd.get("days", 3)),
			GameData.sell_price(str(cd.get("produce_item", ""))), WorldState.count(seed_item)], 20)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		for n in [1, 5]:
			var b: Button = TVUITheme.button("Buy %d" % n, Vector2(100, 56))
			b.disabled = WorldState.gold < cost * int(n)
			b.pressed.connect(_buy.bind(seed_item, int(n)))
			row.add_child(b)
		_rows.add_child(row)


func _buy(seed_item: String, n: int) -> void:
	if WorldState.buy(seed_item, n):
		AudioManager.play_sfx("coin")
		EventBus.toast.emit("+%d %s" % [n, GameData.item_name(seed_item)])
	else:
		AudioManager.play_sfx("bad")
		EventBus.toast.emit("Not enough gold")
	refresh()
