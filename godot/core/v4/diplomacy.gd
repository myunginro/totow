## The offer screen, treaties, grievances, Renown, war declarations and the terms of peace.
extends RefCounted

const Names := preload("res://ui/names.gd")

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


func _t() -> Dictionary:
	return Content.table("DIPLOMACY")


# ------------------------------------------------------------------ Renown and grievances
## Every Renown change goes through here, so it is logged with its reason.
func renown(p: PlayerState, n: int, why: String) -> void:
	if n == 0:
		return
	rules.gain(p, "renown", n)
	s.emit("renown", {"pid": p.pid, "text": "%s %s %d Renown: %s" % [p.civ, "gains" if n > 0 else "loses", absi(n), why]})


func pariah(pid: int) -> bool:
	return s.players[pid].renown <= int(_t()["pariah"])


## Does `holder` have a just cause for war on `against`?
func grievance(holder: int, against: int) -> bool:
	return s.grievances.has("%d|%d" % [holder, against]) or pariah(against)


## A cause from spying alone never lets that war's peace take land or Honours.
func add_grievance(holder: int, against: int, why: String, spy := false, forever := false) -> void:
	var key := "%d|%d" % [holder, against]
	var old: Dictionary = s.grievances.get(key, {})
	s.grievances[key] = {"why": why, "round": s.turn, "spy": spy and old.get("spy", true),
		"forever": forever or old.get("forever", false)}


# ------------------------------------------------------------------ treaties
## The treaty of this kind between two nations, or {}.
func treaty(a: int, b: int, kind: String) -> Dictionary:
	for t in s.treaties:
		if t["kind"] == kind and ((t["a"] == a and t["b"] == b) or (t["a"] == b and t["b"] == a)):
			return t
	return {}


func treaty_by_id(id: int) -> Dictionary:
	for t in s.treaties:
		if t["id"] == id:
			return t
	return {}


func allied(a: int, b: int) -> bool:
	return not treaty(a, b, "Defensive Alliance").is_empty()


## Has `occupier` promised not to raze the lands of `owner`?
func spares(occupier: int, owner: int) -> bool:
	return s.treaties.any(func(t): return t["kind"] == "Spare" and t["a"] == occupier and t["b"] == owner)


func _record(kind: String, a: int, b: int, until: int, data := {}, public := false) -> Dictionary:
	var t := {"id": s.next_id, "kind": kind, "a": a, "b": b, "from": s.turn, "until": until, "public": public,
		"surety": {}, "data": data}
	s.next_id += 1
	s.treaties.append(t)
	return t


func _has_card(kind: String) -> bool:
	return not _t()["treaties"].get(kind, {}).get("card", {}).is_empty()


func _end(t: Dictionary) -> void:
	s.treaties.erase(t)
	if not _has_card(t["kind"]):
		return
	var card := "T:%d" % t["id"]
	for pid in [t["a"], t["b"]]:
		var p: PlayerState = s.players[pid]
		for pile in [p.deck, p.hand, p.discard]:
			while pile.has(card):
				pile.erase(card)


## Play a treaty card. An Alliance sends the partner Works, or calls them into your wars (arg "call").
func play_treaty(p: PlayerState, id: int, arg := {}) -> bool:
	var t := treaty_by_id(id)
	if t.is_empty() or (t["a"] != p.pid and t["b"] != p.pid):
		return false
	var other: int = t["b"] if t["a"] == p.pid else t["a"]
	var card: Dictionary = _t()["treaties"][t["kind"]]["card"]
	if card.has("gold"):
		rules.gain(p, "gold", int(card["gold"]))
	if card.has("draw"):
		rules.draw(p, int(card["draw"]))
	if card.has("works"):
		var wars := _enemies(p.pid).filter(func(q): return q != other and not rules.at_war(other, q) and not allied(other, q))
		if arg.get("call", not wars.is_empty()) and not wars.is_empty():
			for q in wars:
				declare(s.players[other], q, p.pid)
		else:
			# held until Upkeep, so it arrives as next round's labour instead of turning into Gold
			s.payments.append({"from": -1, "to": other, "what": {"works": int(card["works"])}, "left": 1, "why": "alliance"})
	return true


