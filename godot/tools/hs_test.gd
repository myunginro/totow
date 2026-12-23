extends SceneTree
func _init():
	Content.load_all()
	var m := Match.create(4, 5000, [0, 2])
	var rounds := 0
	while not m.state.over and rounds < 80:
		while not m.state.over and m.active().is_cpu:
			m.cpu_turn()
		if m.state.over: break
		var p := m.active()
		# a "human" plays its best legal card on its planning copy, then ends
		var lp := m.rules.legal_plays(p) if m.rules.s.players[p.pid] == p else m.rules.legal_plays(m.state.players[p.pid])
		if not lp.is_empty():
			Commands.apply(m, p.pid, {"type": "play", "card": lp[0]["card"], "mode": lp[0]["mode"], "arg": lp[0].get("arg"), "region": lp[0].get("region", "")})
		Commands.apply(m, p.pid, {"type": "end_turn"})
		rounds += 1
	print("hotseat ok: turn ", m.state.turn, " over ", m.state.over, " plans ", m.state.stats.get("orders", 0))
	quit()
