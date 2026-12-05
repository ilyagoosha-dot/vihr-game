extends Node
## Простые синтезированные звуки (без файлов).

var _cache: Dictionary = {}
var _players: Array = []
var _engine: AudioStreamPlayer
var enabled: bool = true

func _ready() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -10.0
		add_child(p)
		_players.append(p)
	_engine = AudioStreamPlayer.new()
	_engine.stream = _make(70.0, 1.0, 0.0, true, true)
	_engine.volume_db = -22.0
	add_child(_engine)

func _make(freq: float, dur: float, slide: float, loop: bool = false, saw: bool = false) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		var f := freq + slide * t
		ph += f / rate
		var v: float
		if saw:
			v = (fposmod(ph, 1.0) * 2.0 - 1.0) * 0.5
		else:
			v = sin(ph * TAU) * 0.6 + (0.15 if fposmod(ph, 1.0) < 0.5 else -0.15)
		var env := 1.0 if loop else pow(1.0 - t, 1.6)
		var sv := int(clampf(v * env, -1.0, 1.0) * 32000.0)
		data.encode_s16(i * 2, sv)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w

func play(freq: float, dur: float = 0.12, slide: float = 0.0) -> void:
	if not enabled:
		return
	var key := "%d_%d_%d" % [int(freq), int(dur * 1000), int(slide)]
	if not _cache.has(key):
		_cache[key] = _make(freq, dur, slide)
	for p in _players:
		if not p.playing:
			p.stream = _cache[key]
			p.play()
			return

func engine(on: bool, k: float) -> void:
	if on and not _engine.playing:
		_engine.play()
	elif not on and _engine.playing:
		_engine.stop()
	_engine.pitch_scale = 0.7 + k * 1.3
