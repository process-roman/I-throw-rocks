class_name SpotSplash
extends Node3D
## One splash, built from what a rock really throws up when it goes in:
##   a crown: the ring-shaped sheet of water that rises, flares and tears into fingers,
##   the jet: the column that shoots up from the middle once the air cavity under it collapses,
##   droplets: from the crown rim and from the top of the jet, streaking as they fly,
##   mist: for big ones, spray hanging in the air,
##   the dome: for the boulder, a white hump of water that swells up first ("mini nuke"),
## plus the rings, foam and the white bubble cloud on the water itself (SpotWorld.add_ripple).
## Everything runs on game time (step()), so slow motion slows it all down.

const KINDS := ["Plip", "Bloop", "Crown", "Column", "Mini Nuke"]

## size: ~0.3 pebble .. 1 stone .. 1.5 big rock .. 4 boulder (SpotPlay's "size").
const PARAMS := {
	"Plip":      {"r": 0.13, "h": 0.06, "rise": 0.09, "fingers": 10.0, "jet_w": 0.022, "jet": 0.5, "jet_at": 0.16,
		"drops": 30, "drop_v": Vector2(1.2, 2.6), "drop_s": 0.022, "mist": 0, "dome": false},
	"Bloop":     {"r": 0.32, "h": 0.28, "rise": 0.13, "fingers": 13.0, "jet_w": 0.05, "jet": 1.0, "jet_at": 0.24,
		"drops": 90, "drop_v": Vector2(1.6, 3.6), "drop_s": 0.04, "mist": 0, "dome": false},
	"Crown":     {"r": 0.62, "h": 0.75, "rise": 0.19, "fingers": 16.0, "jet_w": 0.12, "jet": 1.9, "jet_at": 0.34,
		"drops": 180, "drop_v": Vector2(2.2, 5.0), "drop_s": 0.06, "mist": 10, "dome": false},
	"Column":    {"r": 1.0, "h": 1.3, "rise": 0.25, "fingers": 18.0, "jet_w": 0.35, "jet": 4.2, "jet_at": 0.42,
		"drops": 280, "drop_v": Vector2(3.0, 6.5), "drop_s": 0.08, "mist": 24, "dome": false},
	"Mini Nuke": {"r": 1.9, "h": 2.6, "rise": 0.34, "fingers": 22.0, "jet_w": 0.75, "jet": 8.5, "jet_at": 0.5,
		"drops": 520, "drop_v": Vector2(4.0, 9.5), "drop_s": 0.11, "mist": 48, "dome": true},
}

static var _noise_tex: NoiseTexture2D
static var _tube: ArrayMesh
static var _lathe: ArrayMesh
static var _soft: ImageTexture

var kind := "Bloop"
var size := 1.0
var age := 0.0
var life := 4.0
var _mats: Array[ShaderMaterial] = []
var _particles: Array[GPUParticles3D] = []
var _jet_drops: GPUParticles3D
var _jet_burst_at := 0.0
var _p := {}


static func kind_of(size_: float) -> String:
	if size_ < 0.55:
		return "Plip"
	if size_ < 1.15:
		return "Bloop"
	if size_ < 2.2:
		return "Crown"
	if size_ < 3.3:
		return "Column"
	return "Mini Nuke"


