## Runs a game: whose turn it is, CPU turns, round ends. Shared by the UI and the headless batch runner.
class_name Match
extends RefCounted

var state: GameState
var rules: Rules
var current: int = 0
var order: Array[int] = []
## Simultaneous turns: every seat plans on a snapshot, then the whole round resolves together (rules v2).
## On by default for all-CPU games; games with human seats keep the sequential flow until the planning UI lands.
var simultaneous := false
## Round end for human planning: "timed" (plan timer + reserve) or "ready" (resolve when all are ready;
## optional last-player clock in seconds, 0 = off). The UI reads these; play_round() uses submitted plans.
var round_mode := "ready"
var plan_seconds := 120
var reserve_seconds := 360
var last_player_clock := 60
var human_plans := {}             # pid -> logged orders submitted this round
var planning_pid := -1
var _real_rules: Rules = null


static func create(seats: int, world_seed: int, human_seats: Array = [], world: Dictionary = {}, setup_opts: Dictionary = {}) -> Match:
	var m := Match.new()
	m.state = GameState.new()
	m.state.load_world(world if not world.is_empty() else Content.load_world(seats, world_seed))
	m.state.rounds = int(setup_opts.get("rounds", 18))
	if bool(setup_opts.get("rules", {}).get("race", true)) and not setup_opts.has("rounds"):
		m.state.rounds = 24              # v3: race to the target; the countdown shortens the game
	m.rules = Rules.new(m.state)
	m.rules.q.merge(setup_opts.get("rules", {}), true)
	m.rules.cpu_decider = Brain.decide
	m.rules.setup(setup_opts.get("civs", []), setup_opts.get("foci", []))
	for i in human_seats:
		m.state.players[i].is_cpu = false
	m.simultaneous = bool(m.rules.q.get("simultaneous", true))
	m.round_mode = str(setup_opts.get("round_mode", "ready"))
	m.last_player_clock = int(setup_opts.get("last_player_clock", 60))
	m.plan_seconds = int(setup_opts.get("plan_seconds", 120))
	Brain.init_players(m.rules, setup_opts.get("difficulty", "normal"))
	m._begin_round()
	return m


## Build a match from a setup dictionary (the same one the setup screen, saves, the lobby and sims use):
## {seats, seed, rounds, world: {size, ...} or {} for an exported world, difficulty,
##  seat_kinds: [{kind: human|cpu, difficulty}], civs: [], foci: []}
## The nation deal: each seat is offered three nations (two at 7-8 seats), never shared with another seat.
static func deal(seats: int, seed_v: int) -> Array:
	var pool: Array = Content.table("NATIONS").keys()
	pool.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_v, "deal"])
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = pool[i]
		pool[i] = pool[j]
		pool[j] = t
	var k := 3 if seats <= 6 else 2
	var out: Array = []
	for i in seats:
		out.append(pool.slice(i * k, i * k + k))
	return out


## A CPU takes the offered nation whose listed plans fit its plan, else the first.
static func cpu_pick(offer: Array, focus: String) -> String:
	for n in offer:
		if focus in Content.table("NATIONS")[n].get("plans", []):
			return n
	return offer[0]

static func from_setup(setup: Dictionary) -> Match:
	var seats := int(setup.get("seats", 6))
	var world: Dictionary = {}
	if setup.get("world", {}).is_empty() and FileAccess.file_exists("res://data/worlds/%d_%d.json" % [seats, int(setup.get("seed", 6000))]):
		world = Content.load_world(seats, int(setup.get("seed", 6000)))
	else:
		world = WorldGen.generate(seats, int(setup.get("seed", 1)), setup.get("world", {}))
	var humans: Array = []
	var diffs: Array = []
	var kinds: Array = setup.get("seat_kinds", [])
	for i in seats:
		var k: Dictionary = kinds[i] if i < kinds.size() else {"kind": "cpu", "difficulty": setup.get("difficulty", "normal")}
		if k["kind"] == "human":
			humans.append(i)
		diffs.append(k.get("difficulty", setup.get("difficulty", "normal")))
	return create(seats, int(setup.get("seed", 1)), humans, world,
		({"rounds": setup["rounds"]} if setup.has("rounds") else {}).merged({"civs": setup.get("civs", []), "foci": setup.get("foci", []), "difficulty": diffs,
		"rules": setup.get("rules", {}), "round_mode": setup.get("rules", {}).get("round_mode", "ready"),
		"plan_seconds": setup.get("rules", {}).get("plan_seconds", 120)}))


func _begin_round() -> void:
	state.turn += 1
	order.clear()
	var r0 := (state.turn - 1) % state.seats
	for i in state.seats:
		order.append((r0 + i) % state.seats)
	current = 0
	Brain.round_start(rules)
	if simultaneous:
		return
	rules.start_turn(active())


func active() -> PlayerState:
	if simultaneous:
		if planning_pid >= 0:
			return state.players[planning_pid]
		for p in state.players:
			if p.is_cpu:
				return p
		var w := humans_waiting()
		return state.players[w[0] if not w.is_empty() else 0]
	return state.players[order[current]]


