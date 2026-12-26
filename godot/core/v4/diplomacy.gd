## Deals, treaties, Hostility, war score, causes, reputation and peace (rulebook v4: Diplomacy).
extends RefCounted

const Names := preload("res://ui/names.gd")
const Foresight := preload("res://core/v4/foresight.gd")

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


func _t() -> Dictionary:
	return Content.table("DIPLOMACY")


# ------------------------------------------------------------------ reputation, causes and grievances
## Every reputation change goes through here, so it is logged with its reason.
func reputation(p: PlayerState, n: int, why: String) -> void:
	if n == 0:
		return
	rules.gain(p, "reputation", n)
	s.emit("reputation", {"pid": p.pid, "text": "%s %s %d reputation: %s" % [p.civ, "gains" if n > 0 else "loses", absi(n), why]})


## Low reputation: anyone may act against this nation at no cost.
func hated(pid: int) -> bool:
	return s.players[pid].reputation <= int(_t()["hated"])


func free_to_attack(_pid: int, other: Variant) -> bool:
	return other is int and hated(other)


## It fades after `grievance_rounds`; a new wrong starts the count again.
## `from_round`: the first round the grievance counts (this one unless said).
func add_grievance(holder: int, against: int, why: String, from_round := -1) -> void:
	var key := "%d|%d" % [holder, against]
	var at: int = s.turn if from_round < 0 else from_round
	var old: Dictionary = s.grievances.get(key, {})
	if grievance(holder, against):
		at = mini(at, int(old["round"]))
	s.grievances[key] = {"why": why, "round": at, "until": s.turn + int(_t()["grievance_rounds"])}


func grievance(holder: int, against: int) -> bool:
	var g: Dictionary = s.grievances.get("%d|%d" % [holder, against], {})
	return not g.is_empty() and int(g["round"]) <= s.turn and grievance_left(holder, against) > 0


## Rounds it still counts, this one included.
func grievance_left(holder: int, against: int) -> int:
	var g: Dictionary = s.grievances.get("%d|%d" % [holder, against], {})
	return 0 if g.is_empty() else maxi(0, int(g.get("until", s.rounds)) - s.turn + 1)


## Why pid may act against `other` without shame: a Grievance or a border dispute. "" = no cause.
func cause(pid: int, other: Variant) -> String:
	if not other is int:
		return ""
	if grievance(pid, other):
		return s.grievances["%d|%d" % [pid, other]]["why"]
	if rules.settle != null:
		for d in rules.settle.disputes():
			if d["holders"].has(pid) and d["holders"].has(other):
				return "a border dispute"
	return ""


# ------------------------------------------------------------------ Hostility
func _war_key(pid: int, other: Variant) -> String:
	if other is String:
		return "%d|%s" % [pid, other]
	return "%d|%d" % [mini(pid, other), maxi(pid, other)]


func _between(a: int, b: int) -> Array:
	return s.treaties.filter(func(t): return (t["a"] == a and t["b"] == b) or (t["a"] == b and t["b"] == a))


## The Non-aggression treaties that bind pid towards other.
func _binding(pid: int, other: int) -> Array:
	return _between(pid, other).filter(func(t): return t["kind"] == "Non-aggression" and t["data"]["giver"].has(pid))


## The reputation lost for breaking a treaty with `victim`.
func _break_cost(victim: int) -> int:
	if hated(victim) or (rules.titles != null and rules.titles.has(victim, "Oathbreaker")):
		return 0
	return int(_t()["reputation"]["break"])


## What beginning a hostile act would cost pid, read-only: {"cause", "reputation": the change (0 or below),
## "regions": names of pid's regions that would lose morale, "breaks": treaties}.
func attack_cost(pid: int, other: Variant) -> Dictionary:
	var out := {"cause": cause(pid, other), "reputation": 0, "regions": [], "breaks": []}
	if not other is int or other == pid or s.wars.has(_war_key(pid, other)):
		return out
	out["breaks"] = _binding(pid, other).duplicate(true)
	if not out["breaks"].is_empty():
		out["reputation"] += _break_cost(other)
	if free_to_attack(pid, other):
		return out
	if out["cause"] == "":
		out["reputation"] += int(_t()["reputation"]["no_cause"])
	for r in s.owned(pid):
		if r.get("ties", []).any(func(t): return t["kind"] in ["trade", "kin"] and int(t["with"]) == other):
			out["regions"].append(r["name"])
	return out


