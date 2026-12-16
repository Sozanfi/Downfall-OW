extends Node

const SAMPLE_RATE: int = 22050

var muted: bool = false
var _streams: Dictionary = {}
var _players: Array = []
var _next_idx: int = 0

func _ready() -> void:
	for _i in range(6):
		var p := AudioStreamPlayer.new()
		p.volume_db = -5.0
		add_child(p)
		_players.append(p)
	_build_sounds()

func toggle_mute() -> bool:
	muted = not muted
	return muted

func play(sound_name: String) -> void:
	if muted or not _streams.has(sound_name):
		return
	var p: AudioStreamPlayer = _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	p.stream = _streams[sound_name]
	p.play()

func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(round(samples[i] * 32000.0)), -32767, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	wav.data = bytes
	return wav

func _synth_tone(dur: float, f0: float, f1: float, wave: String = "sine", decay: float = 4.0, vol: float = 0.5) -> PackedFloat32Array:
	var n: int = int(dur * float(SAMPLE_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f0 * 100.0)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var prog: float = float(i) / float(maxi(1, n - 1))
		var freq: float = lerp(f0, f1, prog)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = exp(-decay * prog) * minf(1.0, t * 80.0)
		var s: float = 0.0
		if wave == "sine":
			s = sin(phase)
		elif wave == "brass":
			s = sin(phase) * 0.65 + sin(phase * 2.0) * 0.25 + sin(phase * 3.0) * 0.12
		elif wave == "metal":
			s = sin(phase) * 0.5 + sin(phase * 2.76) * 0.3 + sin(phase * 4.12) * 0.2
		elif wave == "noise":
			s = rng.randf_range(-1.0, 1.0) * 0.7 + sin(phase) * 0.3
		out[i] = clampf(s * env * vol, -1.0, 1.0)
	return out

func _concat_notes(notes: Array, wave: String, vol: float) -> AudioStreamWAV:
	var total := PackedFloat32Array()
	for note in notes:
		var seg: PackedFloat32Array = _synth_tone(float(note[0]), float(note[1]), float(note[2]), wave, float(note[3]), vol)
		total.append_array(seg)
	return _make_wav(total)

func _build_sounds() -> void:
	_streams["click"] = _make_wav(_synth_tone(0.055, 620.0, 440.0, "sine", 8.0, 0.28))
	_streams["coin"] = _concat_notes([[0.07, 1320.0, 1320.0, 5.0], [0.13, 1760.0, 1760.0, 5.5]], "metal", 0.38)
	_streams["build"] = _concat_notes([[0.07, 220.0, 120.0, 7.0], [0.09, 340.0, 190.0, 6.0]], "noise", 0.42)
	_streams["horn"] = _concat_notes([[0.22, 196.0, 196.0, 1.8], [0.36, 293.66, 290.0, 2.2]], "brass", 0.44)
	_streams["sword"] = _concat_notes([[0.08, 920.0, 480.0, 6.5], [0.12, 1240.0, 620.0, 5.5]], "metal", 0.42)
	_streams["siege"] = _concat_notes([[0.18, 160.0, 55.0, 3.8], [0.24, 95.0, 38.0, 4.5]], "noise", 0.55)
	_streams["splash"] = _make_wav(_synth_tone(0.26, 360.0, 140.0, "noise", 4.5, 0.38))
	_streams["alert"] = _concat_notes([[0.12, 520.0, 520.0, 3.0], [0.18, 390.0, 360.0, 3.5]], "brass", 0.42)
	_streams["fanfare"] = _concat_notes([
		[0.14, 261.63, 261.63, 2.2],
		[0.14, 329.63, 329.63, 2.2],
		[0.14, 392.00, 392.00, 2.2],
		[0.42, 523.25, 523.25, 2.4]
	], "brass", 0.46)
