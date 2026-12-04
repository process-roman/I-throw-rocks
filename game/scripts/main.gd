extends Node3D
## Cliff Rocks prototype, grey boxes: the core throw (Phase 1) and the impact moment (Phase 2).
## Loop: pick a rock -> lean / wind up -> flick -> flight (maybe skips) -> impact (hit-stop, splash,
## layered sound, shake, haptics, gulls) -> reaction (friend, score count-up) -> auto-replay -> next throw.

const World := preload("res://scripts/greybox_world.gd")
const ThrowCamera := preload("res://scripts/throw_camera.gd")
const Hud := preload("res://scripts/hud.gd")
const Preview := preload("res://scripts/trajectory_preview.gd")
const Sfx := preload("res://scripts/sfx.gd")
const IceSheet := preload("res://scripts/ice_sheet.gd")

enum State { PICK, AIM, LEAN, WINDUP, FLIGHT, IMPACT, REPLAY }
const STATE_NAMES: Array[String] = ["PICK", "AIM", "LEAN", "WINDUP", "FLIGHT", "IMPACT", "REPLAY"]
const HINTS: Array[String] = [
	"Tap a rock to pick it up",
	"Drag down to wind up, then flick up\nDrag up to lean over the edge",
	"Let go to step back",
	"Now flick up and let go",
	"Tap: switch camera    Hold: slow motion",
	"Tap to watch the replay",
	"Tap: change angle",
]
const CAM_NAMES: Array[String] = ["Follow cam", "Top-down cam", "Drone cam"]
const REPLAY_ANGLES: Array[String] = ["Water cam", "Side cam", "Cliff cam"]

# throw
const EYE := 1.7
const CROUCH_EYE := 1.0
const STAND_Z := 0.8
const ELEVATION_DEG := 16.0
const SIDEARM_ELEVATION_DEG := 2.0
const SIDEARM_RELEASE := 0.6   # m above a low ledge for a crouched sidearm throw
const MIN_SPEED := 6.0         # m/s at zero power
const MAX_SPEED := 17.0        # m/s at full power (the Arm upgrade will raise this)
const CLEAN_BONUS := 1.08
const MAX_AIM_DEG := 25.0
const BASE_WIND := 4.0         # m/s, scaled up on higher cliffs
const HOLD_TIME := 0.25
const SLOW_MO := 0.3
const PREVIEW_FRACTION := 0.3  # the Eye upgrade will lengthen this
const HAND_REST := Vector3(0.28, -0.30, -0.70)
const HAND_COCKED := Vector3(0.40, -0.06, -0.25)

# impact moment
const HITSTOP := 0.05          # s of near-freeze on contact, about 3 frames
const HITSTOP_SCALE := 0.02
const DUCK_BEFORE := 0.5       # ambience drops this long before impact: the beat of silence
const FINAL_SLOWMO_HEIGHT := 60.0
const FINAL_SLOWMO := 0.5      # the last half second of a long fall
const TARGET_RADIUS := 2.5
const AMBIENCE_BACK := 0.6
const REACTION_AT := 0.7
const SCORE_AT := 1.0
const SCORE_TIME := 1.1
const REPLAY_AT := 3.2
const REPLAY_SPEED := 0.45
const REPLAY_LEAD := 3.2       # s of flight before impact shown in the replay
const REPLAY_TAIL := 1.8       # s after impact
const ICE_DECEL := 1.2         # m/s², how fast a rock skittering on ice slows
const MAX_REMEMBERED := 60

var cliff_index := Cliffs.DEFAULT
var cliff: Dictionary = Cliffs.LIST[Cliffs.DEFAULT]
var cliff_height := 35.0
var left_handed := false
var assist_arc := false
var show_debug := true

var state: State = State.PICK
var state_t := 0.0             # unscaled seconds in the current state
var clock := 0.0
var rng := RandomNumberGenerator.new()
var throw_seed := 0
var wind := WindModel.new()
var flick := FlickAnalyzer.new()

var world: World
var cam: ThrowCamera
var hud: Hud
var preview: Preview
var sfx: Sfx
var hand_rock: MeshInstance3D
var flying_rock: MeshInstance3D
var remembered_root: Node3D
var feet: Array[Dictionary] = []
var rock_key := "granite"

