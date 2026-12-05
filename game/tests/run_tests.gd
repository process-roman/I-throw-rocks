extends SceneTree
## Headless tests. Run from the repo root:
##   godot --headless --path game --fixed-fps 60 --script res://tests/run_tests.gd

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# never touch the player's own save
	SaveGame.path = "user://test_save.json"
	SaveGame.erase()
	Analytics.path = "user://test_analytics.json"
	print("--- flight")
	test_flight()
	print("--- flick")
	test_flick()
	print("--- skipping")
	test_skipping()
	print("--- splash, score, friend")
	test_splash()
	print("--- ice")
	test_ice()
	print("--- wind")
	test_wind()
	print("--- content")
	test_content()
	print("--- save")
	test_save()
	print("--- goals and career")
	test_career()
	print("--- clips, video, store, stats, perf")
	test_phase4()
	print("--- smoke (full game loop)")
	await test_smoke()
	print("--- smoke (career)")
	await test_career_smoke()
	SaveGame.erase()
	print("\n%d checks, %d failed" % [checks, failures])
	quit(1 if failures > 0 else 0)


func check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("  ok    " + msg)
	else:
		failures += 1
		printerr("  FAIL  " + msg)


# ------------------------------------------------------------------ flight

func test_flight() -> void:
	var granite: Dictionary = RockTypes.ROCKS["granite"]
	var f := RockFlight.simulate(Vector3(0, 12, 0), Vector3.ZERO, granite, null, 0.0)
	var vacuum := sqrt(2.0 * 12.0 / 9.81)
	check(f.hit_water, "rock dropped from 12 m reaches the water")
	check(f.duration >= vacuum and f.duration < vacuum * 1.05, "12 m drop takes %.3f s (vacuum %.3f s, drag adds a little)" % [f.duration, vacuum])

	var deep := RockFlight.simulate(Vector3(0, 1000, 0), Vector3.ZERO, granite, null, 0.0, 0.0, 60.0)
	var vt: float = granite["vt"]
	check(absf(deep.impact_vel.length() - vt) / vt < 0.02, "1000 m drop reaches terminal velocity (%.1f vs %.1f m/s)" % [deep.impact_vel.length(), vt])

	var v0 := Vector3(0, 4, -14)
	var cross := WindModel.new()
	cross.base = Vector3(4, 0, 0)
	var blown := RockFlight.simulate(Vector3(0, 35, 0), v0, granite, cross, 0.0)
	check(blown.impact_pos.x > 0.3, "crosswind from the left pushes the rock right (x = %+.2f m)" % blown.impact_pos.x)

	var head := WindModel.new()
	head.base = Vector3(0, 0, 5)
	var calm := RockFlight.simulate(Vector3(0, 35, 0), v0, granite, null, 0.0)
	var into := RockFlight.simulate(Vector3(0, 35, 0), v0, granite, head, 0.0)
	check(-into.impact_pos.z < -calm.impact_pos.z, "headwind shortens the throw (%.1f m vs %.1f m)" % [-into.impact_pos.z, -calm.impact_pos.z])

	var right := RockFlight.simulate(Vector3(0, 35, 0), v0, granite, null, 1.0)
	var left := RockFlight.simulate(Vector3(0, 35, 0), v0, granite, null, -1.0)
	check(right.impact_pos.x > 0.2 and left.impact_pos.x < -0.2, "spin curves the rock (right %+.2f m, left %+.2f m)" % [right.impact_pos.x, left.impact_pos.x])

	var r1 := RandomNumberGenerator.new()
	r1.seed = 42
	var r2 := RandomNumberGenerator.new()
	r2.seed = 42
	var a := RockFlight.simulate(Vector3(0, 35, 0), v0, granite, WindModel.make_random(r1, 5.0, 35.0), 0.3)
	var b := RockFlight.simulate(Vector3(0, 35, 0), v0, granite, WindModel.make_random(r2, 5.0, 35.0), 0.3)
	check(a.impact_pos.is_equal_approx(b.impact_pos), "same seed gives the same landing spot")

	check(f.sample(f.duration).is_equal_approx(f.impact_pos), "sample() at the end returns the impact point")
	var vert := RockFlight.simulate(Vector3(0, 300, 0), Vector3(0.5, 0, -2), granite, null, 0.0)
	check(vert.entry_angle_deg() < 10.0, "a long fall enters nearly vertically (%.1f°)" % vert.entry_angle_deg())


# ------------------------------------------------------------------ flick

## Builds a stroke: drag down from (x, 0.60) to (x, 0.75), then swipe up to (x + dx, 0.75 - len).
## profile "accel" keeps speeding up to the release; "decel" slows to a stop before letting go.
func stroke(profile: String, dx: float = 0.0, length: float = 0.4, bow: float = 0.0, swipe_time: float = 0.12) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var t := 0.0
	var hz := 1.0 / 120.0
	for i in 31:
		out.append(Vector3(0.5, 0.60 + 0.15 * float(i) / 30.0, t))
		t += hz
	var n := int(swipe_time / hz)
	for i in range(1, n + 1):
		var s := float(i) / float(n)
		var e := s * s if profile == "accel" else 1.0 - (1.0 - s) * (1.0 - s)
		out.append(Vector3(0.5 + dx * e + bow * sin(PI * e), 0.75 - length * e, t))
		t += hz
	return out


