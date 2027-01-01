## People, food, labour and running costs (rulebook v4: Population, Food, Upkeep, Projects, Sieges). Numbers: PEOPLE in
## core.json. Wild land has none; old kingdoms' land keeps its base capacity; nations grow and lose theirs.
## The first people of every territory live off the land: they eat nothing and hunger never takes them.
extends RefCounted

const Names := preload("res://ui/names.gd")
const Supply := preload("res://core/v4/supply.gd")

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


static func num(key: String) -> Variant:
	return Content.table("PEOPLE")[key]


## Starting people.
func setup() -> void:
	s.people = {}
	for tid in s.T:
		var h: Variant = rules.ter.holder(tid)
		var n := 0
		if h is int:
			n = mini(base_capacity(tid), int(num("start_capital" if s.TTYPE.get(tid, "") == "Capital" else "start")))
		elif h is String:
			n = base_capacity(tid)
		s.people[tid] = n


## Land changed hands: a nation's new territory has at least one person, wild land has none.
func settle_new() -> void:
	for tid in s.T:
		var h: Variant = rules.ter.holder(tid)
		if h == null:
			s.people[tid] = 0
		elif h is int and count(tid) < int(num("new_land")):
			s.people[tid] = int(num("new_land"))


# ================================================================== counting
func count(tid: String) -> int:
	return int(s.people.get(tid, 0))


## People of a territory who live off the land, when it has that many.
func off_land(tid: String) -> int:
	return mini(int(num("off_land")), base_capacity(tid))


## [p's people who live off the land, all of p's people].
func living_off_land(p: PlayerState) -> Array:
	var own := 0
	var all := 0
	for tid in rules.territories_of(p.pid):
		own += mini(count(tid), off_land(tid))
		all += count(tid)
	return [own, all]


## Count something for the simulator's reports: only in the real game, not on a planner's copy.
func tally(key: String, n: float = 1.0) -> void:
	if not rules.planning and n > 0.0:
		s.stat(key, n)


## Room a territory has by its land alone.
func base_capacity(tid: String) -> int:
	return int(num("base")[rules.dev.rank(tid)])


## Base plus the housing of every standing development.
func capacity(tid: String) -> int:
	var n := base_capacity(tid)
	if s.prebuilt.has(tid):
		n += _housing(s.prebuilt[tid])
	for d in rules.dev.built(tid):
		n += _housing(d["id"])
	return n


func _housing(id: String) -> int:
	return int(rules.dev.data(id).get("housing", 0))


## The Yields of a territory in build order with the people working in each. People fill the base capacity first.
func staffing(tid: String) -> Array:
	var out: Array = []
	var spare := maxi(0, count(tid) - base_capacity(tid))
	for id in rules.dev.yields(tid):
		var room := _housing(id)
		var staff := mini(room, spare)
		spare -= staff
		out.append({"id": id, "housing": room, "staff": staff})
	return out


## A Yield's number after staffing: all of it, half (rounded away from zero) or nothing.
func share(_tid: String, n: int, housing: int, staff: int) -> int:
	if staff >= housing:
		return n
	if staff * 2 < housing:
		return 0
	return signi(n) * ceili(absi(n) / 2.0)


## People in a region card's territories who answer to it (occupied land doesn't).
func region_people(r: Dictionary) -> int:
	var n := 0
	for tid in r["terr"]:
		if not s.occ.has(tid):
			n += count(tid)
	return n


## Units one Muster may raise from this card.
func muster_cap(p: PlayerState, r: Dictionary) -> int:
	var own: int = region_people(r) if r.get("owner", -1) == p.pid else 0
	return maxi(1, own / int(num("muster_per"))) + rules.dev.total(r, "muster_more")


## People who count for Prosperity.
func total(pid: int) -> int:
	var n := 0
	for tid in rules.territories_of(pid):
		if not s.occ.has(tid):
			n += count(tid)
	return n


# ================================================================== changing
## With lose(), the only ways people change.
func add(tid: String, n: int) -> void:
	if n <= 0:
		return
	var before := count(tid)
	s.people[tid] = before + n
	var big := int(num("big_town"))
	if before < big and before + n >= big:
		rules.event("town_grown", rules.owner_of(tid), {"tid": tid})


## Take up to n people; a territory never loses its last. Returns how many went.
func lose(tid: String, n: int) -> int:
	var gone := clampi(n, 0, maxi(0, count(tid) - 1))
	if gone > 0:
		s.people[tid] = count(tid) - gone
	return gone


