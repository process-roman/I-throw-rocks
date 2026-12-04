extends Node3D
## Grey-box world: cliff, water (or thin ice), distance buoys, far shore, wind cues (flag + grass),
## target ring, gulls and the splash VFX. The cliff edge is at z = 0, the cliff body behind it (+z),
## the lake or sea in front (-z), water at y = 0.

const WaterSurface := preload("res://scripts/water_surface.gd")
const SplashFx := preload("res://scripts/splash_fx.gd")
const IceSheet := preload("res://scripts/ice_sheet.gd")
const Birds := preload("res://scripts/birds.gd")

var cliff_height := 35.0
var flag_pivot: Node3D
var flag_droop: Node3D
var flag: MeshInstance3D
var grass: Array[Node3D] = []
var water: WaterSurface
var fx: SplashFx
var ice: IceSheet
var birds: Birds
var target_ring: MeshInstance3D
var _noise_tex: NoiseTexture2D


func build(cliff: Dictionary) -> void:
	for c in get_children():
		c.queue_free()
	grass.clear()
	ice = null
	var h: float = cliff["h"]
	cliff_height = h
	_noise_tex = _make_noise()
	_add_environment(h)
	_add_cliff(h)
	_add_water(cliff)
	if cliff["ice"]:
		ice = IceSheet.new()
		add_child(ice)
		ice.build(int(h * 100.0) + 7, _noise_tex)
	_add_buoys()
	_add_far_shore()
	_add_flag(h)
	_add_grass(h)
	_add_target_ring()
	fx = SplashFx.new()
	add_child(fx)
	birds = Birds.new()
	add_child(birds)


## Surface height under xz: the ice top where there is ice, else the water.
func surface_y(xz: Vector2) -> float:
	if ice != null and not ice.is_open(xz):
		return IceSheet.TOP
	return 0.0


func set_target(pos: Vector3, radius: float) -> void:
	target_ring.position = Vector3(pos.x, surface_y(Vector2(pos.x, pos.z)) + 0.06, pos.z)
	target_ring.scale = Vector3(radius, 1.0, radius)
	target_ring.visible = true


func _add_target_ring() -> void:
	target_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.9
	t.outer_radius = 1.0
	t.rings = 48
	t.ring_segments = 6
	target_ring.mesh = t
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.62, 0.15)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.5, 0.1)
	m.emission_energy_multiplier = 0.6
	target_ring.material_override = m
	target_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	target_ring.visible = false
	add_child(target_ring)


func _make_noise() -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.frequency = 0.03
	n.fractal_octaves = 4
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = n
	return t


func _mat(c: Color, rough: float = 0.9, textured: bool = false, tex_scale: float = 0.08) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if textured:
		m.albedo_texture = _noise_tex
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * tex_scale
	return m


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.material_override = mat
	add_child(mi)
	return mi


func _add_environment(h: float) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.32, 0.52, 0.78)
	sm.sky_horizon_color = Color(0.86, 0.84, 0.78)
	sm.ground_horizon_color = Color(0.62, 0.62, 0.58)
	sm.ground_bottom_color = Color(0.18, 0.24, 0.3)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.82, 0.86, 0.9)
	# high cliffs look out over kilometres of water, so they need far thinner haze
	env.fog_density = 0.0012 if h < 100.0 else 0.00018
	env.fog_sky_affect = 0.2
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, 160.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)


func _add_cliff(h: float) -> void:
	var w := maxf(80.0, h * 1.5)
	_box(Vector3(w, h + 10.0, 60.0), Vector3(0.0, (h + 10.0) * 0.5 - 10.0, 30.0), _mat(Color(0.52, 0.47, 0.42), 0.95, true, 0.06))
	_box(Vector3(w, 0.1, 60.0), Vector3(0.0, h - 0.04, 30.0), _mat(Color(0.36, 0.46, 0.27), 1.0, true, 0.15))
	# side walls so high cliffs read as a fjord / bay rather than a lone block
	if h >= 30.0:
		for sx in [-1.0, 1.0]:
			_box(Vector3(60.0, h * 1.1 + 10.0, 1500.0), Vector3(sx * (w * 0.5 + 70.0 + h * 0.4), (h * 1.1 + 10.0) * 0.5 - 10.0, -650.0), _mat(Color(0.47, 0.44, 0.41), 0.95, true, 0.03))


func _add_water(cliff: Dictionary) -> void:
	water = WaterSurface.new()
	var clear: bool = cliff["clear"]
	if cliff["ice"]:
		water.setup(0.0, 0.0, Color(0.02, 0.07, 0.10), Color(0.04, 0.12, 0.16))
	elif clear:
		water.setup(0.85, cliff["chop"], Color(0.05, 0.22, 0.24), Color(0.16, 0.42, 0.40))
	else:
		water.setup(0.0, cliff["chop"], Color(0.04, 0.20, 0.28), Color(0.10, 0.36, 0.42))
	add_child(water)
	if clear:
		# a sandy bottom you can see through clear water, where sunk rocks stay
		var bed := MeshInstance3D.new()
		var p := PlaneMesh.new()
		p.size = Vector2(4000.0, 4000.0)
		bed.mesh = p
		bed.position = Vector3(0.0, -Cliffs.BOTTOM_DEPTH, 0.0)
		bed.material_override = _mat(Color(0.55, 0.5, 0.38), 1.0, true, 0.12)
		add_child(bed)