func analyze(points: Array[Vector3], rest: float = 0.0) -> Dictionary:
	var fa := FlickAnalyzer.new()
	fa.begin(Vector2(points[0].x, points[0].y), points[0].z, 1.0)
	for i in range(1, points.size()):
		fa.add(Vector2(points[i].x, points[i].y), points[i].z)
	return fa.analyze(points[-1].z + rest)


func test_flick() -> void:
	var fast := analyze(stroke("accel"))
	check(fast["valid"], "a fast flick is a valid throw")
	check(fast["clean"], "letting go at peak speed is a clean release (ratio %.2f)" % fast["ratio"])
	check(float(fast["power"]) > 0.9, "a fast flick has high power (%.2f)" % fast["power"])
	check(absf(fast["aim"]) < 0.05 and absf(fast["spin"]) < 0.05, "a straight flick aims straight with no spin")

	var slowing := analyze(stroke("decel"))
	check(not slowing["clean"], "slowing down before letting go is not clean")

	var held := analyze(stroke("accel"), 0.2)
	check(not held["valid"] or float(held["power"]) < float(fast["power"]) * 0.5, "stopping and holding before lift-off kills the power")

	var right := analyze(stroke("accel", 0.15))
	check(float(right["aim"]) > 0.3, "swiping up and to the right aims right (%.2f)" % right["aim"])

	var hook := analyze(stroke("accel", 0.0, 0.4, 0.06))
	check(float(hook["spin"]) < -0.3, "a stroke that bows right then hooks left spins left (%.2f)" % hook["spin"])
	var hook2 := analyze(stroke("accel", 0.0, 0.4, -0.06))
	check(float(hook2["spin"]) > 0.3, "the mirror stroke spins right (%.2f)" % hook2["spin"])

	var short := analyze(stroke("accel", 0.0, 0.05))
	check(not short["valid"], "a tiny flick is rejected (\"%s\")" % short["reason"])

	var slow := analyze(stroke("accel", 0.0, 0.4, 0.0, 0.8))
	check(float(slow["power"]) < float(fast["power"]), "a slower swipe has less power (%.2f vs %.2f)" % [slow["power"], fast["power"]])

	var fa := FlickAnalyzer.new()
	fa.begin(Vector2(0.5, 0.6), 0.0, 1.0)
	for i in 10:
		fa.add(Vector2(0.5, 0.6 - 0.01 * float(i + 1)), 0.02 * float(i + 1))
	check(fa.intent() == FlickAnalyzer.Intent.LEAN, "dragging up first means lean")
	var fb := FlickAnalyzer.new()
	fb.begin(Vector2(0.5, 0.6), 0.0, 1.0)
	fb.add(Vector2(0.5, 0.65), 0.05)
	check(fb.intent() == FlickAnalyzer.Intent.WINDUP, "dragging down first means wind-up")


# ------------------------------------------------------------------ wind

func test_wind() -> void:
	var w := WindModel.new()
	w.base = Vector3(3, 0, 0)
	check(w.describe().contains("from the left"), "wind blowing right is described as from the left (\"%s\")" % w.describe())
	w.base = Vector3(0, 0, 3)
	check(w.describe().contains("headwind"), "wind toward the thrower is a headwind")
	var r := RandomNumberGenerator.new()
	r.seed = 1
	var hi := WindModel.make_random(r, 5.0, 300.0)
	check(hi.layer_height > 0.0, "high cliffs get a lower crosswind layer")


# ------------------------------------------------------------------ skipping

func test_skipping() -> void:
	var river: Dictionary = RockTypes.ROCKS["river"]
	var granite: Dictionary = RockTypes.ROCKS["granite"]
	var basalt: Dictionary = RockTypes.ROCKS["basalt"]
	var p0 := Vector3(0.5, 2.1, -0.2)
	var flat := Vector3(0.0, sin(deg_to_rad(2.0)), -cos(deg_to_rad(2.0)))
	var r := RockFlight.simulate(p0, flat * 19.0, river, null, 0.0, 0.0, 40.0, true)
	check(r.skips.size() >= 3, "a flat river stone thrown sidearm from a low ledge skips (%d skips)" % r.skips.size())
	var g := RockFlight.simulate(p0, flat * 17.0, granite, null, 0.0, 0.0, 40.0, true)
	check(g.skips.size() < r.skips.size(), "a round cobble skips less (%d)" % g.skips.size())
	var b := RockFlight.simulate(p0, flat * 12.0, basalt, null, 0.0, 0.0, 40.0, true)
	check(b.skips.is_empty(), "a boulder never skips")
	var steep := RockFlight.simulate(Vector3(0, 35, 0), Vector3(0, 4, -14), river, null, 0.0, 0.0, 40.0, true)
	check(steep.skips.is_empty(), "a steep entry from a high cliff doesn't skip")
	var worst := 0.0
	for s in r.skips:
		worst = maxf(worst, r.sample(float(s["t"])).distance_to(s["pos"]))
	check(worst < 0.25, "the path passes through every skip point (worst %.2f m off)" % worst)
	check(-r.impact_pos.z > -RockFlight.simulate(p0, flat * 19.0, river, null, 0.0).impact_pos.z + 5.0,
		"skipping carries the stone much further out")


