class_name RockTypes
extends RefCounted
## Rock data. size = radius in metres, flat = vertical squash, vt = terminal velocity (sets air drag),
## curve = how much spin bends the flight, power_mult = how fast it can be thrown compared with a cobble,
## skip = how readily it bounces off the water (0 = never).

const ROCKS := {
	"granite": {
		"name": "Granite cobble", "mass": 2.0, "size": 0.13, "flat": 0.9, "vt": 45.0,
		"curve": 0.6, "power_mult": 1.0, "skip": 0.3, "color": Color(0.55, 0.53, 0.50),
	},
	"basalt": {
		"name": "Basalt boulder", "mass": 6.0, "size": 0.20, "flat": 0.85, "vt": 60.0,
		"curve": 0.25, "power_mult": 0.72, "skip": 0.0, "color": Color(0.22, 0.21, 0.23),
	},
	"river": {
		"name": "River stone", "mass": 0.7, "size": 0.10, "flat": 0.45, "vt": 28.0,
		"curve": 1.2, "power_mult": 1.12, "skip": 1.0, "color": Color(0.66, 0.62, 0.55),
	},
}

## Spit: very light and draggy, so the wind carries it. Used to read the wind.
const SPIT := {"mass": 0.005, "vt": 5.0, "curve": 0.0}