## THE one door into war. what: battle, occupy, raze, raid, burn, cut_route. The price is paid once, by whoever
## makes the pair Hostile.
func hostile_act(pid: int, other: Variant, what: String, _tid := "") -> void:
	if pid < 0 or (other is int and (other == pid or other < 0)):
		return
	var p: PlayerState = s.players[pid]
	var key := _war_key(pid, other)
	var began: bool = not s.wars.has(key)
	if other is int and what in ["burn", "raze"]:
		reputation(p, int(_t()["reputation"][what]), "burning the land" if what == "burn" else "razing")
	if not began:
		s.wars[key]["last"] = s.turn
		if what in ["burn", "raze"]:
			rules.event("hostile", pid, {"on": other, "what": what})
	if other is String and rules.king != null:
		rules.king.attacked(p, other)
	if not began:
		return
	var war := {"a": pid, "b": other, "from": s.turn, "last": s.turn, "att": pid, "battles": 0,
		"score": {str(pid): 0}, "why": {str(pid): []}}
	war["score"][str(other)] = 0
	war["why"][str(other)] = []
	if other is String:
		s.wars[key] = war
		rules.event("hostile", pid, {"on": other, "what": what})
		s.emit("war", {"pid": pid, "text": "%s turns on %s" % [p.civ, Names.kingdom(other)]})
		return
	war["a"] = mini(pid, other)
	war["b"] = maxi(pid, other)
	# the price, worked out before anything changes
	var free := free_to_attack(pid, other)
	var why := cause(pid, other)
	var traded := _routes_between(pid, other) > 0
	var binding := _binding(pid, other)
	var cost := _break_cost(other)
	s.wars[key] = war
	for t in binding:
		break_treaty(p, t["id"], cost)
		cost = 0
	for t in _between(pid, other):
		if t["kind"] in ["Non-aggression", "Open Border", "Peace"]:
			s.treaties.erase(t)
	if not free:
		if why == "":
			reputation(p, int(_t()["reputation"]["no_cause"]), "a hostile act without a cause")
		if rules.morale != null:
			rules.morale.tied_act(pid, other, false)
	add_grievance(other, pid, "attacked them")
	rules.trade.war_broke(pid, other)
	rules.event("hostile", pid, {"on": other, "what": what})
	if traded:
		rules.event("war_with_partner", pid, {"on": other})
		rules.event("war_with_partner", other, {"on": pid})
	s.emit("war", {"pid": pid, "text": "%s and %s are now Hostile" % [p.civ, s.players[other].civ]})


## p's word is broken: the treaty goes, `cost` reputation with it, and the victim is owed. Part of hostile_act.
func break_treaty(p: PlayerState, id: int, cost: int) -> void:
	var t := treaty_by_id(id)
	var victim: int = t["b"] if t["a"] == p.pid else t["a"]
	s.treaties.erase(t)
	s.emit("treaty", {"pid": p.pid, "text": "%s breaks its %s with %s" % [p.civ, t["kind"], s.players[victim].civ]})
	reputation(p, cost, "breaking its word")
	add_grievance(victim, p.pid, "broke their word")
	add_score(victim, p.pid, int(_t()["break_score"]), "they broke a treaty")
	rules.event("word_broken", p.pid, {"against": victim})


# ------------------------------------------------------------------ war score
func war_score(pid: int, other: int) -> int:
	return int(s.wars.get(_war_key(pid, other), {}).get("score", {}).get(str(pid), 0))


## pid's war score against `other`, with its reason. Old kingdoms keep none.
func add_score(pid: int, other: Variant, n: int, why: String) -> void:
	if not other is int or n == 0:
		return
	var w: Dictionary = s.wars.get(_war_key(pid, other), {})
	if w.is_empty():
		return
	var score: int = int(w["score"].get(str(pid), 0))
	var now: int = maxi(0, score + n)
	w["score"][str(pid)] = now
	var notes: Array = w["why"].get(str(pid), [])
	for note in notes:
		if note[0] == why:
			note[1] += now - score
			return
	notes.append([why, now - score])
	w["why"][str(pid)] = notes


func spend_score(pid: int, other: int, n: int, why: String) -> void:
	add_score(pid, other, -n, why)


# ------------------------------------------------------------------ treaties
## The treaty of this kind between two nations, or {}.
func treaty(a: int, b: int, kind: String) -> Dictionary:
	for t in _between(a, b):
		if t["kind"] == kind:
			return t
	return {}


func treaty_by_id(id: int) -> Dictionary:
	for t in s.treaties:
		if t["id"] == id:
			return t
	return {}


func _granted(kind: String, giver: int, other: int) -> bool:
	return _between(giver, other).any(func(t): return t["kind"] == kind and t["data"]["giver"].has(giver))


## Has `giver` sworn to commit no hostile act against `other`?
func non_aggression(giver: int, other: int) -> bool:
	return _granted("Non-aggression", giver, other)


## Is host's land open to guest?
func open_border(host: int, guest: int) -> bool:
	return _granted("Open Border", host, guest)


## Does pid see what `other` sees?
func sees(pid: int, other: int) -> bool:
	return open_border(other, pid)


## Has `occupier` promised not to raze the lands of `owner`?
func spares(occupier: int, owner: int) -> bool:
	return _granted("Spare", occupier, owner)


## Must pid's armies stay out of this region (it withdrew by deal)?
func barred(pid: int, region: String) -> bool:
	return s.treaties.any(func(t): return t["kind"] == "Withdraw" and t["data"]["giver"] == pid and t["data"]["region"] == region)


func _record(kind: String, a: int, b: int, until: int, data := {}) -> Dictionary:
	var t := {"id": s.next_id, "kind": kind, "a": a, "b": b, "from": s.turn, "until": until, "data": data}
	s.next_id += 1
	s.treaties.append(t)
	return t


