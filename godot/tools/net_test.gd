## Two-process lockstep test: run once with "host" and once with "client". Both play their seat by
## a simple rule; each prints a state hash at the start of every round. The lists must match.
extends SceneTree
var app
var role := "host"
var frame := 0
var started := false
var last_turn := -1
var acted_key := ""
const PORT := 24711

func _initialize() -> void:
	app = root.get_node("App")
	role = OS.get_cmdline_user_args()[0]
	app.settings["map_view"] = "2d"
	app.settings["autosave"] = false

func _process(_d: float) -> bool:
	frame += 1
	if frame == 5:
		if role == "host":
			app.net.host(PORT, {"seats": 4, "seed": 5151, "rounds": 8, "world": {"size": "small"}, "difficulty": "normal"}, "H")
		else:
			app.net.join("127.0.0.1", PORT, "C")
	if role == "host" and not started and app.net.lobby["peers"].size() >= 2 and frame > 30:
		started = true
		app.net.start_game()
	if app.match_ == null:
		return frame > 3000
	var m = app.match_
	if m.state.turn != last_turn:
		last_turn = m.state.turn
		print("%s round %d hash %d" % [role, m.state.turn, app.state_hash()])
	if m.state.over:
		print("%s DONE hash %d cmds %d seats %s" % [role, app.state_hash(), app.commands.size(), str(app.local_seats)])
		return true
	var a = m.active()
	var key := "%d/%d/%d" % [m.state.turn, a.pid, app.commands.size()]
	if app.local_seats.has(a.pid) and key != acted_key:
		acted_key = key
		var p = m.state.players[a.pid]
		if not p.pending.is_empty():
			app.submit(a.pid, {"type": "choice", "index": 0})
			return false
		var plays = m.rules.legal_plays(p)
		if not plays.is_empty() and app.commands.size() % 3 != 2:
			var pl = plays[app.commands.size() % plays.size()]
			app.submit(a.pid, {"type": "play", "card": pl["card"], "mode": pl["mode"], "arg": pl["arg"]})
		else:
			app.submit(a.pid, {"type": "end_turn"})
	return frame > 20000
