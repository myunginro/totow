## Two-process online test: run once with "host" and once with "client" (godot --headless -s tools/net_test.gd -- host).
## A table of two people: each plays a few orders by a simple rule and seals, for three rounds.
extends SceneTree
const PORT := 24711
var net
var role := "host"
var frame := 0
var ordered := 0
var round_seen := 0
var done := 0


func _initialize() -> void:
	role = OS.get_cmdline_user_args()[0]
	Engine.max_fps = 60


func _process(d: float) -> bool:
	frame += 1
	if frame == 5:
		net = load("res://core/net.gd").new()
		net.token_file = "user://net_test.cfg"
		net.status.connect(func(t): print(role, ": ", t))
		if role == "host":
			net.host(PORT, {"seats": 2, "seed": 5151, "rounds": 8, "world": {"size": "small"}, "difficulty": "normal"}, "H", "net_test")
		else:
			net.join("127.0.0.1", PORT, "C")
	if net == null:
		return false
	net.poll(d)
	if role == "host" and net.server != null and net.server.phase == "lobby" and net.server.seats.all(func(s): return s["cid"] != 0):
		net.start_game()
	var c = net.client
	if c == null or c.state == null:
		return frame > 3000
	if done > 0:
		if frame > done + (120 if role == "host" else 30):
			net.leave()
			if role == "host":
				for back in 3:
					DirAccess.remove_absolute(net.Server.save_path("net_test", back))
			return true
		return false
	if c.state.turn != round_seen:
		round_seen = c.state.turn
		ordered = 0
		print("%s round %d seat %d hand %s" % [role, round_seen, c.seat + 1, str(c.state.players[c.seat].hand)])
	if round_seen >= 4:
		print("%s DONE" % role)
		done = frame
		return false
	if frame % 20 == 0 and c.can_order():
		var p = c.state.players[c.seat]
		var plays: Array = c.rules.legal_plays(p).filter(func(x): return x["ok"] and x["action"] != "treaty")
		ordered += 1
		if not p.pending.is_empty():
			c.send({"type": "choice", "index": 0 if p.pending[0]["kind"] != "market" else -1})
		elif not plays.is_empty() and ordered < 4:
			var pl = plays[ordered % plays.size()]
			c.send({"type": "play", "card": pl["card"], "action": pl["action"], "arg": pl["arg"]})
		else:
			c.send({"type": "end_turn"})
	return frame > 12000