var touching := false
var press_t := 0.0
var flight: RockFlight
var flight_t := 0.0
var skip_index := 0
var spin_axis := Vector3.UP
var spin_rate := 8.0
var cam_mode := 0
var drone_pos := Vector3.ZERO
var last := {}                 # the throw as released (gesture, speed, aim)
var result := {}               # the throw as it landed (splash, score, ...)
var throws := 0
var spits: Array[Dictionary] = []
var target := Vector3.ZERO
var journal := {}              # splash kind -> times seen this session
var remembered := {}           # cliff index -> Array of {"key", "pos", "rot", "frozen", "node"}
var last_rest_node: Node3D

var hitstop_left := 0.0
var impact_done := false
var ambience_back := false
var friend_said := false
var friend_line := {}
var score_total := 0
var score_parts_text := ""
var score_ticks := 0

var sliding := false
var slide_from := Vector3.ZERO
var slide_dir := Vector3.FORWARD
var slide_speed := 0.0
var slide_time := 0.0
var slide_t := 0.0
var slide_stop_t := 0.0
var slide_pew_next := 0.0
var fell_in := false

var replay_angle := 0
var replay_t := 0.0
var replay_start := 0.0
var replay_end := 0.0
var replay_skip_index := 0
var replay_impact_done := false


func _ready() -> void:
	Input.use_accumulated_input = false
	rng.randomize()
	sfx = Sfx.new()
	add_child(sfx)
	world = World.new()
	add_child(world)
	remembered_root = Node3D.new()
	add_child(remembered_root)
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
	hud.next_pressed.connect(_new_round)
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
	cliff = Cliffs.LIST[i]
	cliff_height = cliff["h"]
	world.build(cliff)
	hud.set_cliff_label(cliff["name"], cliff_height)
	_respawn_remembered()
	_new_round()


func _next_cliff() -> void:
	_set_cliff((cliff_index + 1) % Cliffs.LIST.size())


func _set_assist(on: bool) -> void:
	assist_arc = on
	hud.set_assist(on)
	_update_preview()


func _set_left_handed(on: bool) -> void:
	left_handed = on


func _set_debug(on: bool) -> void:
	show_debug = on
	hud.set_debug_visible(on)


## New wind (from a fresh seed), three new rocks at your feet, a new target ring and fresh gulls.
func _new_round() -> void:
	if last_rest_node != null and is_instance_valid(last_rest_node):
		last_rest_node.visible = true
	throw_seed = rng.randi()
	var r := RandomNumberGenerator.new()
	r.seed = throw_seed
	wind = WindModel.make_random(r, BASE_WIND * (1.0 + cliff_height / 150.0) * float(cliff["wind"]), cliff_height)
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
	_place_target(r)
	var depth := clampf(cliff_height * 0.5 + 40.0, 40.0, 160.0)
	world.birds.spawn(r, 7, Rect2(-20.0, -depth, 40.0, depth - 10.0), world.surface_y(Vector2(0.0, -20.0)))
	hand_rock.visible = false
	flying_rock.visible = false
	preview.clear()
	hud.clear_result()
	hud.set_timer("")
	sfx.duck(false)
	sfx.set_wind(0.0)
	sliding = false
	result = {}
	_time_scale(1.0)
	_set_state(State.PICK)


## The target ring sits where a calm throw of random power would land, so it's always reachable.
func _place_target(r: RandomNumberGenerator) -> void:
	var rock: Dictionary = RockTypes.ROCKS["granite"]
	var aim := r.randf_range(-0.35, 0.35) * MAX_AIM_DEG
	var speed := _speed_for(r.randf_range(0.3, 0.95), rock, false)
	var f := RockFlight.simulate(_release_point(), _throw_dir(aim) * speed, rock, null, 0.0)
	target = Vector3(f.impact_pos.x, 0.0, f.impact_pos.z)
	world.set_target(target, TARGET_RADIUS)


func _set_state(s: State) -> void:
	state = s
	state_t = 0.0
	hud.set_hint(HINTS[s])
	hud.set_next_visible(s == State.IMPACT or s == State.REPLAY)
	_update_preview()


## Time-scale changes land at the end of the frame, so every node divides this frame's delta by the
## same scale it was made with (the cameras and HUD run in unscaled time).
func _time_scale(s: float) -> void:
	_apply_time_scale.call_deferred(s)


func _apply_time_scale(s: float) -> void:
	Engine.time_scale = s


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
			KEY_R, KEY_N:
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
			if impact_done and state_t > 0.5 and not sliding:
				_start_replay()
		State.REPLAY:
			if state_t > 0.3:
				replay_angle = (replay_angle + 1) % REPLAY_ANGLES.size()
				_restart_replay()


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

