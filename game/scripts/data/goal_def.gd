class_name GoalDef
extends Resource
## One star goal on a cliff. See GoalCheck for what each kind means.
## kind: distance, target, splash_height, splash_kind, skips, streak_clean, fall_time, punch,
##       punch_target, skitter, ice_cells, ice_cells_window, pallet, perfect

@export var kind := "distance"
@export var value := 0.0         ## the number to reach (m, s, skips, cells, throws in a row)
@export var what := ""           ## splash kind for "splash_kind"
@export var window := 0          ## throws, for "ice_cells_window"
@export var text := ""           ## shown on the HUD
@export var hint := ""           ## what the friend says when you're stuck
