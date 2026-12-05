extends Node3D
## Splash VFX for each named splash, built from particles plus an animated crown sheet and water column.
## Grey-box quality: the shapes, sizes and timings are what's being tested; a VFX artist redoes the look.

const G := 9.8
const SHEET_SHADER := preload("res://shaders/splash_sheet.gdshader")

var _drop_mat: StandardMaterial3D
var _mist_mat: StandardMaterial3D
var _gold_mat: StandardMaterial3D
var _ice_mat: StandardMaterial3D
var _quad: QuadMesh
var _fade: Gradient
var _grow: Curve
var _sheet_noise: NoiseTexture2D

## Particle budget: low quality halves every burst, and no more than MAX_LIVE particles are alive at once
## (a big burst on top of others gets trimmed rather than dropping frames).
const MAX_LIVE := 1500
static var particle_scale := 1.0
static var live := 0


func _init() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	_drop_mat = _billboard(tex, Color(0.95, 0.98, 1.0, 1.0))
	_mist_mat = _billboard(tex, Color(0.92, 0.95, 1.0, 0.16))
	_gold_mat = _billboard(tex, Color(1.0, 0.82, 0.3, 1.0))
	_ice_mat = _billboard(tex, Color(0.85, 0.95, 1.0, 0.9))
	_quad = QuadMesh.new()
	_quad.size = Vector2.ONE
	_fade = Gradient.new()
	_fade.set_color(0, Color(1, 1, 1, 1))
	_fade.add_point(0.7, Color(1, 1, 1, 0.8))
	_fade.set_color(_fade.get_point_count() - 1, Color(1, 1, 1, 0))
	_grow = Curve.new()
	_grow.add_point(Vector2(0.0, 0.35))
	_grow.add_point(Vector2(1.0, 1.0))
	var n := FastNoiseLite.new()
	n.frequency = 0.08
	n.fractal_octaves = 3
	_sheet_noise = NoiseTexture2D.new()
	_sheet_noise.width = 128
	_sheet_noise.height = 32   # stretched up the sheet, so the holes come out as vertical streaks
	_sheet_noise.seamless = true
	_sheet_noise.noise = n


