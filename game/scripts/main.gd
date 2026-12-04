extends Node3D
## Phase 1 core throw prototype (grey boxes).
## Loop: pick a rock -> (lean over the edge) -> drag down to wind up -> flick up and let go -> watch -> repeat.

const World := preload("res://scripts/greybox_world.gd")
const ThrowCamera := preload("res://scripts/throw_camera.gd")
const Hud := preload("res://scripts/hud.gd")
const Preview := preload("res://scripts/trajectory_preview.gd")

enum State { PICK, AIM, LEAN, WINDUP, FLIGHT, IMPACT }
const STATE_NAMES: Array[String] = ["PICK", "AIM", "LEAN", "WINDUP", "FLIGHT", "IMPACT"]
const HINTS: Array[String] = [
	"Tap a rock to pick it up",
	"Drag down to wind up, then flick up\nDrag up to lean over the edge",
	"Let go to step back",
	"Now flick up and let go",
	"Tap: switch camera    Hold: slow motion",
	"Tap to throw again",
]
const CAM_NAMES: Array[String] = ["Follow cam", "Top-down cam", "Drone cam"]

const CLIFF_HEIGHTS: Array[float] = [12.0, 35.0, 120.0, 300.0]
const EYE := 1.7
const STAND_Z := 0.8
const ELEVATION_DEG := 16.0
const MIN_SPEED := 6.0        # m/s at zero power
const MAX_SPEED := 17.0       # m/s at full power (the Arm upgrade will raise this)
const CLEAN_BONUS := 1.08
const MAX_AIM_DEG := 25.0
const BASE_WIND := 4.0        # m/s, scaled up on higher cliffs
const HOLD_TIME := 0.25
const SLOW_MO := 0.3
const IMPACT_HOLD := 3.0
const PREVIEW_FRACTION := 0.3 # the Eye upgrade will lengthen this
const HAND_REST := Vector3(0.28, -0.30, -0.70)
const HAND_COCKED := Vector3(0.40, -0.06, -0.25)

var cliff_index := 1
var cliff_height := 35.0
var left_handed := false
var assist_arc := false
var show_debug := true

var state: State = State.PICK
var state_t := 0.0
var clock := 0.0
var rng := RandomNumberGenerator.new()
var throw_seed := 0
var wind := WindModel.new()
var flick := FlickAnalyzer.new()

var world: World
var cam: ThrowCamera
var hud: Hud
var preview: Preview
var hand_rock: MeshInstance3D
var flying_rock: MeshInstance3D
var feet: Array[Dictionary] = []
var rock_key := "granite"

var touching := false
var press_t := 0.0
var flight: RockFlight
var flight_t := 0.0
var spin_axis := Vector3.UP
var spin_rate := 8.0
var cam_mode := 0
var drone_pos := Vector3.ZERO
var last := {}
var throws := 0
var spits: Array[Dictionary] = []


func _ready() -> void:
	Input.use_accumulated_input = false
	rng.randomize()
	world = World.new()
	add_child(world)
	cam = ThrowCamera.new()
	add_child(cam)
	hand_rock = _rock_mesh()
	cam.add_child(hand_rock)
	flying_rock = _rock_mesh()
	add_child(flying_rock)
	preview = Preview.new()
	add_child(preview)
	hud = Hud.new()
	add_child(hud)
	hud.spit_pressed.connect(_spit)
	hud.assist_toggled.connect(_set_assist)
	hud.left_toggled.connect(_set_left_handed)
	hud.cliff_pressed.connect(_next_cliff)
	hud.debug_toggled.connect(_set_debug)
	_set_cliff(cliff_index)


# ---------------------------------------------------------------- setup

func _rock_mesh() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 7
	s.rings = 4
	m.mesh = s
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.9
	m.material_override = mat
	m.visible = false
	return m


func _style_rock(m: MeshInstance3D, key: String) -> void:
	var r: Dictionary = RockTypes.ROCKS[key]
	var sz: float = r["size"]
	var fl: float = r["flat"]
	m.scale = Vector3(sz, sz * fl, sz)
	(m.material_override as StandardMaterial3D).albedo_color = r["color"]