func _enemies(pid: int) -> Array:
	var out := []
	for q in s.players:
		if q.pid != pid and rules.at_war(pid, q.pid):
			out.append(q.pid)
	return out


## Tear up a treaty: your word is broken.
func break_treaty(p: PlayerState, id: int) -> bool:
	var t := treaty_by_id(id)
	if t.is_empty() or not _has_card(t["kind"]) and t["kind"] != "Embargo" or (t["a"] != p.pid and t["b"] != p.pid):
		return false
	var other: int = t["b"] if t["a"] == p.pid else t["a"]
	_break_word(p, other, [t])
	return true


func _break_word(p: PlayerState, victim: int, torn: Array) -> void:
	for t in torn:
		var bond: Dictionary = t["surety"].get(p.pid, {})
		_end(t)
		if not bond.is_empty():
			_forfeit(p, s.players[victim], bond)
		s.emit("treaty", {"pid": p.pid, "text": "%s breaks its %s with %s" % [p.civ, t["kind"], s.players[victim].civ]})
	renown(p, int(_t()["renown"]["break"]), "breaking its word")
	add_grievance(victim, p.pid, "broke their word")
	rules.iss.add(p, "Broken Seal")
	rules.event("word_broken", p.pid, {"against": victim})


## A bond is paid as far as the breaker still can.
func _forfeit(p: PlayerState, victim: PlayerState, bond: Dictionary) -> void:
	for k in _t()["goods"]:
		var n := int(bond.get(k, 0))
		while n > 0 and not rules.can_pay(p, {k: n}):
			n -= 1
		if n > 0:
			rules.pay(p, {k: n})
			rules.gain(victim, k, n)
			if k == "Grain":
				p.harvest -= n
				victim.harvest += n
	for tid in bond.get("cede", []):
		if rules.owner_of(tid) == p.pid:
			_transfer(p, victim, tid, false)


# ------------------------------------------------------------------ war
## Declare war on a nation (pid) or an old kingdom (name). `for_ally`: joining an ally's war is just.
func declare(p: PlayerState, q: Variant, for_ally := -1) -> bool:
	var key := _war_key(p.pid, q)
	if s.wars.has(key) or (q is int and (q == p.pid or q < 0)):
		return false
	var war := {"a": p.pid, "b": q, "from": s.turn, "battles": 0, "att": p.pid, "spy": false, "score": {str(p.pid): 0}}
	war["score"][str(q)] = 0
	if q is int:
		war["a"] = mini(p.pid, q)
		war["b"] = maxi(p.pid, q)
		var partners := _trades_with(p.pid, q)
		var cause := grievance(p.pid, q) or for_ally >= 0
		var held: Dictionary = s.grievances.get("%d|%d" % [p.pid, q], {})
		war["spy"] = held.get("spy", false) and not pariah(q) and for_ally < 0
		var pacts := _pacts(p.pid, q)
		if not pacts.is_empty():
			_break_word(p, q, pacts)
		if not cause:
			renown(p, int(_t()["renown"]["unjust"]), "war without a grievance")
		add_grievance(q, p.pid, "attacked them", false, not cause)
		s.wars[key] = war
		if partners:
			rules.event("war_with_partner", p.pid, {"on": q})
			rules.event("war_with_partner", q, {"on": p.pid})
		rules.trade.war_broke(p.pid, q)
	else:
		s.wars[key] = war
	rules.event("war_declared", p.pid, {"on": q})
	s.emit("war", {"pid": p.pid, "text": "%s declares war on %s" % [p.civ, s.players[q].civ if q is int else Names.kingdom(q)]})
	return true


