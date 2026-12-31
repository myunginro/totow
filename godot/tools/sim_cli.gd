## Sim mode from the command line.
##   godot --headless --path . -s res://tools/sim_cli.gd -- run <seats> <seed> <games> [rounds] [size] [difficulty]
##       runs CPU games, saves each to user://sims/cli_<seats>p_<seed>.json, prints one line per game and a summary
##   godot --path . -s res://tools/sim_cli.gd -- render <sim.json> <frame | rN> <out.png> [2d|3d]
##       re-runs a saved sim and renders the board at that frame (or the end of round N) to a PNG
##       (needs a display: on a server use xvfb-run with --rendering-driver opengl3)
##   godot --headless --path . -s res://tools/sim_cli.gd -- log <sim.json> [rN]
##       prints the log of the whole game, or of one round
extends SceneTree

var _render_job: Dictionary = {}
var _frames := 0


func _initialize() -> void:
	Content.load_all()
	var a := OS.get_cmdline_user_args()
	if a.is_empty():
		print("usage: run | render | log (see the top of tools/sim_cli.gd)")
		quit()
		return
	match a[0]:
		"run":
			_run(int(a[1]), int(a[2]), int(a[3]), int(a[4]) if a.size() > 4 else 14, a[5] if a.size() > 5 else "standard", a[6] if a.size() > 6 else "normal")
			quit()
		"log":
			var r := SimRecord.load_file(_path(a[1]))
			for l in r.log:
				if a.size() < 3 or l.begins_with("R%s:" % a[2].trim_prefix("r")):
					print(l)
			quit()
		"render":
			var r2 := SimRecord.load_file(_path(a[1]))
			var i := _frame_index(r2, a[2])
			_render_job = {"rec": r2, "i": i, "out": a[3], "mode": a[4] if a.size() > 4 else "3d"}
			root.size = Vector2i(1920, 1080)


func _path(p: String) -> String:
	return p if p.contains("/") else "user://sims/" + p


func _frame_index(r: SimRecord, s: String) -> int:
	if s.begins_with("r"):
		var want := int(s.substr(1))
		var best := r.frames.size() - 1
		for j in r.frames.size():
			if r.frames[j]["state"].turn > want:
				return max(0, j - 1)
		return best
	return clampi(int(s), 0, r.frames.size() - 1)


func _run(seats: int, seed0: int, games: int, rounds: int, size: String, diff: String) -> void:
	var by_focus := {}
	for g in games:
		var r := SimRecord.new()
		r.run(SimRecord.cpu_setup(seats, seed0 + g, rounds, {"size": size}, diff), [], false)
		r.name = "cli_%dp_%d" % [seats, seed0 + g]
		r.save("user://sims/%s.json" % r.name)
		var s := r.summary
		print("seed %d: %s (%s) wins by %d, %.1f s  -> %s" % [seed0 + g, s["winner_civ"], s["winner_focus"], s["gap"], r.ms / 1000.0, ProjectSettings.globalize_path("user://sims/%s.json" % r.name)])
		print("  people/grain/fuel/units: " + ", ".join(s["players"].map(func(p): return "%s %d/%d/%d/%d" % [p["civ"], p["people"], p["grain"], p["fuel"], p["units"]])))
		for p in s["players"]:
			var e: Array = by_focus.get(p["focus"], [0, 0])
			e[0] += 1
			if p["pid"] == s["winner"]:
				e[1] += 1
			by_focus[p["focus"]] = e
	for f in by_focus:
		print("  %s win %.2fx" % [f, float(by_focus[f][1]) / by_focus[f][0] * seats])


func _start_render() -> void:
	var r: SimRecord = _render_job["rec"]
	var st: GameState = r.frames[_render_job["i"]]["state"]
	if _render_job["mode"] == "3d":
		var holder := Control.new()
		holder.size = Vector2(1920, 1080)
		root.add_child(holder)
		var m := Map3D.new()
		m.size = Vector2(1920, 1080)
		m.dist = float(OS.get_environment("CAM_DIST")) if OS.get_environment("CAM_DIST") != "" else m.dist
		if OS.get_environment("MAP_HEX") != "":
			m.minihex = float(OS.get_environment("MAP_HEX"))
		if OS.get_environment("FOG_PID") != "":
			m.viewer = int(OS.get_environment("FOG_PID"))
		holder.add_child(m)
		m.setup(r.frames[0]["state"])
		m.show_state(st)
		if OS.get_environment("CAM_DIST") != "":
			m.dist = float(OS.get_environment("CAM_DIST"))
			m.auto_pitch = false
			m.pitch = 50.0
			var mid := m.om.origin + Vector2(m.om.nx, m.om.nz) * m.om.step * float(OS.get_environment("CAM_FX") if OS.get_environment("CAM_FX") != "" else "0.5")
			m.target = Vector3(mid.x, 0, (m.om.origin + Vector2(m.om.nx, m.om.nz) * m.om.step * 0.55).y)
			m._place_camera()
		if OS.get_environment("MAP_STYLE") != "":
			m.set_style(int(OS.get_environment("MAP_STYLE")))
		if OS.get_environment("MAP_DEBUG") == "1":
			m.mat.set_shader_parameter("debug_mode", 1)
	else:
		var mv := MapView.new()
		mv.state = st
		mv.hex_size = min(1580.0 / (1.7320508 * (st.W + 0.5)), 990.0 / (1.5 * st.H + 0.5))
		root.add_child(mv)
	var l := Label.new()
	l.visible = OS.get_environment("NO_LABEL") != "1"
	l.text = "%s — VP %s" % [r.frames[_render_job["i"]]["label"], ", ".join(st.players.map(func(p): return "%s %d" % [p.civ, p.vp]))]
	l.position = Vector2(12, 8)
	l.add_theme_font_size_override("font_size", 22)
	root.add_child(l)


func _process(_d: float) -> bool:
	if _render_job.is_empty():
		return false
	_frames += 1
	if _frames == 2:
		_start_render()
	if _frames == 30:
		root.get_texture().get_image().save_png(_render_job["out"])
		print("rendered frame %d to %s" % [_render_job["i"], _render_job["out"]])
		return true
	return false
