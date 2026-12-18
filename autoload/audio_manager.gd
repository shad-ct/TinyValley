extends Node
## Tiny synthesized SFX and a soft music-box loop, so the game ships with zero audio files.

var _sfx: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _next: int = 0
var _duck: bool = false


func _ready() -> void:
	for i in 5:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_sfx["tap"] = _tone(880.0, 990.0, 0.05, 0.0, 0.25)
	_sfx["till"] = _tone(160.0, 90.0, 0.12, 0.6, 0.45)
	_sfx["plant"] = _tone(520.0, 780.0, 0.10, 0.1, 0.35)
	_sfx["water"] = _tone(900.0, 500.0, 0.18, 0.5, 0.25)
	_sfx["harvest"] = _tone(600.0, 1200.0, 0.14, 0.0, 0.35)
	_sfx["coin"] = _tone(1320.0, 1760.0, 0.16, 0.0, 0.3)
	_sfx["pop"] = _tone(700.0, 900.0, 0.06, 0.0, 0.3)
	_sfx["door"] = _tone(220.0, 160.0, 0.2, 0.3, 0.35)
	_sfx["bad"] = _tone(220.0, 180.0, 0.12, 0.0, 0.3)
	_sfx["purr"] = _purr_tone()
	_music = AudioStreamPlayer.new()
	add_child(_music)
	_music.stream = _music_loop()
	EventBus.settings_changed.connect(_apply_volume)
	EventBus.chat_opened.connect(_on_chat_opened)
	EventBus.chat_closed.connect(_on_chat_closed)
	_apply_volume()
	_music.play()


func _on_chat_opened(_id: String) -> void:
	_duck = true
	_apply_volume()


func _on_chat_closed(_id: String) -> void:
	_duck = false
	_apply_volume()


func play_sfx(id: String) -> void:
	if not _sfx.has(id) or Settings.f("sfx") <= 0.01:
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sfx[id]
	p.volume_db = linear_to_db(Settings.f("sfx"))
	p.pitch_scale = randf_range(0.95, 1.05)
	p.play()


func _apply_volume() -> void:
	var v: float = Settings.f("music") * (0.35 if _duck else 1.0)
	_music.volume_db = linear_to_db(maxf(v * 0.5, 0.0001))
	_music.stream_paused = v <= 0.01


func _tone(f0: float, f1: float, dur: float, noise: float, vol: float) -> AudioStreamWAV:
	var rate: int = 22050
	var n: int = int(rate * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	var phase: float = 0.0
	for i in n:
		var t: float = float(i) / float(n)
		phase += TAU * lerpf(f0, f1, t) / float(rate)
		var s: float = sin(phase) * (1.0 - noise) + randf_range(-1.0, 1.0) * noise
		var env: float = minf(1.0, t * 25.0) * (1.0 - t)
		data.encode_s16(i * 2, int(clampf(s * env * vol, -1.0, 1.0) * 32767.0))
	var w: AudioStreamWAV = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


func _purr_tone() -> AudioStreamWAV:
	var rate: int = 22050
	var dur: float = 0.36
	var n: int = int(rate * dur)
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t: float = float(i) / float(n)
		var sec: float = float(i) / float(rate)
		var mod: float = 0.5 + 0.5 * sin(TAU * 24.0 * sec)
		var s: float = sin(TAU * 105.0 * sec) * mod * 0.22
		var env: float = minf(1.0, t * 8.0) * (1.0 - t)
		data.encode_s16(i * 2, int(clampf(s * env, -1.0, 1.0) * 32767.0))
	var w: AudioStreamWAV = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w


func _music_loop() -> AudioStreamWAV:
	var rate: int = 16000
	var notes: Array[float] = [392.0, 440.0, 523.25, 587.33, 523.25, 440.0, 392.0, 329.63,
		349.23, 392.0, 440.0, 523.25, 440.0, 392.0, 349.23, 293.66]
	var note_len: int = int(rate * 0.6)
	var n: int = note_len * notes.size()
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	for k in notes.size():
		var f: float = notes[k]
		for j in note_len:
			var t: float = float(j) / float(rate)
			var env: float = exp(-t * 3.0)
			var s: float = (sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)) * env * 0.18
			data.encode_s16((k * note_len + j) * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	var w: AudioStreamWAV = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w