func _add_buoys() -> void:
	var orange := _mat(Color(0.95, 0.45, 0.12), 0.6)
	for d in [10, 20, 30, 40, 50, 75, 100, 150]:
		for sx in [-1.0, 1.0]:
			var mi := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 0.35
			c.bottom_radius = 0.45
			c.height = 0.9
			mi.mesh = c
			mi.material_override = orange
			mi.position = Vector3(sx * 8.0, 0.25, -float(d))
			add_child(mi)
		var lbl := Label3D.new()
		lbl.text = "%d m" % d
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 64
		lbl.outline_size = 12
		lbl.pixel_size = 0.006 + float(d) * 0.0005
		lbl.position = Vector3(8.0, 1.6 + float(d) * 0.01, -float(d))
		# fade out up close, so a label next to the camera never fills the screen
		lbl.visibility_range_begin = 24.0
		lbl.visibility_range_begin_margin = 6.0
		lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		lbl.visible = cliff_height >= 5.0  # from a low ledge they all stack up on the horizon
		add_child(lbl)


func _add_far_shore() -> void:
	var m := _mat(Color(0.42, 0.48, 0.42), 1.0, true, 0.01)
	_box(Vector3(4000.0, 30.0, 80.0), Vector3(0.0, 10.0, -1100.0), m)
	for i in 6:
		var x := -900.0 + i * 360.0
		_box(Vector3(260.0, 90.0 + (i % 3) * 50.0, 120.0), Vector3(x, 40.0, -1180.0), m)


func _add_flag(h: float) -> void:
	var pole := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.035
	c.bottom_radius = 0.045
	c.height = 3.0
	pole.mesh = c
	pole.material_override = _mat(Color(0.85, 0.85, 0.82), 0.5)
	pole.position = Vector3(-2.4, h + 1.5, 1.2)
	add_child(pole)
	flag_pivot = Node3D.new()
	flag_pivot.position = Vector3(-2.4, h + 2.9, 1.2)
	add_child(flag_pivot)
	flag_droop = Node3D.new()
	flag_pivot.add_child(flag_droop)
	flag = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.2, 0.7)
	flag.mesh = q
	var fm := _mat(Color(0.86, 0.18, 0.15), 0.8)
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	flag.material_override = fm
	flag.position = Vector3(0.62, -0.36, 0.0)
	flag_droop.add_child(flag)


func _add_grass(h: float) -> void:
	var gm := _mat(Color(0.42, 0.58, 0.25), 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 18:
		var pivot := Node3D.new()
		pivot.position = Vector3(rng.randf_range(-3.5, 3.5), h, rng.randf_range(0.15, 1.6))
		if absf(pivot.position.x) < 0.6:
			pivot.position.x += 1.2 * signf(pivot.position.x + 0.01)
		add_child(pivot)
		var blade := MeshInstance3D.new()
		var b := BoxMesh.new()
		var tall := rng.randf_range(0.25, 0.45)
		b.size = Vector3(0.035, tall, 0.035)
		blade.mesh = b
		blade.material_override = gm
		blade.position = Vector3(0.0, tall * 0.5, 0.0)
		pivot.add_child(blade)
		grass.append(pivot)


## Flag streams downwind and flutters faster in stronger wind; grass leans downwind.
func update_wind_cues(w: WindModel, t: float) -> void:
	var wv := Vector3.ZERO
	if w != null:
		wv = w.at(cliff_height, t)
	var s := wv.length()
	var d := wv / s if s > 0.05 else Vector3.ZERO
	var strength := clampf(s / 6.0, 0.0, 1.0)
	if flag_pivot != null and is_instance_valid(flag_pivot):
		if s > 0.05:
			flag_pivot.rotation.y = lerp_angle(flag_pivot.rotation.y, atan2(-d.z, d.x), 0.1)
		flag_droop.rotation.z = -lerpf(1.3, 0.08, clampf(s / 5.0, 0.0, 1.0))
		flag.rotation.x = sin(t * (5.0 + s * 2.5)) * 0.4 * maxf(strength, 0.1)
	for i in grass.size():
		var g := grass[i]
		if not is_instance_valid(g):
			continue
		if d == Vector3.ZERO:
			g.basis = Basis.IDENTITY
			continue
		var amt := strength * 0.7 + sin(t * 5.0 + float(i) * 1.7) * 0.12 * strength
		g.basis = Basis(Vector3.UP.cross(d).normalized(), amt)
