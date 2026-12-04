class_name FlickAnalyzer
extends RefCounted
## Turns one finger stroke into throw parameters.
## Drag down = wind up, then swipe up and let go = throw. Drag up first = lean over the edge.
## Positions are measured in screen heights, so the feel is the same on every screen size.
##   swipe speed at release -> power
##   swipe direction        -> aim
##   curved swipe           -> spin (the rock curves the way the swipe hooks)
##   letting go at peak finger speed -> clean release (power bonus)

enum Intent { NONE, LEAN, WINDUP }

const WINDUP_MIN := 0.035        # drag down this far to cock the arm
const LEAN_MIN := 0.03           # drag up this far (first) to lean over the edge
const LEAN_FULL := 0.25
const PULL_FULL := 0.22
const MIN_STROKE := 0.10         # forward (upward) stroke needed for a throw
const VEL_WINDOW := 0.035        # seconds used to measure finger speed
const STILL_GRACE := 0.03        # finger may rest this long before lift-off without losing speed
const STILL_FADE := 0.08         # ...then release speed fades to zero over this long
const CLEAN_RATIO := 0.88        # release speed / peak speed needed for a clean release
const MIN_CLEAN_PEAK := 1.5      # screen heights per second
const POWER_MIN_SPEED := 0.8     # screen heights per second -> power 0
const POWER_MAX_SPEED := 5.0     # -> power 1
const MIN_RELEASE_SPEED := 0.3   # slower than this is a drag, not a flick
const AIM_FULL := 0.6            # sideways/forward ratio that gives full aim
const SPIN_GAIN := 6.0

## x, y in screen heights; z = time in seconds.
var samples: Array[Vector3] = []
var _h := 1.0


func begin(pos: Vector2, t: float, screen_h: float) -> void:
	_h = maxf(screen_h, 1.0)
	samples.clear()
	add(pos, t)


func add(pos: Vector2, t: float) -> void:
	var s := Vector3(pos.x / _h, pos.y / _h, t)
	if not samples.is_empty():
		var last := samples[-1]
		if absf(last.x - s.x) < 0.0005 and absf(last.y - s.y) < 0.0005:
			return  # the finger hasn't moved: keep the last real movement for speed
	samples.append(s)


func _lowest_index() -> int:
	var idx := 0
	for i in samples.size():
		if samples[i].y > samples[idx].y:
			idx = i
	return idx


func intent() -> Intent:
	if samples.is_empty():
		return Intent.NONE
	var s0 := samples[0]
	if samples[_lowest_index()].y - s0.y >= WINDUP_MIN:
		return Intent.WINDUP
	var up := 0.0
	for s in samples:
		up = maxf(up, s0.y - s.y)
	if up >= LEAN_MIN:
		return Intent.LEAN
	return Intent.NONE


func lean_amount() -> float:
	if samples.is_empty():
		return 0.0
	return clampf((samples[0].y - samples[-1].y) / LEAN_FULL, 0.0, 1.0)


## How far the arm is cocked right now (0..1).
func pull_amount() -> float:
	if samples.is_empty():
		return 0.0
	return clampf((samples[-1].y - samples[0].y) / PULL_FULL, 0.0, 1.0)


func _velocity(i: int, lo: int) -> Vector2:
	var j := i
	while j > lo and samples[i].z - samples[j].z < VEL_WINDOW:
		j -= 1
	var dt := samples[i].z - samples[j].z
	if dt <= 0.0001:
		return Vector2.ZERO
	return Vector2(samples[i].x - samples[j].x, samples[i].y - samples[j].y) / dt


## release_t: when the finger lifted (it may have rested a moment after the last movement).
func analyze(release_t: float) -> Dictionary:
	var r := {
		"valid": false, "reason": "", "power": 0.0, "peak": 0.0, "release": 0.0, "ratio": 0.0,
		"clean": false, "aim": 0.0, "spin": 0.0, "stroke": 0.0, "duration": 0.0,
	}
	if samples.size() < 3:
		r["reason"] = "Drag down, then flick up"
		return r
	var lo := _lowest_index()
	var start := samples[lo]
	var end := samples[-1]
	var stroke := start.y - end.y
	r["stroke"] = stroke
	r["duration"] = end.z - start.z
	if samples.size() - lo < 3 or stroke < MIN_STROKE:
		r["reason"] = "Flick up further"
		return r

	var peak := 0.0
	for i in range(lo + 1, samples.size()):
		peak = maxf(peak, _velocity(i, lo).length())
	var release := _velocity(samples.size() - 1, lo).length()
	var still := release_t - end.z
	if still > STILL_GRACE:
		release *= clampf(1.0 - (still - STILL_GRACE) / STILL_FADE, 0.0, 1.0)
	r["peak"] = peak
	r["release"] = release
	if release < MIN_RELEASE_SPEED:
		r["reason"] = "Flick, don't drag: let go while moving"
		return r

	var ratio := release / maxf(peak, 0.0001)
	r["ratio"] = ratio
	r["clean"] = ratio >= CLEAN_RATIO and peak >= MIN_CLEAN_PEAK
	r["power"] = clampf((release - POWER_MIN_SPEED) / (POWER_MAX_SPEED - POWER_MIN_SPEED), 0.0, 1.0)

	var chord := Vector2(end.x - start.x, end.y - start.y)
	r["aim"] = clampf((chord.x / maxf(-chord.y, 0.01)) / AIM_FULL, -1.0, 1.0)

	# Spin: how far the stroke bows away from the straight line between its ends.
	# A stroke that bows right ends up heading left, so the rock curves left (negative spin).
	var clen := chord.length()
	var u := chord / maxf(clen, 0.0001)
	var bow := 0.0
	for i in range(lo, samples.size()):
		var d := u.cross(Vector2(samples[i].x - start.x, samples[i].y - start.y))
		if absf(d) > absf(bow):
			bow = d
	r["spin"] = clampf(-bow / maxf(clen, 0.0001) * SPIN_GAIN, -1.0, 1.0)
	r["valid"] = true
	return r
