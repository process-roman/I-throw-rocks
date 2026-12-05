extends SceneTree
## Bakes the synthesised placeholder sounds into res://audio/baked, so a phone's first launch loads them
## instead of spending a second synthesising. Run again after changing any _s_* function in sfx.gd:
##   godot --headless --path game --script res://tools/bake_sfx.gd

const Sfx := preload("res://scripts/sfx.gd")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(Sfx.BAKED)
	var s: Node = Sfx.new()
	s._rng.seed = 1234
	var total := 0
	var t0 := Time.get_ticks_msec()
	for n: String in Sfx.NAMES:
		var loop := n == "wind" or n.begins_with("ambient")
		var wav: AudioStreamWAV = s._wav(s.call("_s_" + n), loop)
		var path := "%s/%s.res" % [Sfx.BAKED, n]
		var err := ResourceSaver.save(wav, path, ResourceSaver.FLAG_COMPRESS)
		total += wav.data.size()
		print("%-14s %6.1f s  %s" % [n, float(wav.data.size()) / 2.0 / Sfx.RATE, "ok" if err == OK else error_string(err)])
	s.free()
	print("baked %d sounds, %.1f MB of samples, in %.1f s" % [Sfx.NAMES.size(), total / 1048576.0, (Time.get_ticks_msec() - t0) / 1000.0])
	quit()
