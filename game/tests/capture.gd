extends SceneTree
## Plays one scripted throw (and its reaction + replay) for a visual check. Run with a window, e.g.:
##   godot --path game --script res://tests/capture.gd --write-movie "$PWD/clips/frames/f.png" --fixed-fps 30 -- diving_rock granite
## User args after "--":
##   1. where: a career cliff id (see res://content/cliffs) or a test-cliff index 0-5 (scripts/cliffs.gd),
##      or "menu:Map" / "menu:Journal" / "menu:Upgrades" / "menu:Settings" to film a menu tab instead.
##   2. rock id (river, granite, basalt, sandstone, pumice, obsidian). 3. optional aim (-1..1). 4. optional power (0..1).
##   5. optional "onpallet": on High Shelf, moves the pallet under the throw to film the finale;
##      "studio": once the throw lands, open it in the replay studio and export a video (prints the path);
##      "fresh": a brand-new save, to film the first-launch ghost hand (holds before picking a rock).
## Captures use their own save (user://capture_save.json) with some made-up progress, never the player's.

var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var where: String = args[0] if args.size() > 0 else "diving_rock"
	var rock := args[1] if args.size() > 1 else "granite"
	var aim := float(args[2]) if args.size() > 2 else 0.1
	var power := float(args[3]) if args.size() > 3 else 1.0
	var mode: String = args[4] if args.size() > 4 else ""
	SaveGame.path = "user://capture_save.json"
	Analytics.path = "user://capture_analytics.json"
	DirAccess.remove_absolute(Analytics.path)
	var d := SaveGame.defaults()
	d["pebbles"] = 230
	d["stars"] = {"diving_rock": [true, true, true], "low_ledge": [true, true, false], "quarry_wall": [true, false, true],
		"the_lip": [true, false, false], "high_shelf": [false, false, true], "boathouse": [true, false, false]}
	d["journal"] = {"Crown": 14, "Kerplunk": 6, "Bellyflop": 3, "Column": 2}
	d["upgrades"] = {"arm": 2, "grip": 1, "eye": 0}
	d["records"] = {"distance": 41.2, "fall": 2.71, "splash": 5.3, "skips": 4, "throws": 61, "perfects": 0, "cells": 0}
	var now := Time.get_unix_time_from_system()
	d["clips"] = [
		{"id": "s1", "t": now - 300.0, "kind": "Column", "name": "Quarry Wall", "distance": 22.4, "fall": 1.9, "kept": true},
		{"id": "s2", "t": now - 7200.0, "kind": "Crown", "name": "Diving Rock", "distance": 34.0, "perfect": true, "kept": true},
		{"id": "s3", "t": now - 90000.0, "kind": "Bellyflop", "name": "Low Ledge", "distance": 18.2, "skips": 3},
	]
	d["cliff"] = where if not where.is_valid_int() and not where.begins_with("menu:") else "diving_rock"
	if mode == "fresh":
		d = SaveGame.defaults()
	SaveGame.write(d)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	# the capture window pops up on the desktop: ignore real clicks so the recording stays scripted
	main.set_process_unhandled_input(false)
	root.gui_disable_input = true
	main.career.autosave = false
	await _frames(2)
	if where.begins_with("menu:"):
		main.menus.open(where.substr(5), main.cliff_def.id)
		await _frames(20)
		main.menus._scroll.scroll_vertical = int(power * 4000.0) if args.size() > 3 else 0
		await _frames(10)
		SaveGame.erase()
		quit()
		return
	if where.is_valid_int():
		main.debug_set_cliff(int(where))
	else:
		main.go_to_cliff(where)
	await _frames(30 if mode != "fresh" else 90)
	main.debug_pick_key(rock)
	await _frames(40 if mode != "fresh" else 90)
	var pts: Array[Vector3] = []
	var t := 0.0
	for i in 31:
		pts.append(Vector3(0.5, 0.60 + 0.15 * float(i) / 30.0, t))
		t += 1.0 / 120.0
	# a slower swipe for less power; the end still speeds up, so the release stays clean
	var steps := int(lerpf(60.0, 14.0, clampf(power, 0.0, 1.0)))
	var length := lerpf(0.12, 0.4, clampf(power, 0.0, 1.0))
	for i in range(1, steps + 1):
		var s := float(i) / float(steps)
		pts.append(Vector3(0.5 + 0.4 * aim * s * s, 0.75 - length * s * s, t))
		t += 1.0 / 120.0
	main.debug_flick(pts, t)
	if mode == "onpallet" and main.world.pallet != null:
		# film the finale: move the pallet under wherever this throw comes down
		var land: Vector3 = main.flight.impact_pos
		main.world.pallet.position = Vector3(land.x, 0.0, land.z)
	if mode == "studio":
		await _studio()
		return
	var n := 0
	while main.state != 0 and n < 2400:
		await process_frame
		n += 1
	await _frames(10)
	SaveGame.erase()
	quit()


func _studio() -> void:
	var n := 0
	while not main.reported and n < 2400:
		await process_frame
		n += 1
	main.play_clip(0)
	await _frames(150)
	main._export_clip()
	n = 0
	while main.exporting and n < 4000:
		await process_frame
		n += 1
	var path: String = main.studio._path
	var size := FileAccess.get_file_as_bytes(path).size() if FileAccess.file_exists(path) else 0
	print("EXPORT %s %d bytes" % [ProjectSettings.globalize_path(path), size])
	await _frames(60)
	Analytics.path = "user://capture_analytics.json"
	DirAccess.remove_absolute(Analytics.path)
	SaveGame.erase()
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame
