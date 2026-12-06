class_name SpotRank
extends RefCounted
## Grades a throw S / A / B / C. What makes a splash great is height and a clean, near-vertical entry:
## the higher it falls the bigger the splash and the deeper the sound, and a rock that goes in straight
## makes the cleanest crown. Just dropping it is a B; flick it hard and high so it comes back down steeply
## for an S. The boulder is all about going in straight.

const COLORS := {"S": Color("ffcb47"), "A": Color("49e0c6"), "B": Color("7fb2ff"), "C": Color("aab4c0")}
## the highest a rock can really fall here (thrown as high as it goes), to judge height against
const MAX_FALL := {"pebble": 31.0, "stone": 30.0, "big": 23.5, "boulder": 20.0}


static func grade(info: Dictionary) -> Dictionary:
	var rock: Dictionary = info["rock"]
	var fall: float = info.get("apex", info.get("height", 20.0))
	var entry: float = info["entry"]
	var entry_s := 1.0 - smoothstep(6.0, 30.0, entry)
	var top: float = MAX_FALL.get(rock["id"], 28.0)
	var height_s := clampf((fall - 19.0) / maxf(top - 19.0, 1.0) * 1.1, 0.0, 1.0)
	var score := 55.0 * height_s + 45.0 * entry_s
	if rock.get("push", false):
		score = 60.0 + 40.0 * entry_s
	var rank := "C"
	if score >= 85.0:
		rank = "S"
	elif score >= 68.0:
		rank = "A"
	elif score >= 45.0:
		rank = "B"
	var tip := ""
	if rank != "S":
		if rock.get("push", false):
			tip = "Push it straight off for a clean drop"
		elif height_s < 0.6:
			tip = "Flick harder: higher throws make bigger splashes"
		else:
			tip = "Nearly! Flick straight up so it comes down steep"
	return {
		"rank": rank, "score": score, "tip": tip,
		"lines": [
			["Fall", "%d m" % roundi(fall)],
			["Speed", "%d km/h" % roundi(float(info["speed"]) * 3.6)],
			["Entry", ("%d°  clean!" % roundi(entry)) if entry < 8.0 else ("%d°" % roundi(entry))],
		],
	}