func _sidearm() -> bool:
	return bool(cliff["sidearm"])


func _release_point() -> Vector3:
	var side := 0.5 if _sidearm() else 0.3
	var up := SIDEARM_RELEASE if _sidearm() else EYE - 0.1
	return Vector3(-side if left_handed else side, cliff_height + up, -0.2)


func _throw_dir(aim_deg: float) -> Vector3:
	var yaw := deg_to_rad(aim_deg)
	var elev := deg_to_rad(SIDEARM_ELEVATION_DEG if _sidearm() else ELEVATION_DEG)
	return Vector3(sin(yaw) * cos(elev), sin(elev), -cos(yaw) * cos(elev))


func _speed_for(power: float, rock: Dictionary, clean: bool) -> float:
	var s := lerpf(MIN_SPEED, MAX_SPEED, pow(clampf(power, 0.0, 1.0), 0.85)) * float(rock.get("power_mult", 1.0))
	return s * CLEAN_BONUS if clean else s


func _throw(r: Dictionary) -> void:
	var rock: Dictionary = RockTypes.ROCKS[rock_key]
	var clean: bool = r["clean"]
	var speed := _speed_for(float(r["power"]), rock, clean)
	var aim_deg: float = float(r["aim"]) * MAX_AIM_DEG
	var spin: float = r["spin"]
	flight = RockFlight.simulate(_release_point(), _throw_dir(aim_deg) * speed, rock, wind, spin, 0.0, 40.0, not bool(cliff["ice"]))
	flight_t = 0.0
	skip_index = 0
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
	sfx.play("whoosh", -6.0, rng.randf_range(0.9, 1.1) * lerpf(0.8, 1.25, float(r["power"])))
	if clean:
		sfx.play("click", -2.0)
		sfx.play("tick", -8.0, 1.4)
		_vibrate(10, 0.7)
		hud.flash("CLEAN RELEASE")
	else:
		_vibrate(8, 0.3)
	_set_state(State.FLIGHT)


func _step_flight(delta: float) -> void:
	var remaining := flight.duration - flight_t
	var scale := 1.0
	if touching and _now() - press_t >= HOLD_TIME:
		scale = SLOW_MO
	elif cliff_height >= FINAL_SLOWMO_HEIGHT and remaining < 0.5:
		scale = FINAL_SLOWMO
	if not is_equal_approx(Engine.time_scale, scale):
		_time_scale(scale)
	flight_t = minf(flight_t + delta, flight.duration)
	var p := flight.sample(flight_t)
	flying_rock.global_position = p
	flying_rock.rotate(spin_axis, spin_rate * delta)
	while skip_index < flight.skips.size() and flight_t >= float(flight.skips[skip_index]["t"]):
		_on_skip(skip_index, false)
		skip_index += 1
	var v := flight.velocity_at(flight_t)
	sfx.set_wind(clampf((v.length() - 8.0) / 40.0, 0.0, 1.0) * minf(flight_t * 3.0, 1.0))
	if remaining < DUCK_BEFORE:
		sfx.duck(true)
	if cliff_height >= FINAL_SLOWMO_HEIGHT:
		hud.set_timer("%.1f s" % flight_t)
	_pose_flight(p)
	if flight_t >= flight.duration:
		_impact()


func _on_skip(i: int, replay: bool) -> void:
	var s: Dictionary = flight.skips[i]
	var pos: Vector3 = s["pos"]
	world.fx.play("Skip", pos, 0.3, s["vel"])
	world.water.add_ripple(pos, 0.35)
	sfx.play("plip", -4.0 - float(i) * 0.6, rng.randf_range(0.95, 1.1) * (1.0 + float(i) * 0.05) * (0.8 if replay else 1.0))
	if not replay:
		_vibrate(8, 0.4)
		if i >= 1:
			hud.flash("%d skips" % (i + 1), Color(0.75, 0.95, 1.0))


# ---------------------------------------------------------------- impact

## Contact: freeze for a few frames with the rock touching the surface, then everything hits at once.
func _impact() -> void:
	flying_rock.global_position = flight.impact_pos
	_time_scale(HITSTOP_SCALE)
	hitstop_left = HITSTOP
	impact_done = false
	ambience_back = false
	friend_said = false
	score_ticks = 0
	sfx.set_wind(0.0)
	hud.set_timer("")
	_set_state(State.IMPACT)


