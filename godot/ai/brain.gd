## The computer's strategy: setting it up, its offers and wars, and the order of its turn. The economy is in
## cpu.gd, armies and fleets in field.gd. It plays by a person's rules and sees only its planning snapshot.
class_name Brain
extends RefCounted

const Field := preload("res://ai/field.gd")
const Needs := preload("res://ai/needs.gd")
const Plan := preload("res://ai/plan.gd")

const AGENDAS := {"war": "Iron Fist", "trade": "Merchant Prince", "explore": "Colonial Ambition", "build": "Builder of Wonders"}


## Difficulty is one name for every seat, or a list by seat. It changes noise and foresight, never resources.
static func init_players(rules, difficulty = "normal") -> void:
	for p in rules.s.players:
		var level: String = difficulty[p.pid % difficulty.size()] if difficulty is Array else difficulty
		p.personality = {"difficulty": level if p.is_cpu else "human", "public": AGENDAS.get(p.focus, "")}
		p.memory = {"offered": {}, "fought": -99, "opinion": {}, "target": -1}


## Start of a round: note how each computer stands with every rival.
static func round_start(rules) -> void:
	var s: GameState = rules.s
	for p in s.players:
		if not p.is_cpu:
			continue
		if not p.memory.has("offered"):
			p.memory.merge({"offered": {}, "fought": -99, "opinion": {}}, true)
		if not rules.wars_of(p.pid).is_empty():
			p.memory["fought"] = s.turn
		p.memory["target"] = _pick_target(rules, p)
		for q in s.players:
			if q.pid == p.pid:
				continue
			var v := float(s.get_rel(p.pid, q.pid) - 5)
			if rules.dip.grievance(p.pid, q.pid):
				v -= 3.0
			if rules.at_war(p.pid, q.pid):
				v -= 4.0
			if rules.allied(p.pid, q.pid):
				v += 3.0
			p.memory["opinion"][q.pid] = v


## The rival a nation means to fight: one in reach with no pact, those it has a cause against first, then the
## smallest. -1 while it has no such plan. Judged only by what is on the open map.
static func _pick_target(rules, p: PlayerState) -> int:
	var s: GameState = rules.s
	var t: Dictionary = Cpu.ai("diplomacy")
	if s.turn < int(t["prepare_round"]):
		return -1
	var best := -1
	var top := -999.0
	for q in s.players:
		if q.pid == p.pid or s.owned(q.pid).is_empty() or _bound(rules, p.pid, q.pid):
			continue
		var cause: bool = rules.dip.grievance(p.pid, q.pid)
		if (not cause and p.focus != "war") or not near(rules, p.pid, q.pid):
			continue
		var v: float = (20.0 if cause else 0.0) - rules.territories_of(q.pid).size()
		if v > top:
			top = v
			best = q.pid
	return best


static func _bound(rules, a: int, b: int) -> bool:
	return ["Defensive Alliance", "Non-Aggression Pact", "Trade Pact", "Peace"].any(func(k): return not rules.dip.treaty(a, b, k).is_empty())


## Is any of b's land within a few territories of a's?
static func near(rules, a: int, b: int) -> bool:
	var seen := {}
	var front: Array = rules.territories_of(a)
	for step in int(Cpu.ai("diplomacy")["reach"]):
		var next: Array = []
		for tid in front:
			for u in rules.s.T[tid]["adj"]:
				if not seen.has(u):
					seen[u] = true
					next.append(u)
					if rules.owner_of(u) == b:
						return true
		front = next
	return false


## How p feels about nation q (below zero: ill).
static func opinion(p: PlayerState, q: int) -> float:
	return float(p.memory.get("opinion", {}).get(q, 0.0))


## Plan a whole turn on the snapshot: offers and wars, cards, builds, then the march.
static func take_turn(rules, p: PlayerState) -> void:
	if rules.s.owned(p.pid).is_empty():
		return
	var armies: Array = rules.war.armies_of(p.pid).map(func(a): return a["id"])
	var fleets: Array = rules.s.fleets.filter(func(f): return f["owner"] == p.pid).map(func(f): return f["id"])
	var c := Cpu.context(rules, p)
	diplomacy(c)
	c["wars"] = rules.wars_of(p.pid)
	c["threat"] = Cpu.threatened(rules, p)
	barter(c)
	Cpu.holdings(c)
	Cpu.priority(c)
	Plan.turn(c)
	Field.plan(c, armies, fleets)


static func decide(rules, p: PlayerState, kind: String, options: Array, ctx: Dictionary) -> Variant:
	return Cpu.decide(rules, p, kind, options, ctx)


