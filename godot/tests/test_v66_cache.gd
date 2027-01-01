## The kept forecast (core/v66/economy.gd): after orders, take-backs, lens changes, direct changes to the game and two
## rounds of the war_test start it says what a forecast made afresh says; a caller cannot write into it; and the Dispatch
## made from one forecast for all is the one each seat would have been dealt from its own.
extends SceneTree

const Snapshot := preload("res://core/snapshot.gd")
const Commands := preload("res://core/commands.gd")
const LENSES := ["realm", "supply", "trade", "people", "war", "future"]

var fails := 0
var checks := 0
var m: Match


func _initialize() -> void:
	create_timer(100.0).timeout.connect(func(): quit(2))
	call_deferred("_run")


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL " + what)


## Everything the screens read that hangs on a forecast.
func _read(pid: int) -> String:
	var e = m.rules.v66
	var lenses: Array = LENSES.map(func(x): return [e.look.lens(pid, x), e.look.paint(pid, x)])
	return var_to_str([e.eco.forecast(pid), e.look.store(pid), e.look.forecast_line(pid), e.look.warnings(pid), e.look.slips(pid),
		e.look.nation(pid, pid), e.look.traffic(pid), e.stand.rising(pid), lenses])


func _compare(what: String) -> void:
	var e = m.rules.v66
	var me: int = m.planning_pid
	for pid: int in [me, (me + 1) % m.state.players.size()]:
		var kept := _read(pid)
		e.eco._seen = []
		check(kept == _read(pid), "%s: seat %d reads what a fresh forecast says" % [what, pid])


func _send(cmd: Dictionary) -> bool:
	return Commands.apply(m, m.planning_pid, cmd)


## Play whatever of the hand can be played, take one order back, and play again.
func _orders() -> int:
	var done := 0
	for card: String in m.state.players[m.planning_pid].hand.duplicate():
		var e = m.rules.v66
		var at: Array = e.cards.targets(m.state.players[m.planning_pid], card)
		if not at.is_empty() and _send({"type": "card", "card": card, "at": at[0]}):
			done += 1
			_compare("card " + card)
			if done == 1:
				check(_send({"type": "undo", "index": 0}), "the order is taken back")
				_compare("take-back")
	return done


func _other_orders() -> void:
	var pid: int = m.planning_pid
	_send({"type": "supply", "order": ["plants", "rail", "armies"]})
	_compare("supply order")
	for rn: String in m.state.owned_names(pid):
		if _send({"type": "favour", "rn": rn}):
			break
	_compare("favoured region")
	for yes in [true, false]:
		_send({"type": "petition", "yes": yes})
	_compare("petition")
	for card: String in m.state.players[pid].hand:
		if _send({"type": "keep", "card": card}):
			break
	_compare("kept card")


## Changes made past the orders: the kept forecast must still notice them.
func _by_hand() -> void:
	var s: GameState = m.state
	var pid: int = m.planning_pid
	var p: PlayerState = s.players[pid]
	var rn: String = s.owned_names(pid)[0]
	var tid: String = s.regions[rn]["terr"].keys()[0]
	var changes := {
		"store": func(): p.stock["Grain"] = 0.0,
		"gold": func(): p.gold += 7.0,
		"people": func(): s.v66["regions"][rn]["people"] += 3,
		"mood": func(): s.v66["regions"][rn]["mood"] = 0,
		"occupation": func(): s.occ[tid] = (pid + 1) % s.players.size(),
		"links cut": func():
			for l: Dictionary in s.v66["links"].values():
				l["cut"] = s.turn,
		"a deposit": func(): s.v66["sites"][tid]["level"] = int(s.v66["sites"][tid].get("level", 0)) + 1,
		"a rule value": func(): m.rules.q["cache_test"] = 1,
		"the round": func(): s.turn += 1,
	}
	for what: String in changes:
		var before := _read(pid)
		var sig: Array = m.rules.v66.eco._signature()
		changes[what].call()
		check(m.rules.v66.eco._signature() != sig, what + " changes the signature")
		_compare(what)
		if what == "store":
			check(_read(pid) != before, "an empty store is read differently")


func _untouched() -> void:
	var e = m.rules.v66
	var pid: int = m.planning_pid
	var first: Dictionary = e.eco.forecast(pid)
	var was := var_to_str(first)
	first["goods"].clear()
	first["stops"].append(["x", "x"])
	first["links"]["x"] = 1
	var store: Dictionary = e.look.store(pid)
	store["goods"]["Grain"]["after"] = -99
	check(var_to_str(e.eco.forecast(pid)) == was, "a caller cannot write into the kept forecast")


func _dispatch() -> void:
	var a: Rules = Snapshot.clone_rules(m.rules)
	var b: Rules = Snapshot.clone_rules(m.rules)
	a.v66.dispatch()
	for pid: int in b.v66.seat_order():
		if not b.s.owned(pid).is_empty():
			b.v66.deck.offer(b.s.players[pid])
	for pid: int in a.s.players.size():
		check(var_to_str(a.s.players[pid].pending) == var_to_str(b.s.players[pid].pending), "seat %d is dealt the same Dispatch" % pid)
	a.dispose()
	b.dispose()


func _run() -> void:
	Content.load_all()
	var tool_ = load("res://tools/make_war_save.gd")
	for hot: bool in [false, true]:
		m = Match.from_setup(tool_.setup_for(tool_.SEED, hot))
		m.start_round()
		m.begin_plan(m.humans_waiting()[0])
		var turn := m.state.turn
		var played := 0
		var seats := 0
		while m.state.turn < turn + 2 and not m.state.over and seats < 12:
			seats += 1
			_compare("a new plan")
			played += _orders()
			_other_orders()
			_untouched()
			_dispatch()
			check(_send({"type": "end_turn"}), "the round is sealed")
		check(m.state.turn == turn + 2, "two rounds are played")
		check(played > 0, "some cards were played (%d)" % played)
		_by_hand()
	print("%d checks, %d failures" % [checks, fails])
	quit(0 if fails == 0 else 1)
