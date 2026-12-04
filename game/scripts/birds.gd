extends Node3D
## Gulls resting on the water (or ice). A loud splash nearby makes them lift off and fly away.

var gulls: Array[Dictionary] = []   # {"node", "wings", "y0", "phase", "flying", "t", "vel"}
var _body_mat: StandardMaterial3D
var _wing_mat: StandardMaterial3D


func _init() -> void:
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = Color(0.96, 0.96, 0.94)
	_wing_mat = StandardMaterial3D.new()
	_wing_mat.albedo_color = Color(0.78, 0.8, 0.82)


func spawn(rng: RandomNumberGenerator, count: int, area: Rect2, y: float) -> void:
	for g in gulls:
		(g["node"] as Node).queue_free()
	gulls.clear()
	for i in count:
		var n := Node3D.new()
		n.position = Vector3(rng.randf_range(area.position.x, area.end.x), y, rng.randf_range(area.position.y, area.end.y))
		n.rotation.y = rng.randf() * TAU
		add_child(n)
		_part(n, SphereMesh.new(), Vector3(0.0, 0.1, 0.0), Vector3(0.16, 0.13, 0.36), _body_mat)
		_part(n, SphereMesh.new(), Vector3(0.0, 0.2, -0.17), Vector3(0.09, 0.09, 0.1), _body_mat)
		var wings: Array[Node3D] = []
		for side in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(side * 0.07, 0.15, 0.0)
			n.add_child(pivot)
			_part(pivot, BoxMesh.new(), Vector3(side * 0.28, 0.0, 0.02), Vector3(0.56, 0.015, 0.2), _wing_mat)
			pivot.rotation.z = side * -0.15
			wings.append(pivot)
		gulls.append({"node": n, "wings": wings, "y0": y, "phase": rng.randf() * TAU, "flying": false, "t": 0.0,
			"vel": Vector3.ZERO})


func _part(parent: Node3D, m: PrimitiveMesh, pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	if m is SphereMesh:
		(m as SphereMesh).radius = 0.5
		(m as SphereMesh).height = 1.0
		(m as SphereMesh).radial_segments = 8
		(m as SphereMesh).rings = 4
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.scale = size
	parent.add_child(mi)


## Gulls within radius take off after a short startled delay. Returns how many flew.
func scare(pos: Vector3, radius: float, rng: RandomNumberGenerator) -> int:
	var n := 0
	for g in gulls:
		if g["flying"]:
			continue
		var node: Node3D = g["node"]
		var away := node.position - pos
		away.y = 0.0
		if away.length() > radius:
			continue
		away = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
		g["flying"] = true
		g["t"] = -rng.randf_range(0.1, 0.6)
		g["vel"] = away * rng.randf_range(3.0, 5.0) + Vector3.UP * rng.randf_range(3.5, 5.0)
		n += 1
	return n


func _process(delta: float) -> void:
	for g in gulls:
		var node: Node3D = g["node"]
		var wings: Array[Node3D] = g["wings"]
		var t: float = float(g["t"]) + delta
		g["t"] = t
		if not g["flying"] or t < 0.0:
			node.position.y = float(g["y0"]) + sin(t * 1.6 + float(g["phase"])) * 0.03
			continue
		var vel: Vector3 = g["vel"]
		vel.y = maxf(vel.y - delta * 0.6, 1.2)
		g["vel"] = vel
		node.position += vel * delta
		if Vector2(vel.x, vel.z).length() > 0.1:
			node.look_at(node.global_position + Vector3(vel.x, 0.0, vel.z), Vector3.UP)
		var flap := sin(t * 15.0 + float(g["phase"])) * 0.9
		wings[0].rotation.z = flap
		wings[1].rotation.z = -flap
		node.visible = t < 12.0
