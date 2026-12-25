## Smoke test of the app shell: landing -> setup -> game; plays a few human turns by ending them.
extends SceneTree

var frame := 0
var app

func _initialize() -> void:
	app = root.get_node_or_null("App")
	print("App autoload: ", app != null)

func _process(_d: float) -> bool:
	frame += 1
	if frame == 3:
		change_scene_to_file("res://ui/setup.tscn")
	elif frame == 8:
		var s = current_scene
		s.seats = 4
		s.seed_edit.text = "4242"
		s.world["size"] = "small"
		s._rebuild_seats()
		s._preview()
		print("preview: ", s.info.text)
	elif frame == 12:
		current_scene._start()
	elif frame >= 20 and frame < 80 and frame % 4 == 0:
		var g = current_scene
		var m = app.match_
		if g and g.has_method("refresh") and not m.state.over:
			var p = m.state.players[0]
			while not p.pending.is_empty():
				app.submit(0, {"type": "choice", "index": 0})
			# play the first legal order play if any, then end turn
			var plays = m.rules.legal_plays(p).filter(func(x): return x["ok"])
			if not plays.is_empty():
				var pl = plays[0]
				app.submit(0, {"type": "play", "card": pl["card"], "action": pl["action"], "arg": pl["arg"]})
			app.submit(0, {"type": "end_turn"})
			print("turn %d  vp %s  log %d" % [m.state.turn, str(m.state.players.map(func(q): return q.vp)), m.state.log_lines.size()])
	elif frame == 84:
		var g = current_scene
		for nm in g.panes:
			print(nm, ": ", g.panes[nm].get_child_count(), " items")
		print("hash ", app.state_hash(), " commands ", app.commands.size())
		# replay determinism
		var h = app.state_hash()
		app.replay(app.commands.duplicate(true))
		print("replay hash match: ", app.state_hash() == h)
		return true
	return false
