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


# ------------------------------------------------------------------ smoke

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
	var back := false
	for i in 3000:
		await process_frame
		if main.state == 5:
			landed = true
		if landed and main.state == 0:
			back = true
			break
	check(landed, "the rock lands (IMPACT)")
	check(back, "the game resets for the next throw (PICK)")
	main._next_cliff()
	main._next_cliff()
	await process_frame
	check(is_equal_approx(main.cliff_height, 300.0), "switching to the 300 m cliff works")
	main.debug_pick(0)
	main.debug_flick(stroke("accel"), stroke("accel")[-1].z)
	var fall: float = main.flight.duration
	check(fall > 6.0, "a 300 m throw falls for a long time (%.1f s)" % fall)
	main._spit()
	check(main.spits.size() == 0, "spit is ignored mid-flight")
	main.queue_free()
	await process_frame