## The Dispatch's refugees: territories of p's next to land that isn't p's, with room.
func border_room(p: PlayerState) -> Array:
	var out: Array = rules.territories_of(p.pid).filter(func(t):
		return _can_settle(t) and count(t) < capacity(t) and s.T[t]["adj"].keys().any(func(u): return rules.owner_of(u) != p.pid))
	out.sort()
	return out


func settle_refugees(p: PlayerState, n: int) -> void:
	var rng := _rng([p.pid, "refugees"], s.secret_seed)
	for i in n:
		var room := border_room(p)
		if room.is_empty():
			return
		add(room[rng.randi_range(0, room.size() - 1)], 1)


# ================================================================== sieges and costs paid inside them
func besieged(tid: String) -> bool:
	return s.armies.any(func(a): return not a["units"].is_empty() and a.get("siege", {}).get("tid", "") == tid)


## What a besieged territory can still spend of one resource this round: only what it makes itself.
func _local(tid: String, key: String) -> int:
	return maxi(0, int(rules.dev.raw_output(tid).get(key, 0)) - int(s.sieged_spent.get(tid, {}).get(key, 0)))


## Labour left to p for work in tid ("" = no particular territory).
func labour(p: PlayerState, tid: String) -> int:
	return _local(tid, "works") if tid != "" and besieged(tid) else int(p.works)


func can_pay_at(p: PlayerState, tid: String, cost: Dictionary) -> bool:
	if tid == "" or not besieged(tid):
		return rules.can_pay(p, cost)
	return cost.keys().all(func(k): return _local(tid, k) >= cost[k])


func pay_at(p: PlayerState, tid: String, cost: Dictionary) -> bool:
	if tid == "" or not besieged(tid):
		return rules.pay(p, cost)
	if not can_pay_at(p, tid, cost):
		return false
	for k in cost:
		if cost[k] > 0:
			_spend_local(tid, k, int(cost[k]))
			rules.event("paid", p.pid, {"key": k, "n": int(cost[k])})
	return true


func _spend_local(tid: String, key: String, n: int) -> void:
	var spent: Dictionary = s.sieged_spent.get(tid, {})
	spent[key] = int(spent.get(key, 0)) + n
	s.sieged_spent[tid] = spent


# ================================================================== projects
func projects(p: PlayerState) -> Array:
	return s.projects.filter(func(x): return x["pid"] == p.pid)


static func _goods(cost: Dictionary) -> Dictionary:
	var out := cost.duplicate()
	out.erase("works")
	return out


## Why this cost can't be started as a project in tid, or "".
func may_start(p: PlayerState, tid: String, cost: Dictionary) -> String:
	if int(cost.get("works", 0)) <= labour(p, tid):
		return "You can pay for this now."
	# plans paid as a project but not yet chosen will be one
	var chosen: int = p.pending.filter(func(c): return c["kind"] == "plans" and c["ctx"]["project"]).size()
	if projects(p).size() + chosen >= int(num("max_projects")):
		return "You already have %d projects open." % int(num("max_projects"))
	if not can_pay_at(p, tid, _goods(cost)):
		return "You can't pay its goods: " + Rules._spell(_goods(cost)) + "."
	return ""


## Pay a project's goods and open it; its Works flow in from spare labour at each Upkeep.
func start(p: PlayerState, project: Dictionary) -> bool:
	var tid: String = project.get("tid", "")
	if may_start(p, tid, project["cost"]) != "" or not pay_at(p, tid, _goods(project["cost"])):
		return false
	open(p, project)
	return true


## Open a project whose goods are paid.
func open(p: PlayerState, project: Dictionary) -> void:
	var tid: String = project.get("tid", "")
	var full := {"id": s.next_id, "pid": p.pid, "kind": "", "tid": tid, "region": "", "what": "", "into": "",
		"cost": {}, "left": int(project["cost"]["works"])}
	full.merge(project.duplicate(true), true)
	s.next_id += 1
	s.projects.append(full)
	s.emit("project", {"pid": p.pid, "at": full["tid"] if full["tid"] != "" else full["region"], "text": "%s begins work on %s" % [p.civ, _project_name(full)]})


func _project_name(x: Dictionary) -> String:
	var where := Names.territory(s, x["tid"]) if s.T.has(x["tid"]) else Names.place(x["region"])
	match x["kind"]:
		"restore":
			return "%s in %s" % [s.wonders[x["tid"]]["name"], where]
	if x["what"] == "Rail":
		return "a railway in %s" % where
	return "a %s in %s" % [x["what"], where]


## Is the land a project stands on still p's?
func _still_held(p: PlayerState, x: Dictionary) -> bool:
	if x["tid"] != "":
		return rules.owner_of(x["tid"]) == p.pid
	var r: Dictionary = s.regions.get(x["region"], {})
	return not r.is_empty() and not r.get("gone", false) and r["owner"] == p.pid


