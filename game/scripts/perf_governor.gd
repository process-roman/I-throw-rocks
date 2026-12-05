class_name PerfGovernor
extends Node
## Picks the graphics level. "high" and "low" are fixed; "auto" starts high and drops to low for the rest
## of the session if the frame rate stays under LOW_FPS for two windows in a row (the target is 60).
## main.gd applies a level: shadows, MSAA, 3D resolution, particle counts, tree density.

signal level_changed(level: String)

const WINDOW := 3.0         # s of real time per measurement
const LOW_FPS := 45.0
const WARMUP := 5.0         # s ignored after start: shader compiles and loading aren't the steady state

var mode := "auto"
var level := "high"
var last_fps := 0.0
var _t := 0.0
var _frames := 0
var _bad := 0
var _alive := 0.0


func set_mode(m: String) -> void:
	mode = m if m in ["auto", "high", "low"] else "auto"
	_t = 0.0
	_frames = 0
	_bad = 0
	if mode == "auto":
		_set_level(level, true)
	else:
		_set_level(mode, true)


func _process(delta: float) -> void:
	var raw := delta / maxf(Engine.time_scale, 0.0001)
	_alive += raw
	if _alive < WARMUP:
		return
	_t += raw
	_frames += 1
	if _t < WINDOW:
		return
	last_fps = float(_frames) / _t
	_t = 0.0
	_frames = 0
	if mode != "auto" or level == "low":
		return
	_bad = _bad + 1 if last_fps < LOW_FPS else 0
	if _bad >= 2:
		_set_level("low")


func _set_level(l: String, force: bool = false) -> void:
	if l == level and not force:
		return
	level = l
	level_changed.emit(level)