func _step_impact(delta: float, raw: float) -> void:
	if not impact_done:
		hitstop_left -= raw
		if hitstop_left <= 0.0:
			_time_scale(1.0)
			_impact_effects()
	else:
		_step_slide(delta)
		_reaction()
	_pose_impact()


func _impact_effects() -> void:
	impact_done = true
	var rock: Dictionary = RockTypes.ROCKS[rock_key]
	var mass: float = rock["mass"]
	var pos := flight.impact_pos
	var xz := Vector2(pos.x, pos.z)
	var speed := flight.impact_vel.length()
	var entry := flight.entry_angle_deg()
	var tumble := SplashClassifier.tumble_of(float(last["spin"]), float(last["ratio"]))
	var energy := 0.5 * mass * speed * speed
	var kind := ""
	var height := 0.0
	var cracks := 0
	fell_in = false
	sliding = false
	slide_time = 0.0
	slide_stop_t = 0.0
	last_rest_node = null
	if bool(cliff["ice"]) and not world.ice.is_open(xz):
		var hit := world.ice.hit(pos, energy)
		cracks = hit["cracks"]
		if hit["punched"]:
			kind = "Punch-through"
			height = pow(energy, 1.0 / 3.0) * 0.3
			world.fx.play(kind, pos, height)
			world.water.add_ripple(pos, 0.6)
			flying_rock.visible = false
			_sink_frozen_over_holes()
		else:
			kind = "Ice skitter"
			world.fx.play("Ice dust", pos, 0.3)
			_start_slide(pos)
		_crackle(float(hit["crack_time"]))
	else:
		var c := SplashClassifier.classify(speed, entry, rock, tumble)
		kind = c["kind"]
		height = c["height"]
		world.fx.play(kind, pos, height, flight.impact_vel)
		world.water.add_ripple(pos, clampf(0.35 + height * 0.18, 0.3, 1.6))
		flying_rock.visible = false
		if cliff["clear"]:
			_remember(pos, false)
	var echo := 2.0 * (absf(pos.z) + cliff_height * 0.5) / 343.0 + 0.45 if cliff_height >= 8.0 else 0.0
	sfx.impact(kind, energy, mass, echo)
	var e01 := clampf(log(maxf(energy, 1.0)) / log(10.0) / 4.0, 0.0, 1.0)
	cam.shake(0.1 if kind == "Rip" else clampf(0.25 + e01 * 0.9 + mass * 0.05, 0.2, 1.0))
	_vibrate(int(25.0 + mass * 10.0 + e01 * 60.0), clampf(0.4 + e01 * 0.6, 0.3, 1.0))
	world.birds.scare(pos, 12.0 + height * 5.0, rng)

	var skips := flight.skips.size()
	var on_target := Vector2(pos.x - target.x, pos.z - target.z).length() <= TARGET_RADIUS
	var perfect := ThrowScore.is_perfect(bool(last["clean"]), entry, on_target, skips, kind)
	var new_kind := not journal.has(kind)
	journal[kind] = int(journal.get(kind, 0)) + 1
	if perfect:
		world.water.add_ripple(pos, 1.4, true)
		world.fx.play("Gold", pos, 1.0)
		sfx.play("chime", -2.0, 1.0, "Sfx", 0.25)
		hud.flash("PERFECT THROW", Color(1.0, 0.82, 0.3))
	elif new_kind:
		hud.flash("New splash: %s" % kind, Color(0.7, 0.95, 1.0))
	result = {"kind": kind, "height": height, "energy": energy, "speed": speed, "entry": entry, "tumble": tumble,
		"fall": flight.duration, "skips": skips, "clean": last["clean"], "on_target": on_target, "perfect": perfect,
		"new_kind": new_kind, "pos": pos, "cracks": cracks}
	var sc := ThrowScore.compute(result)
	score_total = sc["total"]
	result["score"] = score_total
	var lines := PackedStringArray()
	for p: Array in sc["parts"]:
		lines.append("%s  +%d" % [p[0], p[1]])
	score_parts_text = "   ".join(lines)
	friend_line = Friend.react(result, rng)
	hud.show_splash(kind.to_upper(), SplashClassifier.COLORS.get(kind, Color.WHITE))
	var detail := "%.1f m out  ·  %.2f s of free fall\nentry %d°  ·  %d km/h" % [-pos.z, flight.duration, int(entry), int(speed * 3.6)]
	if height > 0.3:
		detail += "  ·  %.1f m splash" % height
	if skips > 0:
		detail += "\n%d skip%s" % [skips, "" if skips == 1 else "s"]
	hud.show_result(detail)