func _pacts(a: int, b: int) -> Array:
	var out := []
	for t in s.treaties:
		if _t()["treaties"].get(t["kind"], {}).get("pact", false) and [t["a"], t["b"]].has(a) and [t["a"], t["b"]].has(b):
			out.append(t)
	return out


func _war_key(pid: int, other: Variant) -> String:
	if other is String:
		return "%d|%s" % [pid, other]
	return "%d|%d" % [mini(pid, other), maxi(pid, other)]


func war_score(pid: int, other: int) -> int:
	return int(s.wars.get(_war_key(pid, other), {}).get("score", {}).get(str(pid), 0))


func _routes_between(a: int, b: int) -> int:
	var n := 0
	for r in s.trade:
		if r["state"] == "captured":
			continue
		var to: Variant = rules.ter.holder(r["to"])
		if to is int and ((r["owner"] == a and to == b) or (r["owner"] == b and to == a)):
			n += 1
	return n


func _trades_with(a: int, b: int) -> bool:
	return not treaty(a, b, "Trade Pact").is_empty() or _routes_between(a, b) > 0


## Why p can't annex tid without consent, or "". Needs war score 6 and the lead.
func annex_check(p: PlayerState, tid: String) -> String:
	var owner: Variant = rules.ter.holder(tid)
	if not owner is int or s.occ.get(tid, -1) != p.pid:
		return "You don't occupy it"
	var w: Dictionary = s.wars.get(_war_key(p.pid, owner), {})
	if w.is_empty() or war_score(p.pid, owner) < int(_t()["annex_score"]) or war_score(p.pid, owner) <= war_score(owner, p.pid):
		return "Needs war score %d and the upper hand" % _t()["annex_score"]
	if int(w["battles"]) < int(_t()["conquest_battles"]):
		return "Conquest needs two battles in this war"
	if w.get("spy", false) and w["att"] == p.pid:
		return "A war over spying can't take land"
	if int(w.get("annexed", {}).get(str(p.pid), -1)) == s.turn:
		return "One territory a round"
	if rules.territories_of(owner).size() <= int(_t()["bastion_floor"]):
		return "Their last lands can't be taken"
	return ""


func annex(p: PlayerState, tid: String) -> bool:
	if annex_check(p, tid) != "":
		return false
	var owner: int = rules.ter.holder(tid)
	var w: Dictionary = s.wars[_war_key(p.pid, owner)]
	if not w.has("annexed"):
		w["annexed"] = {}
	w["annexed"][str(p.pid)] = s.turn
	_transfer(s.players[owner], p, tid, true)
	return true


# ------------------------------------------------------------------ land changing hands
## `conquest` land scores for its new owner; land handed over in peacetime waits before it counts.
func _transfer(giver: PlayerState, taker: PlayerState, tid: String, conquest: bool) -> void:
	var capital: bool = s.TTYPE.get(tid, "") == "Capital"
	rules.tm.take_territory(taker, tid, "ceded")
	s.occ.erase(tid)
	# what score reads: conquest scores while the new owner holds it; a gift waits before it counts
	s.T[tid].erase("ceded_to")
	s.T[tid].erase("fresh")
	if conquest:
		s.T[tid]["ceded_to"] = taker.pid
		rules.iss.add(taker, "Disorder", tid)
	else:
		s.T[tid]["fresh"] = s.turn + int(rules.q["score"]["gift_rounds"])
	if capital:
		renown(giver, int(_t()["renown"]["capital"]), "losing its capital")
	rules.event("territory_lost", giver.pid, {"tid": tid, "how": "ceded"})
	rules.event("territory_gained", taker.pid, {"tid": tid, "how": "ceded"})
	s.emit("cede", {"pid": giver.pid, "text": "%s cedes %s to %s" % [giver.civ, _place(tid), taker.civ]})


func _place(tid: String) -> String:
	return Names.place(s.T[tid]["h"])


# ------------------------------------------------------------------ offers
func offer_by_id(id: int) -> Dictionary:
	for o in s.offers:
		if o["id"] == id:
			return o
	return {}


