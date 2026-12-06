class_name SpotRocks
extends RefCounted
## The rocks you can throw: real scanned stones (Poly Haven, CC0). Masses come from their scanned size
## (an ellipsoid in the bounding box, 2.6 t/m³), so a pebble plips and the boulder is a mini nuke.
##   vt        terminal velocity, m/s (sets the air drag)
##   throw     slowest .. fastest throw, m/s (a 10 kg rock doesn't fly far)
##   tumble    how fast it spins in the air, rad/s
##   push      it's too heavy to lift: you push it off the edge
##   unlock    throws needed before you can pick it (progression)

const LIST: Array[Dictionary] = [
	{"id": "pebble", "name": "Pebble", "scan": "stone_01", "scale": 0.6, "mass": 0.3, "vt": 30.0,
		"throw": Vector2(7.0, 17.0), "tumble": 11.0, "unlock": 0,
		"blurb": "Small and quick. Goes in with a plip."},
	{"id": "stone", "name": "Stone", "scan": "rock_07", "scale": 0.55, "mass": 1.7, "vt": 40.0,
		"throw": Vector2(6.0, 15.0), "tumble": 7.0, "unlock": 0,
		"blurb": "A good fist-sized rock. The classic bloop."},
	{"id": "big", "name": "Big Rock", "scan": "rock_moss_set_02", "piece": "rock_moss_set_02_rock08", "scale": 0.26, "mass": 11.0, "vt": 52.0,
		"throw": Vector2(3.0, 8.0), "tumble": 3.5, "unlock": 3,
		"blurb": "Two hands. Throws a proper crown."},
	{"id": "boulder", "name": "Boulder", "scan": "boulder_01", "scale": 0.6, "mass": 700.0, "vt": 95.0,
		"throw": Vector2(2.8, 4.0), "tumble": 0.9, "push": true, "frame": 0.13, "unlock": 8,
		"blurb": "Too heavy to lift. Push it off and stand back."},
]

static var _scenes := {}


static func get_rock(id: String) -> Dictionary:
	for r in LIST:
		if r["id"] == id:
			return r
	return LIST[0]


static func index_of(id: String) -> int:
	for i in LIST.size():
		if LIST[i]["id"] == id:
			return i
	return 0


## The scanned model, centred on its middle so it tumbles about it, at the rock's scale.
static func make_model(rock: Dictionary) -> Node3D:
	var id: String = rock["scan"]
	if not _scenes.has(id):
		_scenes[id] = load("res://assets/polyhaven/%s/%s.gltf" % [id, id])
	var scan: Node3D = (_scenes[id] as PackedScene).instantiate()
	if rock.has("piece"):
		# one rock out of a scanned set
		for c in scan.find_children("*", "MeshInstance3D", true, false):
			if c.name != rock["piece"]:
				c.free()
	var box := _bounds(scan, Transform3D.IDENTITY)
	var pivot := Node3D.new()
	pivot.name = String(rock["id"]).capitalize()
	scan.position = -box.get_center()
	pivot.add_child(scan)
	pivot.scale = Vector3.ONE * float(rock["scale"])
	return pivot


## Half the size of the rock (m) at its scale, roughly: used for clearances and the splash size.
static func radius(rock: Dictionary) -> float:
	var r := {"pebble": 0.05, "stone": 0.09, "big": 0.16, "boulder": 0.45}
	return r.get(rock["id"], 0.1)


static func _bounds(n: Node, xf: Transform3D) -> AABB:
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	var box := AABB()
	var first := true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		box = t * (n as MeshInstance3D).mesh.get_aabb()
		first = false
	for c in n.get_children():
		var b := _bounds(c, t)
		if b.size == Vector3.ZERO:
			continue
		box = b if first else box.merge(b)
		first = false
	return box
