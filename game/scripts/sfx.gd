extends Node
## Placeholder sound, synthesised in code so the prototype needs no audio files. tools/bake_sfx.gd bakes the
## results into res://audio/baked (a build without them synthesises once and caches in user://). A sound designer replaces these later; what
## this tests is the layering and the timing: thunk + body + spray tail + delayed echo, ice voices,
## wind that rises during the fall, ambience that ducks just before impact, and the friend's grunts.

const RATE := 22050
const VOICES := 16
const CACHE := "user://sfx_cache_v1"
const BAKED := "res://audio/baked"   # pre-made by tools/bake_sfx.gd, so a first launch on a phone is instant
const AMBIENCES := {"lake": "ambient", "dawn": "ambient_dawn", "rain": "ambient_rain"}
const NAMES: Array[String] = [
	"thunk", "body", "spray", "bloop", "plunk", "plip", "smack", "crack", "pew", "boom", "chime",
	"tick", "click", "whoosh", "wind", "ambient", "ambient_dawn", "ambient_rain", "grunt0", "grunt1", "grunt2", "grunt3",
]

var streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _wind: AudioStreamPlayer
var _ambient: AudioStreamPlayer
var _ambient_db := -14.0
var _duck := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1234
	_make_buses()
	_load_or_synth()
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		_players.append(p)
	_wind = _loop("wind", "Sfx", -60.0)
	_ambient = _loop("ambient", "Ambient", _ambient_db)


func _loop(name: String, bus: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = streams[name]
	p.bus = bus
	p.volume_db = db
	add_child(p)
	p.play()
	return p


func _make_buses() -> void:
	for bus_name in ["Sfx", "Ambient", "Echo"]:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus_name)
		AudioServer.set_bus_send(i, "Master")
		if bus_name == "Echo":
			var lp := AudioEffectLowPassFilter.new()
			lp.cutoff_hz = 1100.0
			AudioServer.add_bus_effect(i, lp)
			var rv := AudioEffectReverb.new()
			rv.room_size = 0.85
			rv.wet = 0.45
			rv.dry = 0.7
			AudioServer.add_bus_effect(i, rv)


# ------------------------------------------------------------------ playing

func play(name: String, db: float = 0.0, pitch: float = 1.0, bus: String = "Sfx", delay: float = 0.0) -> void:
	if not streams.has(name):
		return
	if delay > 0.0:
		get_tree().create_timer(delay, true, false, true).timeout.connect(play.bind(name, db, pitch, bus, 0.0))
		return
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = streams[name]
	p.volume_db = db
	p.pitch_scale = maxf(pitch, 0.05)
	p.bus = bus
	p.play()


## The layered impact for a splash kind. energy in J, mass in kg, echo_delay in s (0 = no echo).
## Pitch drops and loudness rises with weight and energy; every play is randomised a little.
func impact(kind: String, energy: float, mass: float, echo_delay: float, slow: float = 1.0) -> void:
	var e := clampf(log(maxf(energy, 1.0)) / log(10.0) / 4.0, 0.0, 1.0)
	var pitch := clampf(1.35 - mass * 0.07 - e * 0.25, 0.55, 1.5) * _rng.randf_range(0.94, 1.06) * slow
	var db := lerpf(-12.0, 0.0, e)
	var main := "body"
	match kind:
		"Rip":
			play("bloop", -2.0, pitch * 0.9)
			play("thunk", db - 14.0, pitch)
			main = "bloop"
		"Kerplunk":
			play("plunk", db + 2.0, pitch * 1.1)
			play("body", db - 8.0, pitch * 1.3)
			main = "plunk"
		"Bellyflop":
			play("smack", db, pitch)
			play("body", db - 4.0, pitch)
			play("spray", db - 10.0, pitch)
			main = "smack"
		"Crown":
			play("thunk", db - 2.0, pitch)
			play("body", db, pitch)
			play("spray", db - 6.0, pitch)
		"Column":
			play("thunk", db, pitch * 0.9)
			play("body", db, pitch * 0.9)
			play("spray", db - 3.0, pitch)
		"Double Crown":
			play("thunk", db + 1.0, pitch * 0.85)
			play("body", db, pitch * 0.9)
			play("body", db - 3.0, pitch * 0.8, "Sfx", 0.35 / slow)
			play("spray", db - 2.0, pitch)
		"Punch-through":
			play("crack", db, pitch * 1.1)
			play("boom", db - 4.0, pitch)
			play("bloop", db - 8.0, pitch * 1.2, "Sfx", 0.08)
			main = "boom"
		"Ice skitter":
			play("crack", db - 8.0, pitch * 1.3)
			play("pew", db, pitch)
			main = "pew"
	if echo_delay > 0.0:
		play(main, db - 13.0, pitch * 0.97, "Echo", echo_delay)