## info: SpotPlay's impact (pos, vel, size, entry ...).
func setup(info: Dictionary) -> void:
	size = info["size"]
	kind = kind_of(size)
	_p = PARAMS[kind]
	# scale within the kind so two stones don't look identical
	var lo := {"Plip": 0.3, "Bloop": 0.55, "Crown": 1.15, "Column": 2.2, "Mini Nuke": 3.3}[kind] as float
	var k := 1.0 + clampf((size - lo) / maxf(lo, 0.1), 0.0, 0.6) * 0.5
	position = info["pos"]
	# a slanted entry throws the splash forward: tip it along the rock's path a little
	var v: Vector3 = info["vel"]
	var hv := Vector3(v.x, 0.0, v.z)
	if hv.length() > 0.5:
		var axis := hv.normalized().cross(Vector3.UP)
		rotate(axis, -deg_to_rad(clampf(float(info["entry"]), 0.0, 40.0)) * 0.4)
	_static_init_res()
	var seed := randf() * 10.0
	var r: float = _p["r"] * k
	var h: float = _p["h"] * k
	var rise: float = _p["rise"]
	if _p["dome"]:
		# the big one: a wide low crown, and inside it a tall white wall of water bursting up
		_add_sheet(_tube, {"radius": r, "height": h * 0.8, "rise": rise, "flare": 0.9, "fingers": _p["fingers"], "seed": seed,
			"foam_floor": 0.8})
		_add_sheet(_tube, {"radius": r * 0.5, "height": h * 1.7, "rise": rise * 1.5, "flare": 0.22,
			"fingers": float(_p["fingers"]) * 0.7, "seed": seed + 4.1, "foam_floor": 1.0})
	else:
		_add_sheet(_tube, {"radius": r, "height": h, "rise": rise, "flare": 0.6, "fingers": _p["fingers"], "seed": seed,
			"whiteness": 0.75 if kind == "Plip" else 1.0, "foam_floor": {"Column": 0.5, "Crown": 0.15}.get(kind, 0.0)})
	var jet_dur := 2.0 * sqrt(2.0 * float(_p["jet"]) * k / 9.81)
	var jm := _material("res://shaders/splash_jet.gdshader", {"delay": _p["jet_at"], "duration": jet_dur,
		"peak": float(_p["jet"]) * k, "width": float(_p["jet_w"]) * k, "seed": seed})
	_add_mesh(_lathe, jm)
	# droplets off the crown rim right away, and a second burst from the top of the jet as it breaks up
	var dv: Vector2 = _p["drop_v"]
	_particles.append(_drops(int(float(_p["drops"]) * 0.7), r * 0.9, dv * sqrt(k), float(_p["drop_s"]) * k, 0.25, 1.0))
	_jet_drops = _drops(int(float(_p["drops"]) / 3.0), float(_p["jet_w"]) * k, Vector2(0.6, 1.8) * sqrt(k), float(_p["drop_s"]) * k, 0.6, 0.0)
	_jet_drops.emitting = false
	_jet_burst_at = float(_p["jet_at"]) + jet_dur * 0.45
	_particles.append(_jet_drops)
	if int(_p["mist"]) > 0:
		_particles.append(_mist(int(_p["mist"]), r, h))
	life = maxf(float(_p["jet_at"]) + jet_dur, rise * 3.2) + 2.5


func set_speed(s: float) -> void:
	for p in _particles:
		p.speed_scale = s


func step(dt: float) -> void:
	age += dt
	for m in _mats:
		m.set_shader_parameter("age", age)
	if _jet_drops != null and not _jet_drops.emitting and age >= _jet_burst_at:
		_jet_drops.position = Vector3(0.0, float(_p["jet"]) * 0.9, 0.0)
		_jet_drops.emitting = true
	if age > life:
		queue_free()


# ---------------------------------------------------------------- pieces

func _material(path: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	m.set_shader_parameter("noise_tex", _noise_tex)
	for key in params:
		m.set_shader_parameter(key, params[key])
	m.set_shader_parameter("age", 0.0)
	m.render_priority = 2   # after the water, so the sheet blends over it
	_mats.append(m)
	return m


func _add_sheet(mesh: Mesh, params: Dictionary) -> void:
	_add_mesh(mesh, _material("res://shaders/splash_crown.gdshader", params))


func _add_mesh(mesh: Mesh, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-12.0, -1.0, -12.0), Vector3(24.0, 16.0, 24.0))
	add_child(mi)


