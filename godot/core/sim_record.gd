## A recorded game for the simulation mode: runs a match (all CPU, or a human game from its command log)
## and keeps a snapshot of the whole state after every turn, so it can be stepped through and drawn.
## A saved sim is only its setup and commands: the rules are deterministic, so loading re-runs it.
class_name SimRecord
extends RefCounted

const VERSION := GameEdition.V65_FORMAT

var setup: Dictionary = {}
var commands: Array = []          # [pid, cmd] for human seats (empty for an all-CPU game)
var frames: Array = []            # {state: GameState, round, pid, log_n, label}
var log: Array[String] = []       # the full log of the finished game
var summary: Dictionary = {}
var name := ""
var ms := 0


## Setup for an all-CPU game. difficulty: "normal", "hard", "easy", or "mixed" (seats rotate easy/normal/hard).
static func cpu_setup(seats: int, seed: int, rounds: int = 0, world: Dictionary = {"size": "standard"}, difficulty: String = "normal") -> Dictionary:
	var kinds: Array = []
	for i in seats:
		var d = difficulty if difficulty != "mixed" else ["easy", "normal", "hard"][(i + seed) % 3]
		kinds.append({"kind": "cpu", "difficulty": d})
	return {"seats": seats, "seed": seed, "rounds": rounds, "world": world, "seat_kinds": kinds, "difficulty": "normal"}


func run(s: Dictionary, cmds: Array = [], keep_frames := true, progress: Callable = Callable()) -> void:
	setup = s.duplicate(true)
	commands = cmds.duplicate(true)
	frames.clear()
	var t0 := Time.get_ticks_msec()
	var m := Match.from_setup(setup)
	for p in m.state.players:
		p.is_cpu = true
	var humans: Array = []
	for i in setup.get("seat_kinds", []).size():
		if setup["seat_kinds"][i]["kind"] == "human":
			humans.append(i)
	for i in humans:
		m.state.players[i].is_cpu = false
	if keep_frames:
		_record(m, -1)
	var ci := 0
	while not m.state.over:
		var a := m.active()
		var turn := m.state.turn
		if a.is_cpu or ci >= commands.size():
			if not a.is_cpu:
				a.is_cpu = true              # the log ran out: CPUs finish the game
			m.cpu_turn()
		else:
			Commands.apply(m, int(commands[ci][0]), commands[ci][1])
			ci += 1
		if keep_frames and m.state.turn != turn:
			_record(m, a.pid)
		if progress.is_valid():
			progress.call(float(m.state.turn) / float(m.state.rounds + 1))
	log = m.state.log_lines.duplicate()
	ms = Time.get_ticks_msec() - t0
	summary = summarize(m)


func _record(m: Match, pid: int) -> void:
	var c := Snapshot.clone_state(m.state)
	for i in c.players.size():
		c.players[i].memory = m.state.players[i].memory.duplicate(true)
	var label := "Start" if pid < 0 else "Round %d" % (m.state.turn if m.state.over else m.state.turn - 1)
	frames.append({"state": c, "pid": pid, "round": c.turn, "log_n": m.state.log_lines.size(), "label": label})


static func summarize(m: Match) -> Dictionary:
	var s := m.state
	var ps: Array = s.players.duplicate()
	ps.sort_custom(func(a, b): return a.vp > b.vp)
	var players: Array = []
	for p in s.players:
		var people := 0
		for tid in m.rules.territories_of(p.pid):
			people += m.rules.ppl.count(tid)
		var units := 0
		for a in m.rules.war.armies_of(p.pid):
			units += a["units"].size()
		players.append({"people": people, "grain": int(p.stock.get("Grain", 0)), "fuel": int(p.stock.get("Fuel", 0)), "units": units,
			"pid": p.pid, "civ": p.civ, "focus": p.focus, "difficulty": p.personality.get("difficulty", ""),
			"agenda": p.personality.get("public", ""), "vp": p.vp, "regions": s.owned_names(p.pid).size(), "src": p.vp_src.duplicate()})
	return {"winner": ps[0].pid, "winner_civ": ps[0].civ, "winner_focus": ps[0].focus, "gap": ps[0].vp - ps[1].vp,
		"players": players, "first_war": s.firsts.get("war", -1), "stats": s.stats.duplicate()}


func to_dict() -> Dictionary:
	return {"version": GameEdition.format_for(GameEdition.normalize(setup.get("edition"))), "name": name, "setup": setup, "commands": commands, "summary": summary,
		"created": Time.get_datetime_string_from_system()}


func save(path: String) -> Error:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(to_dict(), "\t"))
	return OK


## Loads and re-runs a saved sim (or a saved game from the Save menu, which has the same setup + commands).
static func load_file(path: String, progress: Callable = Callable()) -> SimRecord:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var d = JSON.parse_string(f.get_as_text())
	if not d is Dictionary:
		return null
	var edition := GameEdition.saved_edition(d)
	if edition == "":
		return null
	var r := SimRecord.new()
	r.name = d.get("name", path.get_file().get_basename())
	var cmds: Array = d.get("commands", [])
	cmds = cmds.map(func(e): return [int(e[0]), _fix_ints(e[1])] if e.size() == 2 else [int(e[1]), _fix_ints(e[2])])
	r.run(_fix_ints(d["setup"]).merged({"edition": edition}, true), cmds, true, progress)
	return r


## JSON turns every number into a float; the setup needs some of them back as ints.
static func _fix_ints(v):
	if v is Dictionary:
		var o := {}
		for k in v:
			o[k] = _fix_ints(v[k])
		return o
	if v is Array:
		return v.map(func(x): return _fix_ints(x))
	if v is float and v == floor(v) and absf(v) < 1e9:
		return int(v)
	return v


## Log lines that happened during frame i (between the previous frame and this one).
func lines_of(i: int) -> Array:
	var a: int = frames[i - 1]["log_n"] if i > 0 else 0
	return log.slice(a, frames[i]["log_n"])


## VP of every player at the end of each round (the last frame of each round): [[p0 r1, r2...], [p1 ...]].
func vp_curves() -> Array:
	var by_round := {}
	for fr in frames:
		by_round[fr["state"].turn] = fr["state"].players.map(func(p): return p.vp)
	var rounds: Array = by_round.keys()
	rounds.sort()
	var out: Array = []
	for i in frames[0]["state"].players.size():
		out.append(rounds.map(func(r): return by_round[r][i]))
	return out