# ------------------------------------------------------------------ splash, score, friend

func test_splash() -> void:
	var granite: Dictionary = RockTypes.ROCKS["granite"]
	var basalt: Dictionary = RockTypes.ROCKS["basalt"]
	var river: Dictionary = RockTypes.ROCKS["river"]
	check(SplashClassifier.classify(45, 1.0, granite, 0.0)["kind"] == "Rip", "fast, vertical, no tumble = Rip")
	check(SplashClassifier.classify(45, 1.0, granite, 0.5)["kind"] == "Column", "same entry with tumble = Column")
	check(SplashClassifier.classify(22, 18, granite, 0.3)["kind"] == "Crown", "a cobble from a sea cliff = Crown")
	check(SplashClassifier.classify(55, 2, basalt, 0.5)["kind"] == "Double Crown", "a boulder from a fjord = Double Crown")
	check(SplashClassifier.classify(21, 18, basalt, 0.5)["kind"] == "Column", "a boulder from a sea cliff = Column")
	check(SplashClassifier.classify(15, 45, river, 0.3)["kind"] == "Bellyflop", "a flat stone landing at an angle = Bellyflop")
	check(SplashClassifier.classify(10, 20, river, 0.0)["kind"] == "Kerplunk", "a small, slow stone = Kerplunk")
	check(SplashClassifier.classify(4, 80, river, 0.0)["kind"] == "Kerplunk", "a stone sinking after its last skip = Kerplunk")
	var rip: float = SplashClassifier.classify(45, 1.0, granite, 0.0)["height"]
	var col: float = SplashClassifier.classify(45, 1.0, granite, 0.5)["height"]
	check(rip < 0.5 and col > 3.0, "a Rip barely splashes (%.1f m), a Column goes high (%.1f m)" % [rip, col])
	check(SplashClassifier.tumble_of(0.0, 1.0) == 0.0 and SplashClassifier.tumble_of(0.6, 0.8) > 0.5, "spin and a late release add tumble")

	var s := ThrowScore.compute({"kind": "Crown", "fall": 2.0, "clean": true})
	check(s["total"] == 180, "Crown + 2 s fall + clean release = 180 points (%d)" % s["total"])
	var sk := ThrowScore.compute({"kind": "Kerplunk", "skips": 5})
	check(sk["total"] == 40 + 400, "five skips are worth 400 (%d total)" % sk["total"])
	check(ThrowScore.is_perfect(true, 8.0, true, 0, "Crown"), "clean + steep + on target = perfect")
	check(not ThrowScore.is_perfect(false, 8.0, true, 0, "Crown"), "not perfect without a clean release")
	check(not ThrowScore.is_perfect(true, 35.0, true, 0, "Crown"), "not perfect with a shallow entry")
	check(not ThrowScore.is_perfect(true, 8.0, false, 0, "Crown"), "not perfect outside the ring")

	var rng := RandomNumberGenerator.new()
	var ok := true
	for kind in SplashClassifier.KINDS + ["Punch-through", "Ice skitter"]:
		var f := Friend.react({"kind": kind}, rng)
		ok = ok and String(f["text"]) != "" and int(f["mood"]) >= 0 and int(f["mood"]) <= 3
	check(ok, "the friend has a line for every splash")
	check(int(Friend.react({"kind": "Crown", "perfect": true}, rng)["mood"]) == 3, "the friend loses it at a perfect throw")


# ------------------------------------------------------------------ ice

func test_ice() -> void:
	var ice: Node3D = load("res://scripts/ice_sheet.gd").new()
	root.add_child(ice)
	ice.build(3, null)
	check(ice.polys.size() > 300, "the ice sheet is split into %d cells" % ice.polys.size())
	var area := 0.0
	for p: PackedVector2Array in ice.polys:
		for k in range(1, p.size() - 1):
			area += absf((p[k] - p[0]).cross(p[k + 1] - p[0])) * 0.5
	var full: float = ice.region.get_area()
	check(absf(area - full) / full < 0.01, "the cells tile the region exactly (%.0f of %.0f m²)" % [area, full])
	var hard: Dictionary = ice.hit(Vector3(0.0, 0.07, -30.0), 600.0)
	check(hard["punched"] and int(hard["cells"]) >= 1, "a heavy hit punches through (%d cells)" % hard["cells"])
	check(ice.is_open(Vector2(0.0, -30.0)), "there's open water where it went through")
	check(int(hard["cracks"]) > 6, "cracks run out from the hole (%d segments)" % hard["cracks"])
	var soft: Dictionary = ice.hit(Vector3(8.0, 0.07, -50.0), 60.0)
	check(not soft["punched"] and not ice.is_open(Vector2(8.0, -50.0)), "a light rock doesn't go through")
	check(int(soft["cracks"]) > 0, "but it still cracks the ice")
	check(ice.cell_at(Vector2(0.0, -200.0)) == -1 and not ice.is_open(Vector2(0.0, -200.0)), "beyond the cells the slab is solid ice")
	ice.queue_free()


