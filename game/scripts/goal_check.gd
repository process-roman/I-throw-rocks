class_name GoalCheck
extends RefCounted
## Decides whether one throw (plus what has happened on this visit) meets a star goal.
## throw: the landed result from main.gd plus "distance" (m out from the cliff edge), "slide" (m skidded on
## ice) and "cells" (ice cells this throw broke). visit: Career.visit (streak, cells, window, pallet).


static func met(g: GoalDef, throw: Dictionary, visit: Dictionary) -> bool:
	var kind: String = throw.get("kind", "")
	match g.kind:
		"distance":
			return float(throw.get("distance", 0.0)) >= g.value
		"target":
			return bool(throw.get("on_target", false))
		"splash_height":
			return float(throw.get("height", 0.0)) >= g.value
		"splash_kind":
			return kind == g.what
		"skips":
			return int(throw.get("skips", 0)) >= int(g.value)
		"streak_clean":
			return int(visit.get("streak", 0)) >= int(g.value)
		"fall_time":
			return float(throw.get("fall", 0.0)) >= g.value
		"punch":
			return kind == "Punch-through"
		"punch_target":
			return kind == "Punch-through" and bool(throw.get("on_target", false))
		"skitter":
			return kind == "Ice skitter" and float(throw.get("slide", 0.0)) >= g.value
		"ice_cells":
			return int(visit.get("cells", 0)) >= int(g.value)
		"ice_cells_window":
			return window_cells(visit, g.window) >= int(g.value)
		"pallet":
			return bool(visit.get("pallet_sunk", false))
		"perfect":
			return bool(throw.get("perfect", false))
	push_warning("unknown goal kind %s" % g.kind)
	return false


## Cells broken over the last n throws.
static func window_cells(visit: Dictionary, n: int) -> int:
	var hist: Array = visit.get("cell_hist", [])
	var total := 0
	for i in range(maxi(0, hist.size() - n), hist.size()):
		total += int(hist[i])
	return total


## A short "3/10"-style counter for goals that build up over several throws ("" for one-throw goals).
static func progress(g: GoalDef, visit: Dictionary) -> String:
	match g.kind:
		"streak_clean":
			return "%d/%d" % [mini(int(visit.get("streak", 0)), int(g.value)), int(g.value)]
		"ice_cells":
			return "%d/%d" % [mini(int(visit.get("cells", 0)), int(g.value)), int(g.value)]
		"ice_cells_window":
			return "%d/%d" % [mini(window_cells(visit, g.window), int(g.value)), int(g.value)]
		"pallet":
			return "%.0f/%.0f kg" % [minf(float(visit.get("pallet_kg", 0.0)), Career.PALLET_SINK_KG), Career.PALLET_SINK_KG]
	return ""