# ------------------------------------------------------------------ land changing hands
## how: "claim" (taken by war score; scores Conquest once held) or "gift". giver and taker: a pid or a PlayerState.
func transfer(giver: Variant, taker: Variant, tid: String, how: String) -> void:
	var from: PlayerState = s.players[giver] if giver is int else giver
	var to: PlayerState = s.players[taker] if taker is int else taker
	rules.tm.take_territory(to, tid, how)
	s.occ.erase(tid)
	s.occ_since.erase(tid)
	s.T[tid].erase("claimed")
	if how == "claim":
		s.T[tid]["claimed"] = {"by": to.pid, "round": s.turn}
		for i in 2 if rules.titles != null and rules.titles.has(to.pid, "Tyrant") else 1:
			rules.iss.add(to, "Disorder", tid)
	rules.event("territory_lost", from.pid, {"tid": tid, "how": how})
	rules.event("territory_gained", to.pid, {"tid": tid, "how": how})
	if how == "claim":
		rules.event("claimed", to.pid, {"tid": tid})
	s.emit("cede", {"pid": from.pid, "text": "%s loses %s to %s" % [from.civ, Names.territory(s, tid), to.civ]})


# ------------------------------------------------------------------ who may deal
func _territories_touch(a: int, b: int) -> bool:
	for tid in rules.territories_of(a):
		for u in s.T[tid]["adj"]:
			if rules.owner_of(u) == b:
				return true
	return false


func _seas_of(pid: int) -> Dictionary:
	var out := {}
	for r in s.owned(pid):
		for sea in r["seas"]:
			out[sea] = true
	return out


## A shared land or sea border.
func borders(a: int, b: int) -> bool:
	if _territories_touch(a, b):
		return true
	var mine := _seas_of(a)
	return _seas_of(b).keys().any(func(x): return mine.has(x))


func _routes_between(a: int, b: int) -> int:
	var n := 0
	for r in s.trade:
		if r["state"] == "captured":
			continue
		var to: Variant = rules.ter.holder(r["to"])
		if to is int and ((r["owner"] == a and to == b) or (r["owner"] == b and to == a)):
			n += 1
	return n


## "" when the two may sign a deal. A Hostile pair may always sign End War.
func can_deal(a: int, b: int) -> String:
	if a == b or a < 0 or b < 0 or a >= s.players.size() or b >= s.players.size():
		return "Choose another nation"
	if rules.at_war(a, b) or borders(a, b) or _routes_between(a, b) > 0:
		return ""
	return "You share no border or trade route"


## Is one of `of`'s armies in or next to `signer`'s land?
func army_at_border(of: int, signer: int) -> bool:
	for a in s.armies:
		if a["owner"] != of or a["units"].is_empty() or not s.T.has(a.get("ter", "")):
			continue
		var tid: String = a["ter"]
		if rules.owner_of(tid) == signer or s.T[tid]["adj"].keys().any(func(u): return rules.owner_of(u) == signer):
			return true
	return false


# ------------------------------------------------------------------ offers
## An offer: {"id", "from", "to", "give": [terms], "get": [terms], "threat": "" or "war", "state", "round", "why"}.
func offer_by_id(id: int) -> Dictionary:
	for o in s.offers:
		if o["id"] == id:
			return o
	return {}


## The offer waiting between two nations, or {}.
func open_offer(a: int, b: int) -> Dictionary:
	for o in s.offers:
		if o["state"] == "open" and ((o["from"] == a and o["to"] == b) or (o["from"] == b and o["to"] == a)):
			return o
	return {}


static func _term(terms: Array, t: String) -> Dictionary:
	for x in terms:
		if x is Dictionary and x.get("t", "") == t:
			return x
	return {}


## Gold and goods in these terms, each good once: the amounts paid at once, or (`held`) each round.
func goods(terms: Array, held := false) -> Dictionary:
	var out := {}
	for x in terms:
		if x.get("t", "") == "goods" and (int(x.get("rounds", 0)) > 0) == held:
			out[x["good"]] = int(out.get(x["good"], 0)) + int(x.get("n", 0))
	return out


## Units of Gold and goods `taker` gets from `giver` this round: paid already, or held and due at Upkeep.
func received(taker: int, giver: int) -> int:
	var n: int = int(s.stats.get("dealt|%d|%d|%d" % [giver, taker, s.turn], 0))
	for pay in s.payments:
		if pay["from"] == giver and pay["to"] == taker:
			for k in pay["what"]:
				n += int(pay["what"][k])
	return n


## The rounds a treaty term runs.
func rounds_of(term: Dictionary) -> int:
	var d: Dictionary = _t()["treaties"][term["t"]]
	var n := int(term.get("rounds", 0))
	return int(d["rounds"]) if n <= 0 else clampi(n, 1, int(d["max"]))


## The war score one peace term costs.
func term_price(term: Dictionary) -> int:
	if term.get("p", "") == "claim":
		return rules.war.claim_price(term["tid"])
	return int(_t()["war_score"].get(term.get("p", ""), 0))