func _kind(o: Dictionary) -> String:
	return o.get("treaty", {}).get("kind", "")


## "" when the offer can be made and carried out, else a plain reason.
## Until it is `accepted`, the other side's empty purse is not given away: stores are secret.
func check(o: Dictionary, accepted := false) -> String:
	var a: int = o.get("from", -1)
	var b: int = o.get("to", -1)
	if a == b or a < 0 or b < 0 or a >= s.players.size() or b >= s.players.size():
		return "Choose another nation"
	var kind := _kind(o)
	var at_war: bool = rules.at_war(a, b)
	if kind != "":
		if not _t()["treaties"].has(kind):
			return "No such treaty"
		if at_war and kind != "Peace":
			return "You are at war: offer peace"
		if kind == "Peace" and not at_war:
			return "You are not at war"
		if kind != "Peace":
			if pariah(a) or pariah(b):
				return "A Pariah can sign nothing but peace"
			if not treaty(a, b, kind).is_empty() and kind != "Embargo":
				return "You already have a %s" % kind
		if kind == "Defensive Alliance" and not _trades_with(a, b):
			return "An alliance needs a Trade Pact or a trade route first"
		if kind == "Embargo":
			var x: int = o["treaty"].get("against", -1)
			if x < 0 or x >= s.players.size() or x == a or x == b:
				return "Name a third nation to embargo"
	var empty: bool = kind == ""
	for side in [["give", a, b], ["get", b, a]]:
		var terms: Dictionary = o.get(side[0], {})
		empty = empty and terms.is_empty()
		var why := _check_terms(terms, s.players[side[1]], s.players[side[2]], kind == "Peace", accepted or side[0] == "give")
		if why != "":
			return why
	if empty:
		return "The offer is empty"
	var surety: Dictionary = o.get("surety", {})
	for side in [["from", a], ["to", b]]:
		var bond: Dictionary = surety.get(side[0], {})
		if bond.is_empty():
			continue
		if kind == "" or kind == "Peace":
			return "A bond goes with a treaty"
		var p: PlayerState = s.players[side[1]]
		if (accepted or side[0] == "from") and not rules.can_pay(p, _goods(bond)):
			return "%s can't cover the bond" % p.civ
		for tid in bond.get("cede", []):
			if rules.owner_of(tid) != p.pid or s.TTYPE.get(tid, "") == "Capital":
				return "%s can't pledge that land" % p.civ
	return ""


func _goods(terms: Dictionary) -> Dictionary:
	var out := {}
	for k in _t()["goods"]:
		if int(terms.get(k, 0)) > 0:
			out[k] = int(terms[k])
	return out


## The war score a side needs to take these terms in a peace.
func price(terms: Dictionary) -> int:
	var w: Dictionary = _t()["war_score"]
	var n := 0
	for tid in terms.get("cede", []):
		n += int(w["cede_capital"] if s.TTYPE.get(tid, "") == "Capital" else w["cede"])
	for k in ["reparations", "honours", "settle", "embargo"]:
		if terms.has(k):
			n += int(w[k])
	return n


