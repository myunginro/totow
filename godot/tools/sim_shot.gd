## Screenshot of the sim lab: runs a game, steps to a frame, saves PNGs.
extends SceneTree
var frame := 0
var app
func _initialize() -> void:
	app = root.get_node("App")
	app.settings["map_view"] = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "3d"
	root.size = Vector2i(1600, 900)
func _process(_d: float) -> bool:
	frame += 1
	if frame == 2: change_scene_to_file("res://ui/sim.tscn")
	elif frame == 6:
		var s = current_scene
		s.seats_spin.value = 6
		s.rounds_spin.value = 12
		s.diff_opt.select(3)
		s._run_one()
	elif frame > 8 and current_scene.rec != null and current_scene.thread == null and not has_meta("shown"):
		set_meta("shown", frame)
		var s = current_scene
		s._jump_to_round(8)
		s._on_region(s.rec.frames[0]["state"].region_names[3])
		s.tabs.current_tab = 1
	elif has_meta("shown") and frame == get_meta("shown") + 10:
		root.get_texture().get_image().save_png("/tmp/shots/sim.png")
		current_scene.tabs.current_tab = 0
		current_scene.batch_spin.value = 4
		current_scene._run_batch()
	elif has_meta("shown") and frame > get_meta("shown") + 12 and current_scene.thread == null and not has_meta("b"):
		set_meta("b", frame)
	elif has_meta("b") and frame == get_meta("b") + 5:
		root.get_texture().get_image().save_png("/tmp/shots/sim_batch.png")
		print("saved")
		return true
	return frame > 20000