## Ice voices and haptics: a run of short pulses while the cracks spread.
func _crackle(duration: float) -> void:
	var n := clampi(int(duration * 20.0) + 2, 2, 8)
	for k in n:
		get_tree().create_timer(duration * float(k) / float(n) + 0.02).timeout.connect(_vibrate.bind(6, 0.5))


func _reaction() -> void:
	if state_t >= AMBIENCE_BACK and not ambience_back:
		ambience_back = true
		sfx.duck(false)
	if state_t >= REACTION_AT and not friend_said:
		friend_said = true
		hud.say(Friend.NAME, friend_line["text"])
		sfx.play("grunt%d" % int(friend_line["mood"]), -3.0, rng.randf_range(0.95, 1.05))
	if state_t >= SCORE_AT:
		var u := clampf((state_t - SCORE_AT) / SCORE_TIME, 0.0, 1.0)
		var ticks := int(u * 12.0)
		if ticks > score_ticks:
			score_ticks = ticks
			sfx.play("tick", -14.0, 1.0 + u * 0.6)
		hud.set_score(int(round(float(score_total) * (1.0 - pow(1.0 - u, 2.0)))), score_parts_text)
	if state_t >= REPLAY_AT and not sliding:
		_start_replay()


# ---------------------------------------------------------------- ice skitter

## A rock too light to go through thin ice skids on, singing ("pew"), until it stops or finds a hole.
func _start_slide(pos: Vector3) -> void:
	var rd: Dictionary = RockTypes.ROCKS[rock_key]
	var hv := Vector3(flight.impact_vel.x, 0.0, flight.impact_vel.z) * 0.5
	slide_from = Vector3(pos.x, IceSheet.TOP + float(rd["size"]) * float(rd["flat"]), pos.z)
	slide_speed = hv.length()
	slide_dir = hv.normalized() if slide_speed > 0.05 else Vector3.FORWARD
	slide_time = slide_speed / ICE_DECEL
	slide_t = 0.0
	slide_stop_t = slide_time
	slide_pew_next = 0.3
	sliding = true
	flying_rock.visible = true
	flying_rock.global_position = slide_from


func _slide_pos(t: float) -> Vector3:
	var tt := clampf(t, 0.0, slide_time)
	return slide_from + slide_dir * (slide_speed * tt - 0.5 * ICE_DECEL * tt * tt)


func _step_slide(delta: float) -> void:
	if not sliding:
		return
	slide_t += delta
	var p := _slide_pos(slide_t)
	var v_now := maxf(slide_speed - ICE_DECEL * slide_t, 0.0)
	flying_rock.global_position = p
	flying_rock.rotate(Vector3.UP, v_now * delta * 2.0)
	if slide_t >= slide_pew_next and v_now > 0.4:
		slide_pew_next += 0.4
		sfx.play("pew", lerpf(-22.0, -6.0, v_now / maxf(slide_speed, 0.01)), 0.85 + 0.3 * v_now / maxf(slide_speed, 0.01))
	if world.ice.is_open(Vector2(p.x, p.z)):
		sliding = false
		fell_in = true
		slide_stop_t = slide_t
		flying_rock.visible = false
		world.fx.play("Kerplunk", p, 0.6)
		world.water.add_ripple(p, 0.4)
		sfx.play("plunk", -4.0)
	elif slide_t >= slide_time:
		sliding = false
		slide_stop_t = slide_time
		flying_rock.visible = false
		_remember(p, true)


# ---------------------------------------------------------------- the world remembers

