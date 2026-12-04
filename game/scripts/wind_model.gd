class_name WindModel
extends RefCounted
## Wind for one throw. World axes: +X is the thrower's right, -Z is out to sea (the throw direction),
## so a positive Z component is a headwind.

var base := Vector3.ZERO
var gust_amp := 0.35
var gust_phase := 0.0
## High cliffs get a second, crosswind layer in the lower half of the fall.
var lower := Vector3.ZERO
var layer_height := 0.0


static func make_random(rng: RandomNumberGenerator, strength: float, cliff_height: float) -> WindModel:
	var w := WindModel.new()
	var ang := rng.randf_range(-PI, PI)
	w.base = Vector3(cos(ang), 0.0, sin(ang)) * rng.randf_range(0.15, 1.0) * strength
	w.gust_phase = rng.randf_range(0.0, TAU)
	if cliff_height > 100.0:
		w.layer_height = cliff_height * 0.5
		w.lower = Vector3(rng.randf_range(-1.0, 1.0), 0.0, 0.0) * strength * 0.6
	return w


func at(height: float, t: float) -> Vector3:
	var g := 1.0 + gust_amp * sin(t * 1.7 + gust_phase) + 0.2 * sin(t * 3.1 + gust_phase * 2.0)
	var v := base * g
	if layer_height > 0.0 and height < layer_height:
		v += lower
	return v


func speed() -> float:
	return base.length()


func describe() -> String:
	var s := base.length()
	if s < 0.3:
		return "calm"
	var parts := PackedStringArray()
	if absf(base.z) > s * 0.38:
		parts.append("headwind" if base.z > 0.0 else "tailwind")
	if absf(base.x) > s * 0.38:
		parts.append("from the left" if base.x > 0.0 else "from the right")
	var text := "%.1f m/s %s" % [s, " + ".join(parts)]
	if layer_height > 0.0:
		text += ", crosswind below %d m" % int(layer_height)
	return text