# ------------------------------------------------------------------ smoke

## Throws key from the current cliff and waits for the next round. Returns the landed result.
func throw_and_wait(main: Node, key: String) -> Dictionary:
	main.debug_pick_key(key)
	var s := stroke("accel")
	var r: Dictionary = main.debug_flick(s, s[-1].z)
	if not r["valid"] or main.state != 4:
		return {}
	var got := {}
	for i in 4000:
		await process_frame
		if not main.result.is_empty():
			got = main.result.duplicate()
		if not got.is_empty() and main.state == 0:
			got["back"] = true
			return got
	return got


func test_smoke() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	check(main.state == 0, "game starts in PICK")
	main.debug_pick(1)
	check(main.state == 1, "picking a rock moves to AIM")
	var r: Dictionary = main.debug_flick(stroke("accel"), stroke("accel")[-1].z)
	check(r["valid"] and main.state == 4, "a flick throws the rock (state FLIGHT)")
	var landed := false
	var replayed := false
	var back := false
	for i in 3000:
		await process_frame
		if main.state == 5:
			landed = true
		if main.state == 6:
			replayed = true
		if landed and main.state == 0:
			back = true
			break
	check(landed, "the rock lands (IMPACT)")
	check(replayed, "an auto-replay plays")
	check(back, "the game resets for the next throw (PICK)")
	check(is_equal_approx(Engine.time_scale, 1.0), "time runs at normal speed again")

	var kinds := {}
	for i in Cliffs.LIST.size():
		main.debug_set_cliff(i)
		await process_frame
		var c: Dictionary = Cliffs.LIST[i]
		var key := "river" if c["sidearm"] else "granite"
		var res: Dictionary = await throw_and_wait(main, key)
		var label := "%s %s m" % [c["name"], str(c["h"])]
		check(res.has("back"), "%s: throw lands and the round resets (%s, %d points)" % [label, res.get("kind", "?"), res.get("score", 0)])
		kinds[res.get("kind", "?")] = true
		if c["sidearm"]:
			check(int(res.get("skips", 0)) >= 1, "%s: a sidearm river stone skips (%d)" % [label, res.get("skips", 0)])
		if c["ice"]:
			check(res.get("kind", "") == "Punch-through", "%s: a cobble punches through the ice" % label)
			main.debug_set_cliff(i)  # fresh ice, so it can't land in the first hole
			await process_frame
			res = await throw_and_wait(main, "river")
			check(res.get("kind", "") in ["Ice skitter", "Punch-through"], "%s: a river stone on ice: %s" % [label, res.get("kind", "?")])
		if c["clear"]:
			check(main.remembered_root.get_child_count() >= 1, "%s: the sunk rock stays on the bottom" % label)
	check(kinds.size() >= 3, "different cliffs give different splashes (%s)" % ", ".join(kinds.keys()))

	main.debug_set_cliff(5)
	await process_frame
	main.debug_pick_key("granite")
	main.debug_flick(stroke("accel"), stroke("accel")[-1].z)
	var fall: float = main.flight.duration
	check(fall > 6.0, "a 300 m throw falls for a long time (%.1f s)" % fall)
	main._spit()
	check(main.spits.size() == 0, "spit is ignored mid-flight")
	main.queue_free()
	await process_frame


# ------------------------------------------------------------------ content

func test_content() -> void:
	var idx := Content.data()
	check(idx.regions.size() == 2, "two regions (%d)" % idx.regions.size())
	var cliffs := Content.all_cliffs()
	check(cliffs.size() == 10, "ten career cliffs (%d)" % cliffs.size())
	var kinds := ["distance", "target", "splash_height", "splash_kind", "skips", "streak_clean", "fall_time", "punch",
		"punch_target", "skitter", "ice_cells", "ice_cells_window", "pallet", "perfect"]
	var ok := true
	var ids := {}
	for c in cliffs:
		ok = ok and c.goals.size() == 3 and not ids.has(c.id)
		ids[c.id] = true
		for g in c.goals:
			ok = ok and g.kind in kinds and g.text != "" and g.hint != ""
			if g.kind == "splash_kind":
				ok = ok and g.what in SplashClassifier.KINDS
	check(ok, "every cliff has three known goals with text and a hint, and a unique id")
	check(idx.regions[0].cliffs[-1].finale and idx.regions[1].cliffs[-1].finale, "each region ends in a finale")
	check(Content.previous_cliff(cliffs[0].id) == "" and Content.previous_cliff(cliffs[1].id) == cliffs[0].id, "cliffs open in order")
	check(RockTypes.ROCKS.size() == 7 and RockTypes.ROCKS.has("obsidian") and RockTypes.ROCKS.has("moonstone"), "seven rocks load from the content files")
	check(idx.upgrades.size() == 3 and idx.upgrades[0].max_level() == 5, "three upgrades with five levels each")
	check(Content.cliff("lookout").resource_path == "res://content/cliffs/lookout.tres" and idx.rocks[0].resource_path.begins_with("res://content/rocks/"),
		"the index uses the cliff and rock files themselves, not embedded copies")