func _remember(pos: Vector3, frozen: bool) -> void:
	var rd: Dictionary = RockTypes.ROCKS[rock_key]
	var rest_y := float(rd["size"]) * float(rd["flat"])
	var e := {"key": rock_key, "frozen": frozen,
		"rot": Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)}
	if frozen:
		e["pos"] = Vector3(pos.x, IceSheet.TOP + rest_y * 0.5, pos.z)
	else:
		e["pos"] = Vector3(pos.x + rng.randf_range(-0.4, 0.4), -Cliffs.BOTTOM_DEPTH + rest_y, pos.z + rng.randf_range(-0.4, 0.4))
	var list: Array = remembered.get(cliff_index, [])
	list.append(e)
	while list.size() > MAX_REMEMBERED:
		var old: Dictionary = list.pop_front()
		if old.get("node") != null and is_instance_valid(old["node"]):
			(old["node"] as Node).queue_free()
	remembered[cliff_index] = list
	var node := _spawn_remembered(e)
	if not frozen:
		# sink to the bottom, visible through the clear water
		var to: Vector3 = e["pos"]
		node.position = Vector3(pos.x, -0.15, pos.z)
		node.create_tween().tween_property(node, "position", to, 1.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	last_rest_node = node


func _spawn_remembered(e: Dictionary) -> Node3D:
	var m := _rock_mesh()
	_style_rock(m, e["key"])
	m.position = e["pos"]
	m.rotation = e["rot"]
	m.visible = true
	remembered_root.add_child(m)
	e["node"] = m
	return m


func _respawn_remembered() -> void:
	for c in remembered_root.get_children():
		c.queue_free()
	last_rest_node = null
	for e: Dictionary in remembered.get(cliff_index, []):
		_spawn_remembered(e)


## Rocks frozen on the ice sink when the ice under them breaks.
func _sink_frozen_over_holes() -> void:
	var list: Array = remembered.get(cliff_index, [])
	for i in range(list.size() - 1, -1, -1):
		var e: Dictionary = list[i]
		var p: Vector3 = e["pos"]
		if not e["frozen"] or not world.ice.is_open(Vector2(p.x, p.z)):
			continue
		var node: Node3D = e["node"]
		if node != null and is_instance_valid(node):
			var tw := node.create_tween()
			tw.tween_property(node, "position:y", -3.0, 2.0).set_ease(Tween.EASE_IN)
			tw.tween_callback(node.queue_free)
		list.remove_at(i)


# ---------------------------------------------------------------- replay

## The flight is precomputed, so a replay just samples it again from another camera, in slow motion.
func _start_replay() -> void:
	if result.is_empty():
		return
	replay_angle = 1 if int(result["skips"]) > 0 else 0
	_set_state(State.REPLAY)
	_restart_replay()


func _restart_replay() -> void:
	replay_start = maxf(0.0, flight.duration - REPLAY_LEAD)
	replay_end = flight.duration + REPLAY_TAIL + (minf(slide_stop_t, 3.0) if result["kind"] == "Ice skitter" else 0.0)
	replay_t = replay_start
	replay_impact_done = false
	replay_skip_index = 0
	while replay_skip_index < flight.skips.size() and float(flight.skips[replay_skip_index]["t"]) < replay_start:
		replay_skip_index += 1
	if last_rest_node != null and is_instance_valid(last_rest_node):
		last_rest_node.visible = false
	_style_rock(flying_rock, rock_key)
	flying_rock.visible = true
	hud.set_replay("●  REPLAY  ·  %s" % REPLAY_ANGLES[replay_angle])
	hud.set_score(0, "")
	hud.show_splash("", Color.WHITE)  # a clean frame: the replay is the clip
	hud.show_result("")
	_time_scale(REPLAY_SPEED)
	_pose_replay(flight.sample(replay_t))
	cam.snap()


func _step_replay(delta: float) -> void:
	replay_t += delta
	while replay_skip_index < flight.skips.size() and replay_t >= float(flight.skips[replay_skip_index]["t"]):
		_on_skip(replay_skip_index, true)
		replay_skip_index += 1
	var p := flight.impact_pos
	if replay_t < flight.duration:
		p = flight.sample(replay_t)
		flying_rock.global_position = p
		flying_rock.rotate(spin_axis, spin_rate * delta)
	else:
		if not replay_impact_done:
			replay_impact_done = true
			_replay_impact()
		if result["kind"] == "Ice skitter":
			var st := replay_t - flight.duration
			p = _slide_pos(minf(st, slide_stop_t))
			flying_rock.global_position = p
			flying_rock.visible = not (fell_in and st >= slide_stop_t)
		else:
			flying_rock.visible = false
	_pose_replay(p)
	if replay_t >= replay_end:
		_new_round()


func _replay_impact() -> void:
	var kind: String = result["kind"]
	var pos: Vector3 = result["pos"]
	var rock: Dictionary = RockTypes.ROCKS[rock_key]
	match kind:
		"Ice skitter":
			world.fx.play("Ice dust", pos, 0.3)
		_:
			world.fx.play(kind, pos, float(result["height"]), flight.impact_vel)
			world.water.add_ripple(pos, clampf(0.35 + float(result["height"]) * 0.18, 0.3, 1.6), bool(result["perfect"]))
	if result["perfect"]:
		world.fx.play("Gold", pos, 1.0)
	sfx.impact(kind, float(result["energy"]), float(rock["mass"]), 0.0, 0.8)
	cam.shake(0.3)


func _pose_replay(p: Vector3) -> void:
	var ip: Vector3 = result["pos"]
	var fwd := Vector3(flight.impact_vel.x, 0.0, flight.impact_vel.z)
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	# stand on the open-water side, away from the nearest line of buoys
	if signf(side.x) == signf(ip.x):
		side = -side
	match replay_angle:
		0:
			var look := ip + Vector3.UP * (0.8 + minf(float(result["height"]), 8.0) * 0.35)
			if result["kind"] == "Ice skitter":
				look = p
			cam.set_target(ip - fwd * 9.0 + side * 7.0 + Vector3.UP * 1.2, look, 12.0, 50.0)
		1:
			cam.set_target(p + side * 8.0 - fwd * 2.0 + Vector3.UP * 2.0, p, 8.0, 50.0)
		2:
			var top := flight.points[0] + Vector3(0.0, 0.6, -0.6)
			cam.set_target(top, p, 20.0, clampf(60.0 - top.distance_to(p) * 0.4, 18.0, 55.0))


# ---------------------------------------------------------------- preview

func _update_preview() -> void:
	if preview == null:
		return
	var show := state == State.WINDUP or (assist_arc and (state == State.AIM or state == State.LEAN))
	if not show:
		preview.clear()
		return
	var rock: Dictionary = RockTypes.ROCKS[rock_key]
	var speed := _speed_for(0.6, rock, false)
	var f := RockFlight.simulate(_release_point(), _throw_dir(0.0) * speed, rock, wind if assist_arc else null, 0.0,
		0.0, 30.0, assist_arc and not bool(cliff["ice"]))
	if assist_arc:
		preview.show_path(f, 1.0, _eye(), Color(1.0, 0.85, 0.3, 0.85))
	else:
		preview.show_path(f, PREVIEW_FRACTION, _eye(), Color(1.0, 1.0, 1.0, 0.45))


# ---------------------------------------------------------------- per frame

func _process(delta: float) -> void:
	var raw := delta / maxf(Engine.time_scale, 0.0001)
	clock += delta
	state_t += raw
	world.update_wind_cues(wind, clock)
	match state:
		State.PICK:
			_pose_pick()
		State.AIM:
			_pose_aim(0.0)
			_hand(0.0)
		State.LEAN:
			_pose_lean(flick.lean_amount())
			_hand(0.0)
		State.WINDUP:
			var pull := flick.pull_amount()
			_pose_aim(pull)
			_hand(pull)
		State.FLIGHT:
			_step_flight(delta)
		State.IMPACT:
			_step_impact(delta, raw)
		State.REPLAY:
			_step_replay(delta)
	_update_spits(delta)
	if show_debug:
		hud.set_debug(_debug_text())


func _hand(cock: float) -> void:
	var p := HAND_REST.lerp(HAND_COCKED, cock)
	if left_handed:
		p.x = -p.x
	hand_rock.position = p


# ---------------------------------------------------------------- cameras

func _eye() -> Vector3:
	return Vector3(0.0, cliff_height + (CROUCH_EYE if _sidearm() else EYE), STAND_Z)


func _aim_look() -> Vector3:
	return _eye() + Vector3(0.0, -tan(deg_to_rad(9.0)) * 50.0, -50.0)


func _pose_pick() -> void:
	cam.set_target(_eye() + Vector3(0.0, 0.0, 0.15), Vector3(0.0, cliff_height, STAND_Z - 0.4), 4.0, 60.0)


## Winding up pushes the camera in a little.
func _pose_aim(pull: float) -> void:
	cam.set_target(_eye(), _aim_look(), 5.0, 60.0 - 5.0 * pull)


## Leaning out: the camera moves over the edge and looks down the cliff face (vertigo).
func _pose_lean(a: float) -> void:
	var peek_pos := Vector3(0.1, cliff_height + EYE - 0.25, -0.35)
	var peek_look := Vector3(0.4, 0.0, -maxf(2.0, cliff_height * 0.06))
	cam.set_target(_eye().lerp(peek_pos, a), _aim_look().lerp(peek_look, a), 5.0, lerpf(60.0, 70.0, a))


func _impact_cam(focus: Vector3) -> Array[Vector3]:
	var fwd := Vector3(flight.impact_vel.x, 0.0, flight.impact_vel.z)
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	return [focus - fwd * 8.0 + side * 5.0 + Vector3.UP * 3.0, focus + Vector3.UP * 1.0]


func _pose_flight(p: Vector3) -> void:
	match cam_mode:
		0:
			var v := flight.velocity_at(flight_t)
			var h := Vector3(v.x, 0.0, v.z)
			h = h.normalized() if h.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
			var side := Vector3(-h.z, 0.0, h.x)
			var pos := p - h * (4.5 + v.length() * 0.02) + side * 1.3 + Vector3.UP * 2.3
			var look := p + v.normalized() * 4.0 + Vector3.DOWN * 1.5
			if not flight.skips.is_empty():
				# skimming the water: stay low behind it, no glide into the splash cam
				cam.set_target(p - h * 6.0 + side * 2.5 + Vector3.UP * 2.4, p + h * 6.0, 7.0, 60.0)
				return
			# glide into a low splash angle as the rock nears the water
			var b := smoothstep(clampf(cliff_height * 0.45, 6.0, 40.0), 0.5, p.y)
			var ic := _impact_cam(flight.impact_pos)
			cam.set_target(pos.lerp(ic[0], b), look.lerp(ic[1], b), lerpf(9.0, 4.0, b), lerpf(62.0, 55.0, b))
		1:
			cam.set_target(p + Vector3(0.0, 14.0, 4.0), p, 8.0, 55.0)
		2:
			cam.set_target(drone_pos, p, 6.0, 45.0)


func _pose_impact() -> void:
	var focus := flying_rock.global_position if sliding else flight.impact_pos
	var ic := _impact_cam(focus)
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

func _vibrate(ms: int, amplitude: float = -1.0) -> void:
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms, amplitude)


