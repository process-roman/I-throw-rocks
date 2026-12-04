extends SceneTree
## Plays one scripted throw for a visual check. Run with a window (not headless), e.g.:
##   godot --path game --script res://tests/capture.gd --write-movie "$PWD/clips/frames/f.png" --fixed-fps 30
## Optional user args after "--": cliff height and rock index, e.g. "-- 120 2".

var main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var cliff := float(args[0]) if args.size() > 0 else 35.0
	var rock := int(args[1]) if args.size() > 1 else 0
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(2)
	var guard := 0
	while not is_equal_approx(main.cliff_height, cliff) and guard < 8:
		main._next_cliff()
		guard += 1
	await _frames(30)
	main.debug_pick(rock)
	await _frames(40)
	var pts: Array[Vector3] = []
	var t := 0.0
	for i in 31:
		pts.append(Vector3(0.5, 0.60 + 0.15 * float(i) / 30.0, t))
		t += 1.0 / 120.0
	for i in range(1, 15):
		var s := float(i) / 14.0
		pts.append(Vector3(0.5 + 0.05 * s * s, 0.75 - 0.4 * s * s, t))
		t += 1.0 / 120.0
	main.debug_flick(pts, t)
	var n := 0
	while main.state != 0 and n < 1800:
		await process_frame
		n += 1
	await _frames(20)
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame
