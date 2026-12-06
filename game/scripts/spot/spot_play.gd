class_name SpotPlay
extends Node3D
## One spot, played first person. You stand at the lip and look down at the water.
##   Touch: you pick the rock up and lean out over the edge.
##   Flick up and let go: throw it (flick speed = power, flick direction = aim, a curved flick = spin).
##   Just let go: toss it over the edge and watch it drop.
##   Heavy rocks (the boulder) wait at the edge: swipe up to push them off.
## The camera follows the rock down like a phone in your hand: it tracks, zooms in, and shakes when
## something big hits. At the water: the splash (SpotSplash) and its sound (SpotAudio), then a cut under
## water for a slow-motion replay of the rock going in (SpotUnderwater), then back up to watch the rings.
## A tap during all that skips to the next rock.

signal thrown(rock: Dictionary)
signal landed(info: Dictionary)   # rock, pos, vel, speed, energy, entry, height, airtime
signal settled                    # the splash has played out; a new rock is in your hand

enum State { AIM, HOLD, FLIGHT, SPLASH, UNDER, AFTER }

const ABOVE_TIME := {"Plip": 1.0, "Bloop": 1.3, "Crown": 1.6, "Column": 1.9, "Mini Nuke": 2.3}

const EYE := Vector3(0.0, 1.6, -2.25)       # your eyes, relative to the ledge top (the lip is at z -2.5)
const EYE_PUSH := Vector3(-0.2, 2.0, -0.2)  # standing behind the boulder
const LOOK_PUSH := Vector3(0.2, 12.0, -14.0) # the boulder low in view, the water beyond
const LEAN := Vector3(0.0, -0.15, -0.6)     # leaning out over the edge while holding / watching
const LOOK := Vector3(0.0, 0.0, -13.0)      # where you look while aiming
const HAND := Vector3(0.13, -0.06, -0.95)  # where the rock sits in your view (camera space): held out over the water
const FOV_AIM := 62.0
const AFTER_TIME := 1.4                     # back above: watching the rings spread
const DROP_TOSS := 2.9                      # m/s out from the edge when you just let go

var world: SpotWorld
var cam: Camera3D
var rock: Dictionary = {}
var state := State.AIM
var manual := false          # tests call step() themselves
var time_scale := 1.0        # slow motion (the world and the rock; the camera keeps real time)
var hold_amount := 0.0       # 0..1, how far you've picked the rock up / leant out
var underwater_replay := true
var audio_muted := false     # tests
var audio: SpotAudio
var attract := false: set = set_attract   # title / map background: no rock, a slow scenic camera, splashes now and then

var _held: Node3D            # the rock in your hand (a child of the camera)
var _waiting: Node3D         # a push rock, sitting at the edge
var _flying: Node3D
var _flight: RockFlight
var _t := 0.0
var _spin_axis := Vector3.RIGHT
var _spin := 0.0
var _flick := FlickAnalyzer.new()
var _touch := -100
var _look := LOOK
var _fov := FOV_AIM
var _shake := 0.0
var _clock := 0.0
var _phase_t := 0.0
var _start_y := 0.0
var _lean := 0.0
var _eye_s := Vector3.ZERO
var _impact := {}
var _impact_fov := FOV_AIM
var _splashes: Array = []
var _under: SpotUnderwater
var _above_t := 1.3
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	world = SpotWorld.new()
	add_child(world)
	audio = SpotAudio.new()
	audio.muted = audio_muted
	add_child(audio)
	cam = Camera3D.new()
	cam.fov = FOV_AIM
	cam.near = 0.04
	cam.far = 1500.0
	add_child(cam)
	cam.make_current()
	if rock.is_empty():
		set_rock("stone")
	_update_camera(0.0, true)


func _process(delta: float) -> void:
	if not manual:
		step(delta)


## Puts this rock in your hand (or at the edge, for a push rock).
func set_rock(id: String) -> void:
	if busy():
		return
	for n in [_held, _waiting]:
		if n != null:
			n.queue_free()
	_held = null
	_waiting = null
	rock = SpotRocks.get_rock(id)
	var model := SpotRocks.make_model(rock)
	if rock.get("push", false):
		_waiting = model
		add_child(_waiting)
		var r := SpotRocks.radius(rock)
		_waiting.global_position = Vector3(0.2, world.height_at(0.2, -2.0) + r * 0.85, -2.0)
		_waiting.rotation = Vector3(0.0, 0.4, 0.15)
	else:
		_held = model
		cam.add_child(_held)
		_held.position = HAND
		_held.rotation = Vector3(0.6, 0.8, 0.2)
	model.visible = not attract


