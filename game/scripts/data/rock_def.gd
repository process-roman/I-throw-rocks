class_name RockDef
extends Resource
## One rock type. The physics fields feed RockFlight and SplashClassifier through to_dict().

@export var id := ""
@export var name := ""
@export_multiline var blurb := ""
@export_group("Physics")
@export var mass := 1.0          ## kg
@export var size := 0.12         ## radius, m
@export var flat := 0.9          ## vertical squash (1 = round)
@export var vt := 45.0           ## terminal velocity, m/s (sets air drag)
@export var curve := 0.5         ## how much spin bends the flight
@export var power_mult := 1.0    ## throw speed compared with a cobble
@export var skip := 0.0          ## how readily it skips (0 = never)
@export_group("Look and unlock")
@export var color := Color(0.55, 0.53, 0.5)
@export var rarity := 1.0        ## weight when the three rocks at your feet are picked
@export var glint := false       ## rare: sparkles when it turns up at your feet
@export var unlock_stars := 0    ## total stars needed before it can turn up
@export var supporter_only := false  ## only turns up for owners of the Supporter pack
@export var glow := false        ## gives off a soft light of its own
## "" normal, "shatter" breaks apart on ice, "float" pops back up, "sleek" enters cleanly (easier Rips)
@export var special := ""


func to_dict() -> Dictionary:
	return {
		"id": id, "name": name, "mass": mass, "size": size, "flat": flat, "vt": vt, "curve": curve,
		"power_mult": power_mult, "skip": skip, "color": color, "rarity": rarity, "glint": glint,
		"unlock_stars": unlock_stars, "special": special, "supporter_only": supporter_only, "glow": glow,
	}
