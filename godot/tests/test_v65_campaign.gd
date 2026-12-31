## A four-seat table using the setup-screen world settings, zero fixture mutations and a recorded command log.
extends SceneTree

const WorldOptions := preload("res://ui/world_options.gd")
var failures := 0


func _initialize() -> void:
	var setup := {"seats": 4, "seed": 5000, "rounds": 8, "world": WorldOptions.world_defaults(),
		"rules": WorldOptions.rules_defaults(), "seat_kinds": [{"kind": "human"}, {"kind": "human"}, {"kind": "human"}, {"kind": "human"}]}
	var m := Match.from_setup(setup)
	var played := {}
	var commands: Array = []
	m.start_round()
	m.begin_plan(0)
	while not m.state.over and m.state.turn <= 8:
		var p := m.active()
		while not p.pending.is_empty():
			var pending: Dictionary = p.pending[0]
			var idx := -1 if pending["kind"] in ["dispatch", "supply", "market"] else 0
			if not record(m, p.pid, {"type": "choice", "index": idx}, commands):
				break
		var plays: Array = m.rules.legal_plays(p).filter(func(o): return o["ok"])
		var chosen := plays.find_custom(func(o): return o["card"] in ["C:Machine Works Program", "C:Survey Expedition", "C:Deep Boring", "C:Farm Machinery"])
		if chosen < 0:
			chosen = plays.find_custom(func(o): return o["action"] in ["levy", "resolve"] or o["card"] == "C:Ministry")
		if chosen >= 0:
			var play: Dictionary = plays[chosen]
			if record(m, p.pid, {"type": "play", "card": play["card"], "action": play["action"], "arg": play["arg"]}, commands):
				played[play["card"]] = played.get(play["card"], 0) + 1
		if not record(m, p.pid, {"type": "end_turn"}, commands):
			break
	check(m.state.over and m.state.turn == 8 and int(m.state.stats.get("winner", -1)) in range(4),
		"four-seat trial resolves to a legal winner at round eight")
	check(m.state.stats["countdown_from"] == 6 and m.state.players[0].vp_src.has("Industry"),
		"the final two rounds use the new standing measures")
	check(played.has("C:Survey Expedition") and played.has("C:Machine Works Program"), "trial exercised survey and factory programs")
	var save := {"version": SimRecord.VERSION, "setup": setup, "commands": commands}
	var reload: Dictionary = SimRecord._fix_ints(JSON.parse_string(JSON.stringify(save)))
	var replay := Match.from_setup(reload["setup"])
	replay.start_round()
	replay.begin_plan(0)
	for row in reload["commands"]:
		if not Commands.apply(replay, row[0], row[1]):
			check(false, "saved command rejected on replay")
			break
	check(fingerprint(replay.state) == fingerprint(m.state), "saved setup and commands reproduce standing, stock, decks, sites and reports")
	print("Played ", JSON.stringify(played), " across ", commands.size(), " commands.")
	m.rules.dispose()
	replay.rules.dispose()
	quit(0 if failures == 0 else 1)


func record(m: Match, pid: int, cmd: Dictionary, orders: Array) -> bool:
	if not Commands.apply(m, pid, cmd):
		return false
	orders.append([pid, cmd])
	return true


func fingerprint(s: GameState) -> Array:
	return [s.turn, s.rounds, s.over, s.stats, s.people, s.devs, s.projects, s.occ, s.trade,
		s.players.map(func(p): return [p.vp, p.gold, p.stock, p.works, p.hand, p.deck, p.discard, p.surveys, p.industry, p.freight_history, p.legacy, p.vp_src])]


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
	print(("ok   " if ok else "FAIL ") + description)
