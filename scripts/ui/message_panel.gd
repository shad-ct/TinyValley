class_name TVMessagePanel
extends TVModalPanel
## Simple text + buttons popup (Thanks for playing, AI brain prompt, confirmations).

signal choice(index: int)

var _body: Label
var _buttons: HBoxContainer
var _confetti: FinaleConfetti


func _init() -> void:
	title_text = " "


func _build() -> void:
	_body = TVUITheme.label("", 22)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_body)
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", 14)
	content.add_child(_buttons)


func show_message(title: String, body: String, options: Array[String]) -> void:
	var tl: Label = content.get_child(0) as Label
	tl.text = title
	_body.text = body
	clear_box(_buttons)
	for i in options.size():
		var b: Button = TVUITheme.button(options[i], Vector2(170, 60))
		b.pressed.connect(_pick.bind(i))
		_buttons.add_child(b)
	open()


func _pick(i: int) -> void:
	close()
	choice.emit(i)


func celebrate() -> void:
	if is_instance_valid(_confetti):
		_confetti.queue_free()
	_confetti = FinaleConfetti.new()
	_confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_confetti)
	_confetti.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func close() -> void:
	if is_instance_valid(_confetti):
		_confetti.queue_free()
		_confetti = null
	super.close()


class FinaleConfetti extends Control:
	const COLORS: Array[Color] = [Color("#f6c255"), Color("#ee8d7a"), Color("#99d398"), Color("#9ed7e8"), Color("#f9e9aa")]
	var elapsed: float = 0.0

	func _process(delta: float) -> void:
		elapsed += delta
		if elapsed >= 2.0:
			queue_free()
		else:
			queue_redraw()

	func _draw() -> void:
		for i in range(52):
			var side: float = -1.0 if i % 2 == 0 else 1.0
			var t: float = elapsed - float(i % 7) * 0.035
			if t < 0.0:
				continue
			var speed: float = 110.0 + float((i * 43) % 170)
			var lift: float = 145.0 + float((i * 29) % 220)
			var pos: Vector2 = Vector2(size.x * (0.5 + side * 0.17) + side * speed * t, size.y * 0.65 - lift * t + 245.0 * t * t)
			var col: Color = COLORS[i % COLORS.size()]
			col.a *= clampf((2.0 - elapsed) * 1.7, 0.0, 1.0)
			draw_set_transform(pos, t * (4.0 + side * float(i % 5)))
			draw_rect(Rect2(-3.0, -2.0, 6.0, 4.0 + float(i % 3)), col)
