class_name TVBubbleLayer
extends Control
## Screen-space speech bubbles, emotes, "..." thinking dots and floating numbers above villagers (03 section 5).
## Drawn in UI space so text stays crisp at any camera zoom.

const EMOTE_TEXT: Dictionary = {"sweat": "!!", "anger": "#!", "sleep": "Zz", "question": "?"}

var npcs: Dictionary = {}
var _bubbles: Dictionary = {}
var _emotes: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.npc_said.connect(_on_said)
	EventBus.npc_emote.connect(_on_emote)
	EventBus.npc_thinking.connect(_on_thinking)
	EventBus.float_text.connect(_on_float)


func register(npc: Node2D) -> void:
	if npc == null:
		return
	var nid: String = str(npc.get("id"))
	if nid == "" or _bubbles.has(nid):
		npcs[nid] = npc
		return
	npcs[nid] = npc
	var b: PanelContainer = PanelContainer.new()
	b.add_theme_stylebox_override("panel", TVUITheme.box(Color(1, 0.98, 0.92, 0.96), 12, TVUITheme.BROWN_SOFT, 2, 10))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: Label = TVUITheme.label("", 18)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(0, 0)
	b.add_child(l)
	b.visible = false
	add_child(b)
	_bubbles[nid] = {"panel": b, "label": l, "time": 0.0, "thinking": false, "t": 0.0}
	var e: Control = Control.new()
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon: TextureRect = TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size = Vector2(40, 40)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e.add_child(icon)
	var el: Label = TVUITheme.label("", 28, TVUITheme.BROWN)
	el.add_theme_color_override("font_outline_color", Color.WHITE)
	el.add_theme_constant_override("outline_size", 8)
	e.add_child(el)
	e.visible = false
	add_child(e)
	_emotes[nid] = {"root": e, "icon": icon, "label": el, "time": 0.0}


func unregister(id: String) -> void:
	npcs.erase(id)
	if _bubbles.has(id):
		var d: Dictionary = _bubbles[id]
		var p: Node = d.get("panel") as Node
		if p != null and is_instance_valid(p):
			p.queue_free()
		_bubbles.erase(id)
	if _emotes.has(id):
		var e: Dictionary = _emotes[id]
		var r: Node = e.get("root") as Node
		if r != null and is_instance_valid(r):
			r.queue_free()
		_emotes.erase(id)


func _on_said(id: String, text: String, emote: String) -> void:
	if not _bubbles.has(id) or text.strip_edges() == "":
		return
	var d: Dictionary = _bubbles[id]
	var l: Label = d["label"]
	l.add_theme_font_size_override("font_size", int(18 * Settings.text_scale()))
	l.text = text
	var fs: int = int(18 * Settings.text_scale())
	var font: Font = l.get_theme_default_font()
	var w: float = minf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 4.0, 300.0)
	l.custom_minimum_size = Vector2(w, 0)
	var p: PanelContainer = d["panel"]
	p.reset_size()
	d["time"] = clampf(2.0 + text.length() * 0.045, 2.5, 5.0)
	d["thinking"] = false
	if emote != "" and emote != "none":
		_on_emote(id, emote)


func _on_emote(id: String, emote: String) -> void:
	if not _emotes.has(id) or emote == "none":
		return
	var d: Dictionary = _emotes[id]
	var icon: TextureRect = d["icon"]
	var el: Label = d["label"]
	icon.texture = null
	el.text = ""
	if emote == "happy":
		icon.texture = TVArt.tex("res://assets/icons/emote_happy.png")
	elif emote == "heart":
		icon.texture = TVArt.tex("res://assets/icons/emote_heart.png")
	else:
		el.text = str(EMOTE_TEXT.get(emote, "!"))
	d["time"] = 2.0
	AudioManager.play_sfx("pop")


func _on_thinking(id: String, on: bool) -> void:
	if not _bubbles.has(id):
		return
	var d: Dictionary = _bubbles[id]
	d["thinking"] = on
	if on:
		var l: Label = d["label"]
		l.custom_minimum_size = Vector2(44, 0)
		d["time"] = 12.0


func _on_float(world_pos: Vector2, text: String, color: Color) -> void:
	var l: Label = TVUITheme.label(text, int(22 * Settings.text_scale()), color)
	l.add_theme_color_override("font_outline_color", Color(0.2, 0.12, 0.05))
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	var sp: Vector2 = get_viewport().get_canvas_transform() * world_pos
	l.position = sp - Vector2(30, 20)
	var tw: Tween = l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 50.0, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


func _process(delta: float) -> void:
	for id in _bubbles.keys():
		var raw: Variant = npcs.get(id)
		var d: Dictionary = _bubbles[id]
		var p: PanelContainer = d["panel"]
		var e: Dictionary = _emotes[id]
		var er: Control = e["root"]
		if raw == null or not is_instance_valid(raw):
			p.visible = false
			er.visible = false
			continue
		var npc: Node2D = raw as Node2D
		var spr: CanvasItem = npc.get("sprite") as CanvasItem
		var on_screen: bool = npc.is_visible_in_tree() and (spr == null or spr.visible)
		var head: Vector2 = npc.get_global_transform_with_canvas() * Vector2(0, -28)
		if on_screen:
			on_screen = Rect2(Vector2(-200, -200), size + Vector2(400, 400)).has_point(head)
		d["time"] = float(d["time"]) - delta
		if bool(d["thinking"]):
			d["t"] = float(d["t"]) + delta
			var dots: int = 1 + int(float(d["t"]) * 3.0) % 3
			var dl: Label = d["label"]
			dl.text = ".".repeat(dots)
			p.reset_size()
		p.visible = on_screen and float(d["time"]) > 0.0
		if p.visible:
			p.position = head - Vector2(p.size.x / 2.0, p.size.y + 8.0)
		e["time"] = float(e["time"]) - delta
		er.visible = on_screen and float(e["time"]) > 0.0
		if er.visible:
			var off: float = (p.size.y + 14.0) if p.visible else 0.0
			er.position = head - Vector2(20, 44 + off)
