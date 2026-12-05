class_name Career
extends RefCounted
## The career on top of the save: stars, pebbles, upgrades, unlocks, the splash journal and records.
## A "visit" is one stay on a cliff: the clean streak, the ice broken, the pallet's load and the
## stuck counter all start again when you arrive. Completed goals stay completed for good.

const PEBBLES_BASE := 3
const PEBBLES_PER_SCORE := 40        # +1 pebble per this many points
const PEBBLES_GOAL := 40
const PEBBLES_NEW_SPLASH := 25
const PEBBLES_PERFECT := 20
const PEBBLES_FIRST_CLEAR := 60
const PALLET_SINK_KG := 6.0
const PALLET_HIT_RADIUS := 1.3       # m from the pallet's middle
const STUCK_THROWS := 10             # throws with no new star before the friend helps
const BASE_PREVIEW := 0.3            # share of the arc shown while winding up, before Eye
const BASE_WOBBLE_DEG := 4.0         # aim wobble at full power, before Grip
const JOURNAL_KINDS: Array[String] = ["Kerplunk", "Crown", "Column", "Double Crown", "Bellyflop", "Rip",
	"Punch-through", "Ice skitter"]

var data: Dictionary
var autosave := true
var cliff: CliffDef
var visit := {}


func _init(from_disk: bool = true) -> void:
	data = SaveGame.load_save() if from_disk else SaveGame.defaults()


func save() -> void:
	if autosave:
		SaveGame.write(data)


# ---------------------------------------------------------------- stars and unlocks

func stars_of(cliff_id: String) -> Array:
	var s: Array = data["stars"].get(cliff_id, [])
	var out := [false, false, false]
	for i in mini(s.size(), 3):
		out[i] = bool(s[i])
	return out


func star_count(cliff_id: String) -> int:
	return stars_of(cliff_id).count(true)


func total_stars() -> int:
	var n := 0
	for id in data["stars"]:
		n += star_count(id)
	return n


func max_stars() -> int:
	var n := 0
	for c in Content.all_cliffs():
		n += c.goals.size()
	return n


func region_unlocked(reg: RegionDef) -> bool:
	return total_stars() >= reg.stars_to_unlock


func cliff_unlocked(cliff_id: String) -> bool:
	var reg := Content.region_of(cliff_id)
	if reg == null or not region_unlocked(reg):
		return false
	var prev := Content.previous_cliff(cliff_id)
	return prev == "" or star_count(prev) >= 1


func rock_unlocked(r: RockDef) -> bool:
	if r.supporter_only and not bool(data.get("supporter", false)):
		return false
	return total_stars() >= r.unlock_stars


func unlocked_rocks() -> Array[RockDef]:
	var out: Array[RockDef] = []
	for r in Content.data().rocks:
		if rock_unlocked(r):
			out.append(r)
	return out


## The cliff to stand on at start: where you were, else the first cliff.
func current_cliff_id() -> String:
	var id: String = data.get("cliff", "")
	if id != "" and Content.cliff(id) != null and cliff_unlocked(id):
		return id
	return Content.all_cliffs()[0].id


## Names of everything that is open now, to spot what a throw just unlocked.
func _open_things() -> Dictionary:
	var out := {}
	for reg in Content.data().regions:
		if region_unlocked(reg):
			out["region:" + reg.id] = "New region: %s" % reg.name
		for c in reg.cliffs:
			if cliff_unlocked(c.id):
				out["cliff:" + c.id] = "New cliff: %s" % c.name
	for r in unlocked_rocks():
		out["rock:" + r.id] = "New rock: %s" % r.name
	return out


# ---------------------------------------------------------------- pebbles and upgrades

func pebbles() -> int:
	return int(data["pebbles"])


func upgrade_level(id: String) -> int:
	return int(data["upgrades"].get(id, 0))


## Pebbles for the next level, or -1 when maxed.
func upgrade_cost(id: String) -> int:
	var u := Content.upgrade(id)
	var lvl := upgrade_level(id)
	if u == null or lvl >= u.max_level():
		return -1
	return u.costs[lvl]


func buy(id: String) -> bool:
	var cost := upgrade_cost(id)
	if cost < 0 or pebbles() < cost:
		return false
	data["pebbles"] = pebbles() - cost
	data["upgrades"][id] = upgrade_level(id) + 1
	save()
	return true


## Arm: extra throw speed, m/s.
func arm_bonus() -> float:
	return float(upgrade_level("arm")) * _per("arm")


## Grip: how much of the full-power aim wobble is left (1 = all of it).
func grip_factor() -> float:
	return maxf(0.0, 1.0 - float(upgrade_level("grip")) * _per("grip"))


## Eye: share of the arc shown while winding up.
func eye_fraction() -> float:
	return minf(1.0, BASE_PREVIEW + float(upgrade_level("eye")) * _per("eye"))


func _per(id: String) -> float:
	var u := Content.upgrade(id)
	return u.per_level if u != null else 0.0


## How an upgrade's effect reads at a level, e.g. "+2.2 m/s throw speed".
func upgrade_effect(id: String, level: int) -> String:
	var u := Content.upgrade(id)
	if u == null:
		return ""
	var v := float(level) * u.per_level
	return u.unit % (v if u.unit.contains("%.") else int(round(v * 100.0)))


# ---------------------------------------------------------------- settings

func setting(key: String) -> Variant:
	return data["settings"].get(key)


func set_setting(key: String, value: Variant) -> void:
	data["settings"][key] = value
	save()


# ---------------------------------------------------------------- throws

## Arriving on a cliff starts a new visit.
func begin_visit(cliff_id: String) -> void:
	cliff = Content.cliff(cliff_id)
	data["cliff"] = cliff_id
	visit = {"streak": 0, "cells": 0, "cell_hist": [], "pallet_kg": 0.0, "pallet_sunk": false, "stuck": 0, "throws": 0}
	save()


## Records and the journal count every throw, career or sandbox. Returns true if the kind is new.
func record(throw: Dictionary) -> bool:
	var kind: String = throw.get("kind", "")
	var journal: Dictionary = data["journal"]
	var is_new := kind in JOURNAL_KINDS and not journal.has(kind)
	if kind in JOURNAL_KINDS:
		journal[kind] = int(journal.get(kind, 0)) + 1
	var rec: Dictionary = data["records"]
	rec["throws"] = int(rec["throws"]) + 1
	rec["distance"] = maxf(float(rec["distance"]), float(throw.get("distance", 0.0)))
	rec["fall"] = maxf(float(rec["fall"]), float(throw.get("fall", 0.0)))
	rec["splash"] = maxf(float(rec["splash"]), float(throw.get("height", 0.0)))
	rec["skips"] = maxi(int(rec["skips"]), int(throw.get("skips", 0)))
	rec["cells"] = int(rec["cells"]) + int(throw.get("cells", 0))
	if throw.get("perfect", false):
		rec["perfects"] = int(rec["perfects"]) + 1
	return is_new


## Counts the pallet's load. Returns true the moment it sinks.
func load_pallet(kg: float) -> bool:
	if visit.get("pallet_sunk", false):
		return false
	visit["pallet_kg"] = float(visit.get("pallet_kg", 0.0)) + kg
	if float(visit["pallet_kg"]) >= PALLET_SINK_KG:
		visit["pallet_sunk"] = true
		return true
	return false