## The war score a side needs for these peace terms.
func price(peace: Array) -> int:
	var n := 0
	for term in peace:
		n += term_price(term)
	return n


## "" when the offer can be made and carried out, else a plain reason.
## Until it is `accepted`, the other side's empty purse is not given away: stores are secret.
func check(o: Dictionary, accepted := false) -> String:
	var a: int = o.get("from", -1)
	var b: int = o.get("to", -1)
	if a == b or a < 0 or b < 0 or a >= s.players.size() or b >= s.players.size():
		return "Choose another nation"
	var give: Array = o.get("give", [])
	var get_: Array = o.get("get", [])
	if give.is_empty() and get_.is_empty():
		return "The offer is empty"
	if give.size() > int(_t()["terms_max"]) or get_.size() > int(_t()["terms_max"]):
		return "At most %d terms a side" % int(_t()["terms_max"])
	if not o.get("threat", "") in ["", "war"] or (o.get("threat", "") == "war" and get_.is_empty()):
		return "A threat goes with a demand"
	if not accepted and not open_offer(a, b).is_empty():
		return "An offer is already waiting between you"
	var all: Array = give + get_
	if all.any(func(x): return not x is Dictionary or not _t()["terms"].has(x.get("t", ""))):
		return "Unknown term"
	var ends: bool = not _term(all, "end_war").is_empty()
	var hostile: bool = rules.at_war(a, b)
	var why := can_deal(a, b)
	if why != "":
		return why
	if hostile and not ends and not (borders(a, b) or _routes_between(a, b) > 0):
		return "You share no border or trade route"
	if ends and not hostile:
		return "You are not Hostile"
	if hostile and not ends and not _term(all, "nap").is_empty():
		return "You are Hostile: end the war in the same deal"
	if s.stats.has("countdown_from") and all.any(func(x): return not x["t"] in ["nap", "end_war"]):
		return "In the countdown only End War and Non-aggression can be signed"
	for side in [[give, a, b], [get_, b, a]]:
		why = _check_side(side[0], s.players[side[1]], s.players[side[2]], accepted or side[1] == a)
		if why != "":
			return why
	return ""


func _check_side(terms: Array, giver: PlayerState, taker: PlayerState, purse: bool) -> String:
	var seen := {}
	var now := {}
	var coming := 0
	for x in terms:
		var t: String = x["t"]
		if t != "goods" and t != "land":
			if seen.has(t):
				return "The same term twice"
			seen[t] = true
		match t:
			"goods":
				if not _t()["goods"].has(x.get("good", "")) or int(x.get("n", 0)) <= 0 \
						or int(x.get("rounds", 0)) < 0 or int(x.get("rounds", 0)) > int(_t()["held_max"]):
					return "Name a good and an amount"
				coming += int(x["n"])
				if int(x.get("rounds", 0)) == 0:
					now[x["good"]] = int(now.get(x["good"], 0)) + int(x["n"])
			"nap", "border":
				var r := int(x.get("rounds", 0))
				if r < 0 or r > int(_t()["treaties"][t]["max"]):
					return "A treaty runs 1 to %d rounds" % int(_t()["treaties"][t]["max"])
			"end_war":
				var why := _check_peace(x.get("peace", []), giver, taker)
				if why != "":
					return why
				if x.get("peace", []).any(func(y): return y["p"] == "reparations"):
					coming += _reparation()
			"land":
				var tid: String = x.get("tid", "")
				if not s.T.has(tid) or rules.owner_of(tid) != giver.pid:
					return "%s doesn't own that land" % giver.civ
				if s.TTYPE.get(tid, "") == "Capital":
					return "A capital can't be given away"
				if s.wonders.has(tid) and s.wonders[tid]["found"]:
					return "A wonder changes hands only through war"
			"forgive":
				if not grievance(giver.pid, taker.pid):
					return "%s holds no Grievance to forgive" % giver.civ
			"withdraw":
				if not s.regions.has(x.get("region", "")):
					return "Name a region"
			"merchant":
				if _captive(int(x.get("id", -1)), giver.pid, taker.pid).is_empty():
					return "%s holds no such merchant" % giver.civ
	if coming > 0 and received(taker.pid, giver.pid) + coming > int(_t()["goods_cap"]):
		return "At most %d Gold and goods a round from one nation" % int(_t()["goods_cap"])
	if purse and not now.is_empty() and not rules.can_pay(giver, now):
		return "%s can't pay that" % giver.civ
	return ""


func _reparation() -> int:
	var rep: Dictionary = _t()["reparations"]
	return int(rep["gold"]) / int(rep["rounds"])