func project_blocked(x: Dictionary) -> bool:
	var tid: String = x["tid"]
	return tid != "" and (s.occ.has(tid) or (x.has("program_card") and (s.restless.has(tid) or besieged(tid))))


## Spare labour flows into the open projects, oldest first; what is left over is lost.
func upkeep_projects() -> void:
	for p in s.players:
		for x in projects(p):
			if not _still_held(p, x):
				cancel_project(x)
				continue
			var tid: String = x["tid"]
			if project_blocked(x):
				continue
			var put := mini(int(x["left"]), labour(p, tid))
			tally("works_to_projects", put)
			if tid != "" and besieged(tid):
				_spend_local(tid, "works", put)
			else:
				p.works -= put
			if put > 0:
				rules.event("paid", p.pid, {"key": "works", "n": put})
			x["left"] -= put
			if x["left"] <= 0:
				s.projects.erase(x)
				_finish(p, x)
		tally("works_lost", p.works)
		p.works = 0.0
		p.ledger.erase("works")


## A lost program returns to circulation. The inputs and labour already committed are spent.
func cancel_project(x: Dictionary) -> void:
	s.projects.erase(x)
	if x.has("program_card"):
		var p: PlayerState = s.players[x["pid"]]
		p.discard.append(x["program_card"])
		s.emit("project", {"pid": p.pid, "private": true, "at": x["tid"],
			"text": "%s was interrupted. Its program returns to the deck." % x["what"]})


func _finish(p: PlayerState, x: Dictionary) -> void:
	match x["kind"]:
		"develop":
			rules.dev.finish(p, x)
		"restore":
			if not s.wonders[x["tid"]]["restored"]:
				rules.won.finish(p, x["tid"])


## The developments p's spare labour would finish at this Upkeep.
func _finishing(p: PlayerState) -> Array:
	var out: Array = []
	var pool := int(p.works)
	for x in projects(p):
		var tid: String = x["tid"]
		if not _still_held(p, x) or project_blocked(x):
			continue
		var local := tid != "" and besieged(tid)
		var have := _local(tid, "works") if local else pool
		if not local:
			pool -= mini(int(x["left"]), have)
		if have >= int(x["left"]) and x["kind"] == "develop" and tid != "":
			out.append(x)
	return out


# ================================================================== food
func _can_settle(tid: String) -> bool:
	return not s.occ.has(tid) and not s.restless.has(tid) and not besieged(tid)


## What is still to be paid into p's stores at this Upkeep before anyone eats.
func coming(p: PlayerState, key: String) -> int:
	var n := int(rules.income(p).get(key, 0))
	for pay_ in s.payments:
		if pay_["to"] == p.pid:
			n += int(pay_["what"].get(key, 0))
		elif pay_["from"] == p.pid:
			n -= int(pay_["what"].get(key, 0))
	return n


## Grain p's people and armies want, and what gets eaten, given the Grain still to arrive. "pop" is the eaters:
## the people above those who live off the land.
func _meals(p: PlayerState, counts: Dictionary, arriving: int) -> Dictionary:
	var pop := 0
	for tid in counts:
		if not s.occ.has(tid) and not besieged(tid):
			pop += maxi(0, counts[tid] - off_land(tid))
	var people := ceili(pop / float(num("per_grain")))
	var armies: int = rules.upkeep_costs(p)["Grain"]
	var stock := maxi(0, int(p.stock.get("Grain", 0.0)) + arriving)
	var eaten := mini(people + armies, stock)
	return {"harvest": p.harvest + arriving, "pop": pop, "people": people, "armies": armies, "eaten": eaten,
		"spare": maxi(0, p.harvest + arriving - eaten), "short": people + armies - eaten}


func _counts(p: PlayerState) -> Dictionary:
	var out := {}
	var tids: Array = rules.territories_of(p.pid)
	tids.sort()
	for tid in tids:
		out[tid] = count(tid)
	return out


## Grain at the next Upkeep: {"harvest", "people", "armies", "eaten", "spare", "short"}. "people" is the Grain
## the eaters need.
func food(p: PlayerState) -> Dictionary:
	var out := _meals(p, _counts(p), coming(p, "Grain"))
	out.erase("pop")
	return out


