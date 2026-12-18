class_name TVGoalsPanel
extends TVModalPanel
## Three soft goal tiers (01 section 3.9).

var _list: VBoxContainer


func _init() -> void:
	title_text = "Goals"
	panel_width = 720.0


func _build() -> void:
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 14)
	content.add_child(_list)
	add_close_button()


func refresh() -> void:
	clear_box(_list)
	for g in GameData.goals:
		var goal: Dictionary = g
		var done: bool = bool(WorldState.goals.get(str(goal.get("id", "")), false))
		var prog: Dictionary = WorldState.goal_progress(goal)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var star: TextureRect = TextureRect.new()
		star.texture = TVArt.tex("res://assets/icons/star.png")
		star.custom_minimum_size = Vector2(40, 40)
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.modulate = Color.WHITE if done else Color(0.3, 0.3, 0.3, 0.5)
		row.add_child(star)
		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_child(TVUITheme.label(str(goal.get("title", "")) + ("   Done!" if done else ""), 24))
		var d: Label = TVUITheme.label(str(goal.get("desc", "")), 18, TVUITheme.BROWN_SOFT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(d)
		vb.add_child(TVUITheme.label(str(prog.get("text", "")), 18, TVUITheme.GREEN.darkened(0.3)))
		row.add_child(vb)
		_list.add_child(row)
