extends MultiMeshInstance3D
## Dotted trajectory: the short arc shown while winding up, the full assist arc, and spit trails.
## Dots grow with distance so far parts of a long arc stay visible.

const MAX_DOTS := 90
const DOT_SPACING := 0.06  # seconds of flight between dots

var _mat: StandardMaterial3D


func _init() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 6
	s.rings = 3
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.material = _mat
	mm.mesh = s
	mm.instance_count = MAX_DOTS
	mm.visible_instance_count = 0
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-5000.0, -100.0, -5000.0), Vector3(10000.0, 3000.0, 10000.0))


func show_path(f: RockFlight, fraction: float, cam_pos: Vector3, color: Color, dot_scale: float = 1.0) -> void:
	_mat.albedo_color = color
	var dur := f.duration * clampf(fraction, 0.0, 1.0)
	var n := clampi(int(dur / DOT_SPACING) + 1, 2, MAX_DOTS)
	for i in n:
		var p := f.sample(dur * float(i) / float(n - 1))
		var s := clampf(p.distance_to(cam_pos) * 0.012, 0.04, 2.0) * dot_scale
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), p))
	multimesh.visible_instance_count = n


func clear() -> void:
	multimesh.visible_instance_count = 0
