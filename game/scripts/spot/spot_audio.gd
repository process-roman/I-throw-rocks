class_name SpotAudio
extends Node
## The sound of a spot, all real recordings (Freesound, CC0): lake ambience with birds, the throw, the
## splash (picked and pitched by size: a pebble plips high, the boulder booms low), the dip under water
## and the bubbles. Everything in the world goes through the "World" bus, which a low-pass filter muffles
## while the camera is under water.

const DIR := "res://assets/sounds/"
## name: [file, start (s, where the sound really begins), length to play (s)]
const CLIPS := {
	"plop_a": ["plop_a.ogg", 2.33, 1.4],
	"plop_b": ["plop_b.ogg", 0.93, 1.4],
	"splash_a": ["splash_rock_a.ogg", 0.0, 2.6],
	"splash_b": ["splash_rock_b.ogg", 0.05, 2.1],
	"series_1": ["rocks_thrown_series.ogg", 0.1, 2.2],
	"series_2": ["rocks_thrown_series.ogg", 2.62, 2.1],
	"series_3": ["rocks_thrown_series.ogg", 5.02, 2.5],
	"series_4": ["rocks_thrown_series.ogg", 7.82, 2.6],
	"series_5": ["rocks_thrown_series.ogg", 10.82, 2.6],
	"boom": ["water_explosion.ogg", 0.0, 2.0],
	"dip": ["underwater_dip.ogg", 3.18, 0.94],
	"bubbles": ["underwater_bubble.ogg", 0.0, 2.95],
	"bubbles_short": ["bubbles_short.ogg", 0.0, 1.19],
	"whip": ["throw_whip.ogg", 0.07, 0.26],
	"swoosh": ["swoosh.ogg", 0.0, 1.0],
	"knock": ["stone_knock.ogg", 0.0, 0.66],
}
const AMBIENCE := "amb_lake_birds_loop.ogg"

var muted := false
var _amb: AudioStreamPlayer
var _bus := 0
var _streams := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_bus = _ensure_bus()
	_amb = AudioStreamPlayer.new()
	var s: AudioStream = load(DIR + AMBIENCE)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	_amb.stream = s
	_amb.bus = "World"
	_amb.volume_db = -13.0
	add_child(_amb)
	if not muted:
		_amb.play(_rng.randf_range(0.0, 120.0))


static func _ensure_bus() -> int:
	var i := AudioServer.get_bus_index("World")
	if i != -1:
		return i
	AudioServer.add_bus()
	i = AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, "World")
	AudioServer.set_bus_send(i, "Master")
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 600.0
	lp.resonance = 0.8
	AudioServer.add_bus_effect(i, lp, 0)
	var rv := AudioEffectReverb.new()
	rv.room_size = 0.7
	rv.damping = 0.6
	rv.wet = 0.3
	rv.dry = 0.9
	AudioServer.add_bus_effect(i, rv, 1)
	AudioServer.set_bus_effect_enabled(i, 0, false)
	AudioServer.set_bus_effect_enabled(i, 1, false)
	return i


var _gain := 0.0   # extra gain for the next splash (quieter far-off splashes)


func set_underwater(on: bool) -> void:
	AudioServer.set_bus_effect_enabled(_bus, 0, on)
	AudioServer.set_bus_effect_enabled(_bus, 1, on)
	if _amb != null:
		_amb.volume_db = -20.0 if on else -13.0


## Plays a clip from its real start for its length, then fades it out.
func play(clip: String, gain_db: float = 0.0, pitch: float = 1.0, delay: float = 0.0) -> void:
	if muted or not CLIPS.has(clip):
		return
	var c: Array = CLIPS[clip]
	var p := AudioStreamPlayer.new()
	p.stream = _stream(c[0])
	p.bus = "World"
	p.volume_db = gain_db + _gain
	p.pitch_scale = pitch
	add_child(p)
	var tw := create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_callback(p.play.bind(float(c[1])))
	var dur := float(c[2]) / pitch
	tw.tween_interval(maxf(dur - 0.18, 0.02))
	tw.tween_property(p, "volume_db", -50.0, 0.18)
	tw.tween_callback(p.queue_free)


func _stream(file: String) -> AudioStream:
	if not _streams.has(file):
		_streams[file] = load(DIR + file)
	return _streams[file]


func _pick(names: Array) -> String:
	return names[_rng.randi() % names.size()]


func throw_sound(rock: Dictionary, power: float) -> void:
	match rock["id"]:
		"boulder":
			play("knock", -2.0, 0.55)
			play("swoosh", -8.0, 0.6, 0.35)
		"big":
			play("whip", -6.0, 0.8)
		_:
			play("whip", -8.0 + power * 4.0, _rng.randf_range(1.05, 1.25) * (1.15 if rock["id"] == "pebble" else 1.0))


## The splash, by kind. Bigger = lower and louder; the column of water falling back gets its own splash.
func splash(kind: String, size: float, gain: float = 0.0) -> void:
	var v := _rng.randf_range(0.95, 1.05)
	_gain = gain
	match kind:
		"Plip":
			play(_pick(["plop_a", "plop_b"]), -4.0, 1.22 * v)
		"Bloop":
			play(_pick(["plop_a", "plop_b"]), -2.0, 0.98 * v)
			play(_pick(["series_1", "series_2"]), -10.0, 1.1 * v)
		"Crown":
			play("splash_b", -1.0, 0.95 * v)
			play(_pick(["series_3", "series_4", "series_5"]), -7.0, 0.92 * v)
			play(_pick(["plop_a", "plop_b"]), -9.0, 0.8, 0.55)
		"Column":
			play("splash_a", 0.0, 0.85 * v)
			play("boom", -6.0, 1.0)
			play("series_5", -6.0, 0.8, 0.9)
		_:
			play("boom", 2.0, 0.78 * v)
			play("splash_b", -1.0, 0.62)
			play("splash_a", -3.0, 0.7, 1.1)
			play("series_4", -6.0, 0.7, 1.6)
	_gain = 0.0


func dip() -> void:
	play("dip", -3.0, 1.0)
	play(_pick(["bubbles", "bubbles_short"]), -7.0, _rng.randf_range(0.85, 1.0), 0.15)


func thud(size: float) -> void:
	play("knock", -4.0 + size * 1.5, 0.42)