func _check_terms(terms: Dictionary, giver: PlayerState, taker: PlayerState, peace: bool, purse := true) -> String:
	for k in terms:
		if not _t()["terms"].has(k):
			return "Unknown term"
		if _t()["goods"].has(k) and int(terms[k]) < 0:
			return "Amounts can't be negative"
	if purse and int(terms.get("rounds", 0)) <= 0 and not rules.can_pay(giver, _goods(terms)):
		return "%s can't pay that" % giver.civ
	var at_war: bool = rules.at_war(giver.pid, taker.pid)
	for k in ["reparations", "honours", "embargo"]:
		if terms.has(k) and not peace:
			return "That is a term of peace"
	var cede: Array = terms.get("cede", [])
	for tid in cede:
		if not s.T.has(tid) or rules.owner_of(tid) != giver.pid:
			return "%s doesn't own that land" % giver.civ
		if at_war and s.occ.get(tid, -1) != taker.pid:
			return "Only occupied land can be ceded"
		if not at_war and s.TTYPE.get(tid, "") == "Capital":
			return "A capital can't be given away"
	if peace and not cede.is_empty() and rules.territories_of(giver.pid).size() - cede.size() < int(_t()["bastion_floor"]):
		return "A nation can't be left with fewer than %d territories" % _t()["bastion_floor"]
	if terms.has("settle") and not disputed(terms["settle"], giver.pid, taker.pid):
		return "There is no border dispute there"
	if terms.has("merchant") and _captive(terms["merchant"], giver.pid, taker.pid).is_empty():
		return "%s holds no such merchant" % giver.civ
	if terms.has("dossier") and (not giver.dossiers.has(terms["dossier"]) or terms["dossier"] == taker.pid):
		return "%s has no such Dossier" % giver.civ
	if terms.has("embargo"):
		var x: int = terms["embargo"]
		if x < 0 or x >= s.players.size() or x == giver.pid or x == taker.pid:
			return "Name a third nation to embargo"
	if terms.has("honours"):
		if int(s.stats.get("honours|%d" % giver.pid, 0)) > 0:
			return "%s has granted Honours once already" % giver.civ
		if int(taker.kept.get("Honours", 0)) >= int(_t()["honours_points"]) * int(_t()["honours_max"]):
			return "%s can't receive more Honours" % taker.civ
	if not peace or price(terms) == 0:
		return ""
	var w: Dictionary = s.wars[_war_key(giver.pid, taker.pid)]
	var score := war_score(taker.pid, giver.pid)
	if score < price(terms) or score < war_score(giver.pid, taker.pid):
		return "War score %d is not enough (needs %d and the upper hand)" % [score, price(terms)]
	if not cede.is_empty() or terms.has("honours"):
		if int(w["battles"]) < int(_t()["conquest_battles"]):
			return "Land and Honours need two battles in this war"
		if w.get("spy", false) and w["att"] == taker.pid:
			return "A war over spying can't take land or Honours"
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


## Send an offer. Returns its id, or 0 if it can't be made (see check). A CPU answers at once.
func propose(p: PlayerState, offer: Dictionary) -> int:
	var o := offer.duplicate(true)
	o["from"] = p.pid
	if check(o) != "":
		return 0
	o.merge({"give": {}, "get": {}, "treaty": {}, "surety": {}})
	o["id"] = s.next_id
	o["state"] = "open"
	o["round"] = s.turn
	s.next_id += 1
	s.offers.append(o)
	if s.players[o["to"]].is_cpu:
		cpu_answers(o["to"])
	return o["id"]


## Accept, refuse, or (once) answer with a counter-offer back to the sender.
func answer(p: PlayerState, id: int, yes: bool, counter := {}) -> bool:
	var o := offer_by_id(id)
	if o.is_empty() or o["to"] != p.pid or o["state"] != "open":
		return false
	if not counter.is_empty():
		if o.get("counter", false):
			return false
		var back := counter.duplicate(true)
		back["to"] = o["from"]
		back["counter"] = true
		back["from"] = p.pid
		if check(back) != "":
			return false
		o["state"] = "countered"
		return propose(p, back) > 0
	if not yes:
		o["state"] = "refused"
		if p.is_cpu:
			o["why"] = refusal_reason(p, o)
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
	var peace := _kind(o) == "Peace"
	_give(a, b, o.get("give", {}), peace)
	_give(b, a, o.get("get", {}), peace)
	if peace:
		_make_peace(a.pid, b.pid)
	elif _kind(o) != "":
		_sign(o)


