extends SceneTree
## Plays one throw at Blue Hollow and saves frames along the way (needs a window, not --headless):
##   godot --path game --fixed-fps 60 --resolution 720x1280 --script res://tests/play_shot.gd -- \
##       <out_dir> <rock> <drop|throw:power[:aim]> <t> ...
## Each t is seconds after the release; "aim" saves the frame before the throw. Prints the impact.
## One game step per rendered frame, so with --fixed-fps 60 the particles keep time with the game.

var play: SpotPlay


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var rock_id: String = a[1]
	var mode: String = a[2]
	var times: Array = a.slice(3)
	DirAccess.make_dir_recursive_absolute(out)
	play = SpotPlay.new()
	play.manual = true
	root.add_child(play)
	play.set_rock(rock_id)
	play.landed.connect(func(info: Dictionary) -> void:
		print("impact: %s  speed %.1f m/s, energy %.0f J, size %.2f, entry %.0f deg, at %s, airtime %.2f s" % [
			info["kind"], info["speed"], info["energy"], info["size"], info["entry"],
			str(info["pos"].snapped(Vector3.ONE * 0.1)), info["airtime"]]))
	for i in 30:
		play.step(1.0 / 60.0)
		await process_frame
	var t := 0.0
	var thrown := false
	for ts: String in times:
		if ts == "aim":
			await _save(out, "aim")
			continue
		if not thrown:
			thrown = true
			if mode == "drop":
				play.throw(0.0, 0.0, 0.0, true)
			else:
				play.throw(float(mode.get_slice(":", 1)), float(mode.get_slice(":", 2)) if mode.get_slice_count(":") > 2 else 0.0, 0.0, false)
		var target := float(ts)
		while t < target - 0.0001:
			play.step(1.0 / 60.0)
			t += 1.0 / 60.0
			await process_frame
		await _save(out, "t%05.2f" % target)
	quit()


func _save(out: String, name: String) -> void:
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