## A career throw has fully landed (any skitter has stopped). Updates the visit, checks the goals and pays out.
## Returns {"goals": [goal indices met], "pebbles", "parts": [[label, n]], "unlocked": [text], "first_clear",
##          "finale_goal": the met goal index that is a finale's showpiece or -1, "hint": friend's help or ""}.
func on_throw(throw: Dictionary) -> Dictionary:
	var ev := {"goals": [], "pebbles": 0, "parts": [], "unlocked": [], "first_clear": false, "finale_goal": -1, "hint": ""}
	if cliff == null:
		return ev
	var before := _open_things()
	visit["throws"] = int(visit["throws"]) + 1
	visit["streak"] = int(visit["streak"]) + 1 if throw.get("clean", false) else 0
	var cells := int(throw.get("cells", 0))
	visit["cells"] = int(visit["cells"]) + cells
	var hist: Array = visit["cell_hist"]
	hist.append(cells)

	var stars := stars_of(cliff.id)
	for i in cliff.goals.size():
		if i < 3 and not stars[i] and GoalCheck.met(cliff.goals[i], throw, visit):
			stars[i] = true
			ev["goals"].append(i)
			if cliff.finale and cliff.goals[i].kind in ["pallet", "ice_cells"]:
				ev["finale_goal"] = i
	data["stars"][cliff.id] = stars

	var parts: Array = [["Throw", PEBBLES_BASE + int(throw.get("score", 0)) / PEBBLES_PER_SCORE]]
	if not ev["goals"].is_empty():
		parts.append(["Goal" if ev["goals"].size() == 1 else "%d goals" % ev["goals"].size(), PEBBLES_GOAL * ev["goals"].size()])
	if throw.get("new_kind", false):
		parts.append(["New splash", PEBBLES_NEW_SPLASH])
	if throw.get("perfect", false):
		parts.append(["Perfect", PEBBLES_PERFECT])
	if stars.count(true) == 3 and not ev["goals"].is_empty() and not data["cleared"].has(cliff.id):
		data["cleared"][cliff.id] = true
		ev["first_clear"] = true
		parts.append(["Cliff cleared", PEBBLES_FIRST_CLEAR])
	var total := 0
	for p: Array in parts:
		total += int(p[1])
	data["pebbles"] = pebbles() + total
	ev["pebbles"] = total
	ev["parts"] = parts

	var after := _open_things()
	for k in after:
		if not before.has(k):
			ev["unlocked"].append(after[k])

	# the relaxing safety net: no fail screens, but after a run of throws with no new star, the friend helps
	if ev["goals"].is_empty() and stars.count(true) < cliff.goals.size():
		visit["stuck"] = int(visit["stuck"]) + 1
		if int(visit["stuck"]) >= STUCK_THROWS:
			visit["stuck"] = 0
			ev["hint"] = next_goal_hint()
	else:
		visit["stuck"] = 0
	save()
	return ev


## The friend's tip for the first goal still open on this cliff.
func next_goal_hint() -> String:
	if cliff == null:
		return ""
	var stars := stars_of(cliff.id)
	for i in cliff.goals.size():
		if not stars[i]:
			return cliff.goals[i].hint
	return ""


## The world remembers: rocks resting on the bottom or frozen into the ice, kept between launches.
func remembered_of(cliff_id: String) -> Array:
	var out: Array = []
	for e: Dictionary in data["remembered"].get(cliff_id, []):
		var p: Array = e.get("pos", [0, 0, 0])
		var r: Array = e.get("rot", [0, 0, 0])
		out.append({"key": e.get("key", "granite"), "frozen": bool(e.get("frozen", false)),
			"pos": Vector3(p[0], p[1], p[2]), "rot": Vector3(r[0], r[1], r[2])})
	return out


func set_remembered(cliff_id: String, list: Array) -> void:
	var out: Array = []
	for e: Dictionary in list:
		var p: Vector3 = e["pos"]
		var r: Vector3 = e["rot"]
		out.append({"key": e["key"], "frozen": e["frozen"], "pos": [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)],
			"rot": [snappedf(r.x, 0.01), snappedf(r.y, 0.01), snappedf(r.z, 0.01)]})
	data["remembered"][cliff_id] = out


## Settings, the Supporter purchase, kept clips and seen tips survive a reset.
func reset() -> void:
	var keep: Dictionary = data["settings"].duplicate()
	var old := data
	data = SaveGame.defaults()
	data["settings"] = keep
	for k in ["supporter", "ads", "tips"]:
		data[k] = old[k]
	for c: Dictionary in old["clips"]:
		if c.get("kept", false):
			data["clips"].append(c)
	save()
