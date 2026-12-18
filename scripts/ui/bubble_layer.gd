class_name TVBubbleLayer
extends Control
## Screen-space speech bubbles, emotes, "..." thinking dots and floating numbers above villagers (03 section 5 / QA-08).
## Measures text at the live font & clamped width, resets stale dimensions cleanly, and caps at <= 3 readable lines.

const EMOTE_TEXT: Dictionary = {"sweat": "!!", "anger": "#!", "sleep": "Zz", "question": "?"}
const MAX_BUBBLE_LINES: int = 3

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
	EventBus.zone_changed.connect(func(_z: String) -> void: clear_all())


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
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.custom_minimum_size = Vector2.ZERO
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
	el.mouse_filter = Control.MOUSE_FILTER_IGNORE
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


func clear_all() -> void:
	for id in _bubbles.keys():
		var d: Dictionary = _bubbles[id]
		d["time"] = 0.0
		d["thinking"] = false
		var p: PanelContainer = d["panel"]
		var l: Label = d["label"]
		if is_instance_valid(l):
			l.text = ""
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.custom_minimum_size = Vector2.ZERO
			l.size = Vector2.ZERO
		if is_instance_valid(p):
			p.visible = false
			p.custom_minimum_size = Vector2.ZERO
			p.size = Vector2.ZERO
	for id in _emotes.keys():
		var e: Dictionary = _emotes[id]
		e["time"] = 0.0
		var er: Control = e["root"]
		if is_instance_valid(er):
			er.visible = false


func _max_text_width() -> float:
	var vp_w: float = size.x
	if vp_w <= 0.0:
		vp_w = get_viewport_rect().size.x
	if vp_w <= 0.0:
		vp_w = 1280.0
	var cap: float = 360.0 if Settings.b("text_large") else 300.0
	var frac: float = 0.36 if Settings.b("text_large") else 0.28
	return minf(clampf(vp_w * frac, 180.0, cap), maxf(140.0, vp_w - 48.0))


func _wrap_to_lines(font: Font, fs: int, raw_text: String, max_w: float, max_lines: int) -> String:
	var para: TextParagraph = TextParagraph.new()
	para.width = max_w
	para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
	para.add_string(raw_text, font, fs)
	var text_to_draw: String = raw_text
	if para.get_line_count() > max_lines:
		var words: PackedStringArray = raw_text.split(" ", false)
		var lo: int = 1
		var hi: int = words.size()
		text_to_draw = words[0].left(18) + "..." if not words.is_empty() else "..."
		while lo <= hi:
			var mid: int = (lo + hi) / 2
			var cand: String = " ".join(words.slice(0, mid)).strip_edges() + "..."
			para.clear()
			para.width = max_w
			para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
			para.add_string(cand, font, fs)
			if para.get_line_count() <= max_lines:
				text_to_draw = cand
				lo = mid + 1
			else:
				hi = mid - 1
		para.clear()
		para.width = max_w
		para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
		para.add_string(text_to_draw, font, fs)
	var out_lines: PackedStringArray = []
	for li in mini(max_lines, para.get_line_count()):
		var rng: Vector2i = para.get_line_range(li)
		var slice_txt: String = text_to_draw.substr(rng.x, rng.y - rng.x).strip_edges()
		if slice_txt != "":
			out_lines.append(slice_txt)
	return "\n".join(out_lines) if not out_lines.is_empty() else text_to_draw


