class_name Clips
extends RefCounted
## Saved throws for the replay studio, kept in the save under "clips". The flight is deterministic, so a
## clip only stores the release (point, velocity, spin, rock, wind seed) and how it landed; the studio
## simulates the flight again and replays it from any angle at any speed.
## The last RECENT throws are kept automatically; "Keep clip" holds one for good (up to KEPT).

const RECENT := 5
const KEPT := 20


static func v3(a: Variant) -> Vector3:
	if a is Array and a.size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return Vector3.ZERO


static func arr(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


## Newest first. Drops the oldest unkept throw beyond RECENT.
static func add(data: Dictionary, clip: Dictionary) -> void:
	var list: Array = data["clips"]
	list.push_front(clip)
	var recent := 0
	for i in range(0, list.size()):
		if not bool(list[i].get("kept", false)):
			recent += 1
	var i := list.size() - 1
	while recent > RECENT and i >= 0:
		if not bool(list[i].get("kept", false)):
			list.remove_at(i)
			recent -= 1
		i -= 1


static func kept_count(data: Dictionary) -> int:
	var n := 0
	for c: Dictionary in data["clips"]:
		if c.get("kept", false):
			n += 1
	return n


## Returns false when KEPT clips are already kept.
static func keep(data: Dictionary, id: String) -> bool:
	for c: Dictionary in data["clips"]:
		if c.get("id", "") == id:
			if c.get("kept", false):
				return true
			if kept_count(data) >= KEPT:
				return false
			c["kept"] = true
			return true
	return false


static func remove(data: Dictionary, id: String) -> void:
	var list: Array = data["clips"]
	for i in list.size():
		if list[i].get("id", "") == id:
			list.remove_at(i)
			return


static func find(data: Dictionary, id: String) -> Dictionary:
	for c: Dictionary in data["clips"]:
		if c.get("id", "") == id:
			return c
	return {}


## "Crown · Diving Rock · 34 m"
static func title(c: Dictionary) -> String:
	return "%s · %s · %.0f m" % [c.get("kind", "?"), c.get("name", "?"), float(c.get("distance", 0.0))]