func _give(giver: PlayerState, taker: PlayerState, terms: Dictionary, peace: bool) -> void:
	var goods := _goods(terms)
	var rounds := int(terms.get("rounds", 0))
	if not goods.is_empty():
		if rounds > 0:
			s.payments.append({"from": giver.pid, "to": taker.pid, "what": goods, "left": rounds, "why": "deal"})
		else:
			rules.pay(giver, goods)
			for k in goods:
				rules.gain(taker, k, goods[k])
	for tid in terms.get("cede", []):
		_transfer(giver, taker, tid, peace)
	if terms.has("settle"):
		rules.settle.settle_dispute(terms["settle"], taker.pid)
	if terms.has("merchant"):
		var r := _captive(terms["merchant"], giver.pid, taker.pid)
		r["state"] = "journey"
		r.erase("captor")
	if terms.has("dossier"):
		taker.dossiers[terms["dossier"]] = giver.dossiers[terms["dossier"]]
	if terms.has("honours"):
		taker.kept["Honours"] = int(taker.kept.get("Honours", 0)) + int(_t()["honours_points"])
		s.stats["honours|%d" % giver.pid] = 1
	if terms.has("reparations"):
		var rep: Dictionary = _t()["reparations"]
		s.payments.append({"from": giver.pid, "to": taker.pid, "what": {"gold": int(rep["gold"]) / int(rep["rounds"])},
			"left": int(rep["rounds"]), "why": "reparations"})
	if terms.has("embargo"):
		_record("Embargoed", giver.pid, taker.pid, s.turn + int(_t()["embargo_rounds"]), {"against": terms["embargo"]}, true)
	if terms.get("spare", false) and not peace:
		_record("Spare", giver.pid, taker.pid, 999)


func _sign(o: Dictionary) -> void:
	var spec: Dictionary = o["treaty"]
	var rounds := int(spec.get("rounds", 0))
	if rounds <= 0:
		rounds = int(_t()["treaties"][spec["kind"]]["rounds"])
	var data := {"against": spec["against"]} if spec["kind"] == "Embargo" else {}
	var t := _record(spec["kind"], o["from"], o["to"], s.turn + rounds, data, spec.get("public", true))
	var surety: Dictionary = o.get("surety", {})
	for side in [["from", o["from"]], ["to", o["to"]]]:
		if not surety.get(side[0], {}).is_empty():
			t["surety"][side[1]] = surety[side[0]].duplicate(true)
	for pid in [o["from"], o["to"]]:
		if _has_card(t["kind"]):
			s.players[pid].discard.append("T:%d" % t["id"])
		rules.event("treaty_signed", pid, {"kind": t["kind"]})
	if t["public"]:
		s.emit("treaty", {"pid": o["from"], "text": "%s and %s sign a %s" % [s.players[o["from"]].civ, s.players[o["to"]].civ, t["kind"]]})


func _make_peace(a: int, b: int) -> void:
	s.wars.erase(_war_key(a, b))
	# the sieges are lifted at once, not at Upkeep
	for army in s.armies:
		if army.has("siege"):
			var holder: Variant = rules.ter.holder(army["siege"]["tid"])
			if holder is int and [a, b].has(army["owner"]) and [a, b].has(holder):
				army.erase("siege")
	for tid in s.occ.keys():
		var owner: Variant = rules.ter.holder(tid)
		if owner is int and ((s.occ[tid] == a and owner == b) or (s.occ[tid] == b and owner == a)):
			s.occ.erase(tid)
	for key in ["%d|%d" % [a, b], "%d|%d" % [b, a]]:
		if not s.grievances.get(key, {}).get("forever", true):
			s.grievances.erase(key)
	for t in s.treaties.filter(func(t): return t["kind"] == "Spare" and [t["a"], t["b"]].has(a) and [t["a"], t["b"]].has(b)):
		_end(t)
	_record("Peace", a, b, s.turn, {}, true)    # keeps armies out for the rest of this round
	for pid in [a, b]:
		rules.event("peace_signed", pid, {})
	s.emit("peace", {"pid": a, "text": "%s and %s make peace" % [s.players[a].civ, s.players[b].civ]})


