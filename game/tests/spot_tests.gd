extends SceneTree
## Checks for the Blue Hollow slice (headless is fine):
##   godot --headless --path game --fixed-fps 60 --script res://tests/spot_tests.gd

var fails := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _run() -> void:
	# the ground: you stand on the ledge, the lip is just in front, the water below is deep
	var w := SpotWorld.new()
	w.with_scans = false
	ok(absf(w.height_at(0.0, -2.0) - SpotWorld.LEDGE_H) < 0.8, "ledge top under your feet")
	ok(w.height_at(0.0, -6.0) < -5.0, "deep water straight down from the lip")
	ok(w.height_at(-12.0, -10.0) > -6.0, "shallow shelf to the side")
	w.free()

	# rocks
	ok(SpotRocks.LIST.size() >= 4, "four rocks")
	for r in SpotRocks.LIST:
		var m := SpotRocks.make_model(r)
		ok(m.get_child_count() == 1, "model for %s" % r["id"])
		m.free()

	# splash kinds go up with size
	ok(SpotSplash.kind_of(0.4) == "Plip", "pebble plips")
	ok(SpotSplash.kind_of(0.9) == "Bloop", "stone bloops")
	ok(SpotSplash.kind_of(1.5) == "Crown", "big rock crowns")
	ok(SpotSplash.kind_of(4.0) == "Mini Nuke", "boulder nukes")

	# a full throw with each rock: flight, splash, underwater replay, aftermath, next rock
	var play := SpotPlay.new()
	play.manual = true
	play.audio_muted = true
	root.add_child(play)
	var expect := {"pebble": "Plip", "stone": "Bloop", "big": "Crown", "boulder": "Mini Nuke"}
	for id: String in expect:
		play.set_rock(id)
		var got := {}
		var cb := func(info: Dictionary) -> void: got.merge(info, true)
		play.landed.connect(cb)
		play.throw(0.5, 0.0, 0.0, id != "boulder")
		var t := 0.0
		var saw_under := false
		while play.busy() and t < 25.0:
			play.step(1.0 / 60.0)
			saw_under = saw_under or play.state == SpotPlay.State.UNDER
			t += 1.0 / 60.0
			if int(t * 60.0) % 10 == 0:
				await process_frame
		play.landed.disconnect(cb)
		ok(not play.busy(), "%s: back to aiming (after %.1f s)" % [id, t])
		ok(got.get("kind", "") == expect[id], "%s: %s splash (got %s, size %.2f)" % [id, expect[id], got.get("kind", "?"), got.get("size", 0.0)])
		ok(saw_under, "%s: underwater replay played" % id)
		ok(play.time_scale == 1.0, "%s: time back to normal" % id)
		ok(not play.world.underwater, "%s: back above water" % id)
		ok(t < 12.0, "%s: whole throw under 12 s (%.1f s)" % [id, t])

	# skipping: a tap during the splash goes straight to the next rock
	play.set_rock("stone")
	play.throw(0.5, 0.0, 0.0, true)
	var n := 0
	while play.state == SpotPlay.State.FLIGHT and n < 600:
		play.step(1.0 / 60.0)
		n += 1
	play.skip()
	ok(play.state == SpotPlay.State.AIM, "skip returns to aiming")

	# attract (behind the title): no rock in view, splashes now and then; back to play gives you your rock
	play.attract = true
	ok(not play._held.visible, "attract: rock hidden")
	var before := play._splashes.size()
	for i in 120:
		play.step(1.0 / 60.0)
	ok(play._splashes.size() > before, "attract: splashes go off")
	ok(play.state == SpotPlay.State.AIM, "attract: nobody throws")
	play.attract = false
	ok(play._held.visible, "back from attract: rock in hand")
	play.queue_free()
	await process_frame

	# ranks: a plain drop is a B or so, a high steep throw an S
	var stone := SpotRocks.get_rock("stone")
	var drop := SpotRank.grade({"rock": stone, "apex": 19.5, "entry": 20.0, "speed": 19.0})
	var lob := SpotRank.grade({"rock": stone, "apex": 29.5, "entry": 3.0, "speed": 24.0})
	ok(drop["rank"] == "C" or drop["rank"] == "B", "a drop ranks low (%s)" % drop["rank"])
	ok(lob["rank"] == "S", "a high steep lob is an S (%s)" % lob["rank"])
	ok(lob["tip"] == "" and drop["tip"] != "", "tips only when there's something to improve")

	# the journey: XP, the Big Rock after 3 throws, goals, the boulder after 3 goals, the spot done
	JourneySave.path = "user://test_journey.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(JourneySave.path))
	var j := JourneySave.load_or_new()
	ok(j.throws == 0 and not j.is_unlocked("big") and not j.is_unlocked("boulder"), "new journey: two rocks")
	var throw_info := func(rock_id: String, kind: String, rank: String) -> Dictionary:
		return {"rock": SpotRocks.get_rock(rock_id), "kind": kind, "grade": {"rank": rank}}
	var r1 := j.record(throw_info.call("stone", "Bloop", "B"))
	ok(r1["new_kind"] and (r1["goals"] as Array).size() == 1, "first throw: new splash + first goal")
	ok(j.xp == 20 + 25 + 40, "first throw XP (%d)" % j.xp)
	j.record(throw_info.call("pebble", "Plip", "C"))
	var r3 := j.record(throw_info.call("stone", "Bloop", "A"))
	ok("big" in r3["unlocked"], "Big Rock after 3 throws")
	ok(j.goals_done() == 3 and j.is_unlocked("boulder"), "boulder after 3 goals")
	j.record(throw_info.call("big", "Crown", "S"))
	var last := j.record(throw_info.call("boulder", "Mini Nuke", "A"))
	ok(last["spot_done"] and j.spot_done(), "all goals: Blue Hollow done")
	var again := JourneySave.load_or_new()
	ok(again.throws == 5 and again.goals_done() == 6 and again.kinds.size() == 4, "journey saved and loaded")
	ok(j.level() >= 3, "levelled up along the way (level %d)" % j.level())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(JourneySave.path))

	# the app: title -> map -> play -> a throw is booked -> back to the map
	JourneySave.path = "user://test_app_journey.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(JourneySave.path))
	var app: App = load("res://scenes/app.tscn").instantiate()
	root.add_child(app)
	await process_frame
	ok(app.screen is TitleScreen and app.play.attract, "app opens on the title, spot behind it")
	app.show_map()
	await process_frame
	ok(app.screen is JourneyMap, "map")
	app.show_play()
	await process_frame
	ok(app.screen is PlayHud and not app.play.attract, "play")
	app.play.audio.muted = true
	app.play.throw(0.6, 0.0, 0.0, false)
	var waited := 0
	while app.save.throws == 0 and waited < 900:
		await process_frame
		waited += 1
	ok(app.save.throws == 1 and app.save.goals.has("first"), "the throw is booked")
	app._go_back()
	await process_frame
	ok(app.screen is JourneyMap and app.play.attract, "back goes to the map")
	app.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(JourneySave.path))
	print("spot tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