# ================================================================== offers and war
## Strength of the armies a nation is seen to have.
static func power(rules, pid: int) -> float:
	var n := 0.0
	for a in rules.s.armies:
		if a["owner"] == pid:
			n += rules.war.strength(a["units"])
	return n


static func diplomacy(c: Dictionary) -> void:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var rivals: Array = s.players.filter(func(q): return q.pid != p.pid and not s.owned(q.pid).is_empty())
	var sent := 0
	var start: int = c["rng"].randi_range(0, maxi(0, rivals.size() - 1))
	for i in rivals.size():
		var q: int = rivals[(start + i) % rivals.size()].pid
		if rules.at_war(p.pid, q):
			_sue(c, q)
		elif sent < int(Cpu.ai("diplomacy")["offers_a_turn"]) and _court_nation(c, q):
			sent += 1
	_declare(c)


static func _recent(c: Dictionary, q: int) -> bool:
	return c["s"].turn - int(c["p"].memory.get("offered", {}).get(q, -99)) < int(Cpu.ai("diplomacy")["offer_every"])


## Send an offer the rules allow and this nation gains enough from.
static func _offer(c: Dictionary, offer: Dictionary, least: float) -> bool:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	var o := offer.duplicate(true)
	o["from"] = p.pid
	for key in ["give", "get", "treaty", "surety"]:
		if not o.has(key):
			o[key] = {}
	if rules.dip.check(o) != "" or rules.dip.cpu_value(p, o) < least:
		return false
	if not rules.order(p, "offer", {"offer": offer}):
		return false
	if not p.memory.has("offered"):
		p.memory["offered"] = {}
	p.memory["offered"][offer["to"]] = c["s"].turn
	return true


## Peace, when losing, tired of it, or far enough ahead to name terms.
static func _sue(c: Dictionary, q: int) -> void:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var t: Dictionary = Cpu.ai("diplomacy")
	var lead: int = rules.dip.war_score(p.pid, q) - rules.dip.war_score(q, p.pid)
	var age: int = s.turn - int(s.wars.get(rules._war_key(p.pid, q), {}).get("from", s.turn))
	var losing: bool = lead <= -3 or power(rules, p.pid) < power(rules, q) * float(t["peace_losing"])
	var terms: Dictionary = Content.table("DIPLOMACY")["war_score"]
	if lead >= int(terms["reparations"]) and age >= 2:
		var won: Array = s.occ.keys().filter(func(x): return s.occ[x] == p.pid and rules.ter.holder(x) is int and rules.ter.holder(x) == q)
		won.sort()
		var cede: Array = won.slice(0, rules.dip.war_score(p.pid, q) / int(terms["cede"]))
		while not cede.is_empty():
			if _offer(c, {"to": q, "get": {"cede": cede}, "treaty": {"kind": "Peace"}}, 0.0):
				return
			cede.pop_back()
		if _offer(c, {"to": q, "get": {"reparations": 1}, "treaty": {"kind": "Peace"}}, 0.0):
			return
	if lead <= -int(t["badly_behind"]) or power(rules, p.pid) < power(rules, q) * float(t["badly_outmatched"]):
		if _buy_peace(c, q):
			return
	if losing or (age >= int(t["peace_weary"]) and lead <= 1):
		var gold := mini(int(p.gold), 4) if losing else 0
		var offer := {"to": q, "treaty": {"kind": "Peace"}}
		if gold > 0:
			offer["give"] = {"gold": gold}
		_offer(c, offer, float(t["peace_accept"]))


## Losing badly: all the Gold to spare, and with it occupied land, or else reparations.
static func _buy_peace(c: Dictionary, q: int) -> bool:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var t: Dictionary = Cpu.ai("diplomacy")
	var terms: Dictionary = Content.table("DIPLOMACY")["war_score"]
	var lost: Array = s.occ.keys().filter(func(x): return s.occ[x] == q and rules.ter.holder(x) is int \
			and rules.ter.holder(x) == p.pid and s.TTYPE.get(x, "") != "Capital")
	lost.sort()
	var cede: Array = lost.slice(0, rules.dip.war_score(q, p.pid) / int(terms["cede"]))
	var give := {}
	var gold := mini(int(p.gold), int(t["peace_gold_max"]))
	if gold > 0:
		give["gold"] = gold
	var least := float(t["peace_accept_badly"])
	while not cede.is_empty():
		if _offer(c, {"to": q, "give": give.merged({"cede": cede.duplicate()}), "treaty": {"kind": "Peace"}}, least):
			return true
		cede.pop_back()
	if _offer(c, {"to": q, "give": give.merged({"reparations": 1}), "treaty": {"kind": "Peace"}}, least):
		return true
	return not give.is_empty() and _offer(c, {"to": q, "give": give, "treaty": {"kind": "Peace"}}, least)


