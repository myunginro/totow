## Runs a game: whose turn it is, CPU turns, round ends. Shared by the UI and the headless batch runner.
class_name Match
extends RefCounted

const BRAIN := "res://ai/brain.gd"
const PlanAhead := preload("res://core/plan_ahead.gd")

var state: GameState
var rules: Rules
var brain = null                  # the AI script, null when only people play
## Every seat plans on a snapshot, then the whole round resolves together. Kept for the interface to read.
var simultaneous := true
## Round end for human planning: "timed" (plan timer + reserve) or "ready" (resolve when all are ready;
## optional last-player clock in seconds, 0 = off). The UI reads these; play_round() uses submitted plans.
var round_mode := "ready"
var plan_seconds := 120
var reserve_seconds := 360
var last_player_clock := 60
var human_plans := {}             # pid -> logged orders submitted this round
var planning_pid := -1
var _real_rules: Rules = null
var _ahead := PlanAhead.new()    # the computers' plans, under way or done


static func create(seats: int, world_seed: int, human_seats: Array = [], world: Dictionary = {}, setup_opts: Dictionary = {}) -> Match:
	var m := Match.new()
	m.state = GameState.new()
	m.state.load_world(world if not world.is_empty() else Content.load_world(seats, world_seed))
	m.state.rounds = int(setup_opts.get("rounds", 0))
	if setup_opts.has("secret_seed"):
		m.state.secret_seed = int(setup_opts["secret_seed"])
	m.rules = Rules.new(m.state)
	var edition := GameEdition.normalize(setup_opts.get("edition", GameEdition.UNNAMED))
	if edition == GameEdition.V4:
		m.rules.q["basic_cards"] = m.rules.q["classic_basic_cards"]
	m.rules.q.merge(setup_opts.get("rules", {}), true)
	m.rules.q["edition"] = edition
	m.rules.use_edition()
	# the AI is loaded only when a computer is at the table; V6.6 has none yet, so its computer seats sit still
	var ai = load(BRAIN) if human_seats.size() < seats and edition != GameEdition.V66 else null
	if ai != null:
		m.rules.cpu_decider = Callable(ai, "decide")
	m.brain = ai
	m.rules.setup(setup_opts.get("civs", []), setup_opts.get("foci", []), human_seats)
	# a named start (core/v66/scenario.gd) is part of the setup, so that a save of it replays
	if m.rules.v66 != null and String(setup_opts.get("scenario", "")) != "":
		load("res://core/v66/scenario.gd").apply(m.rules.v66, setup_opts["scenario"])
	m.round_mode = str(setup_opts.get("round_mode", "ready"))
	m.last_player_clock = int(setup_opts.get("last_player_clock", 60))
	m.plan_seconds = int(setup_opts.get("plan_seconds", 120))
	if ai != null:
		ai.init_players(m.rules, setup_opts.get("difficulty", "normal"))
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
		"edition": setup.get("edition", GameEdition.UNNAMED), "rules": setup.get("rules", {}), "round_mode": setup.get("rules", {}).get("round_mode", "ready"),
		"plan_seconds": setup.get("rules", {}).get("plan_seconds", 120),
		"scenario": setup.get("scenario", "")}).merged({"secret_seed": setup["secret_seed"]} if setup.has("secret_seed") else {}))


func _begin_round() -> void:
	state.turn += 1
	if brain != null:
		brain.round_start(rules)


## The seat whose turn it is at this machine.
func active() -> PlayerState:
	if planning_pid >= 0:
		return state.players[planning_pid]
	for p in state.players:
		if p.is_cpu:
			return p
	var w := humans_waiting()
	return state.players[w[0] if not w.is_empty() else 0]


## A person finished planning: the next person, or resolve the round.
func next_turn() -> void:
	submit_plan()
	if not humans_waiting().is_empty():
		begin_plan(humans_waiting()[0])
		return
	finish_round()
	if not state.over:
		start_round()
		if not humans_waiting().is_empty():
			begin_plan(humans_waiting()[0])


## Apply an offer, an answer or a choice at once: to the real game and to the planner's copy alike, so it is not
## replayed. A choice that only the copy knows about (made by this plan) is logged like any order.
func act_now(pid: int, kind: String, args: Dictionary) -> bool:
	if planning_pid < 0:
		var done: bool = rules.order(rules.s.players[pid], kind, args)
		if done:
			plan_ahead()
		return done
	var real: PlayerState = _real_rules.s.players[pid]
	var copy: PlayerState = rules.s.players[pid]
	# a choice the real game isn't asking was made by this plan
	if kind == "choice" and (real.pending.is_empty() or (not copy.pending.is_empty() and not same_choice(copy.pending[0], real.pending[0]))):
		return pid == planning_pid and rules.order(copy, kind, args)
	if kind == "choice" and real.pending[0]["kind"] == "supply" and not copy.pending.is_empty():
		args = _agreed_supply(copy, real, args)
	var ok: bool = _real_rules.order(real, kind, args)
	if ok:
		var was: bool = rules.planning
		rules.planning = false
		rules.order(rules.s.players[pid], kind, args)
		rules.planning = was
		same_plans(copy, real)
		plan_ahead()
	return ok


## Is the planner's waiting choice the one the real game asks too? Plans are told apart by which draw they are.
static func same_choice(a: Dictionary, b: Dictionary) -> bool:
	return a["kind"] == b["kind"] and (a["kind"] != "plans" or Rules._draw_key(a) == Rules._draw_key(b))


