class_name JourneySave
extends RefCounted
## Your road trip so far: throws, XP and level, which rocks you can pick, which splashes you've made (and
## your best rank for each), and the goals done at each spot. Saved as JSON in user://.
## Progress shows from the first throw: XP on every throw, a new rock after 3, goals that open the boulder
## and then the road to the next spot.

static var path := "user://journey.json"   # tests point this elsewhere
const XP := {"S": 60, "A": 35, "B": 20, "C": 10}
const LEVEL_XP := 100
const RANK_ORDER := ["C", "B", "A", "S"]

## The stops on the road trip. Only Blue Hollow is built so far.
const SPOTS: Array[Dictionary] = [
	{"id": "blue_hollow", "name": "Blue Hollow", "where": "Flooded quarry  ·  19 m drop", "open": true,
		"teaser": "Deep, clear and dead still. Hear it bloop."},
	{"id": "old_bridge", "name": "Old Bridge", "where": "River gorge  ·  31 m drop", "open": false,
		"teaser": "Drop it off the railing into the green river."},
	{"id": "frozen_pond", "name": "Frozen Pond", "where": "Black ice  ·  2 m throw", "open": false,
		"teaser": "Skim a stone across the ice and hear it sing."},
	{"id": "forest_river", "name": "Forest River", "where": "Mountain pool  ·  9 m drop", "open": false,
		"teaser": "A plunge pool under the falls."},
	{"id": "sea_cliff", "name": "Sea Cliff", "where": "Atlantic  ·  60 m drop", "open": false,
		"teaser": "The big one. Wait for the swell."},
]

## Blue Hollow's goals, in order. Each is checked after every throw.
const GOALS: Array[Dictionary] = [
	{"id": "first", "text": "Drop a rock off the edge"},
	{"id": "plip", "text": "Make a Plip with a pebble"},
	{"id": "rank_a", "text": "Get an A rank"},
	{"id": "crown", "text": "Crown with the Big Rock"},
	{"id": "rank_s", "text": "Get an S rank"},
	{"id": "nuke", "text": "Push the boulder off"},
]
const BOULDER_GOALS := 3     # goals needed before the boulder is yours
const BIG_THROWS := 3        # throws needed for the Big Rock

var throws := 0
var xp := 0
var kinds := {}              # splash kind -> best rank
var ranks := {"S": 0, "A": 0, "B": 0, "C": 0}
var goals := {}              # goal id -> true
var rock := "stone"
var sound := true
var seen_intro := false


static func load_or_new() -> JourneySave:
	var s := JourneySave.new()
	if not FileAccess.file_exists(path):
		return s
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return s
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return s
	s.throws = int(d.get("throws", 0))
	s.xp = int(d.get("xp", 0))
	s.kinds = d.get("kinds", {})
	s.ranks = d.get("ranks", s.ranks)
	s.goals = d.get("goals", {})
	s.rock = String(d.get("rock", "stone"))
	s.sound = bool(d.get("sound", true))
	s.seen_intro = bool(d.get("seen_intro", false))
	return s


func save() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"throws": throws, "xp": xp, "kinds": kinds, "ranks": ranks, "goals": goals, "rock": rock,
		"sound": sound, "seen_intro": seen_intro,
	}))


func level() -> int:
	return 1 + xp / LEVEL_XP


func level_progress() -> float:
	return float(xp % LEVEL_XP) / float(LEVEL_XP)


func goals_done() -> int:
	return goals.size()


func spot_done() -> bool:
	return goals.size() >= GOALS.size()


func is_unlocked(rock_id: String) -> bool:
	match rock_id:
		"big":
			return throws >= BIG_THROWS
		"boulder":
			return goals.size() >= BOULDER_GOALS
	return true


## What you still need for this rock, for the locked chip ("2 more throws").
func unlock_hint(rock_id: String) -> String:
	match rock_id:
		"big":
			var n := BIG_THROWS - throws
			return "%d more throw%s" % [n, "" if n == 1 else "s"]
		"boulder":
			var n := BOULDER_GOALS - goals.size()
			return "%d more goal%s" % [n, "" if n == 1 else "s"]
	return ""


## Books a throw. Returns what changed, for the rank card and the toasts:
## {"xp", "level_up", "new_kind", "best", "unlocked": [rock ids], "goals": [goal texts], "spot_done"}
func record(info: Dictionary) -> Dictionary:
	var g: Dictionary = info["grade"]
	var rank: String = g["rank"]
	var kind: String = info["kind"]
	var rock_id: String = info["rock"]["id"]
	var before := {}
	for r in SpotRocks.LIST:
		before[r["id"]] = is_unlocked(r["id"])
	var old_level := level()
	var was_done := spot_done()
	throws += 1
	ranks[rank] = int(ranks.get(rank, 0)) + 1
	var gained: int = XP[rank]
	var new_kind := not kinds.has(kind)
	var best := new_kind or RANK_ORDER.find(rank) > RANK_ORDER.find(String(kinds[kind]))
	if best:
		kinds[kind] = rank
	if new_kind:
		gained += 25
	xp += gained
	var done: Array[String] = []
	for goal in GOALS:
		if goals.has(goal["id"]):
			continue
		var hit := false
		match goal["id"]:
			"first":
				hit = true
			"plip":
				hit = kind == "Plip"
			"rank_a":
				hit = rank == "A" or rank == "S"
			"crown":
				hit = kind == "Crown"
			"rank_s":
				hit = rank == "S"
			"nuke":
				hit = rock_id == "boulder"
		if hit:
			goals[goal["id"]] = true
			done.append(goal["text"])
			xp += 40
	var unlocked: Array[String] = []
	for r in SpotRocks.LIST:
		if not before[r["id"]] and is_unlocked(r["id"]):
			unlocked.append(r["id"])
	save()
	return {
		"xp": gained, "level_up": level() > old_level, "new_kind": new_kind, "best": best,
		"unlocked": unlocked, "goals": done, "spot_done": spot_done() and not was_done,
	}
