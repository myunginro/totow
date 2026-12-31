## <seats> <seed> <out.jsonl>: one computer game, every event, order and a table of numbers each round.
extends SceneTree
const Meter := preload("/private/tmp/claude-501/s/017947861862/scratchpad/play_llm/meter3.gd")
func _init() -> void:
	load("res://core/content.gd").load_all()
	var a := OS.get_cmdline_user_args()
	var f := FileAccess.open(a[2], FileAccess.WRITE)
	var m = load("res://core/match.gd").from_setup({"seats": int(a[0]), "seed": int(a[1]), "rounds": 14, "world": {"size": "standard"}, "difficulty": "normal"})
	m.state.event.connect(func(e): Meter.line(f, {"t": "event", "e": e}))
	for p in m.state.players: Meter.line(f, {"t": "round", "r": Meter.row(m, p)})
	Meter.line(f, Meter.world(m))
	while not m.state.over:
		m.start_round()
		for p in m.state.players: Meter.line(f, {"t": "hand", "round": m.state.turn, "pid": p.pid, "hand": p.hand.duplicate(), "energy": p.energy, "works": p.works, "gold": p.gold, "stock": p.stock.duplicate()})
		var plans := {}
		for p in m.state.players:
			plans[p.pid] = [] if m.state.owned(p.pid).is_empty() else m.cpu_plan(p.pid)
			Meter.line(f, {"t": "plan", "round": m.state.turn, "pid": p.pid, "orders": plans[p.pid]})
		m.resolve(plans)
		Meter.line(f, Meter.world(m))
		for p in m.state.players: Meter.line(f, {"t": "round", "r": Meter.row(m, p)})
	print("done ", a[1], " round ", m.state.turn, " ", m.state.players.map(func(p): return "%s %d" % [p.civ, m.rules.score.total(p)]))
	quit()
