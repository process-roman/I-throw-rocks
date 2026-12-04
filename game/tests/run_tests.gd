extends SceneTree
## Headless tests. Run from the repo root:
##   godot --headless --path game --fixed-fps 60 --script res://tests/run_tests.gd

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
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
	print("--- smoke (full game loop)")
	await test_smoke()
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
