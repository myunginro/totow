## Sim mode checks: determinism, save and re-run, frames and logs.
extends SceneTree
func _initialize() -> void:
	Content.load_all()
	var s := SimRecord.cpu_setup(4, 4242, 10, {"size": "small"}, "mixed")
	var a := SimRecord.new()
	a.run(s)
	print("frames %d, log %d, %.1f s, winner %s by %d" % [a.frames.size(), a.log.size(), a.ms / 1000.0, a.summary["winner_civ"], a.summary["gap"]])
	var b := SimRecord.new()
	b.run(s, [], false)
	print("same result without frames: ", JSON.stringify(a.summary["players"]) == JSON.stringify(b.summary["players"]))
	a.name = "t1"
	a.save("user://sims/test_t1.json")
	var c := SimRecord.load_file("user://sims/test_t1.json")
	print("re-run from file matches: ", JSON.stringify(a.summary["players"]) == JSON.stringify(c.summary["players"]), "  frames ", c.frames.size())
	var mid: Dictionary = a.frames[a.frames.size() / 2]
	print("mid frame: ", mid["label"], "  VP ", mid["state"].players.map(func(p): return p.vp), "  lines this turn ", a.lines_of(a.frames.size() / 2).size())
	for l in a.lines_of(a.frames.size() / 2).slice(0, 6):
		print("   ", l)
	print("curves ", a.vp_curves()[0])
	quit()
