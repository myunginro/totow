## The computers' plans, made on worker threads while people are still planning, so that sealing doesn't wait.
## A planner sees only its own copy of the game and data that never changes after setup. What its plan does to the
## real game is applied on the main thread when the plan is taken. Whatever changes the real game starts them anew.
extends RefCounted

const Snapshot := preload("res://core/snapshot.gd")

enum { NONE, RUNNING, READY }

## Off, every plan is made when it is asked for; for tests to compare.
static var enabled := true

var _jobs := {}               # pid -> Job, all made from the real game as it is now
var _stale: Array = []        # cancelled Jobs whose tasks still have to be waited for
var _shop: Script             # held so that no worker has to compile it


## One computer's turn on its own copy of the game.
class Job:
	extends RefCounted

	var pid := 0
	var rules: Rules
	var cancelled := false
	var task := -1
	var fog := false
	var hidden := 0               # armies the fog took out of the copy
	var orders: Array = []
	var memory: Dictionary = {}
	var explored: Dictionary = {}

	## Made on the main thread: the worker must find nothing it could write outside its copy.
	static func of(real: Rules, seat: int) -> Job:
		var j := Job.new()
		j.pid = seat
		j.rules = Snapshot.clone_rules(real)
		j.rules.planning = true
		# the copy shares every nation's memory with the real game
		for p in j.rules.s.players:
			p.memory = p.memory.duplicate(true)
		j.fog = bool(real.q.get("cpu_fog", true)) and real.s.mhex != null
		return j

	func run(brain) -> void:
		if not cancelled:
			if fog:
				_apply_fog()
			brain.take_turn(rules, rules.s.players[pid])
			orders = rules.plan_log
			memory = rules.s.players[pid].memory
			if fog:
				explored = rules.s.explored.get(pid, {})
		rules.dispose()
		rules = null

	## Fog for a computer's plan: enemy armies it can't see are removed from its copy.
	func _apply_fog() -> void:
		var mh: MiniHex = rules.s.mhex
		var seen := mh.fog(rules.s, pid)
		var keep: Array = []
		for a in rules.s.armies:
			var t: String = a.get("ter", "")
			if a["owner"] == pid or a["owner"] < 0 or not mh.hexes_of.has(t) or mh.hexes_of[t].any(func(i): return seen[i] == 2) \
					or mh.footprint(a).any(func(k): return seen[mh.index[k]] == 2):
				keep.append(a)
			else:
				hidden += 1
		rules.s.armies = keep


## Start a plan for every computer that holds land, from the real game as it is. Earlier ones are cancelled.
func start(real: Rules, brain) -> void:
	cancel()
	if not enabled or brain == null or real.s.over:
		return
	var seats: Array = real.s.players.filter(func(p): return p.is_cpu and not real.s.owned(p.pid).is_empty())
	if seats.is_empty():
		return
	# the computer loads this one in the middle of a turn
	_shop = load("res://ai/shop.gd")
	_prepare(real)
	for p in seats:
		var j := Job.of(real, p.pid)
		j.task = WorkerThreadPool.add_task(j.run.bind(brain), false, "computer %d plans" % p.pid)
		_jobs[p.pid] = j


## Fill on the main thread what planners would otherwise fill for each other while running.
static func _prepare(real: Rules) -> void:
	var mh = real.s.mhex
	if mh != null:
		mh.warm(real.s)
		if real.trade != null:
			real.trade._grid()


func is_empty() -> bool:
	return _jobs.is_empty()


func status(pid: int) -> int:
	if not _jobs.has(pid):
		return NONE
	return READY if WorkerThreadPool.is_task_completed(_jobs[pid].task) else RUNNING


## One computer's orders: the plan made ahead (waiting for it if it still runs), else one made now. Its effects on
## the real game are applied here.
func take(real: Rules, brain, pid: int) -> Array:
	var j: Job = _jobs.get(pid)
	if j != null:
		_jobs.erase(pid)
		WorkerThreadPool.wait_for_task_completion(j.task)
	else:
		j = Job.of(real, pid)
		j.run(brain)
	var s := real.s
	if j.hidden > 0:
		s.stat("fog_hidden_armies", j.hidden)
	if j.fog:
		s.explored[pid] = j.explored
	# in place: people's planning copies hold the same dictionary
	var memory: Dictionary = s.players[pid].memory
	memory.clear()
	memory.merge(j.memory)
	s.stat("plan_orders", j.orders.size())
	return j.orders


## The plans in hand no longer fit the real game. Their tasks are waited for later, so nothing blocks here.
func cancel() -> void:
	for j in _stale.duplicate():
		if WorkerThreadPool.is_task_completed(j.task):
			WorkerThreadPool.wait_for_task_completion(j.task)
			_stale.erase(j)
	for j in _jobs.values():
		j.cancelled = true
		_stale.append(j)
	_jobs = {}


## A dropped game leaves no task behind.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for j in _jobs.values() + _stale:
			j.cancelled = true
			WorkerThreadPool.wait_for_task_completion(j.task)
		_jobs.clear()
		_stale.clear()
