extends SceneTree
## Renders the UI pictures from the real assets (needs a window, not --headless):
##   godot --path game --resolution 1280x720 --script res://tools/render_icons.gd
## rock_<id>.png: each rock on a transparent background, for the rock picker.
## spot_blue_hollow.png: a landscape view of the spot, for the journey map.

const OUT := "res://assets/ui/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for r in SpotRocks.LIST:
		await _rock_icon(r)
	await _spot_card()
	quit()


func _rock_icon(r: Dictionary) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 35.0, 0.0)
	sun.light_energy = 1.6
	vp.add_child(sun)
	var m := SpotRocks.make_model(r)
	m.scale = Vector3.ONE   # fit by camera distance instead
	vp.add_child(m)
	m.rotation_degrees = Vector3(20.0, 30.0, 10.0)
	var box := SpotRocks._bounds(m, Transform3D.IDENTITY)
	var cam := Camera3D.new()
	cam.fov = 30.0
	var d := box.size.length() * 1.55
	cam.position = Vector3(0.0, d * 0.35, d)
	vp.add_child(cam)
	cam.look_at(Vector3.ZERO)
	cam.current = true
	for i in 6:
		await process_frame
	var img := vp.get_texture().get_image()
	img.save_png(OUT + "rock_%s.png" % r["id"])
	print("saved rock_", r["id"])
	vp.queue_free()
	await process_frame


func _spot_card() -> void:
	var world := SpotWorld.new()
	root.add_child(world)
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.far = 1500.0
	root.add_child(cam)
	cam.position = Vector3(-14.0, SpotWorld.LEDGE_H + 6.0, 8.0)
	cam.look_at(Vector3(4.0, 0.0, -50.0))
	cam.current = true
	world.add_ripple(Vector3(0.0, 0.0, -9.0), 1.2)
	for i in 50:
		world.tick(1.0 / 30.0)
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	img.save_png(OUT + "spot_blue_hollow.png")
	print("saved spot card")
	world.queue_free()
	cam.queue_free()