## The peace terms `giver` grants `taker`, paid by the taker's war score.
func _check_peace(peace: Array, giver: PlayerState, taker: PlayerState) -> String:
	var claims := 0
	for x in peace:
		if not x is Dictionary or not _t()["war_score"].has(x.get("p", "")) and x.get("p", "") != "claim":
			return "Unknown term of peace"
		match x["p"]:
			"claim":
				var tid: String = x.get("tid", "")
				if not s.T.has(tid) or rules.owner_of(tid) != giver.pid:
					return "%s doesn't own that land" % giver.civ
				if s.occ.get(tid, -1) != taker.pid:
					return "Only occupied land can be claimed"
				claims += 1
			"reparations":
				if x.has("good") and not _t()["goods"].has(x["good"]):
					return "Name a good"
			"honours":
				if int(s.wars[_war_key(giver.pid, taker.pid)]["battles"]) < int(_t()["honours_battles"]):
					return "Honours need two battles in this war"
				if int(s.stats.get("honours|%d" % giver.pid, 0)) > 0:
					return "%s has granted Honours once already" % giver.civ
			"settle":
				if not disputed(x.get("tid", ""), giver.pid, taker.pid):
					return "There is no border dispute there"
			"embargo":
				var third: int = int(x.get("against", -1))
				if third < 0 or third >= s.players.size() or third == giver.pid or third == taker.pid:
					return "Name a third nation to embargo"
	if claims > 0 and rules.territories_of(giver.pid).size() - claims < int(_t()["bastion_floor"]):
		return "A nation can't be left with fewer than %d territories" % int(_t()["bastion_floor"])
	var n := price(peace)
	var score := war_score(taker.pid, giver.pid)
	if n > 0 and (score < n or score < war_score(giver.pid, taker.pid)):
		return "War score %d is not enough (needs %d and the upper hand)" % [score, n]
	return ""


## Unowned land where both nations hold mini-hexes.
func disputed(tid: String, a: int, b: int) -> bool:
	if not s.T.has(tid) or rules.ter.holder(tid) != null:
		return false
	var seen := {}
	for i in s.mhex.hexes_of.get(tid, []):
		seen[s.hown.get(i, -1)] = true
	return seen.has(a) and seen.has(b)


func _captive(id: int, captor: int, owner: int) -> Dictionary:
	for r in s.trade:
		if r["id"] == id and r["state"] == "captured" and r["owner"] == owner and r.get("captor", -1) == captor:
			return r
	return {}


## Send an offer. Returns its id, or 0 if it can't be made (see check). A computer answers at once.
func propose(p: PlayerState, offer: Dictionary) -> int:
	var o := offer.duplicate(true)
	o["from"] = p.pid
	if check(o) != "":
		return 0
	o.merge({"give": [], "get": [], "threat": "", "why": ""})
	o["id"] = s.next_id
	o["state"] = "open"
	o["round"] = s.turn
	s.next_id += 1
	s.offers.append(o)
	# a demand without a cause: the asker's own regions dislike it
	var asks: bool = o["get"].any(func(x): return x["t"] != "end_war" or not x.get("peace", []).is_empty())
	if o["give"].is_empty() and asks and cause(p.pid, o["to"]) == "" and not free_to_attack(p.pid, o["to"]) \
			and rules.morale != null:
		rules.morale.tied_act(p.pid, o["to"], false)
	if s.players[o["to"]].is_cpu:
		answer(s.players[o["to"]], o["id"], cpu_value(s.players[o["to"]], o) > 0.0)
	return o["id"]


## Yes or no. An accepted deal binds at once.
func answer(p: PlayerState, id: int, yes: bool) -> bool:
	var o := offer_by_id(id)
	if o.is_empty() or o["to"] != p.pid or o["state"] != "open":
		return false
	if not yes:
		o["state"] = "refused"
		if p.is_cpu:
			o["why"] = refusal_reason(p, o)
		if o["threat"] == "war":
			add_grievance(o["from"], o["to"], "refused their demand")
		return true
	var why := check(o, true)
	if why != "":
		o["state"] = "refused"
		o["why"] = why
		return false
	o["state"] = "accepted"
	_execute(o)
	return true


func _execute(o: Dictionary) -> void:
	var a: PlayerState = s.players[o["from"]]
	var b: PlayerState = s.players[o["to"]]
	var sides := [[o["give"], a, b], [o["get"], b, a]]
	_hated_deal(a, b)
	_hated_deal(b, a)
	for side in sides:
		_give(side[0], side[1], side[2])
	if not _term(o["give"] + o["get"], "end_war").is_empty():
		for side in sides:
			_grant(_term(side[0], "end_war").get("peace", []), side[1], side[2])
		make_peace(a.pid, b.pid)
	# treaties bind after the peace; mutual ones are one treaty
	for kind in ["nap", "border"]:
		var givers: Array = []
		var rounds := 0
		for side in sides:
			var term := _term(side[0], kind)
			if not term.is_empty():
				givers.append(side[1].pid)
				rounds = maxi(rounds, rounds_of(term))
		if givers.is_empty():
			continue
		var name: String = _t()["treaties"][kind]["name"]
		for t in _between(a.pid, b.pid).filter(func(t): return t["kind"] == name):
			for g in t["data"]["giver"]:
				if not givers.has(g):
					givers.append(g)
			s.treaties.erase(t)
		_record(name, a.pid, b.pid, s.turn + rounds, {"giver": givers})
		for pid in [a.pid, b.pid]:
			rules.event("treaty_signed", pid, {"kind": name, "rounds": rounds})
		s.emit("treaty", {"pid": a.pid, "text": "%s and %s sign %s" % [a.civ, b.civ,
			"a Non-aggression" if kind == "nap" else "an Open Border"]})


## Dealing with a hated nation that isn't at one's border angers the court, at most once a round.
func _hated_deal(signer: PlayerState, other: PlayerState) -> void:
	var key := "hated_deal|%d" % signer.pid
	if not hated(other.pid) or army_at_border(other.pid, signer.pid) or int(s.stats.get(key, -1)) == s.turn:
		return
	s.stats[key] = s.turn
	rules.event("deal_with_hated", signer.pid, {"with": other.pid})


func _give(terms: Array, giver: PlayerState, taker: PlayerState) -> void:
	var now := goods(terms)
	if not now.is_empty():
		rules.pay(giver, now)
		var key := "dealt|%d|%d|%d" % [giver.pid, taker.pid, s.turn]
		for k in now:
			rules.gain(taker, k, now[k])
			s.stats[key] = int(s.stats.get(key, 0)) + int(now[k])
	for x in terms:
		match x["t"]:
			"goods":
				if int(x.get("rounds", 0)) > 0:
					s.payments.append({"from": giver.pid, "to": taker.pid, "what": {x["good"]: int(x["n"])},
						"left": int(x["rounds"]), "why": "deal"})
			"land":
				transfer(giver, taker, x["tid"], "gift")
			"forgive":
				s.grievances.erase("%d|%d" % [giver.pid, taker.pid])
			"withdraw":
				_record("Withdraw", giver.pid, taker.pid, s.turn + int(_t()["withdraw_rounds"]),
					{"giver": giver.pid, "region": x["region"]})
				_leave(giver.pid, x["region"])
			"spare":
				_record("Spare", giver.pid, taker.pid, 999, {"giver": [giver.pid]})
			"merchant":
				var r := _captive(int(x["id"]), giver.pid, taker.pid)
				r["state"] = "journey"
				r.erase("captor")


## pid's armies in the region march home to the capital at once.
func _leave(pid: int, region: String) -> void:
	var home: String = rules.capital_territory(s.players[pid])
	if home == "":
		return
	for a in s.armies:
		if a["owner"] == pid and s.T.has(a.get("ter", "")) and s.T[a["ter"]]["h"] == region:
			a["ter"] = home
			for k in ["hex", "cover", "siege", "dug"]:
				a.erase(k)
			a["order"] = {}


## The peace terms `giver` grants `taker`.
func _grant(peace: Array, giver: PlayerState, taker: PlayerState) -> void:
	for x in peace:
		spend_score(taker.pid, giver.pid, term_price(x), "spent on peace")
		match x["p"]:
			"claim":
				transfer(giver, taker, x["tid"], "claim")
			"reparations":
				s.payments.append({"from": giver.pid, "to": taker.pid, "what": {x.get("good", "gold"): _reparation()},
					"left": int(_t()["reparations"]["rounds"]), "why": "reparations"})
			"honours":
				taker.kept["Honours"] = int(taker.kept.get("Honours", 0)) + int(_t()["honours_points"])
				s.stats["honours|%d" % giver.pid] = 1
			"settle":
				rules.settle.settle_dispute(x["tid"], taker.pid)
			"embargo":
				_record("Embargoed", giver.pid, taker.pid, s.turn + int(_t()["embargo_rounds"]), {"against": int(x["against"])})


## The pair stops being Hostile: score gone, occupations between them lifted, sieges lifted.
func _end_hostility(a: int, b: Variant) -> void:
	s.wars.erase(_war_key(a, b))
	for army in s.armies:
		if army.has("siege"):
			var holder: Variant = rules.ter.holder(army["siege"]["tid"])
			if holder != null and ((army["owner"] == a and holder == b) or (b is int and army["owner"] == b and holder == a)):
				army.erase("siege")
	for tid in s.occ.keys():
		var owner: Variant = rules.ter.holder(tid)
		if owner != null and ((s.occ[tid] == a and owner == b) or (b is int and s.occ[tid] == b and owner == a)):
			s.occ.erase(tid)
			s.occ_since.erase(tid)
	if b is int:
		for t in _between(a, b).filter(func(t): return t["kind"] == "Spare"):
			s.treaties.erase(t)


## A war ended by deal.
func make_peace(a: int, b: int) -> void:
	_end_hostility(a, b)
	_record("Peace", a, b, s.turn)    # keeps armies out for the rest of this round
	for pid in [a, b]:
		reputation(s.players[pid], int(_t()["reputation"]["end_war"]), "ending a war")
		rules.event("peace_signed", pid, {})
	s.emit("peace", {"pid": a, "text": "%s and %s make peace" % [s.players[a].civ, s.players[b].civ]})


