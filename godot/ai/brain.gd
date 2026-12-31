## The computer's strategy: setting it up, its wars and deals, and the order of its turn. The economy is in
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
			p.memory.merge({"offered": {}, "fought": -99, "opinion": {}, "target": -1}, true)
		if rules.wars_of(p.pid).any(func(x): return x is int):
			p.memory["fought"] = s.turn
		for q in s.players:
			if q.pid == p.pid:
				continue
			var v := float(s.get_rel(p.pid, q.pid) - 5)
			if rules.dip.grievance(p.pid, q.pid):
				v -= 3.0
			if rules.at_war(p.pid, q.pid):
				v -= 4.0
			if rules.dip.non_aggression(q.pid, p.pid) or rules.dip.open_border(q.pid, p.pid):
				v += 3.0
			p.memory["opinion"][q.pid] = v


## How p feels about nation q (below zero: ill).
static func opinion(p: PlayerState, q: int) -> float:
	return float(p.memory.get("opinion", {}).get(q, 0.0))


## Plan a whole turn on the snapshot: whom to fight, deals, cards, builds, then the march.
static func take_turn(rules, p: PlayerState) -> void:
	if rules.s.owned(p.pid).is_empty():
		return
	var armies: Array = rules.war.armies_of(p.pid).map(func(a): return a["id"])
	var fleets: Array = rules.s.fleets.filter(func(f): return f["owner"] == p.pid).map(func(f): return f["id"])
	var c := Cpu.context(rules, p)
	c["target"] = war_target(c)
	p.memory["target"] = c["target"]
	diplomacy(c)
	c["wars"] = rules.wars_of(p.pid)
	c["threat"] = Cpu.threatened(rules, p)
	Cpu.holdings(c)
	Cpu.priority(c)
	var classic: bool = not rules.has_v65_rules()
	if classic:
		Cpu.exchange(c)
	Plan.turn(c)
	if classic:
		Cpu.homestead(c)
	Field.plan(c, armies, fleets)


static func decide(rules, p: PlayerState, kind: String, options: Array, ctx: Dictionary) -> Variant:
	return Cpu.decide(rules, p, kind, options, ctx)


# ================================================================== war
## Strength of the armies a nation is seen to have.
static func power(rules, pid: int) -> float:
	var n := 0.0
	for a in rules.s.armies:
		if a["owner"] == pid:
			n += rules.war.strength(a["units"])
	return n


## Territory steps from any of `from` out to `far`.
static func _steps(s: GameState, from: Array, far: int) -> Dictionary:
	var out := {}
	for t in from:
		out[t] = 0
	var ring: Array = from
	for d in far:
		var next: Array = []
		for t in ring:
			for u in s.T[t]["adj"]:
				if not out.has(u):
					out[u] = d + 1
					next.append(u)
		ring = next
	return out


## Strength of pid's armies, counted less the further they stand from the front.
static func _strength_at(rules, pid: int, dist: Dictionary) -> float:
	var weights: Array = Cpu.ai("war")["near_weights"]
	var n := 0.0
	for a in rules.s.armies:
		if a["owner"] == pid:
			n += rules.war.strength(a["units"]) * float(weights[mini(int(dist.get(a["ter"], 9)), weights.size() - 1)])
	return n


## Are things such that a new war may be begun?
static func _may_open(c: Dictionary) -> bool:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var t: Dictionary = Cpu.ai("war")
	return s.turn >= int(t["round"]) and c["left"] > 2 and not c["wars"].any(func(x): return x is int) \
			and s.turn - int(p.memory.get("fought", -99)) >= int(t["rest"]) and Cpu.units_of(c) >= int(t["units"]) \
			and c["food"]["short"] == 0 and not s.stats.has("countdown_from") and not rules.morale.low(p) \
			and not rules.war.armies_of(p.pid).any(func(a): return Field.faltering(c, a))


## The rival worth attacking, or -1. The war itself begins when an army marches in (field.gd).
static func war_target(c: Dictionary) -> int:
	var rules = c["rules"]
	var p: PlayerState = c["p"]
	if not _may_open(c):
		return -1
	var held: int = p.memory.get("target", -1)
	var best := -1
	var top := 0.0
	for q in c["s"].players:
		if q.pid == p.pid or c["s"].owned(q.pid).is_empty():
			continue
		var v := war_value(c, q.pid)
		# a plan once made is kept unless another is clearly better
		if q.pid == held and v > 0.0:
			v += float(Cpu.ai("war")["steady"])
		if v > top:
			top = v
			best = q.pid
	if best >= 0 and best != held and c["rng"].randf() >= float(Cpu.ai("war")["chance"]):
		return -1
	return best


