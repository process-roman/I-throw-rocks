class_name SaveGame
extends RefCounted
## Local JSON save in user://. Each write goes to a temp file first and the previous save is kept as .bak,
## so a crash or a dead battery mid-write never loses progress: loading falls back to the .bak.
## Numbers come back from JSON as floats: read them with int() / float().

const VERSION := 1

## Tests and captures point this somewhere else so they never touch the player's save.
static var path := "user://save.json"


static func defaults() -> Dictionary:
	return {
		"version": VERSION,
		"pebbles": 0,
		"stars": {},            # cliff id -> [bool, bool, bool], one per goal
		"cleared": {},          # cliff id -> true once its first three-star bonus was paid
		"upgrades": {"arm": 0, "grip": 0, "eye": 0},
		"journal": {},          # splash kind -> times seen
		"records": {"distance": 0.0, "fall": 0.0, "splash": 0.0, "skips": 0, "throws": 0, "perfects": 0, "cells": 0},
		"settings": {"haptics": true, "left_handed": false, "assist": false, "debug": false, "sandbox": false,
			"big_text": false, "shake": true, "sfx_volume": 1.0, "ambience_volume": 1.0, "camera_frame": false,
			"quality": "auto", "ambience": "lake", "share_stats": false},
		"cliff": "",            # where you were standing
		"remembered": {},       # cliff id -> [{"key", "pos": [x, y, z], "rot": [x, y, z], "frozen"}]
		"tips": {},             # onboarding tips already shown
		"clips": [],            # saved throws for the replay studio (see Clips)
		"supporter": false,     # bought the Supporter pack
		"ads": {"last_reward": 0, "rewards": 0},
	}


static func load_save() -> Dictionary:
	for p in [path, path + ".bak"]:
		var got: Variant = _read(p)
		if got is Dictionary:
			return _merge(defaults(), got)
	return defaults()


## Writes atomically: temp file, then keep the old save as .bak, then move the temp file into place.
static func write(data: Dictionary) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("could not write the save: %s" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(JSON.stringify(data, "", true, true))   # full precision, so saved clips replay exactly
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
		DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(tmp, path) == OK


static func erase() -> void:
	for p in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


static func _read(p: String) -> Variant:
	if not FileAccess.file_exists(p):
		return null
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return null
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else null


## Keys a newer build added keep their defaults; nested dictionaries merge one level deep.
static func _merge(base: Dictionary, got: Dictionary) -> Dictionary:
	for k in got:
		if base.has(k) and base[k] is Dictionary and got[k] is Dictionary:
			var inner: Dictionary = base[k]
			var g: Dictionary = got[k]
			for kk in g:
				inner[kk] = g[kk]
		else:
			base[k] = got[k]
	base["version"] = VERSION
	return base
