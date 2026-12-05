class_name UpgradeDef
extends Resource
## Arm, Grip or Eye. Each level costs a little more than the last.

@export var id := ""
@export var name := ""
@export_multiline var blurb := ""
@export var costs: PackedInt32Array = PackedInt32Array()   ## pebbles for level 1, 2, ...
@export var per_level := 0.0            ## effect per level (see Career)
@export var unit := ""                  ## how the effect reads, e.g. "+%.1f m/s"


func max_level() -> int:
	return costs.size()