## What a war on q promises, in rough Gold, less what it costs. 0 or below: leave them alone.
static func war_value(c: Dictionary, q: int) -> float:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var t: Dictionary = Cpu.ai("war")
	if _bound(rules, p.pid, q) or rules.at_war(p.pid, q):
		return 0.0
	var cost: Dictionary = rules.dip.attack_cost(p.pid, q)
	if not cost["breaks"].is_empty():
		return 0.0
	var mine: Array = rules.territories_of(p.pid)
	var from_us := _steps(s, mine, int(t["reach"]))
	var near: Array = rules.territories_of(q).filter(func(x): return from_us.has(x))
	if near.is_empty():
		return 0.0
	var steps := 99
	for x in near:
		steps = mini(steps, int(from_us[x]))
	var front := _steps(s, near.filter(func(x): return int(from_us[x]) == steps), 4)
	var ratio := _strength_at(rules, p.pid, front) / maxf(1.0, _strength_at(rules, q, front))
	var free: bool = rules.dip.free_to_attack(p.pid, q)
	var cause: bool = cost["cause"] != ""
	var need := float(t["ratio_focus"] if p.focus == "war" else t["ratio"])
	if cause or free:
		need -= float(t["ratio_cause"])
	if ratio < need:
		return 0.0
	# without a cause it takes a soldier's nation, or the last race, and a name that can stand it
	if not cause and not free and ((p.focus != "war" and not c["late"]) or p.reputation < int(t["unjust_reputation"])):
		return 0.0
	var prize := 0.0
	for x in near:
		prize = maxf(prize, land_value(c, x))
	var v := prize + float(t["ratio_value"]) * minf(1.0, ratio - need) - float(t["base"])
	if cause:
		v += float(t["cause"])
	if free:
		v += float(t["free"])
	v -= opinion(p, q)
	v += Cpu.rep_value(c, int(cost["reputation"]))
	v -= float(t["morale_region"]) * cost["regions"].size()
	v -= float(t["far"]) * (steps - 1)
	if rules.titles.has(p.pid, "Pacifist"):
		v -= Cpu.point(c)
	v += Cpu.estates_value(c, [["hostile", {"on": q, "what": "battle"}]])
	if s.trade.any(func(r): return r["owner"] == p.pid and rules.owner_of(r["to"]) == q):
		v -= float(t["lost_trade"])
	return v


## What a territory would be worth taken: what it yields, its people, its standing and the Conquest points.
static func land_value(c: Dictionary, tid: String) -> float:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var t: Dictionary = Cpu.ai("war")
	var v: float = Needs.yearly(c, rules.dev.base_out(tid)) + rules.ppl.count(tid) * Needs.person(c)
	if s.TTYPE.get(tid, "") == "Capital":
		v += float(t["capital"])
	if s.wonders.has(tid):
		v += float(rules.q["score"]["wonder"]) * Cpu.point(c)
	# Conquest is scored only if there is time to hold it
	if c["left"] > int(rules.q["score"]["conquest_after"]) + 1:
		v += float(rules.q["score"]["conquest"]) * Cpu.point(c) * float(t["conquest"])
		if int(c["p"].deeds.get("claimed", 0)) == int(Content.table("TITLES")["Conqueror"]["need"]) - 1:
			v += Cpu.point(c)
	return v


static func _bound(rules, a: int, b: int) -> bool:
	return rules.dip.non_aggression(a, b) or not rules.dip.treaty(a, b, "Peace").is_empty()


# ================================================================== deals
## Peace first, then at most a deal or two: goods, a Non-aggression, an open border, a demand.
static func diplomacy(c: Dictionary) -> void:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	c["offers"] = 0
	for q in s.players:
		if q.pid != p.pid and rules.at_war(p.pid, q.pid):
			_sue(c, q.pid)
	barter(c)
	var rivals: Array = s.players.filter(func(q): return q.pid != p.pid and not s.owned(q.pid).is_empty() and not rules.at_war(p.pid, q.pid))
	var start: int = c["rng"].randi_range(0, maxi(0, rivals.size() - 1))
	for i in rivals.size():
		if not _may_offer(c):
			return
		_court_nation(c, rivals[(start + i) % rivals.size()].pid)