func is_push() -> bool:
	return rock.get("push", false)


## A rock is on its way or its splash is still playing.
func busy() -> bool:
	return state != State.AIM and state != State.HOLD


func hint() -> String:
	match state:
		State.AIM:
			return "Swipe up to push it off" if is_push() else "Flick up to throw  ·  let go to drop"
		State.HOLD:
			return "Swipe up!" if is_push() else "Flick up to throw  ·  let go to drop"
	return ""


# ---------------------------------------------------------------- input

func _unhandled_input(e: InputEvent) -> void:
	if attract:
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed:
			_press(t.position, t.index)
		else:
			_release(t.position, t.index)
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		_drag(d.position, d.index)
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		var m := e as InputEventMouseButton
		if m.button_index == MOUSE_BUTTON_LEFT:
			if m.pressed:
				_press(m.position, -1)
			else:
				_release(m.position, -1)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION:
		_drag((e as InputEventMouseMotion).position, -1)


func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0


func _press(pos: Vector2, idx: int) -> void:
	if state == State.SPLASH or state == State.UNDER or state == State.AFTER:
		skip()
		return
	if state != State.AIM:
		return
	state = State.HOLD
	_touch = idx
	_flick.begin(pos, _now(), get_viewport().get_visible_rect().size.y)


func _drag(pos: Vector2, idx: int) -> void:
	if state == State.HOLD and idx == _touch:
		_flick.add(pos, _now())


func _release(pos: Vector2, idx: int) -> void:
	if state != State.HOLD or idx != _touch:
		return
	_touch = -100
	_flick.add(pos, _now())
	var r := _flick.analyze(_now())
	if is_push():
		throw(r["power"] if r["valid"] else 0.3, r["aim"] if r["valid"] else 0.0, 0.0, false)
	elif r["valid"]:
		throw(r["power"], r["aim"], r["spin"], false)
	else:
		throw(0.0, 0.0, 0.0, true)


# ---------------------------------------------------------------- the throw

## power 0..1, aim -1 (left) .. 1 (right), spin -1..1. drop: just toss it over the edge.
func throw(power: float, aim: float, spin: float, drop: bool) -> void:
	if busy() and state != State.HOLD:
		return
	var fwd := Vector3.FORWARD.rotated(Vector3.UP, -aim * 0.4)
	var p0: Vector3
	var v0: Vector3
	var tv: Vector2 = rock["throw"]
	if is_push():
		_flying = _waiting
		_waiting = null
		p0 = _flying.global_position
		v0 = fwd * lerpf(tv.x, tv.y, power)
	else:
		_flying = _held
		_held = null
		var xf := _flying.global_transform
		cam.remove_child(_flying)
		add_child(_flying)
		_flying.global_transform = xf
		p0 = xf.origin
		if drop:
			v0 = fwd * DROP_TOSS + Vector3.UP * 0.6
		else:
			var speed := lerpf(tv.x, tv.y, power)
			# a harder flick throws it higher as well as faster (a high lob comes back down steep)
			var elev := deg_to_rad(lerpf(25.0, 75.0, power))
			v0 = fwd * cos(elev) * speed + Vector3.UP * sin(elev) * speed
	v0 = _clear_of_wall(p0, v0)
	_flight = RockFlight.simulate(p0, v0, {"vt": rock["vt"], "curve": 0.6}, null, spin * 0.5, 0.0, 12.0, false)
	_spin_axis = Vector3(1.0, _rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.5, 0.5)).normalized()
	_spin = float(rock["tumble"]) * _rng.randf_range(0.7, 1.2) * (0.6 + power * 0.6)
	_t = 0.0
	_start_y = p0.y
	state = State.FLIGHT
	audio.throw_sound(rock, power)
	thrown.emit(rock)


## If the path would clip the cliff on the way down, throw it a little further out.
func _clear_of_wall(p0: Vector3, v0: Vector3) -> Vector3:
	var r := SpotRocks.radius(rock)
	var v := v0
	for attempt in 10:
		var f := RockFlight.simulate(p0, v, {"vt": rock["vt"]}, null, 0.0, 0.0, 12.0, false)
		var hit := false
		for k in range(0, f.points.size(), 3):
			var p := f.points[k]
			# (from a metre and a half below the hand: a boulder starts out sitting on the ground)
			if p.y > 0.3 and p.y < p0.y - 1.5 and p.y - r < world.height_at(p.x, p.z) + 0.3:
				hit = true
				break
		if not hit:
			return v
		var h := Vector3(v.x, 0.0, v.z)
		v += (h.normalized() if h.length() > 0.1 else Vector3.FORWARD) * 0.6
	return v


