extends Node
## Clock 06:00 -> 24:00, day length from data, day/night tint (01 section 3.1).

const DAY_START: float = 360.0
const DAY_END: float = 1440.0

var time_minutes: float = DAY_START
var running: bool = false
var _pause_reasons: Dictionary = {}
var _last_emitted: int = -1


func day_length_sec() -> float:
	return maxf(30.0, GameData.price("day_length_sec", 480.0))


func _process(delta: float) -> void:
	if not running or is_paused():
		return
	time_minutes += delta * (DAY_END - DAY_START) / day_length_sec()
	var m: int = int(time_minutes)
	if m != _last_emitted:
		_last_emitted = m
		EventBus.time_changed.emit(m)
	if time_minutes >= DAY_END:
		EventBus.toast.emit("You fell asleep in the field...")
		sleep_now()


func pause(reason: String = "generic") -> void:
	_pause_reasons[reason] = true


func resume(reason: String = "generic") -> void:
	_pause_reasons.erase(reason)


func is_paused() -> bool:
	return not _pause_reasons.is_empty()


## Paused for anything other than an open chat (menus, day summary). Villagers freeze too.
func is_hard_paused() -> bool:
	for k in _pause_reasons.keys():
		if str(k) != "chat":
			return true
	return false


func start() -> void:
	running = true
	_pause_reasons.clear()


## Ends the day: crops grow, bin pays out, autosave. Time stays paused until the summary is closed.
func sleep_now() -> void:
	var finished_day: int = WorldState.day
	var summary: Dictionary = WorldState.end_day()
	time_minutes = DAY_START
	_last_emitted = -1
	pause("summary")
	EventBus.player_action.emit("sleep")
	EventBus.day_ended.emit(finished_day, summary)
	EventBus.day_started.emit(WorldState.day)
	SaveManager.save_game()


func hour() -> int:
	return int(time_minutes / 60.0)


func clock_string() -> String:
	var m: int = int(time_minutes)
	return "%02d:%02d" % [int(m / 60) % 24, m % 60]


func is_night() -> bool:
	return time_minutes >= 1170.0


var _KEYS: Array[float] = [360.0, 450.0, 1020.0, 1140.0, 1230.0, 1440.0]
var _COLS: Array[Color] = [
	Color(1.0, 0.86, 0.76), Color(1, 1, 1), Color(1, 1, 1),
	Color(1.0, 0.8, 0.62), Color(0.52, 0.55, 0.8), Color(0.38, 0.42, 0.66),
]


func tint() -> Color:
	var t: float = time_minutes
	var col: Color = _COLS[_COLS.size() - 1]
	for i in range(_KEYS.size() - 1):
		if t >= _KEYS[i] and t <= _KEYS[i + 1]:
			col = _COLS[i].lerp(_COLS[i + 1], (t - _KEYS[i]) / (_KEYS[i + 1] - _KEYS[i]))
			break
	if WorldState.weather == "rainy":
		col = col * Color(0.82, 0.86, 0.95)
	return col
