class_name SpotWorld
extends Node3D
## Blue Hollow: a flooded quarry with clear, deep water. You stand on a ledge LEDGE_H metres up on the
## south rim and look down. Built from scanned assets (Poly Haven, CC0): a photographic sky, scanned
## rock faces for the walls under you and around the lake, and a sculpted heightfield for the rest
## (rim, walls, the underwater shelf and the deep floor), all textured with scanned materials.
## Water is at y = 0. -Z is out over the lake.

const LEDGE_H := 19.0
const LAKE_CENTER := Vector2(0.0, -82.0)   # x, z
const LAKE_RX := 52.0
const LAKE_RZ := 80.0
const SKY := "res://assets/polyhaven/sky/kloofendal_48d_partly_cloudy_puresky_2k.hdr"
const TEX := "res://assets/polyhaven/textures/"
const SKY_TURN_DEG := 118.0     # turns the panorama so the sun is on your right: it side-lights the
                                # splash and its glint on the water stays out of the look-down view
const SUN_ELEVATION_DEG := 47.8  # measured from the panorama (its brightest pixel)
const SUN_U := 0.5947

var water: MeshInstance3D
var water_mat: ShaderMaterial
var terrain_mat: ShaderMaterial
var env: Environment
var sun: DirectionalLight3D
var underwater := false
var low_quality := false
var with_scans := true          # tests can leave the scanned rocks out
var _ripples: Array[Vector4] = []
var _now := 0.0
var _noise := FastNoiseLite.new()
var _shore := FastNoiseLite.new()   # wiggles the shoreline into coves and points
var _detail := FastNoiseLite.new()  # roughens the lip right under you
var _above_fog := {}


## The ground shape is ready from the start (height_at works before the node enters the tree).
func _init() -> void:
	_noise.seed = 11
	_noise.frequency = 0.035
	_noise.fractal_octaves = 4
	_shore.seed = 3
	_shore.frequency = 0.07
	_shore.fractal_octaves = 3
	_detail.seed = 23
	_detail.frequency = 0.55
	_detail.fractal_octaves = 3
	for i in 16:
		_ripples.append(Vector4.ZERO)


func _ready() -> void:
	_build_sky()
	_build_terrain()
	if with_scans:
		_build_cliffs()
	_build_water()


## Game time drives the waves and caustics, so slow motion slows them too.
func tick(dt: float) -> void:
	_now += dt
	water_mat.set_shader_parameter("now", _now)
	terrain_mat.set_shader_parameter("now", _now)


func now() -> float:
	return _now


## A splash at pos with a size of about 0.3 (pebble) to 4 (boulder): rings, bubble cloud, foam.
func add_ripple(pos: Vector3, strength: float) -> void:
	var oldest := 0
	for i in _ripples.size():
		if _ripples[i].w <= 0.0:
			oldest = i
			break
		if _ripples[i].z < _ripples[oldest].z:
			oldest = i
	_ripples[oldest] = Vector4(pos.x, pos.z, _now, strength)
	water_mat.set_shader_parameter("ripples", _ripples)


## Swaps the air look for the underwater one (fog, colour, light).
func set_underwater(on: bool) -> void:
	if on == underwater:
		return
	underwater = on
	if on:
		# blue-green and thick, and darker the deeper you look (height fog below the surface)
		env.fog_light_color = Color(0.02, 0.15, 0.19)
		env.fog_density = 0.085
		env.fog_sky_affect = 1.0
		env.fog_light_energy = 0.8
		env.fog_height = -1.0
		env.fog_height_density = 0.12
		env.adjustment_saturation = 1.15
		env.adjustment_contrast = 1.1
	else:
		env.fog_light_color = _above_fog["color"]
		env.fog_density = _above_fog["density"]
		env.fog_sky_affect = _above_fog["sky"]
		env.fog_light_energy = 1.0
		env.fog_height_density = 0.0
		env.adjustment_saturation = 1.06
		env.adjustment_contrast = 1.04