# ------------------------------------------------------------------ Upkeep
## Held payments, treaties that reach their term, and offers nobody answered.
func upkeep() -> void:
	for pay in s.payments.duplicate():
		_pay_one(pay)
		pay["left"] -= 1
		if pay["left"] <= 0:
			s.payments.erase(pay)
	for t in s.treaties.duplicate():
		if t["until"] > s.turn:
			continue
		var kept: bool = _t()["treaties"].has(t["kind"]) and t["kind"] != "Peace"
		_end(t)
		if not kept:
			continue
		for pid in [t["a"], t["b"]]:
			renown(s.players[pid], int(_t()["renown"]["kept"]), "keeping its %s" % t["kind"])
			rules.event("treaty_kept", pid, {"kind": t["kind"]})
	# an offer stays open until the end of the receiver's next Plan
	s.offers = s.offers.filter(func(o): return o["round"] >= s.turn)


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
	var gains: Dictionary = o.get("get" if mine else "give", {})
	var costs: Dictionary = o.get("give" if mine else "get", {})
	var out: Array = []
	if not gains.is_empty():
		out.append(["what you offer is too little", _term_value(p, gains, true)])
	if not costs.is_empty():
		out.append(["you ask too much", -_term_value(p, costs, false)])
	var kind := _kind(o)
	var stronger := _strength(other) - _strength(p.pid)
	match kind:
		"Trade Pact":
			out.append(["a Trade Pact is worth little to us", c["trade_pact"] + c["per_route"] * _routes_between(p.pid, other)])
		"Non-Aggression Pact":
			out.append(["we would rather keep our hands free", c["nap"] + (c["nap_weaker"] if stronger > 0 else 0.0)])
		"Defensive Alliance":
			out.append(["an alliance does little for us", c["alliance"] + (c["alliance_stronger"] if stronger > 0 else 0.0)])
			if not _enemies(other).is_empty():
				out.append(["we will not be drawn into your war", -c["alliance_at_war"]])
		"Embargo":
			var x: int = o["treaty"]["against"]
			out.append(["we have no quarrel with them", c["embargo_enemy"] if rules.at_war(p.pid, x) else c["embargo_pact"]])
		"Peace":
			var lead := war_score(p.pid, other) - war_score(other, p.pid)
			var age: int = s.turn - int(s.wars.get(_war_key(p.pid, other), {}).get("from", s.turn))
			out.append(["we are winning and will fight on", c["peace_base"] + c["peace_round"] * age - c["peace_score"] * lead])
	if kind != "" and kind != "Peace":
		out.append(["our relations are too poor", c["relations"] * (s.get_rel(p.pid, other) - 5)])
		if grievance(p.pid, other):
			out.append(["we have not forgotten what you did", c["grievance"]])
		var surety: Dictionary = o.get("surety", {})
		if not surety.get("from" if mine else "to", {}).is_empty():
			out.append(["the bond you ask of us is a risk", c["surety_mine"]])
		if not surety.get("to" if mine else "from", {}).is_empty():
			out.append(["a bond", c["surety_theirs"]])
	return out


func _term_value(p: PlayerState, terms: Dictionary, gaining: bool) -> float:
	var c: Dictionary = _t()["cpu"]
	var v := 0.0
	var rounds := int(terms.get("rounds", 0))
	for k in _goods(terms):
		var each: float = c[k]
		var have: float = p.gold if k == "gold" else p.stock.get(k, 0.0)
		if have < c["scarce_below"]:
			each *= c["scarce"]
		var n := float(terms[k])
		if rounds > 0:
			n *= rounds * c["later"]
		v += each * n
	for tid in terms.get("cede", []):
		v += c["capital"] if s.TTYPE.get(tid, "") == "Capital" else c["territory"]
	for k in ["settle", "merchant", "dossier", "embargo"]:
		if terms.has(k):
			v += c[k]
	if terms.has("honours"):
		v += c["honours_won"] if gaining else c["honours_lost"]
	if terms.has("reparations"):
		v += float(_t()["reparations"]["gold"]) * c["later"]
	return v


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
