## Issues: the trouble cards. A penalty applies at the end of Plan while one sits in the hand; playing it and
## paying its price removes it. Cards read "I:<name>@<territory or estate>". Data: ISSUES4 in core.json.
extends RefCounted

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


static func parts(card: String) -> Array:
	var x := card.substr(2).split("@")
	return [x[0], x[1] if x.size() > 1 else ""]


## The rules of one Issue card; an estate's grievance prints its own.
func info(card: String) -> Dictionary:
	var k := parts(card)
	var out: Dictionary = Content.table("ISSUES4").get(k[0], {}).duplicate(true)
	if k[0] == "Estate Grievance":
		var estates = Content.table("ESTATES4")
		if estates is Dictionary:
			out.merge(estates.get(k[1], {}).get("grievance", {}), true)
	return out


## What the card prints: the penalty, then the price to resolve it now.
func words(p: PlayerState, card: String) -> String:
	var d := info(card)
	var pen: String = d.get("text", "")
	if parts(card)[0] == "Estate Grievance":
		var lose: Array = []
		for k in d.get("penalty", {}).get("lose", {}):
			lose.append("-%d %s" % [d["penalty"]["lose"][k], _good(k)])
		if d.get("penalty", {}).has("works"):
			lose.append("-%d Works" % d["penalty"]["works"])
		pen = "Unresolved: %s." % ", ".join(lose)
	if rules.has_v65_rules():
		match parts(card)[0]:
			"Debt Due":
				pen = "Unresolved debt costs 1 Gold per round."
			"General Strike":
				pen = "Occupies a slot in your planning hand until resolved."
		if d.get("free_at_peace", false):
			pen += " Free to resolve at peace."
		if d.get("army_resolves", false):
			pen += " Free to resolve with an army there."
		return pen
	var c := price(p, card)
	var owed: Array = []
	if c["energy"] > 0:
		owed.append("%d Energy" % c["energy"])
	for k in c["cost"]:
		owed.append("%d %s" % [c["cost"][k], _good(k)])
	var out := "Resolve: " + (", ".join(owed) if not owed.is_empty() else "free") + "."
	if d.get("free_at_peace", false) and not owed.is_empty():
		out += " Free at peace."
	if d.get("army_resolves", false) and not owed.is_empty():
		out += " Free with an army there."
	return pen + "\n" + out


static func _good(key: String) -> String:
	return {"gold": "Gold", "works": "Works"}.get(key, key)


## Put a new Issue in p's discard pile.
func add(p: PlayerState, name: String, where: String = "") -> void:
	p.discard.append("I:" + name + ("@" + where if where != "" else ""))
	s.stat("issue_" + name)
	s.emit("issue", {"pid": p.pid, "private": true, "text": "%s gains the Issue %s" % [p.civ, name]})


## Does an own army stand on the Disorder's territory?
func _garrisoned(p: PlayerState, tid: String) -> bool:
	return s.armies.any(func(a): return a["owner"] == p.pid and a.get("ter", "") == tid and not a["units"].is_empty())


## {"energy": n, "cost": {key: n}} to resolve this card now.
func price(p: PlayerState, card: String) -> Dictionary:
	var k := parts(card)
	var d := info(card)
	var energy := 0 if rules.has_v65_rules() else int(d.get("energy", 1))
	var cost: Dictionary = d.get("cost", {}).duplicate()
	if d.get("free_at_peace", false) and rules.wars_of(p.pid).is_empty():
		return {"energy": 0, "cost": {}}
	if k[0] == "Disorder":
		if d.get("army_resolves", false) and _garrisoned(p, k[1]):
			return {"energy": 0, "cost": {}}
		if rules.law(p, "calm_free") > 0:
			cost.erase("gold")
	if cost.has("gold"):
		var off: int = rules.estate_effect(p, "resolve_off")
		if s.T.has(k[1]):
			off += int(Content.table("LAND")["places"].get(s.TTYPE.get(k[1], ""), {}).get("resolve_off", 0))
		if off != 0:
			cost["gold"] = maxi(1, int(cost["gold"]) - off)
	if p.held.has(card):
		energy = maxi(0, energy - rules.law(p, "held_off"))
	return {"energy": energy, "cost": cost}


func can_resolve(p: PlayerState, card: String) -> bool:
	var c := price(p, card)
	return p.hand.has(card) and rules.why_no_energy(p, c["energy"]) == "" and rules.can_pay(p, c["cost"])


## Pay and remove an Issue. A resolved Disorder makes its territory Loyal again.
func resolve(p: PlayerState, card: String) -> bool:
	if not can_resolve(p, card):
		return false
	var c := price(p, card)
	rules.spend_energy(p, c["energy"])
	rules.pay(p, c["cost"])
	drop(p, card)
	return true


## Remove an Issue from p's piles, however it was answered.
func drop(p: PlayerState, card: String) -> void:
	var k := parts(card)
	for pile in [p.hand, p.discard, p.deck]:
		var i: int = pile.find(card)
		if i >= 0:
			pile.remove_at(i)
			break
	if k[0] == "Disorder":
		s.restless.erase(k[1])
	rules.event("issue_resolved", p.pid, {"name": k[0]})


## End of Plan: every Issue still in hand bites.
func penalties(p: PlayerState) -> void:
	for card in p.hand.duplicate():
		if card.begins_with("I:"):
			_bite(p, card)


func _bite(p: PlayerState, card: String) -> void:
	var k := parts(card)
	var pen: Dictionary = info(card).get("penalty", {})
	if k[0] == "Disorder":
		if not s.T.has(k[1]) or rules.owner_of(k[1]) != p.pid or _garrisoned(p, k[1]):
			drop(p, card)
		elif s.restless.has(k[1]):
			p.hand.erase(card)
			rules.rebel(k[1])
		else:
			rules.make_restless(k[1])
		return
	for key in pen.get("lose", {}):
		rules.gain(p, key, -int(pen["lose"][key]))
	p.works_penalty += int(pen.get("works", 0))