## Height of the ground (or lake floor) at x, z.
func height_at(x: float, z: float) -> float:
	var e := _ellipse(x, z)
	var d_in := (1.0 - e) * minf(LAKE_RX, LAKE_RZ)    # metres inside the shoreline (negative = on land)
	# coves and points along the shore, calmer where you stand so the lip is at z = -2.4 under you
	var here := smoothstep(9.0, 3.0, absf(x)) * smoothstep(-16.0, -6.0, z)
	d_in += _shore.get_noise_2d(x, z) * 3.0 * (1.0 - here * 0.85) - here * 0.4
	# and a broken, rocky edge right where you look over it
	var rough := here * _detail.get_noise_2d(x, z)
	d_in += rough * 0.6
	var n := _noise.get_noise_2d(x, z)
	if d_in <= 0.0:
		# the rim: a little higher further back, with lumps
		var rim := LEDGE_H + (-d_in) * 0.12 + n * 2.5
		if z > -60.0:
			rim = lerpf(LEDGE_H + n * 0.6, rim, smoothstep(2.0, 14.0, -d_in))   # flatter where you stand
		return rim + rough * 0.25 * exp(d_in * 0.6)
	# right under the ledge the wall is steeper and drops into a deep channel (dark blue straight down,
	# room for a boulder to plunge); either side of it a shallow shelf (turquoise, boulders, caustics)
	var chan := smoothstep(10.0, 5.0, absf(x)) * smoothstep(-40.0, -24.0, z)
	var wall_w := lerpf(3.5, 2.2, chan)
	if d_in < wall_w:
		# the wall: near vertical, from the rim to the water and on down
		var t := d_in / wall_w
		var top := LEDGE_H + n * 0.6
		return lerpf(top, lerpf(-2.0, -12.0, chan), smoothstep(0.0, 1.0, t)) + (n * 1.5 + rough * 0.5) * (1.0 - t)
	# under water: a ledge just below the surface, then the drop into the deep
	var shelf := -2.0 - (d_in - wall_w) * 0.35 + n * 1.2
	shelf = lerpf(shelf, -12.0 - (d_in - wall_w) * 0.5 + n * 1.5, chan)
	var deep := -24.0 + n * 3.0
	return lerpf(shelf, deep, smoothstep(8.0, 26.0, d_in))


func _ellipse(x: float, z: float) -> float:
	var dx := (x - LAKE_CENTER.x) / LAKE_RX
	var dz := (z - LAKE_CENTER.y) / LAKE_RZ
	return sqrt(dx * dx + dz * dz)


## Where on the panorama the sun is, as a world direction (after SKY_TURN_DEG).
func sun_direction() -> Vector3:
	# Godot's panorama: u = 0 looks down -Z, u grows clockwise seen from above; sky_rotation turns it back
	var az := SUN_U * TAU - deg_to_rad(SKY_TURN_DEG)
	var el := deg_to_rad(SUN_ELEVATION_DEG)
	return Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)).normalized()


# ---------------------------------------------------------------- sky and light

func _build_sky() -> void:
	env = Environment.new()
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load(SKY)
	pm.energy_multiplier = 1.0
	sky.sky_material = pm
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.sky_rotation = Vector3(0.0, deg_to_rad(SKY_TURN_DEG), 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.2
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.72, 0.82)
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.06
	env.adjustment_contrast = 1.04
	_above_fog = {"color": env.fog_light_color, "density": env.fog_density, "sky": env.fog_sky_affect}
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	var d := sun_direction()
	sun.look_at_from_position(Vector3.ZERO, -d, Vector3.UP if absf(d.y) < 0.99 else Vector3.FORWARD)
	sun.light_energy = 1.6
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 140.0
	add_child(sun)


func apply_quality() -> void:
	sun.shadow_enabled = not low_quality
	sun.directional_shadow_max_distance = 60.0 if low_quality else 140.0


# ---------------------------------------------------------------- ground

func _tex(name: String) -> Texture2D:
	return load(TEX + name)


func _build_terrain() -> void:
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = load("res://shaders/spot_terrain.gdshader")
	terrain_mat.set_shader_parameter("rock_albedo", _tex("aerial_rocks_02_diff_1k.jpg"))
	terrain_mat.set_shader_parameter("rock_normal", _tex("aerial_rocks_02_nor_gl_1k.jpg"))
	terrain_mat.set_shader_parameter("pebble_albedo", _tex("ganges_river_pebbles_diff_1k.jpg"))
	terrain_mat.set_shader_parameter("pebble_normal", _tex("ganges_river_pebbles_nor_gl_1k.jpg"))
	terrain_mat.set_shader_parameter("grass_albedo", _tex("aerial_grass_rock_diff_1k.jpg"))
	terrain_mat.set_shader_parameter("grass_normal", _tex("aerial_grass_rock_nor_gl_1k.jpg"))
	terrain_mat.set_shader_parameter("ground_albedo", _tex("rocky_terrain_02_diff_2k.jpg"))
	terrain_mat.set_shader_parameter("ground_normal", _tex("rocky_terrain_02_nor_gl_1k.jpg"))
	terrain_mat.set_shader_parameter("lichen_albedo", _tex("lichen_rock_diff_2k.jpg"))
	terrain_mat.set_shader_parameter("lichen_normal", _tex("lichen_rock_nor_gl_1k.jpg"))
	# the finer the closer to you: 25 cm at the lip under your feet, 1 m around the near lake, 3 m beyond.
	# Each hole lines up with the coarser grid so the patches meet without overlapping.
	var lip := Rect2(-10.0, -9.0, 20.0, 10.0)
	var near := Rect2(-39.0, -45.0, 78.0, 57.0)
	_terrain_patch(lip, 0.25)
	_terrain_patch(near, 1.0, lip)
	_terrain_patch(Rect2(-150.0, -231.0, 300.0, 300.0), 3.0, near)