## 0..1 rock speed: the wind rush during the fall rises in pitch and level.
func set_wind(amount: float) -> void:
	if amount <= 0.001:
		_wind.volume_db = -60.0
		return
	_wind.volume_db = lerpf(-30.0, -6.0, clampf(amount, 0.0, 1.0))
	_wind.pitch_scale = lerpf(0.6, 1.8, clampf(amount, 0.0, 1.0))


## Volume setting for a bus, 0..1.
func set_volume(bus: String, linear: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(linear, 0.0001)))
		AudioServer.set_bus_mute(i, linear <= 0.001)
	if bus == "Sfx":
		var e := AudioServer.get_bus_index("Echo")
		if e >= 0:
			AudioServer.set_bus_volume_db(e, linear_to_db(maxf(linear, 0.0001)))


## The background: "lake" (everyone), "dawn" or "rain" (Supporter pack).
func set_ambience(which: String) -> void:
	var n: String = AMBIENCES.get(which, "ambient")
	if _ambient != null and streams.has(n) and _ambient.stream != streams[n]:
		_ambient.stream = streams[n]
		_ambient.play()


## Ambience ducks in the last half second before impact (the beat of silence) and comes back after.
func duck(on: bool) -> void:
	_duck = 1.0 if on else 0.0


func _process(delta: float) -> void:
	var dt := delta / maxf(Engine.time_scale, 0.01)
	var target := _ambient_db - 22.0 * _duck
	_ambient.volume_db = move_toward(_ambient.volume_db, target, dt * (80.0 if _duck > 0.0 else 12.0))


# ------------------------------------------------------------------ synthesis

func _load_or_synth() -> void:
	DirAccess.make_dir_recursive_absolute(CACHE)
	for n in NAMES:
		var baked := "%s/%s.res" % [BAKED, n]
		if ResourceLoader.exists(baked):
			streams[n] = load(baked)
			continue
		var path := "%s/%s.res" % [CACHE, n]
		if ResourceLoader.exists(path):
			var s := ResourceLoader.load(path) as AudioStreamWAV
			if s != null:
				streams[n] = s
				continue
		var loop := n == "wind" or n.begins_with("ambient")
		var wav := _wav(call("_s_" + n), loop)
		streams[n] = wav
		ResourceSaver.save(wav, path)


