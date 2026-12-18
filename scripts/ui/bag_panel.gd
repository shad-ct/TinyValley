class_name TVBagPanel
extends TVModalPanel
## Backpack: 12 slots, stack 99. Tap a seed to plant it, or tap an edible treat to use it explicitly.

var _grid: GridContainer
var _action_box: HBoxContainer
var _action_lbl: Label
var _action_btn: Button
var _selected_consumable: String = ""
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
	_action_box = HBoxContainer.new()
	_action_box.visible = false
	_action_box.add_theme_constant_override("separation", 10)
	content.add_child(_action_box)
	_action_lbl = TVUITheme.label("", 17)
	_action_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_action_box.add_child(_action_lbl)
	_action_btn = TVUITheme.button("Eat", Vector2(120, 48))
	_action_btn.pressed.connect(_use_selected)
	_action_box.add_child(_action_btn)
	_info = TVUITheme.label("", 18, TVUITheme.BROWN_SOFT)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_info)
	add_close_button()


func refresh() -> void:
	clear_box(_grid)
	if _selected_consumable != "" and WorldState.count(_selected_consumable) <= 0:
		_selected_consumable = ""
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
			elif WorldState.is_consumable(item):
				b.pressed.connect(_select_consumable.bind(item))
				if item == _selected_consumable:
					b.add_theme_stylebox_override("normal", TVUITheme.box(TVUITheme.HONEY.lightened(0.35), 12, TVUITheme.BROWN, 3, 8))
		else:
			b.disabled = true
		_grid.add_child(b)
	_action_box.visible = _selected_consumable != "" and WorldState.count(_selected_consumable) > 0
	if _action_box.visible:
		var nm: String = GameData.item_name(_selected_consumable)
		var eff: String = str(GameData.good_item(_selected_consumable).get("effect", "Share via Chat → Give gift, or eat now for village cheer."))
		_action_lbl.text = "%s: %s" % [nm, eff]
	_info.text = "In the shipping bin: %d (paid when you sleep). Tap seeds to plant or treats to eat." % WorldState.bin_count()


func _select_consumable(item_id: String) -> void:
	_selected_consumable = item_id
	refresh()


func _use_selected() -> void:
	if _selected_consumable == "":
		return
	var res: Dictionary = WorldState.use_consumable(_selected_consumable)
	if bool(res.get("ok", false)):
		AudioManager.play_sfx("harvest")
		EventBus.toast.emit(str(res.get("message", "Shared warmth!")))
		if WorldState.count(_selected_consumable) <= 0:
			_selected_consumable = ""
	refresh()


func _select_seed(crop_id: String) -> void:
	_selected_consumable = ""
	WorldState.selected_seed = crop_id
	EventBus.inventory_changed.emit()
	EventBus.toast.emit("Planting: " + str(GameData.crop(crop_id).get("name", crop_id)))
	refresh()