## Plans given just now to the real game are the ones the planner's copy must show, whatever it has built since.
static func same_plans(copy: PlayerState, real: PlayerState) -> void:
	for x in real.pending:
		if x["kind"] != "plans":
			continue
		for y in copy.pending:
			if y["kind"] == "plans" and same_choice(x, y):
				y["options"] = x["options"].duplicate(true)


## Only the picks that both the planner's copy and the real stores can pay, so the two stay alike.
func _agreed_supply(copy: PlayerState, real: PlayerState, args: Dictionary) -> Dictionary:
	var options: Array = copy.pending[0]["options"]
	var picks = args.get("picks", [])
	if not rules.ppl.valid_picks(options, picks):
		return args
	var both: Array = _real_rules.ppl.payable(real, real.pending[0]["options"], rules.ppl.payable(copy, options, picks))
	return args.merged({"picks": both}, true)


func run_cpus() -> void:
	while not state.over and active().is_cpu:
		cpu_turn()


func cpu_turn() -> void:
	if not _round_started:
		start_round()
	if not humans_waiting().is_empty():
		begin_plan(humans_waiting()[0])
		return
	finish_round()


## One simultaneous round: draw, every seat plans on its own snapshot, resolve all plans together, upkeep.
var _round_started := false


func play_round() -> void:
	start_round()
	finish_round()


## Draw every hand; then each seat plans (people with begin_plan / submit_plan).
func start_round() -> void:
	_round_started = true
	for p in state.players:
		rules.start_turn(p)
	plan_ahead()


## Start the computers' plans on worker threads. Call again after anything that changes the real game while people
## plan: the plans under way are then thrown away.
func plan_ahead() -> void:
	if _round_started:
		_ahead.start(_real_rules if planning_pid >= 0 else rules, brain)


## How far pid's plan is: PlanAhead.NONE, RUNNING or READY.
func plan_status(pid: int) -> int:
	return _ahead.status(pid)


## The computers plan on their own snapshots, then everything resolves together.
func finish_round() -> void:
	var plans := {}
	if _ahead.is_empty():
		plan_ahead()          # all at once, then collected in seat order
	for p in state.players:
		if state.owned(p.pid).is_empty():
			plans[p.pid] = []
		elif p.is_cpu:
			plans[p.pid] = cpu_plan(p.pid)
		else:
			plans[p.pid] = human_plans.get(p.pid, [])
	resolve(plans)


## One computer's orders for this round, made on its own snapshot.
func cpu_plan(pid: int) -> Array:
	if brain == null:
		return []
	return _ahead.take(rules, brain, pid)


## Resolve every seat's orders together and begin the next round (cards are not drawn yet).
func resolve(plans: Dictionary) -> void:
	_round_started = false
	_ahead.cancel()           # a seat that drafted its orders before the computer took it has a plan left over
	rules.resolve_round(plans)
	human_plans = {}
	state.emit("round_end", {"text": "End of round %d. Points: %s" % [state.turn, ", ".join(state.players.map(func(x): return "%s %d" % [x.civ, x.vp]))]})
	if not state.over:
		_begin_round()


## V6.6: take back the order in this place among pid's three. The plan is made again on a new copy of the real game,
## without it; later entries that are no longer legal drop out. The copy (rules, state) is a new object.
func undo(pid: int, index: int) -> bool:
	if planning_pid != pid or not rules.has_v66_rules():
		return false
	var log: Array = rules.plan_log.duplicate(true)
	var at := -1
	for i in log.size():
		if int(log[i].get("slot", -1)) == index:
			at = i
	if at < 0:
		return false
	log.remove_at(at)
	var copy: Rules = replan(_real_rules, log)
	# cards once seen stay dealt: nothing they were drawn on the strength of is taken back
	if copy.lost_deal and not rules.lost_deal:
		copy.dispose()
		return false
	rules.dispose()
	rules = copy
	state = copy.s
	return true


## A new planning copy of `real` with these logged orders done on it.
static func replan(real: Rules, log: Array) -> Rules:
	var copy: Rules = Snapshot.clone_rules(real)
	copy.planning = true
	for e: Dictionary in log:
		copy.replay(e)
	return copy


## The game is over and done with: break the circles its rules hold themselves in, or it stays in memory for good.
## Nothing may use this match afterwards.
func dispose() -> void:
	_ahead.cancel()
	for r: Rules in [rules, _real_rules]:
		if r != null and r.tm != null:
			r.dispose()
	rules = null
	_real_rules = null


# ------------------------------------------------------------------ human planning (simultaneous, hot-seat or online)
## Hand a human their private planning copy: the UI keeps using m.rules / m.state, which now point at the copy.
## Everything the person does is logged as orders. submit_plan() puts the real game back.
func begin_plan(pid: int) -> void:
	if planning_pid >= 0:
		submit_plan()
	_real_rules = rules
	var cr: Rules = Snapshot.clone_rules(rules)
	cr.planning = true
	planning_pid = pid
	rules = cr
	state = cr.s


func submit_plan() -> void:
	if planning_pid < 0:
		return
	human_plans[planning_pid] = rules.plan_log.duplicate(true)
	rules.dispose()
	rules = _real_rules
	state = rules.s
	planning_pid = -1


## Humans who still have to plan this round (hot-seat goes through them in turn; online they plan at once).
func humans_waiting() -> Array:
	return state.players.filter(func(p): return not p.is_cpu and not human_plans.has(p.pid) and not state.owned(p.pid).is_empty()).map(func(p): return p.pid)
