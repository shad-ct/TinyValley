extends Node
## Headless self-test runner. Started by tools/run_checks.sh.
## This file never names an autoload or game class directly, so it still runs and reports when game scripts fail to compile.

const GAME_TEST: String = "res://tests/self_test_game.gd"
const BACKUP_FILES: Array = ["user://save_slot_1.json", "user://save_slot_1.bak", "user://save_slot_1.tmp",
	"user://settings.json", "user://reported_replies.json"]
const WATCHDOG_SEC: float = 300.0

var passed: int = 0
var failed: int = 0
var _failures: Array[String] = []
var _backups: Dictionary = {}


func _ready() -> void:
	var wd: Timer = Timer.new()
	wd.one_shot = true
	wd.wait_time = WATCHDOG_SEC
	wd.ignore_time_scale = true
	wd.timeout.connect(_on_watchdog)
	add_child(wd)
	wd.start()
	_run.call_deferred()


func check(cond: bool, what: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  " + what)
	else:
		failed += 1
		var line: String = what + ("" if detail == "" else "  -> " + detail)
		_failures.append(line)
		print("FAIL  " + line)


func note(text: String) -> void:
	print("INFO  " + text)


func _run() -> void:
	var vi: Dictionary = Engine.get_version_info()
	print("TINYVALLEY SELF-TEST")
	note("Godot %s | OS %s | renderer %s" % [str(vi.get("string", "?")), OS.get_name(),
		str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "?"))])
	note("viewport %s" % str(get_viewport().get_visible_rect().size))
	_backup()

	print("")
	print("== 1. Every script compiles ==")
	var scripts: Array[String] = []
	_collect("res://", ".gd", scripts)
	var sources: Dictionary = {}
	for p in scripts:
		sources[p] = FileAccess.get_file_as_string(p)
		var s: Script = load(p) as Script
		check(s != null and s.can_instantiate(), "compiles " + p)

	print("")
	print("== 2. Names don't clash with Godot's own classes ==")
	var re: RegEx = RegEx.new()
	re.compile("(?m)^class_name\\s+(\\w+)")
	for p in sources.keys():
		for m in re.search_all(str(sources[p])):
			var cn: String = m.get_string(1)
			check(not ClassDB.class_exists(cn), "class_name %s is free" % cn, "Godot already has a class called %s (%s)" % [cn, p])
	for prop in ProjectSettings.get_property_list():
		var pn: String = str((prop as Dictionary).get("name", ""))
		if pn.begins_with("autoload/"):
			var an: String = pn.substr(9)
			check(not ClassDB.class_exists(an), "autoload name %s is free" % an)
			check(get_node_or_null("/root/" + an) != null, "autoload %s is running" % an, "its script probably failed to compile")

	print("")
	print("== 3. Files the code points at exist ==")
	var rp: RegEx = RegEx.new()
	rp.compile("res://[A-Za-z0-9_./-]+\\.(png|json|tscn|svg|gd)")
	var seen: Dictionary = {}
	var missing: Array[String] = []
	for p in sources.keys():
		for m in rp.search_all(str(sources[p])):
			var path: String = m.get_string()
			if seen.has(path):
				continue
			seen[path] = true
			if not (ResourceLoader.exists(path) or FileAccess.file_exists(path)):
				missing.append(path)
	check(missing.is_empty(), "all %d referenced files exist" % seen.size(), ", ".join(PackedStringArray(missing)))
	var data_files: Array[String] = []
	_collect("res://data", ".json", data_files)
	for p in data_files:
		check(JSON.parse_string(FileAccess.get_file_as_string(p)) != null, "valid JSON " + p)

	var gs: Script = load(GAME_TEST) as Script
	if gs == null or not gs.can_instantiate():
		check(false, "gameplay tests load", "fix the compile errors listed above first")
	else:
		var game: Node = gs.new() as Node
		game.set("r", self)
		add_child(game)
		var steps: Array = game.call("steps")
		for st in steps:
			var step: Array = st
			print("")
			print("== " + str(step[0]) + " ==")
			game.set("step_finished", false)
			game.call(str(step[0]))
			var t0: int = Time.get_ticks_msec()
			while not bool(game.get("step_finished")):
				await get_tree().process_frame
				if Time.get_ticks_msec() - t0 > int(step[1]):
					check(false, str(step[0]) + " ran to the end", "stopped early: script error or hang, see the ERROR lines just above")
					break
			Engine.time_scale = 1.0
	_finish()


func _finish() -> void:
	_restore()
	print("")
	print("RESULT: %d passed, %d failed" % [passed, failed])
	for f in _failures:
		print("  failed: " + f)
	get_tree().quit(1 if failed > 0 else 0)


func _on_watchdog() -> void:
	check(false, "self-test finished within %d s" % int(WATCHDOG_SEC), "watchdog fired")
	_finish()


func _collect(dir: String, ext: String, out: Array[String]) -> void:
	var da: DirAccess = DirAccess.open(dir)
	if da == null:
		return
	da.list_dir_begin()
	var fn: String = da.get_next()
	while fn != "":
		var full: String = dir.path_join(fn)
		if da.current_is_dir():
			if not fn.begins_with(".") and fn != "addons" and fn != "builds":
				_collect(full, ext, out)
		elif fn.ends_with(ext):
			out.append(full)
		fn = da.get_next()
	da.list_dir_end()


## Your real desktop save/settings are moved aside during the test and put back afterwards.
func _backup() -> void:
	for p in BACKUP_FILES:
		var ps: String = str(p)
		if FileAccess.file_exists(ps):
			_backups[ps] = FileAccess.get_file_as_bytes(ps)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ps))
		else:
			_backups[ps] = null


func _restore() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("game_active", false)
	for ps in _backups.keys():
		var path: String = str(ps)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		var data: Variant = _backups[ps]
		if data is PackedByteArray:
			var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
			if f != null:
				f.store_buffer(data)
				f.close()
	_backups.clear()
	note("your desktop save and settings were restored")
