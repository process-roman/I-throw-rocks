class_name RockTypes
extends RefCounted
## Rock data as dictionaries, built from the RockDef resources in res://content/rocks.
## size = radius in metres, flat = vertical squash, vt = terminal velocity (sets air drag),
## curve = how much spin bends the flight, power_mult = how fast it can be thrown compared with a cobble,
## skip = how readily it bounces off the water (0 = never).

static var ROCKS: Dictionary = {}

## Spit: very light and draggy, so the wind carries it. Used to read the wind.
const SPIT := {"mass": 0.005, "vt": 5.0, "curve": 0.0}


static func _static_init() -> void:
	for r in Content.data().rocks:
		ROCKS[r.id] = r.to_dict()