func _debug_text() -> String:
	var lines := PackedStringArray()
	var rd: Dictionary = RockTypes.ROCKS[rock_key]
	lines.append("%s  %.2fs   fps %d%s" % [STATE_NAMES[state], state_t, Engine.get_frames_per_second(), "   SLOW-MO" if Engine.time_scale < 0.99 else ""])
	lines.append("%s %s m · %s · seed %d" % [cliff["name"], str(cliff_height), rd["name"], throw_seed])
	lines.append("wind %s" % wind.describe())
	if touching and (state == State.LEAN or state == State.WINDUP):
		lines.append("lean %.2f   pull %.2f" % [flick.lean_amount(), flick.pull_amount()])
	if not last.is_empty():
		lines.append("throw #%d  swipe peak %.2f  release %.2f sh/s (%d%%)%s" % [
			throws, last["peak"], last["release"], int(float(last["ratio"]) * 100.0), "  CLEAN" if last["clean"] else ""])
		lines.append("power %.2f -> %.1f m/s   aim %+.1f°   spin %+.2f" % [last["power"], last["speed"], last["aim_deg"], last["spin"]])
	if not result.is_empty():
		lines.append("%s  E %d J  entry %.1f°  tumble %.2f  splash %.1f m" % [
			result["kind"], int(result["energy"]), result["entry"], result["tumble"], result["height"]])
		lines.append("score %d%s%s   journal %d/%d" % [result["score"], "  ON TARGET" if result["on_target"] else "",
			"  PERFECT" if result["perfect"] else "", journal.size(), SplashClassifier.KINDS.size() + 2])
	return "\n".join(lines)


# ---------------------------------------------------------------- test hooks

## Used by tests/run_tests.gd and tests/capture.gd.
func debug_pick(i: int) -> void:
	_pick_rock(i)


## Puts a specific rock type in the hand (skips the random three at your feet).
func debug_pick_key(key: String) -> void:
	if state != State.PICK:
		return
	rock_key = key
	_style_rock(hand_rock, rock_key)
	hand_rock.visible = true
	_set_state(State.AIM)


func debug_set_cliff(i: int) -> void:
	_set_cliff(i)


## Plays a recorded stroke (x, y in screen heights, z = time).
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