static func _may_offer(c: Dictionary) -> bool:
	return c["offers"] < int(Cpu.ai("diplomacy")["offers_a_turn"])


static func _recent(c: Dictionary, q: int) -> bool:
	return c["s"].turn - int(c["p"].memory.get("offered", {}).get(q, -99)) < int(Cpu.ai("diplomacy")["offer_every"])


## Send an offer the rules allow and this nation gains enough from. "" not sent, "refused", or "sent" (accepted, or
## waiting for a person).
static func _offer(c: Dictionary, offer: Dictionary, least: float, heed := true) -> String:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var o := {"from": p.pid, "give": [], "get": [], "threat": ""}
	o.merge(offer.duplicate(true), true)
	if rules.dip.check(o) != "" or rules.dip.cpu_value(p, o) < least:
		return ""
	# the estates and regions have their say
	if heed and rules.dip.reactions(p, o).any(func(x): return x["feel"] < 0):
		return ""
	if not rules.order(p, "offer", {"offer": offer}):
		return ""
	p.memory.get_or_add("offered", {})[offer["to"]] = s.turn
	for i in range(s.offers.size() - 1, -1, -1):
		var sent: Dictionary = s.offers[i]
		if sent["from"] == p.pid and sent["to"] == offer["to"]:
			# a computer's no is seen by nobody: it doesn't count against this turn's offers
			if sent["state"] == "refused":
				return "refused"
			break
	c["offers"] += 1
	return "sent"


## Peace, when losing, tired of it, with the score spent or the people against it, or far enough ahead to name terms.
static func _sue(c: Dictionary, q: int) -> void:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var t: Dictionary = Cpu.ai("diplomacy")
	if not _may_offer(c) or rules.war.armies_of(p.pid).any(func(a): return rules.war.claim_check(p, a) == ""):
		return
	var score: int = rules.dip.war_score(p.pid, q)
	var lead: int = score - rules.dip.war_score(q, p.pid)
	var age: int = s.turn - int(s.wars.get(rules._war_key(p.pid, q), {}).get("from", s.turn))
	var ratio := power(rules, p.pid) / maxf(1.0, power(rules, q))
	var held: Array = s.occ.keys().filter(func(x): return s.occ[x] == p.pid and rules.owner_of(x) == q)
	held.sort()
	var badly: bool = lead <= -int(t["badly_behind"]) or ratio < float(t["badly_outmatched"])
	var losing: bool = badly or lead <= -2 or ratio < float(t["peace_losing"])
	var low: bool = rules.morale.low(p)
	var spent: bool = age >= int(t["peace_spent"]) and score < int(Content.table("CLAIM")["territory"]) and held.is_empty() \
			and not rules.war.armies_of(p.pid).any(func(a): return rules.owner_of(a["ter"]) == q)
	var weary: bool = age >= int(t["peace_weary"]) and lead <= 2
	var broker: bool = age >= 2 and lead <= 1 \
			and int(p.deeds.get("ended_wars", 0)) == int(Content.table("TITLES")["Peace Broker"]["need"]) - 1
	var ahead: bool = not losing and age >= 2 and score >= int(Content.table("DIPLOMACY")["war_score"]["reparations"])
	if not (losing or low or spent or weary or broker or ahead):
		return
	var gold := mini(int(p.gold), int(Content.table("DIPLOMACY")["goods_cap"]))
	var pay: Array = [{"t": "goods", "good": "gold", "n": gold}] if gold > 0 else []
	var tries: Array = []          # [give, get]
	if ahead:
		var claims: Array = []
		var left := score
		held.sort_custom(func(a, b): return land_value(c, a) > land_value(c, b))
		for tid in held:
			var price: int = rules.war.claim_price(tid)
			if price <= left:
				claims.append({"p": "claim", "tid": tid})
				left -= price
		var war: Dictionary = s.wars[rules._war_key(p.pid, q)]
		var extra: Array = []
		for term in [{"p": "honours"}, {"p": "reparations"}]:
			if term["p"] == "honours" and (int(war["battles"]) < int(Content.table("DIPLOMACY")["honours_battles"]) \
					or int(s.stats.get("honours|%d" % q, 0)) > 0):
				continue
			if rules.dip.term_price(term) <= left:
				extra.append(term)
				left -= rules.dip.term_price(term)
		for bundle in [claims + extra, claims, extra]:
			if not bundle.is_empty() and not tries.any(func(x): return x[1][0]["peace"] == bundle):
				tries.append([[], [_end(bundle)]])
	if losing:
		var lost: Array = s.occ.keys().filter(func(x): return s.occ[x] == q and rules.owner_of(x) == p.pid \
				and s.TTYPE.get(x, "") != "Capital")
		lost.sort()
		if badly:
			var theirs: int = rules.dip.war_score(q, p.pid)
			for tid in lost:
				if rules.war.claim_price(tid) <= theirs:
					tries.append([[_end([{"p": "claim", "tid": tid}])] + pay, []])
					break
			tries.append([[_end([{"p": "reparations"}])] + pay, []])
		if not pay.is_empty():
			tries.append([[_end([])] + pay, []])
	if losing or low or spent or weary or broker:
		tries.append([[_end([])], []])
	var least := float(t["peace_accept_badly"] if badly else t["peace_accept"])
	var sent := 0
	for offer in tries:
		match _offer(c, {"to": q, "give": offer[0], "get": offer[1]}, least, false):
			"sent":
				return
			"refused":
				sent += 1
				if sent >= int(t["peace_tries"]):
					return