func _drops(amount: int, ring: float, speed: Vector2, s: float, spread_up: float, explode: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = maxi(amount, 4)
	p.lifetime = 2.2
	p.one_shot = true
	p.explosiveness = 0.85 if explode > 0.5 else 0.6
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-15.0, -2.0, -15.0), Vector3(30.0, 20.0, 30.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = maxf(ring, 0.01)
	pm.emission_ring_inner_radius = maxf(ring * 0.7, 0.0)
	pm.emission_ring_height = 0.02
	pm.direction = Vector3.UP
	pm.spread = 28.0 + spread_up * 30.0
	pm.initial_velocity_min = speed.x
	pm.initial_velocity_max = speed.y
	pm.radial_velocity_min = speed.x * 0.35
	pm.radial_velocity_max = speed.y * 0.55
	pm.gravity = Vector3(0.0, -9.81, 0.0)
	pm.damping_min = 0.05
	pm.damping_max = 0.3
	pm.scale_min = s * 0.3
	pm.scale_max = s * 1.3
	# mostly small drops, a few big ones
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 1.0))
	sc.add_point(Vector2(1.0, 0.75))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	pm.particle_flag_align_y = true
	var fade := Gradient.new()
	fade.set_offset(0, 0.0)
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_offset(1, 1.0)
	fade.set_color(1, Color(1, 1, 1, 0.6))
	var gt := GradientTexture1D.new()
	gt.gradient = fade
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var dm := ShaderMaterial.new()
	dm.render_priority = 3
	dm.shader = load("res://shaders/splash_drop.gdshader")
	q.material = dm
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	return p


func _mist(amount: int, r: float, h: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount * 2
	p.lifetime = 3.2
	p.one_shot = true
	p.explosiveness = 0.7
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-15.0, -2.0, -15.0), Vector3(30.0, 20.0, 30.0))
	var pm := ParticleProcessMaterial.new()
	# a flat layer a little above the water, so no sprite cuts through the surface (a hard straight line)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(r * 0.8, r * 0.15, r * 0.8)
	p.position = Vector3(0.0, r * 0.7, 0.0)
	pm.direction = Vector3.UP
	pm.spread = 60.0
	pm.initial_velocity_min = h * 0.6
	pm.initial_velocity_max = h * 1.8
	pm.gravity = Vector3(0.0, -0.6, 0.0)
	pm.damping_min = 1.0
	pm.damping_max = 2.0
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.scale_min = r * 0.7
	pm.scale_max = r * 1.6
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.4))
	grow.add_point(Vector2(1.0, 1.6))
	var ct := CurveTexture.new()
	ct.curve = grow
	pm.scale_curve = ct
	var fade := Gradient.new()
	fade.set_offset(0, 0.0)
	fade.set_color(0, Color(1, 1, 1, 0.3))
	fade.set_offset(1, 1.0)
	fade.set_color(1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = fade
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _soft
	mat.albedo_color = Color(0.95, 0.97, 1.0)
	mat.roughness = 1.0
	mat.disable_receive_shadows = true
	mat.render_priority = 3
	q.material = mat
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.emitting = true
	return p


# ---------------------------------------------------------------- shared resources

static func _static_init_res() -> void:
	if _noise_tex != null:
		return
	_noise_tex = NoiseTexture2D.new()
	_noise_tex.width = 256
	_noise_tex.height = 256
	_noise_tex.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	fn.fractal_octaves = 4
	_noise_tex.noise = fn
	_tube = _make_tube(160, 12)
	_lathe = _make_tube(24, 18)
	_soft = _spray_sprite()


## A wisp of spray for the mist: a soft, lumpy, see-through blob (not a ball).
static func _spray_sprite() -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 7
	n.frequency = 0.045
	n.fractal_octaves = 5
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var d := Vector2(x - 63.5, y - 63.5).length() / 64.0
			# a soft gaussian blob with wispy noise: puffs that blend into one cloud, not cotton balls
			var fall := exp(-d * d * 4.5)
			var v := n.get_noise_2d(x, y) * 0.5 + 0.5
			var a := clampf(fall * (0.35 + v * 0.9), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


## A tube of seg x rings quads with UV.x round it and UV.y up it; the shaders give it its shape.
static func _make_tube(seg: int, rings: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rings + 1:
		for i in seg + 1:
			var u := float(i) / float(seg)
			var v := float(j) / float(rings)
			st.set_uv(Vector2(u, v))
			st.set_normal(Vector3(cos(u * TAU), 0.0, sin(u * TAU)))
			st.add_vertex(Vector3(cos(u * TAU), v, sin(u * TAU)))
	for j in rings:
		for i in seg:
			var a := j * (seg + 1) + i
			var b := a + 1
			var c := a + seg + 1
			var d := c + 1
			st.add_index(a)
			st.add_index(c)
			st.add_index(b)
			st.add_index(b)
			st.add_index(c)
			st.add_index(d)
	return st.commit()
