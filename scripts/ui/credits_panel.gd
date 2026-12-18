class_name TVCreditsPanel
extends TVModalPanel
## Credits and About.

func _init() -> void:
	title_text = "Credits"
	panel_width = 820.0


func _build() -> void:
	var box: VBoxContainer = scroll_box(430.0)
	var lines: Array[String] = [
		"TinyValley - a cozy offline farming RPG with deterministic story & neighbors.",
		"",
		"Engine: Godot Engine (MIT). Thanks to the Godot contributors.",
		"Art (16x16 verified): Honeyfield Cozy Farm Starter by Lowbit Lab (CC0 1.0).",
		"Art (16x16 original): TinyValley sprites, interiors, Hushwood tiles & UI icons (CC0).",
		"Art (32x32 market): Summer Plains by Schwarnhild; 32rogues 0.5.0 by Seth Boyles.",
		"Art (baseline non-commercial/unverified packs, see LICENSES.md):",
		"  - Cozy Town Free by Spaceyyy (non-commercial; player/Mira/Tobi & village baseline).",
		"  - Sprout Lands Basic by Cup Nooble (non-commercial; crops/chest baseline).",
		"  - Cozy Valley Basic 1.0 (crops) & Main Characters Home by CraftPix (farmhouse, porch cat).",
		"Sound and music: synthesized in code at runtime.",
		"Optional AI brain: Qwen3-0.6B (Qwen team, Apache-2.0) via llama.cpp (MIT) / godot_llama.",
		"",
		"Plays 100% offline with zero network calls or AI download required.",
		"If optional on-device AI is enabled, no chat text leaves your device.",
	]
	for l in lines:
		var lab: Label = TVUITheme.label(l, 19)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(lab)
	add_close_button()