func _set_cliff(i: int) -> void:
	cliff_index = i
	cliff_height = CLIFF_HEIGHTS[i]
	world.build(cliff_height)
	hud.set_cliff_label(cliff_height)
	_new_round()


func _next_cliff() -> void:
	_set_cliff((cliff_index + 1) % CLIFF_HEIGHTS.size())


func _set_assist(on: bool) -> void:
	assist_arc = on
	hud.set_assist(on)
	_update_preview()


func _set_left_handed(on: bool) -> void:
	left_handed = on


func _set_debug(on: bool) -> void:
	show_debug = on
	hud.set_debug_visible(on)


## New wind (from a fresh seed) and three new rocks at your feet.
func _new_round() -> void:
	throw_seed = rng.randi()
	var r := RandomNumberGenerator.new()
	r.seed = throw_seed
	wind = WindModel.make_random(r, BASE_WIND * (1.0 + cliff_height / 150.0), cliff_height)
	for f in feet:
		(f["node"] as Node).queue_free()
	feet.clear()
	var keys: Array = RockTypes.ROCKS.keys()
	for i in 3:
		var key: String = keys[r.randi_range(0, keys.size() - 1)]
		var m := _rock_mesh()
		_style_rock(m, key)
		var rd: Dictionary = RockTypes.ROCKS[key]
		m.position = Vector3((i - 1) * 0.45, cliff_height + float(rd["size"]) * float(rd["flat"]), STAND_Z - 0.4)
		m.visible = true
		add_child(m)
		feet.append({"key": key, "node": m})
	hand_rock.visible = false
	flying_rock.visible = false
	preview.clear()
	hud.show_result("")
	Engine.time_scale = 1.0
	_set_state(State.PICK)


