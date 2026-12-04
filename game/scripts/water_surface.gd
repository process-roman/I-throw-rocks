extends MeshInstance3D
## The water plane. Keeps a ring buffer of impacts (ripples, foam, the golden ripple) for water.gdshader.

const MAX_RIPPLES := 24

var now := 0.0
var _mat: ShaderMaterial
var _ripples := PackedVector4Array()
var _gold := PackedFloat32Array()
var _next := 0


func setup(clarity: float, chop: float, deep: Color, shallow: Color) -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(4000.0, 4000.0)
	mesh = p
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/water.gdshader")
	_mat.render_priority = -10   # draw before splashes and ice, which sit on top of it
	_mat.set_shader_parameter("wave_a", _noise(0.02, 3, true, 11))
	_mat.set_shader_parameter("wave_b", _noise(0.05, 2, true, 23))
	_mat.set_shader_parameter("foam_noise", _noise(0.06, 3, false, 5))
	_mat.set_shader_parameter("clarity", clarity)
	_mat.set_shader_parameter("chop", chop)
	_mat.set_shader_parameter("deep_color", deep)
	_mat.set_shader_parameter("shallow_color", shallow)
	material_override = _mat
	_ripples.resize(MAX_RIPPLES)
	_gold.resize(MAX_RIPPLES)
	_push()


## strength ~0.2 (a skip) .. 1.5 (a huge splash).
func add_ripple(pos: Vector3, strength: float, gold: bool = false) -> void:
	_ripples[_next] = Vector4(pos.x, pos.z, now, strength)
	_gold[_next] = 1.0 if gold else 0.0
	_next = (_next + 1) % MAX_RIPPLES
	_push()


func _push() -> void:
	_mat.set_shader_parameter("ripples", _ripples)
	_mat.set_shader_parameter("ripple_gold", _gold)


func _process(delta: float) -> void:
	now += delta
	if _mat != null:
		_mat.set_shader_parameter("now", now)


func _noise(freq: float, octaves: int, normal: bool, seed_value: int) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.frequency = freq
	n.fractal_octaves = octaves
	n.seed = seed_value
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = n
	if normal:
		t.as_normal_map = true
		t.bump_strength = 6.0
	return t
