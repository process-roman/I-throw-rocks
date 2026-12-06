class_name SpotUnderwater
extends Node3D
## The underwater replay ("wait for it"): a camera a couple of metres down beside the impact watches the
## rock punch through the surface in slow motion, dragging a silvery air cavity behind it that pinches shut
## and bursts into bubbles, then sink away trailing bubbles. A heavy rock reaches the floor and kicks up
## silt. Sunlight shafts slant down through the blue.

signal finished
signal floor_hit(size: float)

const RHO := 2.6                         # rock density, t/m³
const SINK := {"pebble": 1.4, "stone": 2.4, "big": 3.6, "boulder": 7.5}   # terminal speed in water, m/s

var cam: Camera3D
var t := 0.0
var length := 2.4                        # game seconds the shot lasts (after the entry)

var _world: SpotWorld
var _rock_node: Node3D
var _rock: Dictionary
var _size := 1.0
var _r := 0.1
var _entry := Vector3.ZERO
var _pos := Vector3.ZERO
var _vel := Vector3.ZERO
var _g := 6.0
var _k := 1.0
var _cav: MeshInstance3D
var _cav_mat: ShaderMaterial
var _cav_r := 0.2
var _pinch_t := 0.15
var _popped := false
var _trail: GPUParticles3D
var _particles: Array[GPUParticles3D] = []
var _shaft_mats: Array[ShaderMaterial] = []
var _landed := false
var _land_t := 0.0
var _look := Vector3.ZERO
var _spin_axis := Vector3.RIGHT
var _spin := 1.0
var _clock := 0.0


## rock_node: the rock's model (already in the scene); info: SpotPlay's impact.
func start(world: SpotWorld, rock_node: Node3D, info: Dictionary) -> void:
	_world = world
	_rock_node = rock_node
	_rock = info["rock"]
	_size = info["size"]
	_r = SpotRocks.radius(_rock)
	_entry = info["pos"]
	var v: Vector3 = info["vel"]
	var speed := v.length()
	_g = 9.81 * (1.0 - 1.0 / RHO)
	var vt: float = SINK.get(_rock["id"], 2.5)
	_k = _g / (vt * vt)
	_vel = v * 0.72                       # the entry itself costs speed
	t = -0.1                              # a beat before it breaks through
	_pos = _entry - v * 0.1
	_spin_axis = Vector3(1.0, randf_range(-0.4, 0.4), randf_range(-0.4, 0.4)).normalized()
	_spin = float(_rock["tumble"]) * 0.5
	_cav_r = _r * (1.6 + speed * 0.05)
	_pinch_t = 0.09 + 0.05 * _size
	length = 2.4 if _size < 3.0 else 2.9
	_rock_node.visible = true
	_rock_node.global_position = _pos

	cam = Camera3D.new()
	cam.fov = 58.0
	cam.near = 0.05
	cam.far = 120.0
	add_child(cam)
	var cp := _entry + Vector3(0.84, 0.0, -0.54) * (1.8 + 0.7 * _size)
	cp.y = -1.4 - 0.15 * _size
	for i in 6:   # keep the camera in open water, off the cliff
		if world.height_at(cp.x, cp.z) < cp.y - 1.2:
			break
		cp += Vector3(0.0, 0.0, -1.2)
	cam.global_position = cp
	_look = Vector3(_entry.x, -1.4, _entry.z)
	cam.look_at(_look)
	cam.make_current()

	SpotSplash._static_init_res()
	_cav_mat = ShaderMaterial.new()
	_cav_mat.shader = load("res://shaders/cavity.gdshader")
	_cav_mat.set_shader_parameter("noise_tex", SpotSplash._noise_tex)
	_cav_mat.set_shader_parameter("radius", _cav_r)
	_cav = MeshInstance3D.new()
	_cav.mesh = SpotSplash._lathe
	_cav.material_override = _cav_mat
	_cav.custom_aabb = AABB(Vector3(-30.0, -30.0, -30.0), Vector3(60.0, 60.0, 60.0))
	_cav.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cav.visible = false
	add_child(_cav)

	_trail = _bubbles(int(90 + 70 * _size), 2.6, _r * 0.7, Vector2(0.015, 0.05) * (0.7 + _size * 0.4), false)
	_trail.emitting = false
	_shafts()


func step(dt: float, time_scale: float) -> void:
	t += dt
	_clock += dt
	for p in _particles:
		p.speed_scale = time_scale
	if t < 0.0:
		_pos += _vel / 0.72 * dt
	elif not _landed:
		var a := Vector3(0.0, -_g, 0.0) - _vel * (_k * _vel.length())
		_vel += a * dt
		_pos += _vel * dt
		var floor_y := _world.height_at(_pos.x, _pos.z)
		if _pos.y - _r * 0.8 <= floor_y:
			_pos.y = floor_y + _r * 0.8
			_landed = true
			_land_t = t
			_silt()
			floor_hit.emit(_size)
	_rock_node.global_position = _pos
	if not _landed:
		_rock_node.global_rotate(_spin_axis, _spin * dt)
	_trail.global_position = _pos
	_trail.emitting = t > 0.0 and not _landed and _vel.length() > 0.6 and t < 1.8

	# the cavity: open from the entry down to the rock until it pinches shut
	if t >= 0.0 and t < _pinch_t * 1.6:
		_cav.visible = true
		_cav_mat.set_shader_parameter("top", _entry + Vector3(0.0, 0.05, 0.0))
		_cav_mat.set_shader_parameter("bottom", _pos + _vel.normalized() * -_r * 0.4)
		_cav_mat.set_shader_parameter("pinch", smoothstep(_pinch_t * 0.4, _pinch_t, t))
		_cav_mat.set_shader_parameter("age", t)
	elif _cav.visible:
		_cav.visible = false
	if not _popped and t >= _pinch_t:
		_popped = true
		_burst()

	for m in _shaft_mats:
		m.set_shader_parameter("now", _clock)
	# the camera follows the rock down, lagging like a diver turning their head
	var target := _entry.lerp(_pos, clampf(t * 3.0, 0.0, 1.0)) + Vector3(0.0, 0.4, 0.0)
	_look = _look.lerp(target, 1.0 - exp(-dt / maxf(time_scale, 0.2) * 3.0))
	cam.look_at(_look)
	cam.rotate_object_local(Vector3.RIGHT, 0.004 * sin(_clock * 1.1))
	cam.rotate_object_local(Vector3.UP, 0.004 * sin(_clock * 0.8 + 1.0))
	cam.fov = lerpf(58.0, 50.0, clampf(t / length, 0.0, 1.0))

	if t >= length or (_landed and t > _land_t + 1.1):
		finished.emit()


func time_scale_now() -> float:
	# very slow as it comes in, easing back towards real time as it sinks
	return lerpf(0.3, 0.85, smoothstep(0.05, 0.9, t))


# ---------------------------------------------------------------- pieces

func _bubbles(amount: int, life: float, radius: float, sz: Vector2, burst: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = maxi(amount, 8)
	p.lifetime = life
	p.one_shot = burst
	p.explosiveness = 0.75 if burst else 0.0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-20.0, -20.0, -20.0), Vector3(40.0, 40.0, 40.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = maxf(radius, 0.01)
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.5
	pm.gravity = Vector3(0.0, 3.2, 0.0)
	pm.damping_min = 1.5
	pm.damping_max = 3.0
	pm.scale_min = sz.x
	pm.scale_max = sz.y
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.8
	pm.turbulence_noise_scale = 1.5
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.2
	var fade := Gradient.new()
	fade.set_offset(0, 0.0)
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_offset(1, 1.0)
	fade.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = fade
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/bubble.gdshader")
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	_particles.append(p)
	p.emitting = true
	return p


## The cavity seals and the air in it breaks into a cloud of bubbles along where it was.
func _burst() -> void:
	var depth := maxf(_entry.y - _pos.y, 0.2)
	var p := _bubbles(int(60 + 120 * _size), 3.0, _cav_r * 0.8, Vector2(0.025, 0.09) * (0.7 + _size * 0.35), true)
	var pm := p.process_material as ParticleProcessMaterial
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(_cav_r * 0.6, depth * 0.5, _cav_r * 0.6)
	p.global_position = (_entry + _pos) * 0.5
	p.restart()


func _silt() -> void:
	var p := GPUParticles3D.new()
	p.amount = int(30 + 30 * _size)
	p.lifetime = 3.5
	p.one_shot = true
	p.explosiveness = 0.9
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-20.0, -20.0, -20.0), Vector3(40.0, 40.0, 40.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = _r
	pm.direction = Vector3.UP
	pm.spread = 80.0
	pm.initial_velocity_min = 0.6 * _size
	pm.initial_velocity_max = 1.6 * _size
	pm.gravity = Vector3(0.0, -0.15, 0.0)
	pm.damping_min = 1.5
	pm.damping_max = 2.5
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.scale_min = 0.9 * _size
	pm.scale_max = 2.0 * _size
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.5))
	grow.add_point(Vector2(1.0, 1.8))
	var ct := CurveTexture.new()
	ct.curve = grow
	pm.scale_curve = ct
	var fade := Gradient.new()
	fade.set_offset(0, 0.0)
	fade.set_color(0, Color(0.5, 0.47, 0.38, 0.35))
	fade.set_offset(1, 1.0)
	fade.set_color(1, Color(0.4, 0.42, 0.36, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = fade
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = SpotSplash._soft
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = mat
	p.draw_pass_1 = q
	add_child(p)
	_particles.append(p)
	p.global_position = _pos
	p.emitting = true


## Slanting shafts of sunlight around the shot.
func _shafts() -> void:
	var sun := _world.sun_direction()
	var tilt := Vector3(-sun.x, 0.0, -sun.z) * 0.35   # refracted: steeper than the sun outside
	for i in 7:
		var q := QuadMesh.new()
		q.size = Vector2(randf_range(2.5, 5.0), 18.0)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/light_shaft.gdshader")
		m.set_shader_parameter("strength", randf_range(0.025, 0.05))
		m.set_shader_parameter("seed", randf() * 10.0)
		q.material = m
		_shaft_mats.append(m)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		# in open water between the camera and the impact, not against the cliff
		var base := _entry.lerp(cam.global_position, randf_range(0.0, 0.8)) + Vector3(randf_range(-5.0, 5.0), 0.0, randf_range(-5.0, 1.0))
		base.y = 0.0
		var mid := base + Vector3(0.0, -8.0, 0.0) + tilt * 8.0
		mi.global_position = mid
		# stand it along the shaft's slant, turned to face the camera
		var axis := (base - mid).normalized()
		var to_cam := cam.global_position - mid
		var face := (to_cam - axis * to_cam.dot(axis)).normalized()
		mi.global_basis = Basis(axis.cross(face).normalized(), axis, face)
