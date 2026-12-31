## Paid development orders and supplied production on the campaign's existing territories.
extends RefCounted

const Names := preload("res://ui/names.gd")


static func targets(rules, p: PlayerState, id: String) -> Array:
	var out: Array = []
	for tid: String in rules.territories_of(p.pid):
		if site_problem(rules, p, id, tid) == "":
			out.append(tid)
	out.sort()
	return out


static func site_problem(rules, p: PlayerState, id: String, tid: String) -> String:
	var s: GameState = rules.s
	if not s.T.has(tid) or rules.owner_of(tid) != p.pid:
		return "Choose a territory you own."
	if s.occ.has(tid) or s.restless.has(tid) or rules.ppl.besieged(tid):
		return "This site must be secure."
	if not rules.dev.fits(id, tid):
		return "This territory lacks the required resource or settlement."
	if rules.dev._has(tid, id) or (id in ["Mechanical Farm", "Improved Mechanical Farm"]
		and (rules.dev._has(tid, "Mechanical Farm") or rules.dev._has(tid, "Improved Mechanical Farm"))):
		return "This development already stands here or is under way."
	if not rules.dev.free_slot(tid):
		return "There is no free building place here."
	return ""


static func check(rules, p: PlayerState, effect: Dictionary, tid: String) -> Dictionary:
	var price: Dictionary = effect["cost"].duplicate()
	var program: bool = effect.get("program", false)
	var why := site_problem(rules, p, effect["commission"], tid)
	if why == "" and program:
		var pending: int = p.pending.filter(func(c): return c["kind"] == "plans" and c["ctx"]["project"]).size()
		var limit: int = rules.ppl.num("max_projects")
		if rules.ppl.projects(p).size() + pending >= limit:
			why = "You already have %d projects open." % limit
		elif not rules.can_pay(p, rules.ppl._goods(price)):
			why = "You can't pay its goods: " + Rules._spell(rules.ppl._goods(price)) + "."
	return {"price": price, "why": why, "project": program, "bills": [[tid, price]]}


static func commission(rules, p: PlayerState, name: String, effect: Dictionary, tid: String) -> bool:
	var region: Dictionary = rules.s.regions[rules.s.T[tid]["h"]]
	var id: String = effect["commission"]
	var price: Dictionary = effect["cost"]
	if effect.get("program", false):
		if not rules.pay(p, rules.ppl._goods(price)):
			return false
		rules.ppl.open(p, {"kind": "develop", "tid": tid, "region": region["name"], "what": id,
			"cost": price, "program_card": "C:" + name})
		return true
	if not rules.pay(p, price):
		return false
	install(rules, p, region, id, tid)
	return true


static func install(rules, p: PlayerState, region: Dictionary, id: String, tid: String) -> void:
	rules.dev._place(p, region, id, tid, "")
	rules.s.devs[tid].back()["commissioning"] = true


## Both completed programs and immediate orders enter service at the next collection.
static func open_for_upkeep(s: GameState) -> void:
	for tid: String in s.devs:
		for asset: Dictionary in s.devs[tid]:
			if asset.erase("commissioning"):
				asset["from"] = s.turn


## Process each supplied plant once after food and existing upkeep. As in V6, the tightest
## input limits output. Whole batches match the campaign's existing whole-goods orders.
static func run(rules, p: PlayerState) -> void:
	p.industry.clear()
	var reserved := {}
	for choice: Dictionary in p.pending:
		if choice["kind"] == "supply":
			for sink: Dictionary in choice["options"]:
				for good: String in sink["need"]:
					reserved[good] = reserved.get(good, 0) + sink["need"][good]
	var tids: Array = rules.territories_of(p.pid)
	tids.sort()
	for tid: String in tids:
		var region: Dictionary = rules.s.regions[rules.s.T[tid]["h"]]
		var available: bool = not (rules.s.occ.has(tid) or rules.s.restless.has(tid)
			or rules.ppl.besieged(tid) or rules.dev.struck(tid))
		var active: Array = rules.dev.working(tid)
		for staff: Dictionary in rules.ppl.staffing(tid):
			var id: String = staff["id"]
			var recipe: Dictionary = rules.dev.data(id).get("recipe", {})
			if recipe.is_empty():
				continue
			var batches: int = rules.ppl.share(tid, int(recipe["batches"]), staff["housing"], staff["staff"])
			batches = roundi(batches * rules.morale.factor(region))
			var reason := ""
			if not available:
				reason = "Site disrupted"
			elif not active.has(id):
				reason = "Awaiting commissioning"
			elif batches == 0:
				reason = "Needs workers or local stability"
			var powered := batches if reason == "" else 0
			for good: String in recipe["inputs"]:
				var spare := maxf(0.0, rules._have(p, good) - float(reserved.get(good, 0)))
				powered = mini(powered, floori(spare / float(recipe["inputs"][good])))
			var cost := {}
			if powered > 0:
				for good: String in recipe["inputs"]:
					cost[good] = powered * int(recipe["inputs"][good])
				rules.pay(p, cost)
			if powered < batches and reason == "":
				reason = "Short of inputs"
			var work := powered * int(recipe["works"])
			rules.gain(p, "works", work)
			p.industry.append({"tid": tid, "name": id, "works": work, "used": cost, "reason": reason})