# ------------------------------------------------------------------ save

func test_save() -> void:
	SaveGame.erase()
	var d := SaveGame.load_save()
	check(int(d["pebbles"]) == 0 and d.has("settings") and d.has("journal"), "no save file gives a fresh save")
	d["pebbles"] = 123
	d["stars"]["diving_rock"] = [true, false, true]
	check(SaveGame.write(d), "the save writes")
	var back := SaveGame.load_save()
	check(int(back["pebbles"]) == 123 and back["stars"]["diving_rock"] == [true, false, true], "and loads back the same")
	d["pebbles"] = 456
	SaveGame.write(d)
	var f := FileAccess.open(SaveGame.path, FileAccess.WRITE)
	f.store_string("{ torn write")
	f.close()
	check(int(SaveGame.load_save()["pebbles"]) == 123, "a corrupt save falls back to the backup")
	f = FileAccess.open(SaveGame.path, FileAccess.WRITE)
	f.store_string("{\"pebbles\": 7}")
	f.close()
	var old := SaveGame.load_save()
	check(int(old["pebbles"]) == 7 and old["settings"].has("haptics") and old["upgrades"].has("eye"), "an older save gets the new keys")
	SaveGame.erase()
	check(not FileAccess.file_exists(SaveGame.path), "erase removes it")


# ------------------------------------------------------------------ goals and career

func test_career() -> void:
	var c := Career.new(false)
	c.autosave = false
	var lakes := Content.data().regions[1]
	check(c.total_stars() == 0 and not c.region_unlocked(lakes), "a new career has no stars and Lake Country is locked")
	check(c.cliff_unlocked("diving_rock") and not c.cliff_unlocked("low_ledge"), "only the first cliff is open")
	var rocks := c.unlocked_rocks().map(func(r: RockDef) -> String: return r.id)
	check(rocks == ["river", "granite"], "you start with river stones and cobbles (%s)" % ", ".join(rocks))

	c.begin_visit("diving_rock")
	var ev := c.on_throw({"kind": "Crown", "distance": 16.0, "height": 2.0, "score": 200, "clean": true})
	check(ev["goals"] == [0, 2], "one throw can meet two goals (%s)" % str(ev["goals"]))
	check(int(ev["pebbles"]) == 3 + 5 + 80 and c.pebbles() == 88, "pebbles: throw + score + two goals (%d)" % ev["pebbles"])
	check("New cliff: The Low Ledge" in ev["unlocked"], "a star opens the next cliff (%s)" % ", ".join(ev["unlocked"]))
	c.on_throw({"kind": "Kerplunk", "distance": 3.0})
	check(c.star_count("diving_rock") == 2, "completed goals stay completed")
	ev = c.on_throw({"kind": "Crown", "on_target": true, "distance": 12.0, "new_kind": true})
	check(ev["first_clear"] and int(ev["pebbles"]) == 3 + 40 + 25 + 60, "the third star pays the first-clear bonus (%d)" % ev["pebbles"])

	c.begin_visit("quarry_wall")
	var streak := []
	for i in 3:
		streak.append(c.on_throw({"kind": "Crown", "clean": true})["goals"])
	check(streak[0].is_empty() and streak[1].is_empty() and streak[2] == [1], "three clean releases in a row earns the streak star")

	var visit := {"cell_hist": [5, 0, 0, 3]}
	var g := GoalDef.new()
	g.kind = "ice_cells_window"
	g.value = 8
	g.window = 3
	check(not GoalCheck.met(g, {}, visit), "cells outside the window don't count")
	visit["cell_hist"] = [0, 3, 0, 5]
	check(GoalCheck.met(g, {}, visit) and GoalCheck.progress(g, visit) == "8/8", "cells inside the window do")

	c.begin_visit("high_shelf")
	check(not c.load_pallet(2.0) and not c.load_pallet(2.0) and c.load_pallet(2.0), "the pallet sinks under 6 kg")
	check(0 in c.on_throw({"kind": "Thunk", "pallet": true})["goals"], "sinking the pallet is the finale star")

	c.begin_visit("the_lip")
	var hint := ""
	for i in Career.STUCK_THROWS:
		hint = c.on_throw({"kind": "Kerplunk", "distance": 2.0})["hint"]
	check(hint == Content.cliff("the_lip").goals[0].hint, "after %d throws with no star, the friend gives a hint" % Career.STUCK_THROWS)

	c.data["pebbles"] = 10
	check(not c.buy("arm") and c.pebbles() == 10, "you can't buy what you can't afford")
	c.data["pebbles"] = 100
	check(c.buy("arm") and c.upgrade_level("arm") == 1 and c.pebbles() == 40, "buying Arm costs 60 pebbles")
	check(is_equal_approx(c.arm_bonus(), 1.1) and c.upgrade_effect("arm", 1) == "+1.1 m/s throw speed", "Arm 1 adds 1.1 m/s")
	c.data["upgrades"]["grip"] = 5
	c.data["upgrades"]["eye"] = 2
	check(is_equal_approx(c.grip_factor(), 0.1) and is_equal_approx(c.eye_fraction(), 0.5), "Grip steadies the wobble, Eye lengthens the arc")
	check(c.upgrade_cost("grip") == -1, "a maxed upgrade has no next cost")

	for id in ["diving_rock", "low_ledge", "quarry_wall"]:
		c.data["stars"][id] = [true, true, true]
	check(c.total_stars() >= 9 and c.region_unlocked(lakes), "nine stars open Lake Country")
	check("basalt" in c.unlocked_rocks().map(func(r: RockDef) -> String: return r.id), "stars unlock new rocks")
	check(c.record({"kind": "Rip"}) and not c.record({"kind": "Rip"}), "the journal flags a splash only the first time")
	c.set_setting("left_handed", true)
	c.reset()
	check(c.total_stars() == 0 and c.pebbles() == 0 and c.setting("left_handed") == true, "reset clears progress but keeps settings")