func _layout_bubble_content(d: Dictionary, raw_text: String, is_thinking_dots: bool = false) -> void:
	var p: PanelContainer = d["panel"]
	var l: Label = d["label"]
	var fs: int = int(round(18.0 * Settings.text_scale()))
	l.add_theme_font_size_override("font_size", fs)
	var font: Font = l.get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	p.custom_minimum_size = Vector2.ZERO
	l.custom_minimum_size = Vector2.ZERO
	p.size = Vector2.ZERO
	l.size = Vector2.ZERO

	# Always keep AUTOWRAP_OFF and break lines explicitly so hidden/0-width Labels never wrap 1 char/line (QA-08).
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	if is_thinking_dots:
		l.text = raw_text
		p.reset_size()
		return

	var clean_txt: String = raw_text.strip_edges().replace("\n", " ")
	var max_w: float = _max_text_width()
	var single_w: float = ceilf(font.get_string_size(clean_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	if single_w <= max_w:
		l.text = clean_txt
	else:
		l.text = _wrap_to_lines(font, fs, clean_txt, max_w, MAX_BUBBLE_LINES)
	p.reset_size()


func _on_said(id: String, text: String, emote: String) -> void:
	if not _bubbles.has(id) or text.strip_edges() == "":
		return
	var d: Dictionary = _bubbles[id]
	d["thinking"] = false
	_layout_bubble_content(d, text, false)
	d["time"] = clampf(2.0 + text.length() * 0.045, 2.5, 5.0)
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
		d["t"] = 0.0
		_layout_bubble_content(d, ".", true)
		d["time"] = 12.0
	elif (d["label"] as Label).text.strip_edges().begins_with("."):
		d["time"] = 0.0


func _on_float(world_pos: Vector2, text: String, color: Color) -> void:
	var l: Label = TVUITheme.label(text, int(22 * Settings.text_scale()), color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	var vp: Vector2 = size if size.x > 0.0 and size.y > 0.0 else get_viewport_rect().size
	var ins: Dictionary = TVUITheme.safe_insets(vp)
	var min_x: float = float(ins["left"]) + 8.0
	var max_right: float = vp.x - float(ins["right"]) - 8.0
	var min_y: float = float(ins["top"]) + 64.0
	var max_bottom: float = vp.y - float(ins["bottom"]) - 92.0
	for id in _bubbles.keys():
		var raw: Variant = npcs.get(id)
		var d: Dictionary = _bubbles[id]
		var p: PanelContainer = d["panel"]
		var e: Dictionary = _emotes[id]
		var er: Control = e["root"]
		if raw == null or not is_instance_valid(raw):
			d["time"] = 0.0
			d["thinking"] = false
			p.visible = false
			er.visible = false
			continue
		var npc: Node2D = raw as Node2D
		var spr: CanvasItem = npc.get("sprite") as CanvasItem
		var on_screen: bool = npc.is_visible_in_tree() and (spr == null or spr.visible)
		var head: Vector2 = npc.get_global_transform_with_canvas() * Vector2(0, -28)
		if on_screen:
			on_screen = Rect2(Vector2(-80, -80), vp + Vector2(160, 160)).has_point(head)
		d["time"] = maxf(0.0, float(d["time"]) - delta)
		if not on_screen or float(d["time"]) <= 0.0:
			if float(d["time"]) <= 0.0:
				d["thinking"] = false
			p.visible = false
		else:
			if bool(d["thinking"]):
				d["t"] = float(d["t"]) + delta
				var dots: int = 1 + int(float(d["t"]) * 3.0) % 3
				var dl: Label = d["label"]
				var dot_str: String = ".".repeat(dots)
				if dl.text != dot_str:
					_layout_bubble_content(d, dot_str, true)
			p.visible = true
			var px: float = clampf(head.x - p.size.x * 0.5, min_x, maxf(min_x, max_right - p.size.x))
			var py: float = clampf(head.y - p.size.y - 8.0, min_y, maxf(min_y, max_bottom - p.size.y))
			p.position = Vector2(px, py)
		e["time"] = maxf(0.0, float(e["time"]) - delta)
		er.visible = on_screen and float(e["time"]) > 0.0
		if er.visible:
			var off: float = (p.size.y + 14.0) if p.visible else 0.0
			var ex: float = clampf(head.x - 20.0, min_x, maxf(min_x, max_right - 40.0))
			var ey: float = clampf(head.y - 44.0 - off, min_y, maxf(min_y, vp.y - 48.0))
			er.position = Vector2(ex, ey)
