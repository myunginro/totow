## Screenshots: setup screen, then the game screen in 3D (and 2D), saved to /tmp/shots.
extends SceneTree
var frame := 0
var app
var mode := "3d"
func _initialize() -> void:
	app = root.get_node("App")
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: mode = a[0]
	app.settings["map_view"] = mode
	root.size = Vector2i(1600, 900)
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
func snap(n: String) -> void:
	root.get_texture().get_image().save_png("/tmp/shots/%s.png" % n)
	print("saved ", n)
func _process(_d: float) -> bool:
	frame += 1
	if frame == 2: change_scene_to_file("res://ui/landing.tscn")
	elif frame == 10: snap("landing")
	elif frame == 12: change_scene_to_file("res://ui/setup.tscn")
	elif frame == 16:
		current_scene.seed_edit.text = "777"
		current_scene._preview()
	elif frame == 24: snap("setup")
	elif frame == 26: current_scene._start()
	elif frame >= 40 and frame < 70 and frame % 3 == 0:
		var m = app.match_
		var p = m.state.players[0]
		while not p.pending.is_empty(): app.submit(0, {"type": "choice", "index": 0})
		var plays = m.rules.legal_plays(p).filter(func(x): return x["ok"])
		if not plays.is_empty():
			var pl = plays[0]
			app.submit(0, {"type": "play", "card": pl["card"], "action": pl["action"], "arg": pl["arg"]})
		app.submit(0, {"type": "end_turn"})
	elif frame == 80:
		var g = current_scene
		var cap := "P0 Capital"
		g._on_region(cap)
	elif frame == 90: snap("game_" + mode)
	elif frame == 92 and mode == "3d":
		var g = current_scene
		g.map3d.dist = 6.0
		g.map3d.focus("P0 Capital")
		g.map3d.auto_pitch = false
		g.map3d.pitch = 45.0
		g.map3d._place_camera()
	elif frame == 100:
		if mode == "3d": snap("game_3d_close")
		return true
	return false
