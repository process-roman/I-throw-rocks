extends Node3D
## Thin ice as a pre-broken Voronoi sheet. Where a rock punches through, the cells around the hit break
## out as shards that tumble and sink, and cracks run outward along the cell edges (the crack graph).
## A light rock doesn't go through: it only cracks the ice and skitters. Outside the cell region a plain
## slab covers the rest of the lake.

const TOP := 0.07            # ice surface height (water is at 0)
const THICK := 0.09
const SPACING := 1.8         # average cell size, m
const PUNCH_ENERGY := 250.0  # J of downward (normal) impact energy needed to go through
const CRACK_SPEED := 30.0    # m/s, how fast a crack runs (visual)
const LAKE_HALF_WIDTH := 600.0
const LAKE_FAR := -1000.0

var region := Rect2()        # x/z rectangle covered by cells
var cols := 0
var rows := 0
var sites := PackedVector2Array()
var polys: Array[PackedVector2Array] = []
var broken := PackedByteArray()
var verts := {}              # Vector2i key -> Vector2
var adj := {}                # Vector2i key -> {neighbour key: true}
var cracks: Array[Dictionary] = []   # {"a", "b", "t"}
var crack_clock := 0.0
var rng := RandomNumberGenerator.new()

var _sheet: MeshInstance3D
var _crack_mesh: MeshInstance3D
var _ice_mat: StandardMaterial3D
var _shard_mat: StandardMaterial3D
var _crack_mat: StandardMaterial3D
var _crack_until := -1.0
var _shown_cracks := -1


func build(seed_value: int, _noise: Texture2D, near_z: float = -6.0, far_z: float = -76.0, half_width: float = 26.0) -> void:
	rng.seed = seed_value
	cols = int(half_width * 2.0 / SPACING)
	rows = int((near_z - far_z) / SPACING)
	region = Rect2(-cols * SPACING * 0.5, near_z - rows * SPACING, cols * SPACING, rows * SPACING)
	sites.resize(cols * rows)
	for r in rows:
		for c in cols:
			sites[r * cols + c] = Vector2(
				region.position.x + (c + 0.5 + rng.randf_range(-0.38, 0.38)) * SPACING,
				region.position.y + (r + 0.5 + rng.randf_range(-0.38, 0.38)) * SPACING)
	polys.clear()
	for i in sites.size():
		polys.append(_cell_poly(i))
	broken.resize(sites.size())
	broken.fill(0)
	_build_graph()

	_ice_mat = StandardMaterial3D.new()
	_ice_mat.albedo_color = Color(0.58, 0.74, 0.84, 0.5)
	_ice_mat.metallic = 0.25
	_ice_mat.metallic_specular = 0.7
	_ice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ice_mat.roughness = 0.06
	_ice_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shard_mat = _ice_mat.duplicate()
	_shard_mat.albedo_color = Color(0.86, 0.94, 1.0, 0.8)
	_crack_mat = StandardMaterial3D.new()
	_crack_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_crack_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_crack_mat.albedo_color = Color(0.97, 0.99, 1.0, 0.75)
	_crack_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_crack_mat.render_priority = 1

	_sheet = MeshInstance3D.new()
	_sheet.material_override = _ice_mat
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sheet)
	_crack_mesh = MeshInstance3D.new()
	_crack_mesh.material_override = _crack_mat
	_crack_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_crack_mesh)
	_add_slab()
	_rebuild_sheet()


# ------------------------------------------------------------------ geometry

## Voronoi cell of site i: the region rectangle clipped by the bisector with every nearby site.
func _cell_poly(i: int) -> PackedVector2Array:
	var poly := PackedVector2Array([region.position, Vector2(region.end.x, region.position.y),
		region.end, Vector2(region.position.x, region.end.y)])
	var c := i % cols
	var r := i / cols
	var si := sites[i]
	for dr in range(-2, 3):
		for dc in range(-2, 3):
			var cc := c + dc
			var rr := r + dr
			if (dr == 0 and dc == 0) or cc < 0 or rr < 0 or cc >= cols or rr >= rows:
				continue
			var sj := sites[rr * cols + cc]
			poly = _clip(poly, (si + sj) * 0.5, sj - si)
	return poly