## Who arrives and who leaves at the next Upkeep: {"arrive": [tids], "leave": [tids]}, one entry a person.
func forecast(p: PlayerState) -> Dictionary:
	var counts := _counts(p)
	var extra := {}
	var arrive: Array = []
	var arriving := coming(p, "Grain")
	for x in _finishing(p):
		extra[x["tid"]] = int(extra.get(x["tid"], 0)) + _housing(x["what"])
		if _meals(p, counts, arriving)["spare"] > 0:
			counts[x["tid"]] += 1
			arrive.append(x["tid"])
	var out := _turn_of_year(p, counts, arriving, extra)
	return {"arrive": arrive + out["arrive"], "leave": out["leave"]}


## The one reckoning behind the forecast and the Upkeep: over-full land empties, land short of those it can feed
## by itself recovers (no Grain needed, outside the growth limit), then hunger or growth from spare Grain.
## `counts` is changed as people move; `extra` is room that finishing projects add.
func _turn_of_year(p: PlayerState, counts: Dictionary, arriving: int, extra: Dictionary) -> Dictionary:
	var room := {}
	var leave: Array = []
	var arrive: Array = []
	for tid in counts:
		room[tid] = capacity(tid) + int(extra.get(tid, 0))
		if counts[tid] > room[tid]:
			counts[tid] -= 1
			leave.append(tid)
	var recovered := 0
	for tid in counts:
		if counts[tid] < off_land(tid) and counts[tid] < room[tid] and _can_settle(tid):
			counts[tid] += 1
			arrive.append(tid)
			recovered += 1
	var meals := _meals(p, counts, arriving)
	var rng := _rng([p.pid, "settle"])
	var limit := maxi(1, counts.size() / int(num("growth_per")))
	var hungry: Array = []
	var fed_people := mini(meals["people"], meals["eaten"])
	var proof: bool = rules.won.effect(p.pid, "no_hunger") > 0
	if fed_people < meals["people"]:
		var gone := mini(limit, int(meals["pop"]) - fed_people * int(num("per_grain")))
		for i in gone:
			var tid := "" if proof else _first_to_go(p, counts, room, extra, rng)
			if tid == "":
				break
			counts[tid] -= 1
			hungry.append(tid)
	elif meals["short"] == 0:
		for i in mini(int(meals["spare"]), limit):
			var tid := _next_home(p, i == 0, counts, room, extra, rng)
			if tid == "":
				break
			counts[tid] += 1
			arrive.append(tid)
	leave.append_array(hungry)
	var starved := hungry.size()
	for tid in counts:
		var eaters: int = maxi(0, counts[tid] - off_land(tid))
		if besieged(tid) and not s.occ.has(tid) and not proof and not _keeps_its_people(tid) \
				and eaters > 0 and _local(tid, "Grain") < ceili(eaters / float(num("per_grain"))):
			counts[tid] -= 1
			leave.append(tid)
			starved += 1
	return {"arrive": arrive, "leave": leave, "hungry": hungry, "meals": meals, "short_people": fed_people < meals["people"],
		"recovered": recovered, "starved": starved}


## How much a territory draws settlers: room to grow, a road or rail, a new building.
func _pull(tid: String, counts: Dictionary, room: Dictionary, extra: Dictionary) -> float:
	var w: Dictionary = num("settle")
	var out: float = float(w["gap"]) * maxi(0, room[tid] - counts[tid])
	if s.mhex.hexes_of.get(tid, []).any(func(i): return s.road.has(i) or s.rail.has(i)):
		out += float(w["road"])
	if extra.has(tid) or rules.dev.built(tid).any(func(d): return int(d["from"]) == s.turn + 1):
		out += float(w["new"])
	return out


## Where the next new person goes: the priority region first, then a draw weighted by pull.
func _next_home(p: PlayerState, first: bool, counts: Dictionary, room: Dictionary, extra: Dictionary, rng: RandomNumberGenerator) -> String:
	var open: Array = counts.keys().filter(func(t): return counts[t] < room[t] and _can_settle(t))
	if open.is_empty():
		return ""
	if first and p.priority != "":
		var home: String = rules.tm.resolve(p.priority)
		var there: Array = open.filter(func(t): return s.T[t]["h"] == home)
		if not there.is_empty():
			open = there
	var weights: Array = open.map(func(t): return _pull(t, counts, room, extra))
	var sum := 0.0
	for w in weights:
		sum += w
	var x := rng.randf() * sum
	for i in open.size():
		x -= weights[i]
		if x <= 0.0:
			return open[i]
	return open.back()


func _keeps_its_people(tid: String) -> bool:
	return rules.dev.working(tid).any(func(id): return rules.dev.data(id)["effect"].has("no_hunger"))


