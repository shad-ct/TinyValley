class_name TVCreditsPanel
extends TVModalPanel
## Credits and About.

func _init() -> void:
	title_text = "Credits"
	panel_width = 820.0


func _build() -> void:
	var box: VBoxContainer = scroll_box(430.0)
	var lines: Array[String] = [
		"TinyValley - a cozy offline farm with villagers you can talk to.",
		"",
		"Engine: Godot Engine (MIT). Thanks to the Godot contributors.",
		"Art: Cozy Town Free by Spaceyyy (characters, village buildings, props, town tiles).",
		"Art: Honeyfield Cozy Farm Starter by Lowbit Lab (grass, soil, water, trees, buildings, UI icons).",
		"Art: Sprout Lands Basic Pack by Cup Nooble (crops, chest).",
		"Art: Cozy Valley Basic by its author (carrot and potato crops).",
		"Art: Main Characters Home by CraftPix (farmhouse).",
		"Sound and music: generated in code.",
		"Optional AI brain: Qwen3-0.6B (Qwen team, Apache-2.0) via llama.cpp (MIT) and godot_llama.",
		"",
		"The AI brain runs only on this phone. No chat text leaves your device.",
		"AI replies may be imperfect. Use Report in the chat to flag one.",
	]
	for l in lines:
		var lab: Label = TVUITheme.label(l, 19)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(lab)
	add_close_button()