## Keeps the part of poly on the side of the line through m where (x - m)·n <= 0 (Sutherland–Hodgman).
static func _clip(poly: PackedVector2Array, m: Vector2, n: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var cnt := poly.size()
	for k in cnt:
		var a := poly[k]
		var b := poly[(k + 1) % cnt]
		var da := (a - m).dot(n)
		var db := (b - m).dot(n)
		if da <= 0.0:
			out.append(a)
		if (da <= 0.0) != (db <= 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


func _vkey(p: Vector2) -> Vector2i:
	var k := Vector2i(roundi(p.x * 50.0), roundi(p.y * 50.0))
	if verts.has(k):
		return k
	# the same corner computed from two cells can differ by a hair: merge with a neighbouring key
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var k2 := k + Vector2i(dx, dy)
			if verts.has(k2):
				return k2
	verts[k] = p
	return k


func _build_graph() -> void:
	verts.clear()
	adj.clear()
	for poly in polys:
		var n := poly.size()
		for k in n:
			var ka := _vkey(poly[k])
			var kb := _vkey(poly[(k + 1) % n])
			if ka == kb:
				continue
			if not adj.has(ka):
				adj[ka] = {}
			if not adj.has(kb):
				adj[kb] = {}
			adj[ka][kb] = true
			adj[kb][ka] = true


func _rebuild_sheet() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in polys.size():
		if broken[i] == 1:
			continue
		var poly := polys[i]
		for k in range(1, poly.size() - 1):
			_top_vertex(st, poly[0])
			_top_vertex(st, poly[k])
			_top_vertex(st, poly[k + 1])
	_sheet.mesh = st.commit()


func _top_vertex(st: SurfaceTool, p: Vector2) -> void:
	st.set_normal(Vector3.UP)
	st.set_uv(p * 0.12)
	st.add_vertex(Vector3(p.x, TOP, p.y))


## The rest of the lake: four slabs around the cell region.
func _add_slab() -> void:
	var y := TOP - THICK * 0.5
	var r := region
	var parts := [
		Rect2(-LAKE_HALF_WIDTH, LAKE_FAR, r.position.x + LAKE_HALF_WIDTH, -LAKE_FAR),
		Rect2(r.end.x, LAKE_FAR, LAKE_HALF_WIDTH - r.end.x, -LAKE_FAR),
		Rect2(r.position.x, r.end.y, r.size.x, -r.end.y),
		Rect2(r.position.x, LAKE_FAR, r.size.x, r.position.y - LAKE_FAR),
	]
	for p: Rect2 in parts:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(p.size.x, THICK, p.size.y)
		mi.mesh = b
		mi.position = Vector3(p.get_center().x, y, p.get_center().y)
		mi.material_override = _ice_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


# ------------------------------------------------------------------ queries

## Index of the cell containing xz, or -1 outside the cell region (the slab).
func cell_at(xz: Vector2) -> int:
	if not region.has_point(xz):
		return -1
	var c := int((xz.x - region.position.x) / SPACING)
	var r := int((xz.y - region.position.y) / SPACING)
	var best := -1
	var best_d := INF
	for dr in range(-1, 2):
		for dc in range(-1, 2):
			var cc := c + dc
			var rr := r + dr
			if cc < 0 or rr < 0 or cc >= cols or rr >= rows:
				continue
			var d := sites[rr * cols + cc].distance_squared_to(xz)
			if d < best_d:
				best_d = d
				best = rr * cols + cc
	return best


## True where there is open water (a broken cell).
func is_open(xz: Vector2) -> bool:
	var i := cell_at(xz)
	return i >= 0 and broken[i] == 1


func broken_count() -> int:
	var n := 0
	for b in broken:
		n += b
	return n


# ------------------------------------------------------------------ breaking

## A rock hits the ice at pos with this much downward (normal) energy (J): a glancing stone skids rather than punching.
## Returns {"punched", "cells" (broken), "cracks" (new crack segments), "crack_time" (s the cracks run)}.
func hit(pos: Vector3, energy: float) -> Dictionary:
	var xz := Vector2(pos.x, pos.z)
	var ci := cell_at(xz)
	var res := {"punched": false, "cells": 0, "cracks": 0, "crack_time": 0.0}
	if ci < 0:
		return res
	var before := cracks.size()
	var starts: Array[Vector2i] = []
	if energy >= PUNCH_ENERGY:
		var radius := clampf(0.4 + energy / 1200.0, 0.4, 3.5)
		var hit_cells: Array[int] = [ci]
		var c := ci % cols
		var r := ci / cols
		for dr in range(-3, 4):
			for dc in range(-3, 4):
				var cc := c + dc
				var rr := r + dr
				if cc < 0 or rr < 0 or cc >= cols or rr >= rows:
					continue
				var j := rr * cols + cc
				if j != ci and broken[j] == 0 and sites[j].distance_to(xz) < radius:
					hit_cells.append(j)
		for j in hit_cells:
			if broken[j] == 1:
				continue
			broken[j] = 1
			res["cells"] = int(res["cells"]) + 1
			_spawn_shard(j, xz, energy)
			var poly := polys[j]
			for k in poly.size():
				cracks.append({"a": poly[k], "b": poly[(k + 1) % poly.size()], "t": crack_clock})
				starts.append(_vkey(poly[k]))
		res["punched"] = int(res["cells"]) > 0
		_rebuild_sheet()
	else:
		for p in polys[ci]:
			starts.append(_vkey(p))
	var rays := clampi(3 + int(energy / 250.0), 3, 9) if res["punched"] else 3
	var length := clampf(3.0 + energy / 90.0, 3.0, 22.0) if res["punched"] else clampf(1.0 + energy / 60.0, 1.0, 3.5)
	var longest := 0.0
	for k in rays:
		var dir := Vector2.from_angle(TAU * (float(k) + rng.randf() * 0.6) / float(rays))
		var start := starts[0]
		var best := -INF
		for s in starts:
			var sp: Vector2 = verts[s]
			var d := (sp - xz).dot(dir)
			if d > best:
				best = d
				start = s
		longest = maxf(longest, _walk(start, xz, dir, length * rng.randf_range(0.5, 1.0)))
	res["cracks"] = cracks.size() - before
	res["crack_time"] = longest
	_crack_until = maxf(_crack_until, crack_clock + longest + 0.1)
	return res


## Runs a crack outward from vertex `start` along the cell edges, roughly in direction dir.
## Returns how long the crack takes to finish.
func _walk(start: Vector2i, origin: Vector2, dir: Vector2, length: float) -> float:
	var cur := start
	var t := crack_clock
	var seen := {}
	for step in 80:
		seen[cur] = true
		var cp: Vector2 = verts[cur]
		if cp.distance_to(origin) > length or not adj.has(cur):
			break
		var best_k := cur
		var best_s := -INF
		for k: Vector2i in adj[cur]:
			if seen.has(k):
				continue
			var kp: Vector2 = verts[k]
			var radial := (kp - origin).normalized()
			var s := (kp - cp).normalized().dot((dir * 0.6 + radial * 0.4).normalized()) + rng.randf_range(-0.35, 0.35)
			if s > best_s:
				best_s = s
				best_k = k
		if best_k == cur or best_s < -0.2:
			break
		var np: Vector2 = verts[best_k]
		t += cp.distance_to(np) / CRACK_SPEED
		cracks.append({"a": cp, "b": np, "t": t})
		cur = best_k
	return t - crack_clock


func _spawn_shard(j: int, origin: Vector2, energy: float) -> void:
	var poly := polys[j]
	var cen := Vector2.ZERO
	for p in poly:
		cen += p
	cen /= float(poly.size())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := THICK * 0.5
	var pts := PackedVector2Array()
	for p in poly:
		pts.append((p - cen) * 0.93)
	for k in range(1, pts.size() - 1):
		for q in [pts[0], pts[k], pts[k + 1]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(q.x, h, q.y))
		for q in [pts[0], pts[k + 1], pts[k]]:
			st.set_normal(Vector3.DOWN)
			st.add_vertex(Vector3(q.x, -h, q.y))
	for k in pts.size():
		var a := pts[k]
		var b := pts[(k + 1) % pts.size()]
		var n := Vector3(b.y - a.y, 0.0, a.x - b.x).normalized()
		for q in [Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), Vector3(b.x, -h, b.y),
				Vector3(a.x, h, a.y), Vector3(b.x, -h, b.y), Vector3(a.x, -h, a.y)]:
			st.set_normal(n)
			st.add_vertex(q)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _shard_mat
	mi.position = Vector3(cen.x, TOP - h, cen.y)
	add_child(mi)
	var away := cen - origin
	away = away.normalized() if away.length() > 0.05 else Vector2.from_angle(rng.randf() * TAU)
	var pop := clampf(energy / 1500.0, 0.05, 0.6) * rng.randf_range(0.5, 1.2)
	var tilt := Vector3(rng.randf_range(0.4, 1.3) * signf(-away.y), rng.randf_range(-0.6, 0.6), rng.randf_range(0.4, 1.3) * signf(away.x))
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "position", mi.position + Vector3(away.x * pop, pop, away.y * pop), 0.22).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "rotation", tilt * 0.6, 0.22)
	tw.chain().set_parallel(true)
	tw.tween_property(mi, "position:y", -0.7, rng.randf_range(2.0, 4.5)).set_ease(Tween.EASE_IN)
	tw.tween_property(mi, "rotation", tilt, 2.5)
	tw.chain().tween_callback(mi.queue_free)


# ------------------------------------------------------------------ cracks

func _process(delta: float) -> void:
	crack_clock += delta
	if crack_clock <= _crack_until or _shown_cracks != cracks.size():
		_rebuild_cracks()


func _rebuild_cracks() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for c in cracks:
		if float(c["t"]) > crack_clock:
			continue
		var a: Vector2 = c["a"]
		var b: Vector2 = c["b"]
		var side := (b - a).orthogonal().normalized() * 0.016
		var y := TOP + 0.004
		for q in [a - side, a + side, b + side, a - side, b + side, b - side]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(q.x, y, q.y))
		n += 1
	_shown_cracks = cracks.size() if crack_clock > _crack_until else -1
	_crack_mesh.mesh = st.commit() if n > 0 else null