# ------------------------------------------------------------------ career smoke

func test_career_smoke() -> void:
	SaveGame.erase()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	check(main.career_mode and main.cliff_def.id == "diving_rock", "a new game starts on Diving Rock")
	var keys := {}
	for f in main.feet:
		keys[f["key"]] = true
	check(keys.keys().all(func(k: String) -> bool: return k in ["river", "granite"]), "only unlocked rocks lie at your feet (%s)" % ", ".join(keys.keys()))
	check(main.target.is_equal_approx(Vector3(0, 0, -12)), "the career target ring is fixed per cliff")
	check(main.hud.ghost.mode == "tap", "first launch: a ghost hand shows which rock to tap")
	main.debug_pick_key("granite")
	check(main.hud.ghost.mode == "flick", "then shows the drag-down-and-flick")
	var res: Dictionary = await throw_and_wait(main, "granite")
	check(res.has("back") and float(res["distance"]) > 15.0, "a full throw off Diving Rock goes %.1f m" % float(res.get("distance", 0.0)))
	check(main.career.stars_of("diving_rock")[0], "and earns the distance star")
	check(main.career.pebbles() > 0 and main.career.data["remembered"].get("diving_rock", []).size() >= 1, "pebbles paid; the sunk rock is remembered")
	var disk := SaveGame.load_save()
	check(int(disk["pebbles"]) == main.career.pebbles() and disk["stars"].has("diving_rock"), "progress is on disk right away")
	check(main.hud.ghost.mode == "" and main.career.data["tips"].has("goals"), "after the first throw the hand goes; Kai points at the goals, once")
	check(int(main.analytics.data["throws"]) >= 1 and float(main.analytics.data["first_throw_secs"]) >= 0.0, "play stats count the throw and time the first one")

	# the replay studio
	var clips: Array = main.career.data["clips"]
	check(clips.size() >= 1 and clips[0]["cliff"] == "diving_rock", "the throw is saved as a clip")
	var saved_pos := Clips.v3(clips[0]["pos"])
	main.play_clip(0)
	await process_frame
	check(main.in_studio and main.state == 6 and main.studio.visible and not main.hud.visible, "a clip opens in the studio")
	var off: float = main.flight.impact_pos.distance_to(saved_pos)
	check(off < 0.05, "the re-simulated flight lands where the throw did (%.3f m off)" % off)
	var loops := 0
	var last_t: float = main.replay_t
	for i in 1200:
		await process_frame
		if main.replay_t < last_t:
			loops += 1
			break
		last_t = main.replay_t
	check(loops == 1 and main.in_studio and main.state == 6, "the studio loops the replay")
	main.studio._next_speed()
	await process_frame
	await process_frame
	check(is_equal_approx(Engine.time_scale, 0.25), "and plays it super slow on request")
	main.menus.open("Studio", "diving_rock")
	await process_frame
	check(main.menus._content.get_child_count() >= 2, "the Studio tab lists the clips")
	main.menus.close()
	main._close_studio()
	await process_frame
	await process_frame
	check(not main.in_studio and main.state == 0 and main.hud.visible and main.cliff_def.id == "diving_rock" and is_equal_approx(Engine.time_scale, 1.0), "closing the studio goes back to the cliff")

	# rewarded ads and quality levels
	main.store.auto_confirm = true
	main.career.data["ads"]["last_reward"] = 0
	var before: int = main.career.pebbles()
	main.events = {"pebbles": 12}
	main.store.show_rewarded("double")
	check(main.career.pebbles() == before + 12, "a rewarded ad doubles a throw's pebbles")
	main.career.data["ads"]["last_reward"] = 0
	main.store.show_rewarded("rare")
	check(main.feet[1]["key"] == "obsidian", "or turns up a rare rock at your feet")
	main._apply_quality("low")
	check(main.get_viewport().scaling_3d_scale < 0.8 and not main.world.sun.shadow_enabled and main.SplashFxScript.particle_scale < 0.6, "low quality: smaller 3D resolution, no shadows, fewer particles")
	main._apply_quality("high")
	check(main.world.sun.shadow_enabled and main.SplashFxScript.particle_scale == 1.0, "high quality brings them back")

	main.go_to_cliff("high_shelf")
	await process_frame
	check(main.world.pallet != null and not main.world.pallet_sunk, "High Shelf has a floating pallet")
	main.debug_pick_key("basalt")
	var ps := stroke("accel")
	main.debug_flick(ps, ps[-1].z)
	var land: Vector3 = main.flight.impact_pos
	main.world.pallet.position = Vector3(land.x, 0.0, land.z)   # put the pallet where this throw comes down
	for i in 600:
		await process_frame
		if main.reported:
			break
	check(main.result.get("kind", "") == "Thunk" and main.world.pallet_sunk, "a 6 kg boulder on the pallet sinks it (%s)" % main.result.get("kind", "?"))
	check(main.career.stars_of("high_shelf")[0], "sinking the pallet earns the Old Quarry finale star")
	main.go_to_cliff("lookout")
	await process_frame
	check(main.world.ice != null and main.target.is_equal_approx(Vector3(0, 0, -32)), "The Lookout is frozen, with its ring at 32 m")
	main.debug_pick_key("sandstone")
	var s := stroke("accel")
	main.debug_flick(s, s[-1].z)
	for i in 600:
		await process_frame
		if main.reported:
			break
	check(main.reported and int(main.result.get("cells", 0)) >= 1, "sandstone shatters on the ice (%d cells)" % int(main.result.get("cells", 0)))
	main._new_round()   # skip the replay
	await process_frame
	main.career.visit["cells"] = 29
	var holes_before: int = main.world.ice.broken_count()
	main.debug_pick_key("basalt")
	s = stroke("accel")
	main.debug_flick(s, s[-1].z)
	for i in 400:
		await process_frame
		if main.reported:
			break
	for i in 240:
		await process_frame
	check(main.career.stars_of("lookout")[0] and int(main.events.get("finale_goal", -1)) == 0, "30 cells shatters the lake: the Lake Country finale star")
	check(main.world.ice.broken_count() > holes_before + 25, "and the whole lake breaks up (%d holes)" % main.world.ice.broken_count())

	for t in ["Map", "Journal", "Upgrades", "Studio", "Settings"]:
		main.menus.open(t, "lookout")
		await process_frame
		check(main.menus.visible and main.menus._content.get_child_count() > 2, "the %s tab builds" % t)
	main.menus.close()
	main.queue_free()
	await process_frame
	var again := Career.new()
	check(again.stars_of("diving_rock")[0], "a fresh launch loads the stars back")