# ------------------------------------------------------------------ Upkeep
## Held payments, quiet wars, treaties that reach their term, clean conduct and offers nobody answered.
func upkeep() -> void:
	for key in s.grievances.keys():
		if int(s.grievances[key].get("until", s.turn)) < s.turn:
			s.grievances.erase(key)
	for pay in s.payments.duplicate():
		_pay_one(pay)
		pay["left"] -= 1
		if pay["left"] <= 0:
			s.payments.erase(pay)
	for key in s.wars.keys():
		var w: Dictionary = s.wars[key]
		if s.turn - int(w["last"]) >= int(_t()["quiet_rounds"]):
			_end_hostility(w["a"], w["b"])
			if w["b"] is int:
				s.emit("peace", {"pid": w["a"], "text": "%s and %s are no longer Hostile" % [s.players[w["a"]].civ, s.players[w["b"]].civ]})
	for t in s.treaties.duplicate():
		if t["until"] > s.turn:
			continue
		s.treaties.erase(t)
		if not t["kind"] in ["Non-aggression", "Open Border"] or int(t["until"]) - int(t["from"]) < int(_t()["kept_rounds"]):
			continue                       # a token pact proves nothing
		for pid in t["data"]["giver"]:
			reputation(s.players[pid], int(_t()["reputation"]["kept"]), "keeping its %s" % t["kind"])
			rules.event("treaty_kept", pid, {"kind": t["kind"]})
	var clean := int(_t()["clean_rounds"])
	for p in s.players:
		var since: int = s.turn - int(p.deeds.get("started", 0))
		if since > 0 and since % clean == 0 and not s.owned(p.pid).is_empty():
			reputation(p, int(_t()["reputation"]["clean"]), "%d rounds without starting a hostile act" % clean)
	# a person answers in the same Plan; a computer's offer arrives with the round and waits through the next
	s.offers = s.offers.filter(func(o): return o["round"] >= s.turn and (o["state"] != "open" or s.players[o["from"]].is_cpu))


func _pay_one(pay: Dictionary) -> void:
	var taker: PlayerState = s.players[pay["to"]]
	for k in pay["what"]:
		var n := int(pay["what"][k])
		if pay["from"] >= 0:
			var giver: PlayerState = s.players[pay["from"]]
			var short := 0
			while n > 0 and not rules.can_pay(giver, {k: n}):
				n -= 1
				short += 1
			if n > 0:
				rules.pay(giver, {k: n})
			if short > 0 and k == "gold":
				for i in ceili(short / float(_t()["debt_per"])):
					rules.iss.add(giver, "Debt Due")
		if n > 0:
			rules.gain(taker, k, n)


# ------------------------------------------------------------------ reactions
## What p's own estates and regions feel about this deal, at most two, the strongest:
## [{"who": estate or region, "kind": "estate"|"region", "feel": -1|1, "text"}]. Only ever worked out for the viewer.
func reactions(p: PlayerState, o: Dictionary) -> Array:
	var mine: bool = o.get("from", -1) == p.pid
	var other: int = o["to"] if mine else o["from"]
	var gives: Array = o.get("give" if mine else "get", [])
	var takes: Array = o.get("get" if mine else "give", [])
	var found: Array = []                     # [weight, entry]
	for e in Foresight.reactions(rules, p, Foresight.deal_deeds(rules, p, gives, takes, other)):
		if e["sign"] < 0 or e["favour"] != 0:
			found.append([2 if e["sign"] < 0 else 1, {"who": e["estate"], "kind": "estate", "feel": e["sign"], "text": e["text"]}])
	var nation: String = Names.short(s.players[other].civ)
	var ending: bool = not _term(gives + takes, "end_war").is_empty()
	var lost: Array = gives.filter(func(x): return x["t"] == "land").map(func(x): return x["tid"])
	lost.append_array(_term(takes, "end_war").get("peace", []).filter(func(x): return x["p"] == "claim").map(func(x): return x["tid"]))
	for r in s.owned(p.pid):
		var tied: bool = r.get("ties", []).any(func(t): return t["kind"] in ["trade", "kin"] and int(t["with"]) == other)
		var text := ""
		var feel := -1
		var weight := 3
		if r["terr"].keys().any(func(t): return lost.has(t)):
			text = "We will not be handed to %s." % nation
		elif tied and mine and gives.is_empty() and not takes.is_empty() and not ending and cause(p.pid, other) == "" \
				and not free_to_attack(p.pid, other):
			text = "We have friends in %s. Why lean on them?" % nation
		elif tied and (ending or not _term(gives + takes, "nap").is_empty()):
			text = "Peace with %s suits us." % nation
			feel = 1
			weight = 1
		if text != "":
			found.append([weight, {"who": r["name"], "kind": "region", "feel": feel, "text": text}])
	found.sort_custom(func(a, b): return a[0] > b[0])
	return found.slice(0, 2).map(func(x): return x[1])


# ------------------------------------------------------------------ judging an offer
## What the offer is worth to p, in rough Gold. Positive is worth taking.
func cpu_value(p: PlayerState, o: Dictionary) -> float:
	var v := 0.0
	for part in _weigh(p, o):
		v += part[1]
	return v