## A grid of heights over rect (x, z). Cells inside `hole` are skipped (a finer patch covers them).
func _terrain_patch(rect: Rect2, step: float, hole: Rect2 = Rect2()) -> void:
	var nx := int(rect.size.x / step)
	var nz := int(rect.size.y / step)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := PackedVector3Array()
	pts.resize((nx + 1) * (nz + 1))
	for j in nz + 1:
		for i in nx + 1:
			var x := rect.position.x + i * step
			var z := rect.position.y + j * step
			pts[j * (nx + 1) + i] = Vector3(x, height_at(x, z), z)
	for j in nz:
		for i in nx:
			var cell := Rect2(rect.position.x + i * step, rect.position.y + j * step, step, step)
			if hole.size.x > 0.0 and hole.grow(0.001).encloses(cell):
				continue
			var a := pts[j * (nx + 1) + i]
			var b := pts[j * (nx + 1) + i + 1]
			var cc := pts[(j + 1) * (nx + 1) + i + 1]
			var d := pts[(j + 1) * (nx + 1) + i]
			for v in [a, b, cc, a, cc, d]:
				st.set_uv(Vector2(v.x, v.z) * 0.1)
				st.add_vertex(v)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = terrain_mat
	add_child(mi)


# ---------------------------------------------------------------- scanned cliffs

func _scan(id: String) -> Node3D:
	var ps: PackedScene = load("res://assets/polyhaven/%s/%s.gltf" % [id, id])
	return ps.instantiate()


func _build_cliffs() -> void:
	# the lip you stand on: a real rock edge at the bottom right of your view
	_place("rock_face_02", Vector3(1.6, LEDGE_H - 6.4, -2.9), Vector3.FORWARD, 1.7, -0.3, 35.0).name = "Lip"
	# under you: boulders on the shelves either side, and a few down in the deep channel
	_place("rock_moss_set_01", _on_floor(-11.0, -10.0, 0.2), Vector3.FORWARD, 1.3, 0.4, 0.0)
	_place("rock_moss_set_02", _on_floor(11.0, -13.0, 0.1), Vector3.FORWARD, 1.6, -0.8, 0.0)
	_place("rock_moss_set_01", _on_floor(1.0, -19.0, 0.3), Vector3.FORWARD, 1.8, 2.0, 0.0)
	# rock faces standing along the waterline, all the way round
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var n := 22
	for k in n:
		var a := TAU * float(k) / float(n) + rng.randf_range(-0.05, 0.05)
		var e := 1.0 - 2.8 / minf(LAKE_RX, LAKE_RZ)
		var x := LAKE_CENTER.x + sin(a) * LAKE_RX * e
		var z := LAKE_CENTER.y + cos(a) * LAKE_RZ * e
		if z > -24.0 and absf(x) < 20.0:
			continue   # the wall under you
		var to_mid := Vector3(LAKE_CENTER.x - x, 0.0, LAKE_CENTER.y - z).normalized()
		var big := k % 3 != 1
		_place("rock_face_01" if big else "rock_face_02", Vector3(x, rng.randf_range(-6.0, -3.0), z),
			to_mid, rng.randf_range(5.5, 7.0) if big else rng.randf_range(4.5, 6.0), rng.randf_range(-0.3, 0.3),
			35.0 if big else 25.0)


func _on_floor(x: float, z: float, sink: float) -> Vector3:
	return Vector3(x, height_at(x, z) + sink, z)


## A scanned piece whose front (local +Z) looks along `facing`, scaled by s, turned by `turn` (rad) and
## tipped forward by `pitch_deg` (the scans lean back; this stands them up).
func _place(id: String, pos: Vector3, facing: Vector3, s: float, turn: float, pitch_deg: float) -> Node3D:
	var node := _scan(id)
	var f := Vector3(facing.x, 0.0, facing.z).normalized().rotated(Vector3.UP, turn)
	node.basis = (Basis.looking_at(-f, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(pitch_deg))).scaled(Vector3.ONE * s)
	node.position = pos
	add_child(node)
	return node


# ---------------------------------------------------------------- water

func _build_water() -> void:
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://shaders/spot_water.gdshader")
	water_mat.set_shader_parameter("wave_a", _wave_tex(0.6, 7))
	water_mat.set_shader_parameter("wave_b", _wave_tex(1.1, 19))
	var fn := NoiseTexture2D.new()
	fn.width = 256
	fn.height = 256
	fn.seamless = true
	var nz := FastNoiseLite.new()
	nz.frequency = 0.03
	nz.fractal_octaves = 3
	fn.noise = nz
	water_mat.set_shader_parameter("foam_noise", fn)
	water_mat.set_shader_parameter("ripples", _ripples)
	water = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900.0, 900.0)
	water.mesh = pm
	water.material_override = water_mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position = Vector3(0.0, 0.0, -82.0)
	add_child(water)


func _wave_tex(freq: float, s: int) -> NoiseTexture2D:
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.as_normal_map = true
	t.bump_strength = 6.0
	var n := FastNoiseLite.new()
	n.seed = s
	n.frequency = 0.012 * freq
	n.fractal_octaves = 4
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	t.noise = n
	return t
