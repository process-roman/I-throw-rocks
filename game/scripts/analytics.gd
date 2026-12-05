class_name Analytics
extends Node
## Play stats, kept on the device in user://analytics.json. Nothing leaves the phone: "share_stats" is
## an opt-in switch for a future upload (see upload()). The real numbers that matter (D1/D7 retention,
## the goal funnel across players) need a backend; this is the event model it will aggregate.
##
## What's tracked: sessions (start time, throws), days played, time to the first throw ever, throws per
## cliff, and for each goal how many throws on that cliff it took (the funnel), plus counts of exports,
## purchases and rewarded ads.

const DAY := 86400.0
const MAX_SESSIONS := 400

## Tests point this somewhere else.
static var path := "user://analytics.json"

var data := {}
var share := false
var _session_start := 0.0
var _career: Career


static func defaults() -> Dictionary:
	return {"install": 0.0, "sessions": [], "first_throw_secs": -1.0, "throws": 0, "cliff_throws": {},
		"funnel": {}, "counts": {}}


func start_session(career: Career, now: float = -1.0) -> void:
	_career = career
	var t := _now() if now < 0.0 else now
	data = _load()
	if float(data["install"]) <= 0.0:
		data["install"] = t
	_session_start = t
	var sessions: Array = data["sessions"]
	sessions.append({"t": t, "throws": 0})
	while sessions.size() > MAX_SESSIONS:
		sessions.pop_front()
	share = bool(career.setting("share_stats"))
	save()


## A throw left the hand. The very first one ever is timed from the first launch: the onboarding target
## is under 10 s.
func on_release(_career_mode: bool, _cliff_name: String, now: float = -1.0) -> void:
	if data.is_empty():
		return
	var sessions: Array = data["sessions"]
	var s: Dictionary = sessions[sessions.size() - 1]
	s["throws"] = int(s["throws"]) + 1
	data["throws"] = int(data["throws"]) + 1
	if float(data["first_throw_secs"]) < 0.0 and sessions.size() == 1:
		data["first_throw_secs"] = (_now() if now < 0.0 else now) - _session_start
		save()


## A career throw landed: count it against its cliff, and note the throw count at each new star.
func on_throw(cliff_id: String, _result: Dictionary, events: Dictionary, _c: Career) -> void:
	if data.is_empty():
		return
	var ct: Dictionary = data["cliff_throws"]
	ct[cliff_id] = int(ct.get(cliff_id, 0)) + 1
	var funnel: Dictionary = data["funnel"]
	for i: int in events.get("goals", []):
		var key := "%s:%d" % [cliff_id, i]
		if not funnel.has(key):
			funnel[key] = int(ct[cliff_id])
	save()


func log_event(event: String) -> void:
	if data.is_empty():
		return
	var counts: Dictionary = data["counts"]
	counts[event] = int(counts.get(event, 0)) + 1
	save()


func count(event: String) -> int:
	return int(data.get("counts", {}).get(event, 0))


func summary() -> Dictionary:
	var sessions: Array = data.get("sessions", [])
	var install := float(data.get("install", 0.0))
	var days := {}
	var throws := 0
	for s: Dictionary in sessions:
		days[int((float(s["t"]) - install) / DAY)] = true
		throws += int(s["throws"])
	var n := maxi(sessions.size(), 1)
	var funnel: Dictionary = data.get("funnel", {})
	var to_star := 0.0
	for k in funnel:
		to_star += float(funnel[k])
	return {
		"sessions": sessions.size(),
		"throws": int(data.get("throws", 0)),
		"throws_per_session": float(throws) / float(n),
		"days_played": days.size(),
		"sessions_per_day": float(sessions.size()) / float(maxi(days.size(), 1)),
		"d1": days.has(1),
		"d7": days.has(7),
		"first_throw_secs": float(data.get("first_throw_secs", -1.0)),
		"stars": funnel.size(),
		"throws_per_star": to_star / float(maxi(funnel.size(), 1)),
		"exports": count("export"),
		"purchases": count("purchase"),
		"rewards": count("reward_double") + count("reward_rare"),
	}


func summary_text() -> String:
	var s := summary()
	var first: float = s["first_throw_secs"]
	return "\n".join([
		"Sessions: %d  ·  days played: %d" % [s["sessions"], s["days_played"]],
		"Throws: %d  ·  %.1f per session" % [s["throws"], s["throws_per_session"]],
		"Sessions per day: %.1f" % s["sessions_per_day"],
		"Back the next day: %s  ·  a week later: %s" % ["yes" if s["d1"] else "no", "yes" if s["d7"] else "no"],
		"First throw: %s" % ("%.1f s after launch" % first if first >= 0.0 else "—"),
		"Stars: %d  ·  %.1f throws each on average" % [s["stars"], s["throws_per_star"]],
		"Clips exported: %d" % s["exports"],
	])


## Opt-in upload. TODO: send summary() (no IDs beyond a random install id) to the stats backend once one
## is chosen; until then it does nothing.
func upload() -> void:
	if not share:
		return


func save() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))


func _load() -> Dictionary:
	var d := defaults()
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		var got: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
		if got is Dictionary:
			for k in got:
				d[k] = got[k]
	return d


func _now() -> float:
	return Time.get_unix_time_from_system()