## The judgement as [reason, value] parts, so a refusal can name its biggest objection.
func _weigh(p: PlayerState, o: Dictionary) -> Array:
	var c: Dictionary = _t()["cpu"]
	var mine: bool = o["from"] == p.pid
	var other: int = o["to"] if mine else o["from"]
	var gains: Array = o.get("get" if mine else "give", [])
	var costs: Array = o.get("give" if mine else "get", [])
	var stronger := _strength(other) - _strength(p.pid)
	var out: Array = []
	var v := 0.0
	for x in gains:
		v += _gain_value(p, other, x, stronger)
	if not gains.is_empty():
		out.append(["what you offer is too little", v])
	v = 0.0
	for x in costs:
		v -= _cost_value(p, other, x, stronger)
	if not costs.is_empty():
		out.append(["you ask too much", v])
	var ends: bool = not _term(gains + costs, "end_war").is_empty()
	if ends:
		var lead := war_score(p.pid, other) - war_score(other, p.pid)
		var age: int = s.turn - int(s.wars.get(_war_key(p.pid, other), {}).get("from", s.turn))
		out.append(["we are winning and will fight on", c["peace_base"] + c["peace_round"] * age - c["peace_score"] * lead])
	elif not _term(gains + costs, "nap").is_empty() or not _term(gains + costs, "border").is_empty():
		out.append(["our relations are too poor", c["relations"] * (s.get_rel(p.pid, other) - 5)])
		if grievance(p.pid, other):
			out.append(["we have not forgotten what you did", c["grievance"]])
	if o.get("threat", "") == "war" and not mine and stronger > 0:
		out.append(["your threats do not move us", c["threat"]])
	if hated(other) and not army_at_border(other, p.pid):
		out.append(["our people will not deal with you", -c["hated"]])
	return out


func _term_goods(p: PlayerState, x: Dictionary) -> float:
	var c: Dictionary = _t()["cpu"]
	var k: String = x["good"]
	var each: float = c[k]
	var have: float = p.gold if k == "gold" else p.stock.get(k, 0.0)
	if have < c["scarce_below"]:
		each *= c["scarce"]
	var n := float(x["n"])
	var rounds := int(x.get("rounds", 0))
	if rounds > 0:
		n *= rounds * c["later"]
	return each * n


func _land_value(tid: String) -> float:
	return float(_t()["cpu"]["capital" if s.TTYPE.get(tid, "") == "Capital" else "territory"])


## What `other`'s promise is worth to p.
func _gain_value(p: PlayerState, other: int, x: Dictionary, stronger: int) -> float:
	var c: Dictionary = _t()["cpu"]
	match x["t"]:
		"goods":
			return _term_goods(p, x)
		"nap":
			return c["nap"] + (c["nap_weaker"] if stronger > 0 else 0.0)
		"border":
			return c["border"]
		"land":
			return _land_value(x["tid"])
		"forgive":
			return c["forgive"]
		"withdraw":
			var there: bool = s.armies.any(func(a): return a["owner"] == other and s.T.has(a.get("ter", "")) \
				and s.T[a["ter"]]["h"] == x["region"])
			return c["withdraw"] if there else c["withdraw_empty"]
		"spare":
			return c["spare"]
		"merchant":
			return c["merchant"]
		"end_war":
			var v := 0.0
			for y in x.get("peace", []):
				v += _peace_value(p, y, true)
			return v
	return 0.0


## What p gives up by granting this.
func _cost_value(p: PlayerState, other: int, x: Dictionary, stronger: int) -> float:
	var c: Dictionary = _t()["cpu"]
	match x["t"]:
		"goods":
			return _term_goods(p, x)
		"nap":
			return c["nap_bound"]
		"border":
			return c["border_open"] + (c["border_open"] if stronger > 0 else 0.0)
		"land":
			return _land_value(x["tid"])
		"forgive":
			return c["forgive"]
		"withdraw":
			return c["withdraw"]
		"spare":
			return c["spare"]
		"merchant":
			return c["merchant"]
		"end_war":
			var v := 0.0
			for y in x.get("peace", []):
				v += _peace_value(p, y, false)
			return v
	return 0.0


func _peace_value(p: PlayerState, y: Dictionary, gaining: bool) -> float:
	var c: Dictionary = _t()["cpu"]
	match y["p"]:
		"claim":
			return _land_value(y["tid"])
		"reparations":
			return float(_t()["reparations"]["gold"]) * c["later"]
		"honours":
			return c["honours_won"] if gaining else c["honours_lost"]
		"settle":
			return c["settle"]
		"embargo":
			return c["embargo_enemy"] if rules.at_war(p.pid, int(y["against"])) else c["embargo"]
	return 0.0


## Units in the field, for judging who is the stronger.
func _strength(pid: int) -> int:
	var n := 0
	for a in s.armies:
		if a["owner"] == pid:
			n += a["units"].size()
	return n


func cpu_answers(pid: int) -> void:
	for o in s.offers.duplicate():
		if o["to"] == pid and o["state"] == "open":
			answer(s.players[pid], o["id"], cpu_value(s.players[pid], o) > 0.0)


## Why p says no, in plain words for the player.
func refusal_reason(p: PlayerState, o: Dictionary) -> String:
	var why := check(o, true)
	if why != "":
		return why
	var worst := "we see no gain in it"
	var low := 0.0
	for part in _weigh(p, o):
		if part[1] < low:
			low = part[1]
			worst = part[0]
	return "%s: %s." % [p.civ, worst]