## A Trade Pact early, an Alliance when pressed, a pact of non-aggression with a stronger neighbour.
static func _court_nation(c: Dictionary, q: int) -> bool:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var t: Dictionary = Cpu.ai("diplomacy")
	if p.focus == "war" or s.players[q].focus == "war" or _recent(c, q) or rules.dip.grievance(p.pid, q) or rules.dip.grievance(q, p.pid):
		return false
	var kinds: Array = []
	if not c["wars"].is_empty():
		kinds.append("Defensive Alliance")
	if power(rules, q) > power(rules, p.pid) * 1.3 and Cpu.borders(rules, p, q):
		kinds.append("Non-Aggression Pact")
	if s.turn <= int(t["pact_until"]):
		kinds.append("Trade Pact")
	for kind in kinds:
		if _offer(c, {"to": q, "treaty": {"kind": kind}}, 0.1):
			return true
	return false


## War on a neighbour it should beat, one at a time: for a cause, or without one by a soldier's nation that can
## afford the Renown.
static func _declare(c: Dictionary) -> void:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var t: Dictionary = Cpu.ai("diplomacy")
	if s.turn < int(t["war_round"]) or c["left"] <= 2 or not c["wars"].is_empty() \
			or s.turn - int(p.memory.get("fought", -99)) < int(t["war_rest"]) or Cpu.units_of(c) < int(t["war_units"]) \
			or c["food"]["short"] > 0 or rules.war.armies_of(p.pid).any(func(a): return Field.faltering(c, a)):
		return
	var mine := power(rules, p.pid)
	var need := float(t["war_ratio_focus"] if p.focus == "war" else t["war_ratio"])
	var unjust: bool = p.focus == "war" and s.turn >= int(t["unjust_round"]) and p.renown >= int(t["unjust_renown"])
	var best := -1
	var top := need
	for q in s.players:
		if q.pid == p.pid or s.owned(q.pid).is_empty() or _bound(rules, p.pid, q.pid):
			continue
		var cause: bool = rules.dip.grievance(p.pid, q.pid)
		if (not cause and not unjust) or not near(rules, p.pid, q.pid):
			continue
		var ratio := mine / maxf(1.0, power(rules, q.pid))
		if ratio + (0.3 if cause else 0.0) >= top:
			top = ratio + (0.3 if cause else 0.0)
			best = q.pid
	if best >= 0 and c["rng"].randf() < float(t["war_chance"]):
		rules.order(p, "declare", {"on": best})


## Sell what is piling up for what is running short, Grain and Fuel first: one such offer a turn.
static func barter(c: Dictionary) -> void:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var t: Dictionary = Cpu.ai("diplomacy")
	var have := {"gold": p.gold}
	for k in ["Grain", "Fuel", "Materiel", "Luxuries"]:
		have[k] = p.stock.get(k, 0.0)
	var owes := func(k): return k in ["Grain", "Fuel"] or Needs.running(c, k) > 0
	var short: Array = ["Grain", "Fuel", "Luxuries", "Materiel", "gold"].filter(func(k):
		if owes.call(k):
			return have[k] + Needs.coming(c, k) < Needs.due(c, k)
		return have[k] < float(t["short"][k]))
	var spare: Array = ["Fuel", "Materiel", "gold", "Luxuries", "Grain"].filter(func(k):
		var owed: int = Needs.due(c, k) if owes.call(k) else 0
		return have[k] - owed > float(t["surplus"][k]))
	if short.is_empty() or spare.is_empty():
		return
	var want: String = short[0]
	var give: String = spare[0]
	var n := mini(int(t["barter_give"]), int(have[give]))
	var rivals: Array = s.players.filter(func(q): return q.pid != p.pid and not s.owned(q.pid).is_empty() and not rules.at_war(p.pid, q.pid))
	var start: int = c["rng"].randi_range(0, maxi(0, rivals.size() - 1))
	for i in mini(rivals.size(), int(t["barter_tries"])):
		var q: int = rivals[(start + i) % rivals.size()].pid
		var offer := {"to": q, "give": {give: n}, "get": {want: int(t["barter_get"])}}
		var before: float = have[want]
		rules.order(p, "offer", {"offer": offer})
		# a person answers later: one offer to them is enough
		if not s.players[q].is_cpu or (p.gold if want == "gold" else float(p.stock.get(want, 0.0))) > before:
			return