# ------------------------------------------------------------------ phase 4: clips, video, store, stats, perf

func test_phase4() -> void:
	var data := SaveGame.defaults()
	for i in 8:
		Clips.add(data, {"id": "c%d" % i, "kind": "Crown", "name": "Test", "distance": 10.0 + i})
	check(data["clips"].size() == Clips.RECENT and data["clips"][0]["id"] == "c7", "only the last %d throws are kept automatically, newest first" % Clips.RECENT)
	check(Clips.keep(data, "c5"), "a clip can be kept")
	for i in 6:
		Clips.add(data, {"id": "d%d" % i})
	check(not Clips.find(data, "c5").is_empty() and data["clips"].size() == Clips.RECENT + 1, "a kept clip survives newer throws")
	for i in Clips.KEPT + 3:
		Clips.add(data, {"id": "e%d" % i})
		Clips.keep(data, "e%d" % i)
	check(Clips.kept_count(data) == Clips.KEPT, "no more than %d clips can be kept" % Clips.KEPT)
	Clips.remove(data, "c5")
	check(Clips.find(data, "c5").is_empty(), "a clip can be deleted")
	check(Clips.title({"kind": "Crown", "name": "Diving Rock", "distance": 33.6}) == "Crown · Diving Rock · 34 m", "clip titles read well")

	# the video file: a valid Motion-JPEG AVI with an index
	var img := Image.create(16, 24, false, Image.FORMAT_RGB8)
	img.fill(Color(0.2, 0.5, 0.8))
	var jpg := img.save_jpg_to_buffer(0.8)
	var p := "user://test_clip.avi"
	var w := AviWriter.new()
	check(w.open(p, 16, 24, 30), "the AVI writer opens a file")
	for i in 3:
		w.add_frame(jpg)
	check(w.close() == 3, "three frames written")
	var b := FileAccess.get_file_as_bytes(p)
	var riff := b.slice(0, 4).get_string_from_ascii() == "RIFF" and b.slice(8, 12).get_string_from_ascii() == "AVI "
	check(riff and b.decode_u32(4) == b.size() - 8, "RIFF header and size are right (%d bytes)" % b.size())
	check(b.decode_u32(48) == 3 and b.decode_u32(64) == 16 and b.decode_u32(68) == 24, "avih: 3 frames, 16×24")
	var at := b.size() - (8 + 3 * 16)
	check(b.slice(at, at + 4).get_string_from_ascii() == "idx1" and b.decode_u32(at + 4) == 48, "idx1 has an entry per frame")
	var movi := 0
	for i in range(0, b.size() - 4):
		if b[i] == 0x6D and b.slice(i, i + 4).get_string_from_ascii() == "movi":
			movi = i
			break
	var first := movi + b.decode_u32(at + 16)
	check(b.slice(first, first + 4).get_string_from_ascii() == "00dc" and b.decode_u32(first + 4) == jpg.size(), "index offsets point at the frames")
	check(b.decode_u16(first + 8) == 0xD8FF, "frames are JPEGs")
	DirAccess.remove_absolute(p)

	# the store: rewarded ads with a cooldown, the supporter pack
	var c := Career.new(false)
	c.autosave = false
	var store := Store.new()
	store.setup(c)
	store.auto_confirm = true
	var got := []
	store.reward_granted.connect(func(k: String) -> void: got.append(k))
	check(store.can_reward() and store.reward_label("double").begins_with("▶ Ad"), "a rewarded ad is on offer")
	store.show_rewarded("double")
	check(got == ["double"] and not store.can_reward(), "watching it grants the reward, then it rests for a while")
	check(store.can_reward(Time.get_unix_time_from_system() + Store.REWARD_COOLDOWN + 1.0), "and comes back after %d s" % Store.REWARD_COOLDOWN)
	var moon := Content.rock("moonstone")
	check(moon != null and moon.supporter_only and not c.rock_unlocked(moon), "the Moonstone is locked without the pack")
	store.buy_supporter()
	check(store.owns_supporter() and c.rock_unlocked(moon) and store.reward_label("rare").begins_with("★"), "the Supporter pack unlocks it, and rewards skip the ad")
	Clips.add(c.data, {"id": "k", "kept": true})
	Clips.add(c.data, {"id": "u"})
	c.data["pebbles"] = 50
	c.reset()
	check(c.data["supporter"] and c.pebbles() == 0 and c.data["clips"].size() == 1, "reset keeps the purchase and kept clips")
	store.free()

	# play stats
	Analytics.path = "user://test_analytics.json"
	DirAccess.remove_absolute(Analytics.path)
	var a := Analytics.new()
	var t0 := 1.0e9
	a.start_session(c, t0)
	a.on_release(true, "Diving Rock", t0 + 6.5)
	a.on_throw("diving_rock", {}, {"goals": []}, c)
	a.on_release(true, "Diving Rock", t0 + 30.0)
	a.on_throw("diving_rock", {}, {"goals": [0]}, c)
	a.log_event("export")
	var b2 := Analytics.new()
	b2.start_session(c, t0 + Analytics.DAY + 60.0)
	var s := b2.summary()
	check(is_equal_approx(float(s["first_throw_secs"]), 6.5), "time to the first throw is measured (%.1f s)" % float(s["first_throw_secs"]))
	check(s["sessions"] == 2 and s["d1"] and not s["d7"] and s["days_played"] == 2, "sessions and next-day return are counted")
	check(is_equal_approx(float(s["throws_per_session"]), 1.0) and b2.data["funnel"].get("diving_rock:0", 0) == 2, "throws per session and the goal funnel (star 1 on throw 2)")
	check(s["exports"] == 1 and b2.summary_text().contains("Clips exported: 1"), "exports are counted")
	a.free()
	b2.free()
	DirAccess.remove_absolute(Analytics.path)

	# the performance governor
	var perf := PerfGovernor.new()
	var levels := []
	perf.level_changed.connect(func(l: String) -> void: levels.append(l))
	perf.set_mode("auto")
	for i in 400:
		perf._process(1.0 / 60.0)
	check(perf.level == "high", "auto stays high at 60 fps")
	for i in 300:
		perf._process(1.0 / 30.0)
	check(perf.level == "low" and levels[-1] == "low", "auto drops to low when it runs at 30 fps")
	perf.set_mode("high")
	check(perf.level == "high", "a fixed choice wins")
	perf.free()