func _wav(b: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var fade := int(RATE * 0.15) if loop else 0
	if loop:
		# crossfade the tail into the head so the loop has no click
		var n := b.size()
		for i in fade:
			var w := float(i) / float(fade)
			b[n - fade + i] = b[n - fade + i] * (1.0 - w) + b[i] * w
	var peak := 0.0001
	for x in b:
		peak = maxf(peak, absf(x))
	var bytes := PackedByteArray()
	bytes.resize(b.size() * 2)
	for i in b.size():
		bytes.encode_s16(i * 2, int(clampf(b[i] / peak * 0.9, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = fade
		w.loop_end = b.size()
	return w


func _buf(sec: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(sec * RATE))
	return b


func _n() -> float:
	return _rng.randf() * 2.0 - 1.0


static func _a(hz: float) -> float:
	return 1.0 - exp(-TAU * hz / RATE)


func _s_thunk() -> PackedFloat32Array:
	var b := _buf(0.55)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph += TAU * (45.0 + 120.0 * exp(-t * 9.0)) / RATE
		b[i] = sin(ph) * exp(-t * 7.0) * minf(t * 400.0, 1.0) + _n() * exp(-t * 90.0) * 0.35
	return b


func _s_body() -> PackedFloat32Array:
	var b := _buf(0.9)
	var hi := 0.0
	var lo := 0.0
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var x := _n()
		hi += (x - hi) * _a(2600.0)
		lo += (x - lo) * _a(350.0)
		ph += TAU * (120.0 + 140.0 * exp(-t * 3.0)) / RATE
		b[i] = (hi - lo) * minf(t * 150.0, 1.0) * exp(-t * 4.0) * 2.0 + sin(ph) * exp(-t * 8.0) * 0.3
	return b


func _s_spray() -> PackedFloat32Array:
	var b := _buf(1.6)
	var lo := 0.0
	var drop := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var x := _n()
		lo += (x - lo) * _a(1800.0)
		if _rng.randf() < 0.0025 * exp(-t * 1.5):
			drop = _rng.randf_range(0.3, 0.7)
		drop *= 0.985
		b[i] = (x - lo) * minf(t * 30.0, 1.0) * exp(-t * 2.2) * 0.6 + drop * _n()
	return b


func _s_bloop() -> PackedFloat32Array:
	var b := _buf(0.4)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph += TAU * (90.0 + 300.0 * smoothstep(0.0, 0.09, t)) / RATE
		b[i] = sin(ph) * minf(t * 300.0, 1.0) * exp(-t * 11.0) + _n() * exp(-t * 200.0) * 0.1
	return b


func _s_plunk() -> PackedFloat32Array:
	var b := _buf(0.35)
	var ph := 0.0
	var lo := 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph += TAU * (230.0 + 170.0 * exp(-t * 30.0)) / RATE
		lo += (_n() - lo) * _a(900.0)
		b[i] = sin(ph) * minf(t * 400.0, 1.0) * exp(-t * 16.0) + lo * exp(-t * 30.0) * 0.6
	return b


func _s_plip() -> PackedFloat32Array:
	var b := _buf(0.12)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph += TAU * (900.0 + 900.0 * minf(t / 0.04, 1.0)) / RATE
		b[i] = sin(ph) * exp(-t * 45.0) + _n() * exp(-t * 300.0) * 0.4
	return b


func _s_smack() -> PackedFloat32Array:
	var b := _buf(0.6)
	var lo := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var x := _n()
		lo += (x - lo) * _a(800.0)
		b[i] = x * exp(-t * 30.0) + lo * exp(-t * 8.0) * 0.8 + sin(TAU * 80.0 * t) * exp(-t * 15.0) * 0.5
	return b


func _s_crack() -> PackedFloat32Array:
	var b := _buf(0.45)
	var times := PackedFloat32Array()
	for k in 7:
		times.append(_rng.randf_range(0.0, 0.22))
	times.sort()
	for i in b.size():
		var t := float(i) / RATE
		var s := 0.0
		for c in times:
			if t >= c:
				var dt := t - c
				s += _n() * exp(-dt * 500.0) + sin(TAU * 2300.0 * dt) * exp(-dt * 45.0) * 0.4
		b[i] = s
	return b


## Singing thin ice: the "pew" is a dispersive chirp (high frequencies arrive first), heard three times.
func _s_pew() -> PackedFloat32Array:
	var b := _buf(0.7)
	var delays := [0.0, 0.11, 0.24]
	var amps := [1.0, 0.6, 0.35]
	for i in b.size():
		var t := float(i) / RATE
		var s := 0.0
		for k in 3:
			var tt: float = t - float(delays[k])
			if tt < 0.0:
				continue
			var phase := TAU * (250.0 * tt + 3200.0 * (1.0 - exp(-14.0 * tt)) / 14.0)
			s += sin(phase) * exp(-tt * 7.0) * float(amps[k]) * minf(tt * 2000.0, 1.0)
		b[i] = s
	return b


func _s_boom() -> PackedFloat32Array:
	var b := _buf(1.6)
	var lo := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lo += (_n() - lo) * _a(140.0)
		b[i] = (lo * 4.0 + sin(TAU * 48.0 * t) * 0.6) * minf(t * 40.0, 1.0) * exp(-t * 2.2)
	return b


func _s_chime() -> PackedFloat32Array:
	var b := _buf(2.0)
	var partials := [[880.0, 1.0], [1318.5, 0.6], [1768.8, 0.45], [2637.0, 0.3], [3555.2, 0.18]]
	for i in b.size():
		var t := float(i) / RATE
		var s := 0.0
		for k in partials.size():
			var f: float = partials[k][0]
			var a: float = partials[k][1]
			s += sin(TAU * f * t) * a * exp(-t * (1.8 + float(k) * 0.7))
			var t2 := t - 0.12
			if t2 > 0.0:
				s += sin(TAU * f * 1.3348 * t2) * a * 0.8 * exp(-t2 * (1.8 + float(k) * 0.7))
		b[i] = s * minf(t * 800.0, 1.0)
	return b


func _s_tick() -> PackedFloat32Array:
	var b := _buf(0.035)
	for i in b.size():
		var t := float(i) / RATE
		b[i] = sin(TAU * 2600.0 * t) * exp(-t * 140.0)
	return b


func _s_click() -> PackedFloat32Array:
	var b := _buf(0.025)
	var lo := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var x := _n()
		lo += (x - lo) * _a(2000.0)
		b[i] = (x - lo) * exp(-t * 400.0)
	return b


func _s_whoosh() -> PackedFloat32Array:
	var b := _buf(0.35)
	var lo := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lo += (_n() - lo) * _a(400.0 + 2600.0 * t / 0.35)
		b[i] = lo * pow(sin(PI * t / 0.35), 2.0)
	return b


func _s_wind() -> PackedFloat32Array:
	var b := _buf(2.5)
	var lo := 0.0
	var mid := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var x := _n()
		lo += (x - lo) * _a(500.0)
		mid += (x - mid) * _a(1500.0)
		b[i] = (lo + (mid - lo) * 0.3) * (0.75 + 0.25 * sin(TAU * t * 2.0 / 2.5))
	return b


func _s_ambient() -> PackedFloat32Array:
	var b := _buf(5.0)
	var brown := 0.0
	var lo := 0.0
	var hiss := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var x := _n()
		brown = brown * 0.995 + x * 0.05
		lo += (brown - lo) * _a(400.0)
		hiss += (x - hiss) * _a(3000.0)
		var swell := 0.45 + 0.55 * pow(sin(PI * t * 2.0 / 5.0), 2.0)
		b[i] = lo * swell * 3.0 + hiss * 0.04
	return b


## Supporter ambience: the lake bed plus a dawn chorus of little two-note chirps.
func _s_ambient_dawn() -> PackedFloat32Array:
	var b := _s_ambient()
	var n := b.size()
	for k in 26:
		var at := int(_rng.randf() * (n - RATE))
		var f := _rng.randf_range(2600.0, 4800.0)
		var notes := _rng.randi_range(2, 4)
		var amp := _rng.randf_range(0.08, 0.22)
		for j in notes:
			var start := at + j * int(RATE * 0.11)
			var len := int(RATE * 0.07)
			var ph := 0.0
			var fj := f * (1.0 + 0.12 * float(j % 2))
			for i in len:
				if start + i >= n:
					break
				var u := float(i) / float(len)
				ph += TAU * fj * (1.0 + 0.25 * (1.0 - u)) / RATE
				b[start + i] += sin(ph) * sin(PI * u) * amp
	return b


## Supporter ambience: soft rain hiss with drips on the water.
func _s_ambient_rain() -> PackedFloat32Array:
	var b := _buf(5.0)
	var hiss := 0.0
	var lo := 0.0
	for i in b.size():
		var x := _n()
		hiss += (x - hiss) * _a(2400.0)
		lo += (x - lo) * _a(300.0)
		b[i] = hiss * 0.35 + lo * 0.6
	for k in 140:
		var at := int(_rng.randf() * (b.size() - 2000))
		var f := _rng.randf_range(900.0, 2200.0)
		var amp := _rng.randf_range(0.05, 0.2)
		for i in 1500:
			var t := float(i) / RATE
			b[at + i] += sin(TAU * f * t * (1.0 + t * 6.0)) * exp(-t * 60.0) * amp
	return b


## Friend grunts: a sawtooth voice through two formant resonators. mood 0 "hm" .. 3 "OHHHH!".
func _voice(sec: float, f0: Callable, f1: float, f2: float, vib: float) -> PackedFloat32Array:
	var b := _buf(sec)
	var ph := 0.0
	var r1 := [0.0, 0.0]
	var r2 := [0.0, 0.0]
	for i in b.size():
		var t := float(i) / RATE
		var f: float = f0.call(t / sec)
		f *= 1.0 + sin(TAU * 6.0 * t) * vib
		ph = fmod(ph + f / RATE, 1.0)
		var x := (ph * 2.0 - 1.0) + _n() * 0.05
		var env := minf(t / 0.03, 1.0) * minf((sec - t) / 0.12, 1.0)
		b[i] = (_reso(x, f1, 90.0, r1) + _reso(x, f2, 120.0, r2) * 0.6) * env
	return b


static func _reso(x: float, f: float, bw: float, s: Array) -> float:
	var r := exp(-PI * bw / RATE)
	var y := (1.0 - r) * x + 2.0 * r * cos(TAU * f / RATE) * float(s[0]) - r * r * float(s[1])
	s[1] = s[0]
	s[0] = y
	return y


func _s_grunt0() -> PackedFloat32Array:
	return _voice(0.35, func(u: float) -> float: return 115.0 - 15.0 * u, 300.0, 1000.0, 0.0)


func _s_grunt1() -> PackedFloat32Array:
	return _voice(0.3, func(u: float) -> float: return 140.0 + 30.0 * u, 500.0, 1200.0, 0.0)


func _s_grunt2() -> PackedFloat32Array:
	return _voice(0.7, func(u: float) -> float: return 150.0 + 60.0 * sin(PI * u), 550.0, 900.0, 0.01)


func _s_grunt3() -> PackedFloat32Array:
	return _voice(1.4, func(u: float) -> float: return 190.0 + 110.0 * sin(PI * minf(u * 1.6, 1.0)) - 40.0 * u, 650.0, 1050.0, 0.025)