func _set_state(s: State) -> void:
	state = s
	state_t = 0.0
	hud.set_hint(HINTS[s])
	_update_preview()


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position)
		else:
			_release(event.position)
	elif event is InputEventMouseMotion and touching:
		_drag(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F3, KEY_D:
				_set_debug(not show_debug)
			KEY_C:
				_next_cliff()
			KEY_S:
				_spit()
			KEY_A:
				_set_assist(not assist_arc)
			KEY_1, KEY_2, KEY_3:
				if state == State.PICK:
					_pick_rock(event.keycode - KEY_1)
			KEY_R:
				_new_round()


func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0


func _screen_h() -> float:
	return get_viewport().get_visible_rect().size.y


func _press(pos: Vector2) -> void:
	touching = true
	press_t = _now()
	match state:
		State.PICK:
			_pick_rock(_rock_at(pos))
		State.AIM:
			flick.begin(pos, press_t, _screen_h())
		State.IMPACT:
			if state_t > 0.5:
				_new_round()


func _drag(pos: Vector2) -> void:
	if state != State.AIM and state != State.LEAN and state != State.WINDUP:
		return
	flick.add(pos, _now())
	if state == State.WINDUP:
		return
	match flick.intent():
		FlickAnalyzer.Intent.WINDUP:
			_set_state(State.WINDUP)
		FlickAnalyzer.Intent.LEAN:
			if state == State.AIM:
				_set_state(State.LEAN)


func _release(pos: Vector2) -> void:
	if not touching:
		return
	touching = false
	var t := _now()
	match state:
		State.AIM, State.LEAN:
			_set_state(State.AIM)
		State.WINDUP:
			flick.add(pos, t)
			var r := flick.analyze(t)
			if r["valid"]:
				_throw(r)
			else:
				hud.flash(String(r["reason"]), Color(1.0, 0.65, 0.55))
				_set_state(State.AIM)
		State.FLIGHT:
			if t - press_t < HOLD_TIME:
				cam_mode = (cam_mode + 1) % CAM_NAMES.size()
				hud.flash(CAM_NAMES[cam_mode], Color(0.8, 0.9, 1.0))
			Engine.time_scale = 1.0


func _rock_at(pos: Vector2) -> int:
	var best := -1
	var best_d := _screen_h() * 0.09
	for i in feet.size():
		var n: Node3D = feet[i]["node"]
		if not n.visible or cam.is_position_behind(n.global_position):
			continue
		var d := cam.unproject_position(n.global_position).distance_to(pos)
		if d < best_d:
			best = i
			best_d = d
	return best


func _pick_rock(i: int) -> void:
	if i < 0 or i >= feet.size() or state != State.PICK:
		return
	rock_key = feet[i]["key"]
	(feet[i]["node"] as Node3D).visible = false
	_style_rock(hand_rock, rock_key)
	hand_rock.visible = true
	_set_state(State.AIM)


# ---------------------------------------------------------------- throw

func _release_point() -> Vector3:
	return Vector3(-0.3 if left_handed else 0.3, cliff_height + EYE - 0.1, -0.2)


func _throw_dir(aim_deg: float) -> Vector3:
	var yaw := deg_to_rad(aim_deg)
	var elev := deg_to_rad(ELEVATION_DEG)
	return Vector3(sin(yaw) * cos(elev), sin(elev), -cos(yaw) * cos(elev))


func _throw(r: Dictionary) -> void:
	var rock: Dictionary = RockTypes.ROCKS[rock_key]
	var power: float = r["power"]
	var speed := lerpf(MIN_SPEED, MAX_SPEED, pow(power, 0.85)) * float(rock.get("power_mult", 1.0))
	var clean: bool = r["clean"]
	if clean:
		speed *= CLEAN_BONUS
	var aim_deg: float = float(r["aim"]) * MAX_AIM_DEG
	var spin: float = r["spin"]
	flight = RockFlight.simulate(_release_point(), _throw_dir(aim_deg) * speed, rock, wind, spin)
	flight_t = 0.0
	throws += 1
	last = r.duplicate()
	last["speed"] = speed
	last["aim_deg"] = aim_deg
	last["rock"] = rock_key
	hand_rock.visible = false
	_style_rock(flying_rock, rock_key)
	flying_rock.global_position = flight.points[0]
	flying_rock.visible = true
	spin_axis = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
	spin_axis = spin_axis.normalized() if spin_axis.length() > 0.01 else Vector3.RIGHT
	spin_rate = 6.0 + absf(spin) * 14.0
	cam_mode = 0
	var mid := flight.sample(flight.duration * 0.5)
	drone_pos = Vector3(mid.x + 18.0 + cliff_height * 0.25, maxf(mid.y * 0.6, 4.0), mid.z + 6.0)
	_vibrate(12)
	if clean:
		hud.flash("CLEAN RELEASE")
	_set_state(State.FLIGHT)


func _impact() -> void:
	Engine.time_scale = 1.0
	flying_rock.visible = false
	var rock: Dictionary = RockTypes.ROCKS[rock_key]
	var e := 0.5 * float(rock["mass"]) * flight.impact_vel.length_squared()
	var strength := clampf(log(maxf(e, 1.0)) / log(10.0) / 3.2 - 0.25, 0.25, 1.3)
	world.splash(flight.impact_pos, strength)
	_vibrate(40)
	last["fall"] = flight.duration
	last["entry"] = flight.entry_angle_deg()
	last["out"] = -flight.impact_pos.z
	last["side"] = flight.impact_pos.x
	last["impact_kmh"] = flight.impact_vel.length() * 3.6
	hud.show_result("%.1f m out  ·  %.2f s fall\nentry %d°  ·  %d km/h" % [
		last["out"], last["fall"], int(last["entry"]), int(last["impact_kmh"])])
	_set_state(State.IMPACT)


func _update_preview() -> void:
	if preview == null:
		return
	var show := state == State.WINDUP or (assist_arc and (state == State.AIM or state == State.LEAN))
	if not show:
		preview.clear()
		return
	var rock: Dictionary = RockTypes.ROCKS[rock_key]
	var speed := lerpf(MIN_SPEED, MAX_SPEED, pow(0.6, 0.85)) * float(rock.get("power_mult", 1.0))
	var f := RockFlight.simulate(_release_point(), _throw_dir(0.0) * speed, rock, wind if assist_arc else null, 0.0)
	if assist_arc:
		preview.show_path(f, 1.0, _eye(), Color(1.0, 0.85, 0.3, 0.85))
	else:
		preview.show_path(f, PREVIEW_FRACTION, _eye(), Color(1.0, 1.0, 1.0, 0.45))


# ---------------------------------------------------------------- per frame

func _process(delta: float) -> void:
	clock += delta
	state_t += delta
	world.update_wind_cues(wind, clock)
	match state:
		State.PICK:
			_pose_pick()
		State.AIM:
			_pose_aim()
			_hand(0.0)
		State.LEAN:
			_pose_lean(flick.lean_amount())
			_hand(0.0)
		State.WINDUP:
			_pose_aim()
			_hand(flick.pull_amount())
		State.FLIGHT:
			_step_flight(delta)
		State.IMPACT:
			_pose_impact()
			if state_t > IMPACT_HOLD:
				_new_round()
	_update_spits(delta)
	if show_debug:
		hud.set_debug(_debug_text())


func _step_flight(delta: float) -> void:
	if touching and _now() - press_t >= HOLD_TIME:
		Engine.time_scale = SLOW_MO
	flight_t = minf(flight_t + delta, flight.duration)
	var p := flight.sample(flight_t)
	flying_rock.global_position = p
	flying_rock.rotate(spin_axis, spin_rate * delta)
	_pose_flight(p)
	if flight_t >= flight.duration:
		_impact()


func _hand(cock: float) -> void:
	var p := HAND_REST.lerp(HAND_COCKED, cock)
	if left_handed:
		p.x = -p.x
	hand_rock.position = p


# ---------------------------------------------------------------- cameras

func _eye() -> Vector3:
	return Vector3(0.0, cliff_height + EYE, STAND_Z)


func _aim_look() -> Vector3:
	return _eye() + Vector3(0.0, -tan(deg_to_rad(9.0)) * 50.0, -50.0)


func _pose_pick() -> void:
	cam.set_target(_eye() + Vector3(0.0, 0.0, 0.15), Vector3(0.0, cliff_height, STAND_Z - 0.4), 4.0, 60.0)


func _pose_aim() -> void:
	cam.set_target(_eye(), _aim_look(), 5.0, 60.0)


## Leaning out: the camera moves over the edge and looks down the cliff face (vertigo).
func _pose_lean(a: float) -> void:
	var peek_pos := Vector3(0.1, cliff_height + EYE - 0.25, -0.35)
	var peek_look := Vector3(0.4, 0.0, -maxf(2.0, cliff_height * 0.06))
	cam.set_target(_eye().lerp(peek_pos, a), _aim_look().lerp(peek_look, a), 5.0, lerpf(60.0, 70.0, a))


func _impact_cam() -> Array[Vector3]:
	var p := flight.impact_pos
	var fwd := Vector3(flight.impact_vel.x, 0.0, flight.impact_vel.z)
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	return [p - fwd * 8.0 + side * 5.0 + Vector3.UP * 3.0, p + Vector3.UP * 1.0]


func _pose_flight(p: Vector3) -> void:
	match cam_mode:
		0:
			var v := flight.velocity_at(flight_t)
			var h := Vector3(v.x, 0.0, v.z)
			h = h.normalized() if h.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
			var side := Vector3(-h.z, 0.0, h.x)
			var pos := p - h * (4.5 + v.length() * 0.02) + side * 1.3 + Vector3.UP * 2.3
			var look := p + v.normalized() * 4.0 + Vector3.DOWN * 1.5
			# glide into a low splash angle as the rock nears the water
			var b := smoothstep(clampf(cliff_height * 0.45, 6.0, 40.0), 0.5, p.y)
			var ic := _impact_cam()
			cam.set_target(pos.lerp(ic[0], b), look.lerp(ic[1], b), lerpf(9.0, 4.0, b), lerpf(62.0, 55.0, b))
		1:
			cam.set_target(p + Vector3(0.0, 14.0, 4.0), p, 8.0, 55.0)
		2:
			cam.set_target(drone_pos, p, 6.0, 45.0)


func _pose_impact() -> void:
	var ic := _impact_cam()
	cam.set_target(ic[0], ic[1], 3.0, 55.0)


# ---------------------------------------------------------------- spit

## Spit arcs out and drifts with the wind: free and unlimited, it's how you read the wind.
func _spit() -> void:
	if state != State.AIM and state != State.PICK and state != State.LEAN:
		return
	var fwd := -cam.global_transform.basis.z
	var flat := Vector3(fwd.x, 0.0, fwd.z)
	flat = flat.normalized() if flat.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
	var p0 := cam.global_position + flat * 0.3 + Vector3.DOWN * 0.12
	var path := RockFlight.simulate(p0, flat * 4.5 + Vector3.UP * 1.8, RockTypes.SPIT, wind, 0.0, 0.0, 6.0)
	var dots := Preview.new()
	add_child(dots)
	spits.append({"path": path, "t": 0.0, "dots": dots})


func _update_spits(delta: float) -> void:
	for i in range(spits.size() - 1, -1, -1):
		var s: Dictionary = spits[i]
		var t: float = float(s["t"]) + delta
		s["t"] = t
		var path: RockFlight = s["path"]
		var dots: Preview = s["dots"]
		var alpha := clampf(1.0 - (t - path.duration) / 1.0, 0.0, 1.0) * 0.9
		dots.show_path(path, t / maxf(path.duration, 0.01), cam.global_position, Color(0.85, 0.95, 1.0, alpha), 0.6)
		if t > path.duration + 1.0:
			dots.queue_free()
			spits.remove_at(i)


# ---------------------------------------------------------------- misc

func _vibrate(ms: int) -> void:
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func _debug_text() -> String:
	var lines := PackedStringArray()
	var rd: Dictionary = RockTypes.ROCKS[rock_key]
	lines.append("%s  %.2fs   fps %d%s" % [STATE_NAMES[state], state_t, Engine.get_frames_per_second(), "   SLOW-MO" if Engine.time_scale < 1.0 else ""])
	lines.append("cliff %d m · %s · seed %d" % [int(cliff_height), rd["name"], throw_seed])
	lines.append("wind %s" % wind.describe())
	if touching and (state == State.LEAN or state == State.WINDUP):
		lines.append("lean %.2f   pull %.2f" % [flick.lean_amount(), flick.pull_amount()])
	if not last.is_empty():
		lines.append("throw #%d  swipe peak %.2f  release %.2f sh/s (%d%%)%s" % [
			throws, last["peak"], last["release"], int(float(last["ratio"]) * 100.0), "  CLEAN" if last["clean"] else ""])
		lines.append("power %.2f -> %.1f m/s   aim %+.1f°   spin %+.2f" % [last["power"], last["speed"], last["aim_deg"], last["spin"]])
		if last.has("fall"):
			lines.append("fall %.2f s   entry %d°   out %.1f m   side %+.1f m" % [last["fall"], int(last["entry"]), last["out"], last["side"]])
	return "\n".join(lines)


# ---------------------------------------------------------------- test hooks

## Used by tests/run_tests.gd: pick rock i, then play a recorded stroke (x, y in screen heights, z = time).
func debug_pick(i: int) -> void:
	_pick_rock(i)


func debug_flick(stroke: Array[Vector3], release_t: float) -> Dictionary:
	if state != State.AIM:
		return {"valid": false, "reason": "not aiming"}
	flick.begin(Vector2(stroke[0].x, stroke[0].y), stroke[0].z, 1.0)
	for i in range(1, stroke.size()):
		flick.add(Vector2(stroke[i].x, stroke[i].y), stroke[i].z)
	_set_state(State.WINDUP)
	var r := flick.analyze(release_t)
	if r["valid"]:
		_throw(r)
	else:
		_set_state(State.AIM)
	return r