func _billboard(tex: Texture2D, c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	m.albedo_color = c
	return m


## kind: a SplashClassifier kind, or "Punch-through", "Skip", "Gold", "Ice dust".
## height: splash height in m. dir: travel direction (used by skips).
func play(kind: String, pos: Vector3, height: float, dir: Vector3 = Vector3.FORWARD) -> void:
	var at := Vector3(pos.x, 0.05, pos.z)
	var h := maxf(height, 0.2)
	var v := sqrt(2.0 * G * h)
	match kind:
		"Rip":
			_column(at, 0.35, 0.05, 0.45)
			_burst(at, {"count": 8, "vmin": 0.8, "vmax": 2.0, "spread": 10.0, "size_min": 0.03, "size_max": 0.07, "life": 0.8})
		"Kerplunk":
			_column(at, h * 0.8, 0.08, 0.6)
			_burst(at, {"count": 26, "vmin": v * 0.4, "vmax": v * 0.9, "spread": 22.0, "ring": 0.12, "radial": 2.0,
				"size_min": 0.04, "size_max": 0.1, "life": 1.0})
		"Crown":
			_crown_sheet(at, 0.25 + h * 0.06, h * 0.55, 0.9)
			_burst(at, {"count": int(50 + h * 18), "vmin": v * 0.55, "vmax": v, "spread": 22.0, "ring": 0.3 + h * 0.05,
				"radial": 3.0, "size_min": 0.05, "size_max": 0.14, "life": 1.6})
			_mist(at, h, 6)
		"Column":
			_column(at, h, 0.12 + h * 0.02, 1.3)
			_crown_sheet(at, 0.3 + h * 0.04, h * 0.3, 0.8)
			_burst(at, {"count": int(60 + h * 12), "vmin": v * 0.75, "vmax": v * 1.05, "spread": 6.0,
				"size_min": 0.06, "size_max": 0.18, "life": 2.2})
			_burst(at, {"count": 40, "vmin": v * 0.3, "vmax": v * 0.55, "spread": 30.0, "ring": 0.35, "radial": 3.0,
				"size_min": 0.05, "size_max": 0.12, "life": 1.4})
			_mist(at, h, 9)
		"Double Crown":
			_crown_sheet(at, 0.4 + h * 0.05, h * 0.45, 0.9)
			_burst(at, {"count": 90, "vmin": v * 0.5, "vmax": v * 0.85, "spread": 24.0, "ring": 0.45, "radial": 4.0,
				"size_min": 0.06, "size_max": 0.16, "life": 1.8})
			_later(0.35, "_second_crown", [at, h, v])
			_mist(at, h, 12)
		"Bellyflop":
			_burst(at, {"count": 110, "vmin": 1.5, "vmax": maxf(v * 1.3, 3.0), "spread": 72.0, "ring": 0.45, "radial": 6.0,
				"size_min": 0.05, "size_max": 0.13, "life": 1.2, "grav": 1.3})
			_mist(at + Vector3.UP * 0.3, h * 0.6, 8)
		"Punch-through":
			_column(at, h * 0.6, 0.1, 0.8)
			_burst(at, {"count": 40, "vmin": v * 0.4, "vmax": v * 0.8, "spread": 18.0, "size_min": 0.05, "size_max": 0.12, "life": 1.2})
			_burst(at + Vector3.UP * 0.05, {"count": 45, "vmin": 1.0, "vmax": 4.0, "spread": 70.0, "radial": 3.0,
				"size_min": 0.03, "size_max": 0.08, "life": 1.0, "mat": _ice_mat})
		"Ice dust":
			_burst(at + Vector3.UP * 0.07, {"count": 24, "vmin": 0.6, "vmax": 2.2, "spread": 75.0, "radial": 2.0,
				"size_min": 0.03, "size_max": 0.07, "life": 0.8, "mat": _ice_mat})
		"Skip":
			var d := Vector3(dir.x, 0.0, dir.z).normalized() if Vector2(dir.x, dir.z).length() > 0.01 else Vector3.FORWARD
			_burst(at, {"count": 16, "dir": (d + Vector3.UP * 1.2).normalized(), "vmin": 1.2, "vmax": 3.2, "spread": 28.0,
				"size_min": 0.03, "size_max": 0.08, "life": 0.7})
		"Gold":
			_burst(at + Vector3.UP * 0.3, {"count": 70, "vmin": 2.0, "vmax": 7.0, "spread": 35.0, "radial": 2.0,
				"size_min": 0.05, "size_max": 0.12, "life": 2.2, "grav": 0.25, "mat": _gold_mat})


func _second_crown(at: Vector3, h: float, v: float) -> void:
	_crown_sheet(at, 0.6 + h * 0.07, h * 0.7, 1.1)
	_column(at, h, 0.15 + h * 0.02, 1.4)
	_burst(at, {"count": 110, "vmin": v * 0.7, "vmax": v * 1.05, "spread": 20.0, "ring": 0.7, "radial": 5.0,
		"size_min": 0.06, "size_max": 0.18, "life": 2.2})


func _later(sec: float, method: String, args: Array) -> void:
	get_tree().create_timer(sec).timeout.connect(Callable(self, method).bindv(args))


func _mist(at: Vector3, h: float, count: int) -> void:
	_burst(at + Vector3.UP * 0.4, {"count": count, "vmin": 0.4, "vmax": 0.6 + h * 0.25, "spread": 50.0,
		"size_min": 0.6 + h * 0.08, "size_max": 1.2 + h * 0.16, "life": 2.6, "grav": 0.04, "drag": 0.6,
		"mat": _mist_mat, "explode": 0.7, "grow": true})


func _burst(at: Vector3, o: Dictionary) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = o.get("explode", 0.92)
	var want := int(float(o.get("count", 30)) * particle_scale)
	p.amount = clampi(mini(want, MAX_LIVE - live), 1, maxi(want, 1))
	live += p.amount
	p.lifetime = o.get("life", 1.5)
	p.mesh = _quad
	p.material_override = o.get("mat", _drop_mat)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.direction = o.get("dir", Vector3.UP)
	p.spread = o.get("spread", 20.0)
	p.initial_velocity_min = o.get("vmin", 2.0)
	p.initial_velocity_max = o.get("vmax", 6.0)
	p.gravity = Vector3(0.0, -G * float(o.get("grav", 1.0)), 0.0)
	p.scale_amount_min = o.get("size_min", 0.08)
	p.scale_amount_max = o.get("size_max", 0.2)
	var drag: float = o.get("drag", 0.0)
	p.damping_min = drag
	p.damping_max = drag * 1.5
	var radial: float = o.get("radial", 0.0)
	p.radial_accel_min = radial
	p.radial_accel_max = radial * 1.5
	var ring: float = o.get("ring", 0.0)
	if ring > 0.0:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = ring
		p.emission_ring_inner_radius = ring * 0.8
		p.emission_ring_height = 0.05
	else:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.08
	p.color_ramp = _fade
	if o.get("grow", false):
		p.scale_amount_curve = _grow
	p.position = at
	add_child(p)
	p.emitting = true
	var n := p.amount
	p.tree_exiting.connect(func() -> void: live = maxi(live - n, 0))
	get_tree().create_timer(p.lifetime + 0.8).timeout.connect(p.queue_free)
	return p


## A ragged water-sheet material (shaders/splash_sheet.gdshader); each splash gets its own copy.
func _sheet_mat(rag: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHEET_SHADER
	m.set_shader_parameter("noise_tex", _sheet_noise)
	m.set_shader_parameter("seed", randf() * 10.0)
	m.set_shader_parameter("rag", rag)
	return m


## The crown: an open, flared sheet of water that rises, flares out and collapses.
func _crown_sheet(at: Vector3, radius: float, height: float, dur: float) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.6
	c.bottom_radius = 1.0
	c.height = 1.0
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 32
	c.rings = 3
	mi.mesh = c
	var m := _sheet_mat(0.38)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var tw := mi.create_tween()
	tw.tween_method(_crown_step.bind(mi, m, at, radius, maxf(height, 0.15)), 0.0, 1.0, dur)
	tw.tween_callback(mi.queue_free)


func _crown_step(u: float, mi: MeshInstance3D, m: ShaderMaterial, at: Vector3, radius: float, height: float) -> void:
	var rise := 1.0 - pow(1.0 - minf(u / 0.35, 1.0), 2.0)
	var fall := 1.0 if u < 0.35 else 1.0 - pow((u - 0.35) / 0.65, 2.0)
	var hh := maxf(height * rise * fall, 0.01)
	var r := radius * (0.5 + 0.5 * rise + 0.4 * u)
	mi.scale = Vector3(r, hh, r)
	mi.position = at + Vector3.UP * hh * 0.5
	m.set_shader_parameter("fade", clampf((1.0 - u) * 2.0, 0.0, 1.0))
	m.set_shader_parameter("rag", 0.38 + 0.3 * u)


## The column (Worthington jet): shoots up out of the impact, then falls back.
func _column(at: Vector3, height: float, radius: float, dur: float) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.3
	c.bottom_radius = 1.0
	c.height = 1.0
	c.radial_segments = 16
	c.rings = 4
	mi.mesh = c
	var m := _sheet_mat(0.3)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var tw := mi.create_tween()
	tw.tween_method(_column_step.bind(mi, m, at, radius, maxf(height, 0.1)), 0.0, 1.0, dur)
	tw.tween_callback(mi.queue_free)


func _column_step(u: float, mi: MeshInstance3D, m: ShaderMaterial, at: Vector3, radius: float, height: float) -> void:
	var hh := maxf(height * sin(PI * clampf(u, 0.0, 1.0)) * (1.0 - 0.3 * u), 0.01)
	var r := radius * (1.0 + 0.5 * u)
	mi.scale = Vector3(r, hh, r)
	mi.position = at + Vector3.UP * hh * 0.5
	m.set_shader_parameter("fade", clampf((1.0 - u) * 2.5, 0.0, 1.0))
	m.set_shader_parameter("rag", 0.3 + 0.35 * u)
