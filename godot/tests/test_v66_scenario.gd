## The named start "war_test" (core/v66/scenario.gd): the same from the same setup, everything it promises (the
## checks of tools/make_war_save.gd), a save of it replays, a march brings on a battle, rounds resolve with one
## seat and with four, and a setup without the name is untouched.
extends SceneTree

const Snapshot := preload("res://core/snapshot.gd")
const Commands := preload("res://core/commands.gd")


class Catcher extends Logger:
	var list: Array = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor: bool,
			error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			list.append("%s:%d %s %s" % [file, line, code, rationale])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var fails := 0
var errors := Catcher.new()
var tool_


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print(("ok   " if ok else "FAIL ") + what)


func _run() -> void:
	var from := Time.get_ticks_msec()
	OS.add_logger(errors)
	Content.load_all()
	tool_ = load("res://tools/make_war_save.gd")
	var hot: Dictionary = tool_.setup_for(tool_.SEED, true)

	var a := _fresh(hot)
	var b := _fresh(hot)
	check(_differ(a, b).is_empty(), "the same setup gives the same state%s" % _words(_differ(a, b)))
	var plain := Match.from_setup(hot.merged({"scenario": ""}, true))
	var bare: Dictionary = hot.duplicate(true)
	bare.erase("scenario")
	var without := Match.from_setup(bare)
	check(var_to_str(plain.state.v66) == var_to_str(without.state.v66) and plain.state.turn == 1 and plain.state.wars.is_empty(),
		"a setup without the name is an ordinary one")
	for c: Array in tool_.checks(a, plain):
		check(c[0], c[1])
	b = null

	_play(hot, a)
	_play(tool_.setup_for(tool_.SEED, false), _fresh(tool_.setup_for(tool_.SEED, false)))

	check(errors.list.is_empty(), "no script or engine error (%d)" % errors.list.size())
	for line in errors.list.slice(0, 8):
		print("     ", line)
	print("%.1f s" % ((Time.get_ticks_msec() - from) / 1000.0))
	print("%d failures" % fails)
	quit(0 if fails == 0 else 1)


## As App opens a game: the match, then whatever runs by itself.
func _fresh(setup: Dictionary) -> Match:
	var m := Match.from_setup(setup)
	_run_cpus(m)
	return m


func _run_cpus(m: Match) -> void:
	while not m.state.over and m.active().is_cpu:
		m.cpu_turn()
	if not m.state.over and m.simultaneous and m.state.players.all(func(p): return not p.is_cpu) and not m._round_started:
		m.start_round()
		m.begin_plan(m.humans_waiting()[0])


func _do(m: Match, log_: Array, cmd: Dictionary) -> bool:
	var pid: int = m.active().pid
	if not Commands.apply(m, pid, cmd.duplicate(true)):
		return false
	log_.append([pid, cmd])
	_run_cpus(m)
	return true


## Two rounds from the opening, the first with a march into the enemy; then the save of it, played again.
func _play(setup: Dictionary, m: Match) -> void:
	var seats: String = "four seats" if setup["seat_kinds"][1]["kind"] == "human" else "one seat"
	var log_: Array = []
	var blows: Array = tool_.attacks(m, 0, 1)
	check(not blows.is_empty(), "%s: the first seat has a march onto the enemy" % seats)
	if blows.is_empty():
		return
	var army: Dictionary = blows[0][0]
	var at: Vector2i = blows[0][2]
	var turn := m.state.turn
	check(m.active().pid == 0 and _do(m, log_, {"type": "march", "army": army["id"], "hex": [at.x, at.y]}),
		"%s: the march is ordered" % seats)
	var battles := 0
	for round_ in 2:
		var now := m.state.turn
		for i in 4:
			if m.state.turn != now or m.state.over:
				break
			_do(m, log_, {"type": "end_turn"})
		if round_ == 0:
			battles = int(m.state.wars.get("0|1", {}).get("battles", 0))
	check(battles > 0, "%s: the march gives a battle (%d)" % [seats, battles])
	check(m.state.turn == turn + 2 and not m.state.over, "%s: two rounds resolve, now round %d" % [seats, m.state.turn])

	# the file App.save_game writes, read back and replayed
	var saved: Dictionary = JSON.parse_string(JSON.stringify({"version": GameEdition.format_for(GameEdition.V66),
		"setup": setup, "local_seats": [0], "commands": log_}))
	check(GameEdition.saved_edition(saved) == GameEdition.V66, "%s: read as a V6.6 save" % seats)
	var again := _fresh(saved["setup"])
	var missed := 0
	for entry: Array in saved["commands"]:
		if not Commands.apply(again, int(entry[0]), entry[1].duplicate(true)):
			missed += 1
		_run_cpus(again)
	var differ := _differ(m, again)
	check(missed == 0 and differ.is_empty(), "%s: the save replays to the same state%s" % [seats, _words(differ)])


func _words(differ: Array) -> String:
	return "" if differ.is_empty() else ": differs in " + ", ".join(differ)


func _differ(first: Match, second: Match) -> Array:
	var out: Array = []
	for prop: String in Snapshot.STATE_PROPS:
		if prop != "ledger_cache" and var_to_str(first.state.get(prop)) != var_to_str(second.state.get(prop)):
			out.append(prop)
	for i in first.state.players.size():
		for x: Dictionary in first.state.players[i].get_property_list():
			if x["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE and var_to_str(first.state.players[i].get(x["name"])) \
					!= var_to_str(second.state.players[i].get(x["name"])):
				out.append("player %d %s" % [i, x["name"]])
	return out
