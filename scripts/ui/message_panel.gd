class_name TVMessagePanel
extends TVModalPanel
## Simple text + buttons popup (Thanks for playing, AI brain prompt, confirmations).

signal choice(index: int)

var _body: Label
var _buttons: HBoxContainer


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
