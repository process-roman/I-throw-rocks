extends SceneTree
## Walks through the app's screens and saves a screenshot of each (needs a window, not --headless):
##   godot --path game --fixed-fps 60 --resolution 720x1280 --script res://tests/ui_shot.gd -- <out_dir>
## Uses its own save file, so your journey is left alone.

var app: App
var out: String
var _landed := false
var _settled := false


func _initialize() -> void:
	_run.call_deferred()


func _wait(sec: float) -> void:
	for i in int(sec * 60.0):
		await process_frame


func _shot(name: String) -> void:
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
	print("shot ", name)


func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	JourneySave.path = "user://ui_shot_journey.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(JourneySave.path))
	app = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	AudioServer.set_bus_mute(0, true)
	app.play.landed.connect(func(_i: Dictionary) -> void: _landed = true)
	app.play.settled.connect(func() -> void: _settled = true)

	await _wait(3.2)
	await _shot("01_title")
	app.show_map()
	await _wait(1.2)
	await _shot("02_map_new")
	app.show_play()
	await _wait(1.8)
	await _shot("03_play_aim")

	app.play.throw(0.85, 0.0, 0.0, false)
	while not _landed:
		await process_frame
	await _wait(1.2)
	await _shot("04_rank")
	while app.play.state != SpotPlay.State.UNDER:
		await process_frame
	await _wait(0.8)
	await _shot("05_under")
	while not _settled:
		await process_frame
	await _wait(0.6)
	await _shot("06_after")

	# a journey well under way
	var s := app.save
	s.throws = 9
	s.xp = 265
	s.kinds = {"Plip": "B", "Bloop": "A", "Crown": "B"}
	s.goals = {"first": true, "plip": true, "rank_a": true}
	s.save()
	app.show_map()
	await _wait(1.2)
	await _shot("07_map_progress")
	app.show_play()
	await _wait(1.0)
	app.hud._toggle_goals()
	await _wait(0.7)
	await _shot("08_goals")
	app.hud._toggle_goals()
	app.hud._pick("boulder")
	await _wait(1.6)
	await _shot("09_boulder")
	app.hud._spot_complete()
	await _wait(0.9)
	await _shot("10_complete")
	quit()
