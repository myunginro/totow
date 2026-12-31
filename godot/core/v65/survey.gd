## Expeditions use the existing fog, site yields and Dispatch. A survey commits in Plan and reports on resolution.
extends RefCounted

const Names := preload("res://ui/names.gd")


static func targets(rules, p: PlayerState) -> Array:
	var found := {}
	for tid: String in rules.territories_of(p.pid):
		if rules.s.occ.has(tid) or rules.s.restless.has(tid) or rules.ppl.besieged(tid):
			continue
		found[tid] = true
		for near: String in rules.settle._beside(tid):
			var holder: Variant = rules.ter.holder(near)
			if holder == null or (holder is String and rules.king.patron(holder) == p.pid):
				found[near] = true
	var sites: Array = found.keys().filter(func(t): return not p.surveys.has(t) and not rules.s.occ.has(t))
	sites.sort()
	return sites


static func survey(rules, p: PlayerState, tid: String, cost: Dictionary) -> bool:
	if not rules.pay(p, cost):
		return false
	if rules.planning:
		p.surveys[tid] = {}
		return true
	var s: GameState = rules.s
	var explored: Dictionary = s.explored.get_or_add(p.pid, {})
	for i in s.mhex.hexes_of.get(tid, []):
		explored[s.mhex.keys[i]] = true
	var heading := Names.territory(s, tid)
	var reward := _lead(rules, p, tid)
	p.surveys[tid] = {"card": reward, "round": s.turn}
	s.emit("survey", {"pid": p.pid, "at": tid, "private": true,
		"text": "The survey of %s reports a lead for %s." % [heading, reward]})
	return true


static func _lead(rules, p: PlayerState, tid: String) -> String:
	var s: GameState = rules.s
	var r: Dictionary = s.regions[s.T[tid]["h"]]
	if r["ruins"] or s.wonders.has(tid):
		return "Old Surveyors’ Almanac" if almanac_problem(rules, p) == "" else "Watermill Contract"
	if s.TTYPE.get(tid, "") in ["Harbour", "Market"]:
		return "Freight Charter"
	match rules.dev.main_good(tid):
		"Fuel":
			return "Deep Boring"
		"Materiel":
			return "Machine Works Program"
		"Grain":
			return "Farm Machinery"
	return "Housing Association"


## One reported lead can reach each Dispatch. A second survey waits for the following issue.
static func next_report(p: PlayerState) -> String:
	for tid: String in p.surveys:
		if p.surveys[tid].has("card") and not p.surveys[tid].get("offered", false):
			return tid
	return ""


static func almanac_problem(rules, p: PlayerState) -> String:
	if rules.s.veil < 1 or not rules.veil.can_use_magic(p):
		return "This nation cannot draw a measure from the Veil."
	if not rules.s.stats.get("almanac_lead", rules.s.wonders.values().any(func(w): return not w["found"])):
		return "The old surveys have disclosed their last hidden site."
	return ""
