class_name TVBagPanel
extends TVModalPanel
## Backpack: 12 slots, stack 99. Tap a seed to make it the planting seed.

var _grid: GridContainer
var _info: Label


func _init() -> void:
	title_text = "Backpack"
	panel_width = 700.0


func _build() -> void:
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	content.add_child(_grid)
	_info = TVUITheme.label("", 18, TVUITheme.BROWN_SOFT)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_info)
	add_close_button()


func refresh() -> void:
	clear_box(_grid)
	var items: Array = WorldState.inventory.keys()
	items.sort()
	for i in 12:
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(150, 84)
		b.focus_mode = Control.FOCUS_NONE
		if i < items.size():
			var item: String = str(items[i])
			b.text = "%s x%d" % [GameData.item_name(item), WorldState.count(item)]
			b.icon = GameData.item_icon(item)
			b.expand_icon = false
			b.add_theme_font_size_override("font_size", 16)
			b.add_theme_constant_override("icon_max_width", 40)
			if item.begins_with("seed_"):
				b.pressed.connect(_select_seed.bind(GameData.crop_for_item(item)))
				if GameData.crop_for_item(item) == WorldState.selected_seed:
					b.add_theme_stylebox_override("normal", TVUITheme.box(TVUITheme.GREEN.lightened(0.35), 12, TVUITheme.BROWN, 3, 8))
		else:
			b.disabled = true
		_grid.add_child(b)
	_info.text = "In the shipping bin: %d (paid when you sleep). Tap seeds to plant them." % WorldState.bin_count()


func _select_seed(crop_id: String) -> void:
	WorldState.selected_seed = crop_id
	EventBus.inventory_changed.emit()
	EventBus.toast.emit("Planting: " + str(GameData.crop(crop_id).get("name", crop_id)))
	refresh()