## Finish the active player's turn and start the next one (ending the round when everyone has gone).
func next_turn() -> void:
	if simultaneous:
		# a human finished planning: next human, or resolve the round
		submit_plan()
		if not humans_waiting().is_empty():
			begin_plan(humans_waiting()[0])
			return
		finish_round()
		if not state.over:
			start_round()
			if not humans_waiting().is_empty():
				begin_plan(humans_waiting()[0])
		return
	rules.end_turn(active())
	current += 1
	if current >= order.size():
		rules.end_round()
		state.emit("round_end", {"text": "End of round %d. VP: %s" % [state.turn, ", ".join(state.players.map(func(q): return "%s %d" % [q.civ, q.vp]))]})
		if state.over:
			return
		_begin_round()
	else:
		rules.start_turn(active())


func run_cpus() -> void:
	while not state.over and active().is_cpu:
		cpu_turn()


func cpu_turn() -> void:
	if simultaneous:
		if not _round_started:
			start_round()
		if not humans_waiting().is_empty():
			begin_plan(humans_waiting()[0])
			return
		finish_round()
		return
	var p := active()
	if not state.owned(p.pid).is_empty():
		Brain.take_turn(rules, p)
	next_turn()


## One simultaneous round: draw, every seat plans on its own snapshot, resolve all plans together, upkeep.
var _round_started := false


func play_round() -> void:
	start_round()
	finish_round()


## Draw every hand and set the CPUs' standing orders; humans then plan (begin_plan / submit_plan).
func start_round() -> void:
	_round_started = true
	for p in state.players:
		p.ledger["standing"] = p.vp
	for p in state.players:
		rules.start_turn(p)
		if p.is_cpu:
			rules.cpu_formations(p)


## The CPUs plan on their own snapshots, then everything resolves together.
func finish_round() -> void:
	_round_started = false
	var plans := {}
	for p in state.players:
		plans[p.pid] = []
		if state.owned(p.pid).is_empty():
			continue
		if not p.is_cpu:
			plans[p.pid] = human_plans.get(p.pid, [])
			continue
		var cr := Snapshot.clone_rules(rules)
		cr.q = rules.q.duplicate(true)
		cr.planning = true
		if bool(rules.q.get("cpu_fog", true)) and state.mhex != null:
			_apply_fog(cr, p.pid)
		Brain.take_turn(cr, cr.s.players[p.pid])
		plans[p.pid] = cr.plan_log
		cr.dispose()
		state.stat("plan_orders", cr.plan_log.size())
		if cr.plan_log.all(func(e): return Rules.step_of(e) in [1, 5]):
			state.stat("home_only_plans")
	rules.resolve_round(plans)
	human_plans = {}
	for p in state.players:
		rules.end_turn(p)
	rules.end_round()
	state.emit("round_end", {"text": "End of round %d. VP: %s" % [state.turn, ", ".join(state.players.map(func(q): return "%s %d" % [q.civ, q.vp]))]})
	if not state.over:
		_begin_round()


## Fog for a CPU's plan: enemy armies and fleets it can't see are removed from its snapshot copy.
func _apply_fog(cr: Rules, pid: int) -> void:
	var mh: MiniHex = state.mhex
	var fog := mh.fog(cr.s, pid)
	var seen := func(t: String) -> bool:
		if not mh.hexes_of.has(t):
			return true
		for i in mh.hexes_of[t]:
			if fog[i] == 2:
				return true
		return false
	var keep: Array = []
	for a in cr.s.armies:
		if a["owner"] == pid or a["owner"] < 0 or seen.call(a.get("ter", "")):
			keep.append(a)
		else:
			state.stat("fog_hidden_armies")
	cr.s.armies = keep
	state.explored[pid] = cr.s.explored.get(pid, {})


# ------------------------------------------------------------------ human planning (simultaneous, hot-seat or online)
## Hand a human their private planning copy: the UI keeps using m.rules / m.state, which now point at the copy.
## Everything the person does is logged as orders. submit_plan() puts the real game back.
func begin_plan(pid: int) -> void:
	if planning_pid >= 0:
		submit_plan()
	_real_rules = rules
	var cr := Snapshot.clone_rules(rules)
	cr.q = rules.q.duplicate(true)
	cr.planning = true
	planning_pid = pid
	rules = cr
	state = cr.s


func submit_plan() -> void:
	if planning_pid < 0:
		return
	human_plans[planning_pid] = rules.plan_log.duplicate()
	rules.dispose()
	rules = _real_rules
	state = rules.s
	planning_pid = -1


## Humans who still have to plan this round (hot-seat goes through them in turn; online they plan at once).
func humans_waiting() -> Array:
	return state.players.filter(func(p): return not p.is_cpu and not human_plans.has(p.pid) and not state.owned(p.pid).is_empty()).map(func(p): return p.pid)
