extends SceneTree
## Renders still frames of Blue Hollow for a look check (needs a window, not --headless):
##   godot --path game --resolution 720x1280 --script res://tests/shot.gd -- <out_dir> [view ...]
## Views: pov (standing on the ledge, looking down), out (looking out over the lake), pick (the rocks at
## your feet), under (underwater), wide (from above the lake), splash:<size> (pov after an impact).

var world: SpotWorld
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://shots"
	var views: Array = args.slice(1) if args.size() > 1 else ["pov", "out", "pick", "under", "wide"]
	DirAccess.make_dir_recursive_absolute(out)
	world = SpotWorld.new()
	world.with_scans = OS.get_environment("NOSCAN") == ""
	root.add_child(world)
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = 1500.0
	root.add_child(cam)
	cam.make_current()
	for v: String in views:
		_view(v)
		for i in 40:
			world.tick(1.0 / 30.0)
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		img.save_png("%s/%s.png" % [out, v.replace(":", "_")])
		print("saved ", v)
	quit()


func _view(v: String) -> void:
	var h := SpotWorld.LEDGE_H
	world.set_underwater(false)
	match v:
		"pov":
			cam.position = Vector3(0.0, h + 1.6, -1.9)
			cam.look_at(Vector3(0.0, 0.0, -14.0))
		"lean":
			cam.position = Vector3(0.0, h + 1.4, -2.6)
			cam.look_at(Vector3(0.0, 0.0, -8.0))
		"sun":
			cam.position = Vector3(0.0, h + 1.6, 0.0)
			cam.look_at(cam.position + world.sun_direction())
		"out":
			cam.position = Vector3(0.0, h + 1.65, 0.3)
			cam.look_at(Vector3(0.0, h * 0.3, -60.0))
		"pick":
			cam.position = Vector3(0.0, h + 1.6, 0.4)
			cam.look_at(Vector3(0.0, h, -1.0))
		"under":
			world.set_underwater(true)
			cam.position = Vector3(3.5, -2.5, -12.0)
			cam.look_at(Vector3(0.0, -3.5, -16.0))
		"top":
			cam.position = Vector3(0.0, 140.0, -60.0)
			cam.look_at(Vector3(0.0, 0.0, -60.01), Vector3.FORWARD)
		"back":
			cam.position = Vector3(4.0, 6.0, -26.0)
			cam.look_at(Vector3(0.0, 12.0, -2.0))
		"wide":
			cam.position = Vector3(30.0, 45.0, 20.0)
			cam.look_at(Vector3(0.0, 0.0, -60.0))
		_:
			if v.begins_with("lip"):
				# lip:<turn rad>:<pitch deg>:<dy>:<dx> — try placements of the edge stone, seen from the pov
				var lip: Node3D = world.get_node("Lip")
				var f := Vector3.FORWARD.rotated(Vector3.UP, float(v.get_slice(":", 1)))
				var sc := float(v.get_slice(":", 5)) if v.get_slice_count(":") > 5 else 2.4
				lip.basis = (Basis.looking_at(-f, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(float(v.get_slice(":", 2))))).scaled(Vector3.ONE * sc)
				var dz := float(v.get_slice(":", 6)) if v.get_slice_count(":") > 6 else 0.0
				lip.position = Vector3(0.6 + float(v.get_slice(":", 4)), h - 5.4 + float(v.get_slice(":", 3)), -2.2 + dz)
				cam.position = Vector3(0.0, h + 1.6, -1.9)
				cam.look_at(Vector3(0.0, 0.0, -14.0))
			if v.begins_with("az"):
				# az:<deg> — look at the sky at the sun's elevation, at this world azimuth (0 = -Z, 90 = +X)
				var a := deg_to_rad(float(v.get_slice(":", 1)))
				var el := deg_to_rad(SpotWorld.SUN_ELEVATION_DEG)
				cam.position = Vector3(0.0, h + 1.6, 0.0)
				cam.look_at(cam.position + Vector3(sin(a) * cos(el), sin(el), -cos(a) * cos(el)))
			if v.begins_with("splash"):
				cam.position = Vector3(0.0, h + 1.6, -1.9)
				cam.look_at(Vector3(0.0, 0.0, -14.0))
				world.add_ripple(Vector3(0.5, 0.0, -14.0), float(v.get_slice(":", 1)))