static func _end(peace: Array) -> Dictionary:
	return {"t": "end_war", "peace": peace}


## A Non-aggression with a strong neighbour when weak or busy, an Open Border with a trade partner, a demand of the
## weak when strong.
static func _court_nation(c: Dictionary, q: int) -> void:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var t: Dictionary = Cpu.ai("diplomacy")
	if q == c.get("target", -1) or _recent(c, q) or rules.dip.can_deal(p.pid, q) != "":
		return
	var mine := power(rules, p.pid)
	var theirs := power(rules, q)
	var busy: bool = c["wars"].any(func(x): return x is int)
	var nap := [{"t": "nap"}]
	if not rules.dip.non_aggression(q, p.pid) and rules.dip.borders(p.pid, q) \
			and (theirs > mine * float(t["nap_stronger"]) or (busy and theirs > 0.0)) and opinion(p, q) > -3.0:
		if _offer(c, {"to": q, "give": nap, "get": nap}, 0.1) != "":
			return
	var trades: bool = s.trade.any(func(r): return r["state"] != "captured" and ((r["owner"] == p.pid and rules.owner_of(r["to"]) == q) \
			or (r["owner"] == q and rules.owner_of(r["to"]) == p.pid)))
	if trades and opinion(p, q) >= 0.0 and theirs <= mine * 1.3 and not rules.dip.open_border(p.pid, q):
		var border := [{"t": "border"}]
		if _offer(c, {"to": q, "give": border, "get": border}, 0.1) != "":
			return
	if theirs * float(t["demand_ratio"]) < mine and rules.dip.borders(p.pid, q) and not rules.dip.non_aggression(p.pid, q):
		var cost: Dictionary = rules.dip.attack_cost(p.pid, q)
		var cause: bool = cost["cause"] != ""
		var free: bool = rules.dip.free_to_attack(p.pid, q)
		# leaning on a friend of one's own people costs their heart
		if (p.focus != "war" and not cause) or (not cause and not free and not cost["regions"].is_empty()):
			return
		var demand := {"to": q, "get": [{"t": "goods", "good": "gold", "n": int(t["demand_gold"])}]}
		if p.focus == "war" and not busy:
			demand["threat"] = "war"
		_offer(c, demand, 0.1)


## Sell what is piling up for what is running short, Grain and Fuel first: one such offer a turn.
static func barter(c: Dictionary) -> void:
	var rules = c["rules"]
	var s: GameState = c["s"]
	var p: PlayerState = c["p"]
	var t: Dictionary = Cpu.ai("diplomacy")
	if not _may_offer(c):
		return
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
	var rivals: Array = s.players.filter(func(q): return q.pid != p.pid and not s.owned(q.pid).is_empty() \
			and not rules.at_war(p.pid, q.pid) and q.pid != c.get("target", -1) and rules.dip.can_deal(p.pid, q.pid) == "")
	var start: int = c["rng"].randi_range(0, maxi(0, rivals.size() - 1))
	for i in mini(rivals.size(), int(t["barter_tries"])):
		var q: int = rivals[(start + i) % rivals.size()].pid
		var offer := {"to": q, "give": [{"t": "goods", "good": give, "n": n}],
			"get": [{"t": "goods", "good": want, "n": int(t["barter_get"])}]}
		if _offer(c, offer, -float(t["barter_loss"]), false) == "sent":
			return