## Hunger works backwards through the settling order: the least wanted place first, the priority region last.
func _first_to_go(p: PlayerState, counts: Dictionary, room: Dictionary, extra: Dictionary, rng: RandomNumberGenerator) -> String:
	var home: String = rules.tm.resolve(p.priority) if p.priority != "" else ""
	var best := ""
	var key: Array = []
	for t in counts:
		if counts[t] <= off_land(t) or s.occ.has(t) or besieged(t) or _keeps_its_people(t):
			continue
		var k := [int(s.T[t]["h"] == home), _pull(t, counts, room, extra), rng.randf()]
		if best == "" or k < key:
			best = t
			key = k
	return best


## Upkeep: people eat, then armies; then growth or loss.
func upkeep_food() -> void:
	for p in s.players:
		if s.owned(p.pid).is_empty():
			p.harvest = 0
			continue
		var out := _turn_of_year(p, _counts(p), 0, {})
		var meals: Dictionary = out["meals"]
		rules.pay(p, {"Grain": meals["eaten"]})
		for tid in out["leave"]:
			lose(tid, 1)
		for tid in out["arrive"]:
			add(tid, 1)
		tally("people_off_land_grown", out["recovered"])
		tally("people_grown", out["arrive"].size() - out["recovered"])
		tally("people_starved", out["starved"])
		if out["short_people"]:
			tally("hungry_nations")
		_hunger(p, out)
		_feed_armies(p, meals["eaten"] - mini(meals["people"], meals["eaten"]))
		if meals["short"] == 0 and meals["spare"] > 0:
			rules.event("grain_spare", p.pid, {})
		p.harvest = 0


func _hunger(p: PlayerState, out: Dictionary) -> void:
	if not out["short_people"]:
		p.hunger = 0
		return
	p.hunger += 1
	var hit := {}
	for tid in out["hungry"]:
		hit[tid] = int(hit.get(tid, 0)) + 1
	rules.event("hunger", p.pid, {"tids": hit.keys()})
	if p.hunger < 2 or hit.is_empty():
		return
	var worst: String = hit.keys()[0]
	for tid in hit:
		if hit[tid] > hit[worst]:
			worst = tid
	if not p.all_cards().has("I:Disorder@" + worst):
		if rules.iss != null:
			rules.iss.add(p, "Disorder", worst)


## Armies eat in the order they were raised. A hungry one loses heart faster each round, then men.
func _feed_armies(p: PlayerState, grain: int) -> void:
	var supply: int = grain + maxi(0, rules.law(p, "grain_off"))
	var mine: Array = rules.war.armies_of(p.pid)
	mine.sort_custom(func(a, b): return a["id"] < b["id"])
	var wanted := 0.0
	for a in mine:
		wanted += a["units"].size() * (0.5 if Terrain.has_spec(a, "Quartermaster") else 1.0) / 2.0
		if ceili(wanted) <= supply:
			a["hungry"] = 0
			var heart := 2 if rules.titles != null and rules.titles.has(p.pid, "Militarist") else 1
			a["morale"] = mini(3, int(a.get("morale", 3)) + heart)
			continue
		a["hungry"] = int(a.get("hungry", 0)) + 1
		tally("hungry_armies")
		a["morale"] = maxi(0, int(a.get("morale", 3)) - mini(3, a["hungry"]))
		if a["morale"] == 0:
			tally("deserted", rules.war.lose(a["units"], 1))
			s.emit("desert", {"pid": p.pid, "private": true, "text": "A unit deserts %s's hungry army" % p.civ})
			if a["units"].is_empty():
				s.armies.erase(a)


# ================================================================== running costs (supply.gd)
## Everything of p's with a running cost: {"key", "kind", "tid", "name", "need", "on"}.
func sinks(p: PlayerState) -> Array:
	return Supply.sinks(self, p)


## {good: {"rail", "devs", "units", "need", "short"}} for the next Upkeep.
func running(p: PlayerState) -> Dictionary:
	return Supply.running(self, p)


## running()'s Fuel entry.
func fuel(p: PlayerState) -> Dictionary:
	return running(p)["Fuel"]


## The answer to the "supply" choice: ctx holds the choice's "options".
func choose(p: PlayerState, _kind: String, picks: Array, ctx: Dictionary) -> void:
	Supply.choose(self, p, picks, ctx["options"])


func valid_picks(options: Array, picks) -> bool:
	return Supply.valid_picks(options, picks)


func payable(p: PlayerState, options: Array, picks: Array) -> Array:
	return Supply.payable(self, p, options, picks)


func drop_supply_choices() -> void:
	Supply.drop_choices(s)


## Upkeep: running costs, after the meals.
func upkeep_goods() -> void:
	Supply.upkeep(self)


func _rng(ids: Array, seed_v: int = s.world_seed) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_v, s.turn] + ids)
	return rng
