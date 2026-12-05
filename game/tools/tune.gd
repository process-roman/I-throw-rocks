extends SceneTree

const IceSheetScript := preload("res://scripts/ice_sheet.gd")
## Prints what each career cliff allows, to check the goals can be reached:
##   godot --headless --path game --script res://tools/tune.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveGame.path = "user://tune_save.json"
	SaveGame.erase()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.career.autosave = false
	for c in Content.all_cliffs():
		main.go_to_cliff(c.id)
		await process_frame
		var gl := PackedStringArray()
		for g in c.goals:
			gl.append("%s %s" % [g.kind, str(g.value) if g.value != 0.0 else g.what])
		print("\n== %s  %s m  target %.0f m  %s" % [c.name, str(c.height), c.target_distance, ", ".join(gl)])
		for arm in [0, 2, 5]:
			main.career.data["upgrades"]["arm"] = arm
			var line := "  arm %d:" % arm
			for key in ["river", "granite", "basalt", "sandstone", "obsidian", "pumice"]:
				var rock: Dictionary = RockTypes.ROCKS[key]
				var top := _shot(main, c, rock, 1.0, true)
				var low := _shot(main, c, rock, 0.0, true)
				line += "  %s %.0f-%.0fm fall %.1fs %s %.1fm%s" % [key.substr(0, 3), low["dist"], top["dist"], top["fall"], top["kind"],
					top["height"], (" sk%d" % top["skips"]) if top["skips"] > 0 else ""]
				if c.ice and arm == 0:
					line += " slide %.0f %s" % [top["slide"], "PUNCH" if 0.5 * float(rock["mass"]) * top["vy"] * top["vy"] >= IceSheetScript.PUNCH_ENERGY else "skid"]
			print(line)
		# the gentlest throw that reaches the ring: its entry angle decides whether a perfect is possible
		main.career.data["upgrades"]["arm"] = 0
		var best := ""
		for p in 21:
			var s := _shot(main, c, RockTypes.ROCKS["granite"], float(p) / 20.0, true)
			if absf(s["dist"] - c.target_distance) <= 2.5:
				best += " p%.2f:%.0fm/%.0f°" % [float(p) / 20.0, s["dist"], s["entry"]]
		print("  granite into ring:", best if best != "" else " none")
	main.queue_free()
	SaveGame.erase()
	quit()


func _shot(main: Node, c: CliffDef, rock: Dictionary, power: float, clean: bool) -> Dictionary:
	var speed: float = main._speed_for(power, rock, clean)
	var f := RockFlight.simulate(main._release_point(), main._throw_dir(0.0) * speed, rock, null, 0.0, 0.0, 40.0, not c.ice)
	var entry := f.entry_angle_deg()
	var cl := SplashClassifier.classify(f.impact_vel.length(), entry, rock, 0.0)
	var hv := Vector3(f.impact_vel.x, 0.0, f.impact_vel.z) * 0.5
	var slide: float = hv.length_squared() / (2.0 * float(main.ICE_DECEL))
	return {"dist": -f.impact_pos.z, "fall": f.duration, "kind": cl["kind"], "height": cl["height"], "skips": f.skips.size(),
		"entry": entry, "slide": slide, "energy": cl["energy"], "vy": f.impact_vel.y}
