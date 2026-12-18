extends Node
## Tagged logger with a 200-line ring buffer for the hidden debug screen (02 section 12).

const MAX_LINES: int = 200
var lines: Array[String] = []


func i(tag: String, msg: String) -> void:
	_add("I", tag, msg)


func w(tag: String, msg: String) -> void:
	_add("W", tag, msg)


func e(tag: String, msg: String) -> void:
	_add("E", tag, msg)


func _add(level: String, tag: String, msg: String) -> void:
	var line: String = "%s %s/%s: %s" % [Time.get_time_string_from_system(), level, tag, msg]
	lines.append(line)
	while lines.size() > MAX_LINES:
		lines.pop_front()
	if level == "E":
		push_error(line)
	elif level == "W":
		push_warning(line)
	elif OS.is_debug_build():
		print(line)


func dump() -> String:
	return "\n".join(PackedStringArray(lines))
