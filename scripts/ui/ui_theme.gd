class_name TVUITheme
extends RefCounted
## Cozy cream/brown theme built in code (03 section 7).

const CREAM: Color = Color(0.99, 0.95, 0.84)
const CREAM_DARK: Color = Color(0.93, 0.85, 0.68)
const BROWN: Color = Color(0.33, 0.21, 0.13)
const BROWN_SOFT: Color = Color(0.55, 0.38, 0.24)
const GREEN: Color = Color(0.45, 0.7, 0.36)
const HONEY: Color = Color(0.96, 0.74, 0.32)
const RED: Color = Color(0.85, 0.36, 0.3)


static func box(bg: Color, radius: int = 14, border: Color = BROWN_SOFT, bw: int = 3, pad: int = 12) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad * 0.6
	sb.content_margin_bottom = pad * 0.6
	sb.anti_aliasing = true
	return sb


static func build(scale: float = 1.0) -> Theme:
	var t: Theme = Theme.new()
	t.default_font_size = int(22 * scale)
	t.set_stylebox("panel", "Panel", box(CREAM, 18))
	t.set_stylebox("panel", "PanelContainer", box(CREAM, 18, BROWN_SOFT, 3, 16))
	for state in ["normal", "focus"]:
		t.set_stylebox(state, "Button", box(HONEY, 12, BROWN_SOFT, 3, 14))
	t.set_stylebox("hover", "Button", box(HONEY.lightened(0.12), 12, BROWN_SOFT, 3, 14))
	t.set_stylebox("pressed", "Button", box(HONEY.darkened(0.15), 12, BROWN, 3, 14))
	t.set_stylebox("disabled", "Button", box(CREAM_DARK, 12, CREAM_DARK.darkened(0.2), 3, 14))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(c, "Button", BROWN)
	t.set_color("font_disabled_color", "Button", BROWN_SOFT.lightened(0.3))
	t.set_color("font_color", "Label", BROWN)
	t.set_color("font_color", "CheckButton", BROWN)
	t.set_color("font_color", "CheckBox", BROWN)
	t.set_stylebox("normal", "LineEdit", box(Color.WHITE, 10, BROWN_SOFT, 3, 12))
	t.set_stylebox("focus", "LineEdit", box(Color.WHITE, 10, HONEY.darkened(0.2), 3, 12))
	t.set_color("font_color", "LineEdit", BROWN)
	t.set_color("font_placeholder_color", "LineEdit", BROWN_SOFT.lightened(0.3))
	t.set_color("caret_color", "LineEdit", BROWN)
	t.set_stylebox("background", "ProgressBar", box(CREAM_DARK, 8, BROWN_SOFT, 2, 2))
	t.set_stylebox("fill", "ProgressBar", box(GREEN, 8, GREEN.darkened(0.2), 2, 2))
	t.set_color("font_color", "ProgressBar", BROWN)
	t.set_color("default_color", "RichTextLabel", BROWN)
	t.set_stylebox("normal", "RichTextLabel", StyleBoxEmpty.new())
	return t


## Display-cutout / gesture-bar insets in viewport units (03 section 3). Zero on desktop.
static func safe_insets(vp_size: Vector2) -> Dictionary:
	var out: Dictionary = {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if not OS.has_feature("mobile"):
		return out
	var win: Vector2i = DisplayServer.window_get_size()
	if win.x <= 0 or win.y <= 0:
		return out
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return out
	var sx: float = vp_size.x / float(win.x)
	var sy: float = vp_size.y / float(win.y)
	out["left"] = clampf(float(safe.position.x) * sx, 0.0, vp_size.x * 0.12)
	out["top"] = clampf(float(safe.position.y) * sy, 0.0, vp_size.y * 0.12)
	out["right"] = clampf(float(win.x - safe.end.x) * sx, 0.0, vp_size.x * 0.12)
	out["bottom"] = clampf(float(win.y - safe.end.y) * sy, 0.0, vp_size.y * 0.12)
	return out


static func label(text: String, size: int = 22, color: Color = BROWN) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func button(text: String, min_size: Vector2 = Vector2(0, 56)) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	return b


## Full-screen modal: dim background + centered panel. Returns [root, content VBox].
static func modal(title: String, width: float = 640.0) -> Array:
	var root: Control = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	center.add_child(panel)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	var lt: Label = label(title, 32)
	lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(lt)
	return [root, vb]
