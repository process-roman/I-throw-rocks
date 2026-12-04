extends SceneTree
## Plays one scripted throw (and its reaction + replay) for a visual check. Run with a window, e.g.:
##   godot --path game --script res://tests/capture.gd --write-movie "$PWD/clips/frames/f.png" --fixed-fps 30 -- 3 granite
## User args after "--": cliff index (see scripts/cliffs.gd) and rock key (granite, basalt, river).
## Optional third arg: aim (-1..1).

var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var cliff := int(args[0]) if args.size() > 0 else Cliffs.DEFAULT
	var rock := args[1] if args.size() > 1 else "granite"
	var aim := float(args[2]) if args.size() > 2 else 0.1
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	# the capture window pops up on the desktop: ignore real clicks so the recording stays scripted
	main.set_process_unhandled_input(false)
	root.gui_disable_input = true
	await _frames(2)
	main.debug_set_cliff(cliff)
	await _frames(30)
	main.debug_pick_key(rock)
	await _frames(40)
	var pts: Array[Vector3] = []
	var t := 0.0
	for i in 31:
		pts.append(Vector3(0.5, 0.60 + 0.15 * float(i) / 30.0, t))
		t += 1.0 / 120.0
	for i in range(1, 15):
		var s := float(i) / 14.0
		pts.append(Vector3(0.5 + 0.4 * aim * s * s, 0.75 - 0.4 * s * s, t))
		t += 1.0 / 120.0
	main.debug_flick(pts, t)
	var n := 0
	while main.state != 0 and n < 2400:
		await process_frame
		n += 1
	await _frames(10)
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame
