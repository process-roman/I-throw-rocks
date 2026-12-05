class_name CliffDef
extends Resource
## One career cliff: its look, its water, its target ring and its three star goals.

@export var id := ""
@export var name := ""
@export var height := 10.0
@export_multiline var postcard := ""    ## the line on its postcard in the album
@export_group("Water and throw")
@export var sidearm := false            ## crouched low release (skipping ledges)
@export var ice := false                ## thin ice covers the water
@export var clear := true               ## see-through water with a visible bottom
@export var chop := 0.3
@export var wind := 0.7                 ## wind strength multiplier
@export var target_distance := 20.0     ## the orange ring, metres out
@export var target_x := 0.0
@export var pallet_distance := 0.0      ## a floating pallet this far out (0 = none)
@export var finale := false
@export_group("Look")
@export var sky_top := Color(0.32, 0.52, 0.78)
@export var sky_horizon := Color(0.86, 0.84, 0.78)
@export var water_deep := Color(0.05, 0.22, 0.24)
@export var water_shallow := Color(0.16, 0.42, 0.40)
@export var rock_color := Color(0.52, 0.47, 0.42)
@export var props := ""                 ## "quarry", "pines", "boathouse", "lookout"
@export_group("Goals")
@export var goals: Array[GoalDef] = []


## The dictionary the world builder and the throw code read.
func world_dict() -> Dictionary:
	return {
		"id": id, "name": name, "h": height, "sidearm": sidearm, "ice": ice, "clear": clear and not ice,
		"chop": chop, "wind": wind, "sky_top": sky_top, "sky_horizon": sky_horizon, "water_deep": water_deep,
		"water_shallow": water_shallow, "rock_color": rock_color, "props": props,
	}
