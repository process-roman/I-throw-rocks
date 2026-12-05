class_name ThrowScore
extends RefCounted
## Points for one throw, broken into the parts the count-up shows. Placeholder values until the
## Phase 3 economy turns them into pebbles.

const BASE := {
	"Rip": 300, "Double Crown": 220, "Column": 160, "Crown": 100, "Bellyflop": 50, "Kerplunk": 40,
	"Punch-through": 140, "Ice skitter": 70, "Thunk": 120,
}
const STEEP_ENTRY := 20.0   # degrees from vertical a perfect throw must beat


## Hidden criteria: clean release + near-vertical entry + inside the target ring, and it has to go in
## (no skipping across, no skittering off the ice).
static func is_perfect(clean: bool, entry: float, on_target: bool, skips: int, kind: String) -> bool:
	return clean and entry <= STEEP_ENTRY and on_target and skips == 0 and kind != "Ice skitter"


## info: kind, fall (s), skips, clean, on_target, perfect, new_kind.
static func compute(info: Dictionary) -> Dictionary:
	var parts: Array = []
	var kind: String = info.get("kind", "Crown")
	parts.append([kind, int(BASE.get(kind, 50))])
	var fall: float = info.get("fall", 0.0)
	if fall >= 1.0:
		parts.append(["%.1f s fall" % fall, int(round(fall * 15.0))])
	var skips: int = info.get("skips", 0)
	if skips > 0:
		parts.append(["%d skip%s" % [skips, "" if skips == 1 else "s"], 40 * skips + 10 * skips * (skips - 1)])
	if info.get("clean", false):
		parts.append(["Clean release", 50])
	if info.get("on_target", false):
		parts.append(["On target", 150])
	if info.get("perfect", false):
		parts.append(["PERFECT", 500])
	if info.get("new_kind", false):
		parts.append(["New splash", 100])
	var total := 0
	for p: Array in parts:
		total += int(p[1])
	return {"total": total, "parts": parts}
