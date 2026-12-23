## godot --headless --path . -s res://tools/worldtest.gd : generate maps at each size and check them.
extends SceneTree


func _init() -> void:
	for size in ["small", "standard", "large", "huge"]:
		for seats in [4, 6, 8]:
			var t0 := Time.get_ticks_msec()
			var w := WorldGen.generate(seats, 1234 + seats, {"size": size})
			var kinds := {}
			for r in w["regions"]:
				kinds[r["kind"]] = kinds.get(r["kind"], 0) + 1
			print("%-8s %d seats: %dx%d, %d regions %s, %d seas, %d ms" % [size, seats, w["W"], w["H"], w["regions"].size(), kinds, w["seas"].size(), Time.get_ticks_msec() - t0])
	var w2 := WorldGen.generate(6, 99, {"far_frac": 0.0, "islands": 6, "great_powers": 1, "minors": 3.0})
	print("no far shores, 6 islands, 1 great power, many city-states: %d regions, far regions %d" % [w2["regions"].size(), w2["regions"].filter(func(r): return r["far"]).size()])
	var m := Match.create(6, 99, [], w2)
	m.run_cpus()
	print("a full game on it: over=%s, VP %s" % [m.state.over, m.state.players.map(func(p): return p.vp)])
	quit()