func step(dt: float) -> void:
	_clock += dt
	var gdt := dt * time_scale
	world.tick(gdt)
	if attract:
		_attract_step(dt)
	match state:
		State.AIM, State.HOLD:
			hold_amount = move_toward(hold_amount, 1.0 if state == State.HOLD else 0.0, dt * 5.0)
			if _held != null:
				var bob := Vector3(0.0, sin(_clock * 1.6) * 0.006, 0.0)
				_held.position = HAND + Vector3(-0.02, 0.07, -0.05) * hold_amount + bob
				_held.rotate_object_local(Vector3.UP, dt * 0.25)
		State.FLIGHT:
			_t += gdt
			_flying.global_position = _flight.sample(_t)
			_flying.global_rotate(_spin_axis, _spin * gdt)
			if _t >= _flight.duration:
				_hit_water()
		State.SPLASH:
			_phase_t += dt
			if _phase_t >= _above_t:
				if underwater_replay:
					_start_under()
				else:
					state = State.AFTER
		State.UNDER:
			time_scale = _under.time_scale_now()
			_under.step(gdt, time_scale)
		State.AFTER:
			_phase_t += dt
			if _phase_t >= _above_t + AFTER_TIME:
				_next()
	var alive: Array = []
	for s in _splashes:
		if is_instance_valid(s) and not s.is_queued_for_deletion():
			s.set_speed(time_scale)
			s.step(gdt)
			alive.append(s)
	_splashes = alive
	_update_camera(dt)


func _hit_water() -> void:
	var v := _flight.impact_vel
	var speed := v.length()
	var mass: float = rock["mass"]
	var energy := 0.5 * mass * speed * speed
	_impact = {
		"rock": rock, "pos": _flight.impact_pos, "vel": v, "speed": speed, "energy": energy,
		"entry": _flight.entry_angle_deg(), "height": _start_y, "airtime": _flight.duration,
		"distance": Vector2(_flight.impact_pos.x, _flight.impact_pos.z - EYE.z).length(),
		# splash size: ~0.3 for a pebble, ~1 for a stone, 4 for the boulder
		"size": clampf(pow(energy, 1.0 / 3.0) / 8.0, 0.3, 4.0),
	}
	_impact["kind"] = SpotSplash.kind_of(_impact["size"])
	var apex := _start_y
	for p in _flight.points:
		apex = maxf(apex, p.y)
	_impact["apex"] = apex
	_impact["grade"] = SpotRank.grade(_impact)
	var sp := SpotSplash.new()
	add_child(sp)
	sp.setup(_impact)
	_splashes.append(sp)
	world.add_ripple(_impact["pos"], _impact["size"])
	_impact_fov = _fov
	_flying.visible = false
	_shake = clampf(pow(energy, 1.0 / 3.0) / 40.0, 0.05, 1.0)
	_phase_t = 0.0
	_above_t = ABOVE_TIME.get(_impact["kind"], 1.3)
	state = State.SPLASH
	audio.splash(_impact["kind"], _impact["size"])
	landed.emit(_impact)


## Cut under water for the slow-motion replay of the rock going in.
func _start_under() -> void:
	state = State.UNDER
	_under = SpotUnderwater.new()
	add_child(_under)
	_under.finished.connect(_end_under)
	_under.floor_hit.connect(audio.thud)
	_under.start(world, _flying, _impact)
	world.set_underwater(true)
	audio.set_underwater(true)
	audio.dip()


func _end_under() -> void:
	if _under == null:
		return
	_under.queue_free()
	_under = null
	time_scale = 1.0
	cam.make_current()
	world.set_underwater(false)
	audio.set_underwater(false)
	if _flying != null:
		_flying.visible = false
	_phase_t = _above_t
	state = State.AFTER


## Skip the rest of the splash / replay and get the next rock.
func skip() -> void:
	if state == State.UNDER:
		_end_under()
	if state == State.SPLASH or state == State.AFTER:
		_next()


func last_impact() -> Dictionary:
	return _impact


func _next() -> void:
	if _flying != null:
		_flying.queue_free()
		_flying = null
	state = State.AIM
	set_rock(rock["id"])
	settled.emit()


# ---------------------------------------------------------------- camera

func _eye() -> Vector3:
	var e := EYE_PUSH if is_push() and not busy() else EYE
	return Vector3(e.x, SpotWorld.LEDGE_H + e.y, e.z)


func _update_camera(dt: float, snap: bool = false) -> void:
	if attract:
		_attract_camera(dt, snap)
		return
	var target := LOOK_PUSH if is_push() else LOOK
	var fov_t := FOV_AIM
	var lean_t := hold_amount
	match state:
		State.FLIGHT:
			var pos := _flying.global_position
			var k := smoothstep(0.0, 0.4, _t)
			target = LOOK.lerp(pos, 0.97 * k)
			# zoom so the rock stays about 6% of the screen tall, like a phone tracking it
			var dist := cam.global_position.distance_to(pos)
			var fit := rad_to_deg(2.0 * SpotRocks.radius(rock) / maxf(dist, 0.5) / float(rock.get("frame", 0.06)))
			fov_t = clampf(fit, 11.0, FOV_AIM - 6.0)
			lean_t = 1.0
		State.SPLASH, State.UNDER, State.AFTER:
			target = _impact["pos"] + Vector3(0.0, 0.8, 0.0)
			# then pull back to take in the whole splash
			var wide := clampf(24.0 + float(_impact["size"]) * 8.0, 30.0, FOV_AIM - 4.0)
			fov_t = lerpf(_impact_fov, wide, smoothstep(0.05, 1.6, _phase_t))
			lean_t = 1.0
	var a := 1.0 if snap else 1.0 - exp(-dt * (9.0 if state == State.FLIGHT else 5.0))
	_look = _look.lerp(target, a)
	_fov = lerpf(_fov, fov_t, 1.0 if snap else 1.0 - exp(-dt * 5.0))
	_lean = lerpf(_lean, lean_t, 1.0 if snap else 1.0 - exp(-dt * 4.0))
	var eye_t := _eye() + LEAN * _lean
	_eye_s = eye_t if snap else _eye_s.lerp(eye_t, 1.0 - exp(-dt * 3.0))
	cam.global_position = _eye_s
	cam.look_at(_look, Vector3.UP)
	# a phone in your hand: slow drift, plus a jolt when something big hits
	var amp := 0.003
	cam.rotate_object_local(Vector3.RIGHT, amp * (sin(_clock * 1.7) + 0.6 * sin(_clock * 4.3 + 1.1)))
	cam.rotate_object_local(Vector3.UP, amp * (sin(_clock * 1.3 + 0.5) + 0.5 * sin(_clock * 3.7 + 2.0)))
	if _shake > 0.001:
		var s := _shake * _shake * 0.03
		cam.rotate_object_local(Vector3.RIGHT, s * sin(_clock * 31.0))
		cam.rotate_object_local(Vector3.FORWARD, s * 0.6 * sin(_clock * 23.0 + 1.0))
		_shake = move_toward(_shake, 0.0, dt * 0.9)
	cam.fov = _fov


# ---------------------------------------------------------------- attract (behind the title and the map)

var _attract_t := 0.0
var _attract_next := 1.2


func set_attract(on: bool) -> void:
	if on == attract:
		return
	if on and busy():
		skip()
	attract = on
	state = State.AIM
	hold_amount = 0.0
	_touch = -100
	_attract_t = 0.0
	_attract_next = 1.2
	if _held != null:
		_held.visible = not on
	if _waiting != null:
		_waiting.visible = not on


## Someone along the cliff is throwing rocks in: a splash somewhere down in the channel every few seconds.
func _attract_step(dt: float) -> void:
	_attract_t += dt
	_attract_next -= dt
	if _attract_next > 0.0:
		return
	_attract_next = _rng.randf_range(2.6, 4.2)
	var size := _rng.randf_range(0.6, 1.9)
	var pos := Vector3(_rng.randf_range(-2.5, 2.5), 0.0, _rng.randf_range(-15.0, -9.0))
	var info := {"pos": pos, "vel": Vector3(0.0, -18.0, -2.0), "size": size, "entry": 6.0}
	var sp := SpotSplash.new()
	add_child(sp)
	sp.setup(info)
	_splashes.append(sp)
	world.add_ripple(pos, size)
	audio.splash(SpotSplash.kind_of(size), size, -9.0)


func _attract_camera(dt: float, snap: bool) -> void:
	# like a drone hanging out over the channel, looking down into the deep water; drifting slowly
	var t := _attract_t * 0.11
	var eye := Vector3(sin(t) * 2.5 + 1.0, SpotWorld.LEDGE_H + 8.0 + sin(t * 0.7) * 0.6, -4.0)
	var look := Vector3(sin(t * 0.8) * 1.5, -2.0, -14.0)
	var a := 1.0 if snap else 1.0 - exp(-dt * 1.6)
	_look = _look.lerp(look, a)
	_fov = lerpf(_fov, 60.0, a)
	_eye_s = eye if snap else _eye_s.lerp(eye, a)
	cam.global_position = _eye_s
	cam.look_at(_look, Vector3.UP)
	cam.fov = _fov
