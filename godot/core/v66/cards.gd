## The 65 cards of V6.6 (design §9) and the policies (§10): what each may be aimed at, what it costs there, what it
## does and what it would change. Data: data/v66/cards.json and policies.json. A card names one of the shared effects
## (`fx`); each effect is one list of targets (_all) and one change to the state (_apply).
extends RefCounted

const Names := preload("res://ui/names.gd")

const PLANTS := ["power", "machine", "arsenal"]
const PLANT_NAMES := {"power": "Power House", "machine": "Machine Works", "arsenal": "Arsenal"}
const NO_SLOT := ["garden", "combine"]
const GOODS := ["Grain", "Materiel", "Fuel", "Luxuries", "Machines", "Arms"]
const MOODS := ["Mutinous", "Sullen", "Steady", "Content", "Eager"]
const STAGES := ["Unclaimed", "Claimed", "Secured", "Integrated"]
## what Prospectors find in each ground
const GROUND := {"plains": "Grain", "steppe": "Grain", "forest": "Materiel", "jungle": "Luxuries", "hills": "Materiel",
	"mountains": "Materiel", "marsh": "Fuel", "urban": "Luxuries"}
## unit -> the V4 unit that stands for it, until data/v66/war.json says otherwise
const V4_UNIT := {"Militia": "Militia", "Infantry": "Conscripts", "Guards": "Grenadiers", "Cavalry": "Uhlans",
	"Guns": "Artillery", "Engineers": "Sappers", "Engine": "Landship"}
## effects whose list-valued targets may be named in any order
# What these uncover is hidden until the round resolves: a planning copy pays and takes the order, and learns
# nothing, or undo would make every look free. The replay on the real table does the uncovering.
const LATER := {"survey": "What the survey finds is known when the round resolves.",
	"expedition": "Two finds to choose from when the round resolves.",
	"prospect": "A deposit to suit the ground, or what lies there, is known when the round resolves.",
	"almanac": "Which Wonder is known when the round resolves.",
	"agents": "The agents report when the round resolves."}
## marks: the icon of a good or a unit, and a few words for effects no measure shows ([icon, words, tone])
const MARK_ICON := {"gold": "gold", "works": "works", "Grain": "grain", "Materiel": "steel", "Fuel": "fuel",
	"Luxuries": "lux", "Machines": "good_machines", "Arms": "good_arms"}
const UNIT_ICON := {"Militia": "militia", "Infantry": "infantry", "Guards": "infantry", "Cavalry": "cavalry",
	"Guns": "guns", "Engineers": "engineer", "Engine": "engine"}
const ROMAN := ["0", "I", "II", "III", "IV", "V", "VI", "VII", "VIII"]
const SHORT_LATER := {"survey": ["sight", "known at resolve"], "expedition": ["voyage", "2 finds at resolve"],
	"prospect": ["sight", "known at resolve"], "almanac": ["wonders", "known at resolve"], "agents": ["agent", "reports at resolve"]}
## by effect, or by the mod or building it brings
const SHORT := {"reform": ["claim", "integrates sooner", 1], "exchange": ["exchange", "2 for 1", 1],
	"staff": ["infantry", "+1 defending", 1], "charcoal": ["fuel", "forests give Fuel", 1], "saving": ["fuel", "plants use less", 1],
	"granary": ["grain", "holds %d", 1], "depot": ["goods", "2nd store entrance", 1], "exclusive": ["trade", "sole buyer", 1],
	"smuggle": ["route", "past blockades", 1], "corner": ["gold", "+1 a unit", 1], "freight": ["gold", "+1 per 2 carried", 1],
	"guarantee": ["pact", "may defend", 1], "partisans": ["militia", "rise if occupied", 1], "congress": ["peace", "offers peace", 0],
	"reshuffle": ["card", "draw as many", 0], "sabotage": ["sabotage", "stops one Upkeep", 1], "claim": ["war", "just cause", 1],
	"silence": ["fog", "hidden from all", 1], "passage": ["move", "any ground", 1], "restore": ["wonders", "restored", 1],
	"bonds": ["debt", "repaid later", -1]}
const ANY_ORDER := ["mood_up", "mood_down", "agents", "survey", "link", "raid", "reshuffle"]

var e
var s: GameState
var rules


func _init(engine) -> void:
	e = engine
	s = e.s
	rules = e.rules


# ================================================================== data
## A card ("C:Housing" or "Housing") as printed; {} if there is no such card or policy.
func data(card: String) -> Dictionary:
	var name := card.trim_prefix("C:")
	for table_: String in ["cards", "policies"]:
		for d: Dictionary in Data66.table(table_).get(table_, []):
			if d["name"] == name:
				var out: Dictionary = d.duplicate(true)
				out["card"] = "C:" + name
				if table_ == "policies":
					out["fx"] = "policy"
					out["target"] = "none"
					out["p"] = {}
				out["step"] = int(out.get("step", 2))
				return out
	return {}


## The same with the improvement merged in, when p has improved the card.
func data_for(p: PlayerState, card: String) -> Dictionary:
	var d := data(card)
	return _improved(d) if not d.is_empty() and p.upgrades.get(d["card"], "") == "plus" else d


func _improved(d: Dictionary) -> Dictionary:
	var plus: Dictionary = d.get("plus", {})
	if plus.has("price"):
		d["price"] = plus["price"].duplicate()
	for k: String in plus.get("p", {}):
		d["p"][k] = plus["p"][k]
	d["plus_on"] = true
	return d


## Every card of the pool, without the policies.
func names() -> Array:
	return Data66.table("cards").get("cards", []).map(func(d): return d["name"])


func policy_names() -> Array:
	return Data66.table("policies").get("policies", []).map(func(d): return d["name"])


func leads(p: PlayerState) -> Array:
	return _nation(p.pid).get("leads", []).duplicate(true)


# ================================================================== quotes
## All the legal and payable ways to play the card now.
func targets(p: PlayerState, card: String) -> Array:
	var d := data_for(p, card)
	if d.is_empty() or _barred(p, d) != "":
		return []
	return _all(p, d).filter(func(at): return _can_pay(p, _now(p, d, _price(p, d, at))))


## {"why", "price", "now", "before", "after", "tid", "rn", "marks", "uses", "project"}. "marks": the results worth a
## glance, most important first, as {"icon", "text", "tone": 1 | 0 | -1, "tip"}; "uses": people it takes up. "price" is all of it; "now" is what play() takes at once
## (a Program's Works are paid into its project at Upkeep). Nothing changes.
func check(p: PlayerState, card: String, at: Dictionary) -> Dictionary:
	var out := {"why": "", "price": {}, "now": {}, "before": [], "after": [], "tid": "", "rn": "",
		"marks": [], "uses": 0, "project": false}
	var d := data_for(p, card)
	if d.is_empty():
		out["why"] = "No such card."
		return out
	out["tid"] = String(at.get("tid", ""))
	out["rn"] = _rn_of(at)
	var found = _find(d, _all(p, d), at)
	var aim: Dictionary = at if found == null else found
	out["price"] = _price(p, d, aim)
	out["now"] = _now(p, d, out["price"])
	out["project"] = _is_project(p, d)
	if not p.hand.has(d["card"]):
		out["why"] = "Not in hand."
	elif _barred(p, d) != "":
		out["why"] = _barred(p, d)
	elif found == null:
		out["why"] = "Nothing it can do there."
	elif not _can_pay(p, out["now"]):
		out["why"] = "Not enough %s." % ", ".join(_missing(p, out["now"]))
	if found != null:
		_preview(p, d, found, out)
	return out


## Why the card cannot be played at all this round, whatever it is aimed at.
func _barred(p: PlayerState, d: Dictionary) -> String:
	if d["fx"] == "reshuffle":
		return "Once a round." if int(_nation(p.pid)["mods"].get("reshuffled", -1)) == s.turn else ""
	if e.deck != null and e.deck.orders_left(p) <= 0:
		return "No orders left."
	if _is_project(p, d) and programs(p.pid) >= 2:
		return "Two Programs are already being built."
	if d["fx"] == "shift" and _policy(p.pid, "factory_act"):
		return "The Factory Act bans a second shift."
	return ""


## Programs under construction.
func programs(pid: int) -> int:
	return s.v66["projects"].filter(func(j): return int(j["pid"]) == pid and j.get("program", false)).size()


# ================================================================== playing
func play(p: PlayerState, card: String, at: Dictionary) -> bool:
	var d := data_for(p, card)
	if d.is_empty() or not p.hand.has(d["card"]) or _barred(p, d) != "":
		return false
	var aim = _find(d, _all(p, d), at)
	if aim == null:
		return false
	var price := _price(p, d, aim)
	var now := _now(p, d, price)
	if not _can_pay(p, now):
		return false
	# Prospectors who turn up a Wonder or a Circle instead of a deposit cost nothing
	var turned_up: bool = d["fx"] == "prospect" and not rules.planning and _hidden(String(aim["tid"]))
	var n := _nation(p.pid)
	var project := _is_project(p, d)
	# the effect first: one that the armies refuse costs nothing
	if not project and not _apply(p, d, aim):
		return false
	if not turned_up:
		_pay(p, now)
	p.hand.erase(d["card"])
	p.cards_played += 1
	if d["fx"] == "plant" or (d["fx"] == "refit"):
		n["marks"]["plant"] = s.turn
	if d["fx"] == "amnesty" and price.is_empty():
		n["mods"]["amnesty_used"] = 1
	if d.get("rite", false) or price.has("veil"):
		_after_rite(p)
	if project:
		_start(p, d, aim, int(price.get("works", 0)))
	elif d["fx"] == "reshuffle":
		p.discard.append(d["card"])
	else:
		_after_play(p, d)
	if d["fx"] != "reshuffle":
		var line := {"card": d["card"], "what": "", "at": aim.duplicate(true)}
		if rules.planning and LATER.has(d["fx"]):
			line["note"] = LATER[d["fx"]]
		n["orders"].append(line)
	return true


## Where a card goes once its effect has happened.
func _after_play(p: PlayerState, d: Dictionary) -> void:
	if d["kind"] == "Order" or d["fx"] == "engine":
		p.discard.append(d["card"])
		return
	p.upgrades.erase(d["card"])
	if not _nation(p.pid)["marks"].has("done"):
		_nation(p.pid)["marks"]["done"] = []
	_nation(p.pid)["marks"]["done"].append(d["name"])


## A Program that needs Works is built over Upkeeps; one without happens at once. An Engine Corps already founded
## buys its next Engine straight away.
func _is_project(p: PlayerState, d: Dictionary) -> bool:
	if d["kind"] != "Program" or int(d["price"].get("works", 0)) <= 0:
		return false
	return not (d["fx"] == "engine" and _nation(p.pid)["mods"].has("engines"))


func _start(p: PlayerState, d: Dictionary, at: Dictionary, works: int) -> void:
	var arg := at.duplicate(true)
	arg["plus"] = d.get("plus_on", false)
	# a building's project is named after the building: that is how the land knows its slot is taken
	var what: String = String(at.get("what", "")) if d["fx"] == "plant" else String(d["p"].get("id", d["name"]))
	var job := {"pid": p.pid, "card": d["card"], "what": what, "rn": _rn_of(at), "tid": String(at.get("tid", "")),
		"link": String(at.get("link", "")), "arg": arg, "left": works, "total": works, "program": true}
	# set aside: it leaves the deck for good when the building is done
	p.completed_orders.append(d["card"])
	if e.eco != null:
		e.eco.project(p, job)
	else:
		job["id"] = s.next_id
		s.next_id += 1
		s.v66["projects"].append(job)
	_nation(p.pid)["programs"] = programs(p.pid)


## A project is paid for (called by e.eco.finish).
func finish(project: Dictionary) -> void:
	var p: PlayerState = s.players[int(project["pid"])]
	var d := data(String(project["card"]))
	if d.is_empty():
		return
	var arg: Dictionary = project.get("arg", {})
	if arg.get("plus", false):
		d = _improved(d)
	var i := p.completed_orders.find(d["card"])
	if i >= 0:
		p.completed_orders.remove_at(i)
	var rn := String(project.get("rn", ""))
	var lost: bool = rn != "" and int(s.regions[rn]["owner"]) != p.pid
	if not lost and _apply(p, d, arg):
		_after_play(p, d)
	else:
		p.discard.append(d["card"])   # nowhere left to stand it: the plans come back
	s.emit("project", {"pid": p.pid, "private": true, "at": String(project.get("tid", "")),
		"text": "%s: %s is %s." % [p.civ, d["name"], "lost with the land" if lost else "finished"]})


## A project's name in a target. Not its id: the id of one started this round differs between a plan and its replay.
static func job_ref(job: Dictionary) -> String:
	var where := String(job.get("tid", ""))
	for k: String in ["rn", "link"]:
		if where == "":
			where = String(job.get(k, ""))
	return "%s@%s" % [String(job.get("card", "")).trim_prefix("C:"), where]


## Works put into a project outside Upkeep (Public Works, a labour gang).
func add_works(job: Dictionary, n: int) -> void:
	job["left"] = maxi(0, int(job["left"]) - n)
	if int(job["left"]) > 0:
		return
	s.v66["projects"].erase(job)
	_nation(int(job["pid"]))["programs"] = programs(int(job["pid"]))
	finish(job)


# ================================================================== prices
func _price(p: PlayerState, d: Dictionary, at: Dictionary) -> Dictionary:
	var out := {}
	for k: String in d["price"]:
		out[k] = int(d["price"][k])
	var n := _nation(p.pid)
	match d["fx"]:
		"deposit":
			if d["p"]["mode"] == "level" and int(_site(String(at.get("tid", ""))).get("level", 0)) >= 2:
				out["Machines"] = int(out.get("Machines", 0)) + 1
		"plant":
			if int(n["marks"].get("plant", -1)) != s.turn and _backing(p.pid, "Industrialists"):
				out["works"] = int(out.get("works", 0)) - 1
		"settle":
			if _backing(p.pid, "Nobility"):
				out["works"] = int(out.get("works", 0)) - 1
		"raise", "engine":
			if _policy(p.pid, "conscription"):
				out["works"] = int(out.get("works", 0)) - 1
		"guards":
			out["Arms"] = _guard_count(p, d, int(at.get("army", -1)))
		"amnesty":
			if _backing(p.pid, "Crown") and not n["mods"].has("amnesty_used"):
				out.clear()
		"policy":
			if p.policies.has(d["seat"]):
				out["gold"] = int(out.get("gold", 0)) + int(Data66.table("policies").get("replace", 1))
			if _opposed(p.pid, "Crown"):
				out["gold"] = int(out.get("gold", 0)) + 1
	for k in out.keys():
		if int(out[k]) <= 0:
			out.erase(k)
	return out


## The part of a price taken at once: a project's Works are paid into it later.
func _now(p: PlayerState, d: Dictionary, price: Dictionary) -> Dictionary:
	var out := price.duplicate()
	if _is_project(p, d):
		out.erase("works")
	return out


func _can_pay(p: PlayerState, price: Dictionary) -> bool:
	return _missing(p, price).is_empty()


func _missing(p: PlayerState, price: Dictionary) -> Array:
	var out := []
	for k: String in price:
		var have: float = s.veil if k == "veil" else (p.works if k == "works" else (p.gold if k == "gold" else float(p.stock.get(k, 0))))
		if have < float(price[k]):
			out.append(good_name(k))
	return out


static func good_name(k: String) -> String:
	return {"works": "Works", "gold": "Gold", "Materiel": "Ore", "veil": "Veil"}.get(k, k)


func _pay(p: PlayerState, price: Dictionary) -> void:
	var goods := price.duplicate()
	if goods.has("veil"):
		if rules.veil != null:
			rules.veil.spend(int(goods["veil"]))
		else:
			s.veil = maxf(0.0, s.veil - float(goods["veil"]))
		goods.erase("veil")
	if goods.is_empty():
		return
	if e.eco != null:
		e.eco.pay(p, goods)
		return
	for k: String in goods:
		if k == "works":
			p.works -= float(goods[k])
		elif k == "gold":
			p.gold -= float(goods[k])
		else:
			p.stock[k] = float(p.stock.get(k, 0)) - float(goods[k])


## §14: a Reserve at 8 or less shows every Circle to everyone. Never on a planning copy.
func show_circles() -> void:
	if s.veil <= float(Data66.table("land").get("magic", {}).get("circles_shown", 8)):
		for tid: String in s.T:
			if s.T[tid].has("circle"):
				s.T[tid]["circle"]["found"] = true


## §14: a thin Veil costs a neighbour's mood; an opposed Clergy takes rites badly at home.
func _after_rite(p: PlayerState) -> void:
	_event(p.pid, "rite", {})
	# the Circles a thin Veil shows and the neighbour it unsettles wait for the round to resolve
	if not rules.planning:
		show_circles()
	if not rules.planning and s.veil <= 4.0:
		var near := []
		for rn: String in _own(p):
			for m: String in _adj(rn):
				if int(s.regions[m]["owner"]) != p.pid and s.v66["regions"].has(m) and not near.has(m):
					near.append(m)
		if not near.is_empty():
			near.sort()
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([s.secret_seed, s.turn, "rite", p.pid])
			_mood(near[rng.randi_range(0, near.size() - 1)], -1, "A rite thins the Veil")
	if _opposed(p.pid, "Clergy"):
		for rn: String in _own(p):
			_mood(rn, -1, "A rite the clergy condemn")


# ================================================================== targets
## Every way the card could be aimed by the rules alone, whatever it costs.
func _all(p: PlayerState, d: Dictionary) -> Array:
	var q: Dictionary = d["p"]
	var pid := p.pid
	var n := _nation(pid)
	var mods: Dictionary = n["mods"]
	var out := []
	match d["fx"]:
		"deposit":
			for tid: String in _lands(p, 1):
				var site := _site(tid)
				if site.get("good", "") == "":
					continue
				if (q["mode"] == "level" and int(site["level"]) < int(site["limit"])) \
						or (q["mode"] == "seam" and int(site["limit"]) < 3 and not _building(pid, d["card"], tid)):
					out.append({"tid": tid})
		"plant":
			for tid: String in _lands(p, 2):
				if _free(pid, tid) > 0:
					for id: String in PLANTS:
						out.append({"tid": tid, "what": id})
		"project":
			for job: Dictionary in _projects(pid):
				out.append({"what": job_ref(job)})
		"shift":
			for tid: String in _lands(p, 2):
				if _plants(tid).any(func(b): return b["state"] != "damaged") and not _site(tid)["mods"].has("shift"):
					out.append({"tid": tid})
		"refit":
			for tid: String in _lands(p, 2):
				for b: Dictionary in _plants(tid):
					if int(b["level"]) == 1 and int(_reg(s.T[tid]["h"]).get("stage", 0)) >= 3:
						out.append({"tid": tid, "name": b["id"], "what": "II"})
					for id: String in PLANTS:
						if id != b["id"]:
							out.append({"tid": tid, "name": b["id"], "what": id})
		"region_mod":
			for rn: String in _own(p):
				var r := _reg(rn)
				if _building(pid, d["card"], rn) or int(r.get("mods", {}).get(q["mod"], 0)) >= int(q["v"]):
					continue
				var fits := false
				match q["mod"]:
					"charcoal":
						var around: Array = [rn]
						if int(q["v"]) > 1:
							around += _adj(rn).filter(func(m): return int(s.regions[m]["owner"]) == pid)
						fits = around.any(func(m): return s.regions[m]["terr"].keys().any(func(t): return s.TT.get(t, "") == "forest"))
					"saving":
						fits = not _region_plants(rn).is_empty()
					"schools":
						fits = int(r.get("stage", 0)) >= 1
				if fits:
					out.append({"rn": rn})
		"nation_mod":
			if not mods.has(q["mod"]) and not _building(pid, d["card"], ""):
				out.append({})
		"combine":
			for rn: String in _own(p):
				if _reg(rn).get("mods", {}).has("combine") or _building(pid, d["card"], rn):
					continue
				var seen := {}
				for b: Dictionary in _region_plants(rn):
					seen[b["id"]] = int(seen.get(b["id"], 0)) + 1
				for id: String in seen:
					if seen[id] >= 2:
						out.append({"rn": rn, "what": id})
		"salvage":
			out.append({})
			for tid: String in _lands(p, 1):
				if _rich(tid):
					out.append({"tid": tid})
		"exhibition":
			if not _running(p).is_empty():
				out.append({})
		"building":
			var id: String = q["id"]
			for rn: String in _own(p):
				if int(_reg(rn).get("stage", 0)) < 1 or _has_build(rn, id) or _building(pid, d["card"], rn):
					continue
				if id == "depot" and rn == p.capital:
					continue
				for tid: String in _tids(rn):
					if not s.occ.has(tid) and _free(pid, tid) > 0 and (id != "port" or _coastal(tid)):
						out.append({"tid": tid})
		"garden":
			for rn: String in _own(p):
				if int(_reg(rn).get("stage", 0)) >= 1 and not _has_build(rn, "garden") and not _building(pid, d["card"], rn):
					out.append({"rn": rn})
		"settle":
			for rn: String in s.v66["regions"]:
				if _is_free(rn) and not _reg(rn).get("claims", []).has(pid) and _source(p, rn, int(q["n"])) != "":
					out.append({"rn": rn})
		"mood_up":
			var top := 3 if _policy(pid, "central_control") else 4
			var low: Array = _own(p).filter(func(rn): return int(_reg(rn)["mood"]) < top)
			out = _sets(low, int(q["n"])).map(func(a): return {"rns": a})
		"move":
			for a: String in _own(p):
				for b: String in _own(p):
					if a != b and _linked(a, b) and int(_reg(a)["people"]) >= 2 and _space(b) > 0:
						out.append({"rns": [a, b]})
		"invite":
			for b: String in _own(p):
				if _space(b) <= 0:
					continue
				for a: String in _adj(b):
					var r := _reg(a)
					if r.is_empty() or not _foreign(pid, a) or not _linked(a, b) or int(r["people"]) < 2:
						continue
					if (int(r.get("hungry", 0)) > 0 or int(r["mood"]) <= 1) and not _at_war(pid, int(s.regions[a]["owner"])):
						out.append({"rns": [a, b]})
		"link":
			out = _link_targets(p, q)
		"trade_mission":
			for c: Dictionary in s.v66["contracts"]:
				if (int(c["from"]) == pid or int(c["to"]) == pid) and int(c.get("extra", 0)) == 0 and not c.get("notice", false):
					out.append({"what": str(c["id"])})
		"exclusive":
			for c: Dictionary in s.v66["contracts"]:
				if int(c["to"]) == pid and not c.get("notice", false) and int(c.get("exclusive", -1)) < s.turn \
						and _trust(int(c["from"]), pid) >= 0:
					out.append({"what": str(c["id"])})
		"freight":
			if not mods.has("company") and not _building(pid, d["card"], ""):
				for key: String in s.v66["links"]:
					if _touches(key, pid) and int(s.v66["links"][key].get("bonus", 0)) == 0:
						out.append({"link": key})
		"smuggle":
			if not mods.has("smuggle"):
				out = GOODS.map(func(g): return {"good": g})
		"corner":
			if not mods.has("corner"):
				out = GOODS.map(func(g): return {"good": g})
		"raise":
			if e.war != null:
				for rn: String in _muster(p):
					for unit: String in q["units"]:
						out.append({"unit": unit, "rn": rn})
				if q.get("road", false):
					var roads := []
					for key: String in s.v66["links"]:
						if s.v66["links"][key]["kind"] == "track" and _touches(key, pid):
							roads.append(key)
					if not roads.is_empty():
						var with := []
						for at: Dictionary in out:
							for key: String in roads:
								with.append(at.merged({"link": key}))
						out = with
		"engine":
			if e.war != null and not _building(pid, d["card"], ""):
				out = _muster(p).map(func(rn): return {"rn": rn})
		"fort":
			for tid: String in _lands(p, 1):
				var f := _build_at(tid, "fort")
				if (not f.is_empty() and int(f["level"]) < 2) or (f.is_empty() and _free(pid, tid) > 0):
					out.append({"tid": tid})
		"army_mod":
			for a: Dictionary in _armies(pid):
				if not a.has(q["mod"]):
					out.append({"army": a["id"]})
		"hospital":
			var hurt: Array = _armies(pid).filter(func(a): return a["units"].any(func(u): return float(u["hp"]) < 10.0))
			for set_: Array in _sets(hurt.map(func(a): return a["id"]), int(q["n"])):
				out.append({"army": set_[0]} if set_.size() == 1 else {"army": set_[0], "what": str(set_[1])})
		"guards":
			for a: Dictionary in _armies(pid):
				if _guard_count(p, d, int(a["id"])) > 0:
					out.append({"army": a["id"]})
		"raid":
			for a: Dictionary in _armies(pid):
				if not a["units"].any(func(u): return u["t"] == _v4("Cavalry")):
					continue
				var at_rn: String = s.T[a["ter"]]["h"]
				var reach: Array = [at_rn] + _adj(at_rn)
				var cuts := []
				for key: String in s.v66["links"]:
					var l: Dictionary = s.v66["links"][key]
					if int(l.get("cut", -1)) < s.turn and (reach.has(l["a"]) or reach.has(l["b"])) \
							and (_hostile_to(pid, l["a"]) or _hostile_to(pid, l["b"])):
						cuts.append(key)
				for set_: Array in _sets(cuts, int(q["n"])):
					out.append({"army": a["id"], "link": set_[0]} if int(q["n"]) == 1 else {"army": a["id"], "links": set_})
		"mobilise":
			if _armies(pid).any(func(a): return a.get("reserve", false)):
				out.append({})
		"partisans":
			for rn: String in _own(p):
				for tid: String in _tids(rn):
					if s.occ.has(tid) and int(s.occ[tid]) != pid:
						out.append({"tid": tid})
		"bonds":
			out.append({})
		"envoy":
			var near: Array = _peoples(pid).filter(func(name): return int(s.v66["free"][name]["infl"][pid]) < 3)
			for set_: Array in _sets(near, int(q["n"])):
				out.append({"name": set_[0]} if set_.size() == 1 else {"name": set_[0], "what": set_[1]})
		"agents":
			var rivals := []
			for rn: String in s.v66["regions"]:
				var o := int(s.regions[rn]["owner"])
				if o >= 0 and o != pid and int(s.v66["agents"].get("%d|%s" % [pid, rn], -1)) < s.turn \
						and (_borders(pid, rn) or _seen(pid, rn)):
					rivals.append(rn)
			out = _sets(rivals, int(q["n"])).map(func(a): return {"rns": a})
		"amnesty":
			for rn: String in _own(p):
				if int(_reg(rn)["mood"]) <= 1:
					out.append({"rn": rn})
		"claim":
			for rn: String in s.v66["regions"]:
				var o := int(s.regions[rn]["owner"])
				if o >= 0 and o != pid and _borders(pid, rn) and int(s.v66["causes"].get("%d|%d" % [pid, o], -1)) < s.turn:
					out.append({"rn": rn})
		"guarantee":
			var guard: Array = mods.get("guard", [])
			var free := []
			for o: PlayerState in s.players:
				if o.pid != pid and not guard.has(o.pid):
					free.append(o.pid)
			free += _peoples(pid).filter(func(name): return not guard.has(name))
			for set_: Array in _sets(free, int(q["n"])):
				var at := {"pid": set_[0]} if set_[0] is int else {"name": set_[0]}
				if set_.size() > 1:
					at["what"] = str(set_[1])
				out.append(at)
		"sabotage":
			for rn: String in s.v66["regions"]:
				if int(s.v66["agents"].get("%d|%s" % [pid, rn], -1)) < s.turn or int(s.regions[rn]["owner"]) == pid:
					continue
				for tid: String in _tids(rn):
					if not _plants(tid).is_empty() and int(_site(tid)["mods"].get("stopped", -1)) < s.turn:
						out.append({"tid": tid})
				for key: String in s.v66["links"]:
					var l: Dictionary = s.v66["links"][key]
					if (l["a"] == rn or l["b"] == rn) and int(l.get("stopped", -1)) < s.turn and int(l.get("cut", -1)) < s.turn:
						out.append({"link": key})
		"mood_down":
			var weak := []
			for rn: String in s.v66["regions"]:
				var r := _reg(rn)
				var o := int(s.regions[rn]["owner"])
				if o >= 0 and o != pid and _borders(pid, rn) and int(r["mood"]) > 0 \
						and (int(r["mood"]) <= 1 or int(r.get("hungry", 0)) > 0 or _tids(rn).any(func(t): return s.occ.has(t))):
					weak.append(rn)
			out = _sets(weak, int(q["n"])).map(func(a): return {"rns": a})
		"reshuffle":
			var others := p.hand.duplicate()
			others.erase(d["card"])
			for mask in range(1, 1 << mini(others.size(), 8)):
				var pick := []
				for i in others.size():
					if mask & (1 << i):
						pick.append(others[i])
				out.append({"cards": pick})
		"congress":
			if e.pol != null and e.pol.has_method("congress") and s.players.any(func(o): return o.pid != pid and _at_war(pid, o.pid)):
				out.append({})
		"survey":
			var open: Array = s.v66["regions"].keys().filter(func(rn): return _scoutable(pid, rn))
			out = _sets(open, int(q["n"])).map(func(a): return {"rns": a})
		"expedition":
			var steps := _distances(p, int(q["range"]))
			for rn: String in steps:
				if _ruin(rn) and not s.stats.has("explored66|" + rn):
					out.append({"rn": rn})
		"prospect":
			for tid: String in _lands(p, 1):
				if n["orders"].any(func(o): return o["card"] == d["card"] and o["at"].get("tid", "") == tid):
					continue
				# an unknown Wonder or Circle is offered like any land: leaving it out would give it away
				if _site(tid).get("good", "") == "" and s.TTYPE.get(tid, "") == "" and GROUND.has(s.TT.get(tid, "")) \
						and not (s.wonders.has(tid) and s.wonders[tid]["found"]) and not circle_known(tid):
					out.append({"tid": tid})
		"almanac":
			if rules.won != null and s.wonders.values().any(func(w): return not w["found"]):
				out.append({})
		"restore":
			for tid: String in s.wonders:
				if _mine(p, tid) and s.wonders[tid]["found"] and not s.wonders[tid]["restored"] and not _building(pid, d["card"], tid):
					out.append({"tid": tid})
		"plenty":
			for tid: String in _lands(p, 1):
				if int(_site(tid).get("level", 0)) > 0 and not _site(tid)["mods"].has("plenty"):
					out.append({"tid": tid})
		"silence":
			for rn: String in _own(p):
				if int(_reg(rn)["mods"].get("silence", -1)) < s.turn:
					out.append({"rn": rn})
		"seal":
			for tid: String in s.T:
				if circle_known(tid) and _mine(p, tid) and not s.T[tid]["circle"].get("sealed", false) \
						and not _building(pid, d["card"], tid):
					out.append({"tid": tid})
		"relief":
			if _own(p).any(func(rn): return int(_reg(rn).get("hungry", 0)) > 0):
				out.append({})
		"policy":
			if p.policies.get(d["seat"], "") != d["id"]:
				out.append({})
	if rules.veil != null and int(d["price"].get("veil", 0)) > 0 and s.veil < float(d["price"]["veil"]):
		return []
	return out


func _link_targets(p: PlayerState, q: Dictionary) -> Array:
	var fit := []
	for key: String in s.v66["links"]:
		var l: Dictionary = s.v66["links"][key]
		if q["from"].has(l["kind"]) and (not q.get("river", false) or l.get("river", false)) and int(l.get("cut", -1)) < s.turn \
				and not _hostile_to(p.pid, l["a"]) and not _hostile_to(p.pid, l["b"]):
			fit.append(key)
	var mine: Array = fit.filter(func(k): return _touches(k, p.pid))
	var n := int(q["n"])
	if not q.get("connected", false):
		if n == 1:
			return mine.map(func(k): return {"link": k})
		return _sets(mine, n).map(func(a): return {"links": a})
	# a connected run that starts at home, grown one link at a time
	var found := {}
	var edge := []
	for k: String in mine:
		edge.append([k])
	var out := []
	while not edge.is_empty():
		var run: Array = edge.pop_back()
		var id := "+".join(run)
		if found.has(id):
			continue
		found[id] = true
		out.append({"links": run})
		if run.size() >= n:
			continue
		var ends := {}
		for k: String in run:
			ends[s.v66["links"][k]["a"]] = true
			ends[s.v66["links"][k]["b"]] = true
		for k: String in fit:
			if not run.has(k) and (ends.has(s.v66["links"][k]["a"]) or ends.has(s.v66["links"][k]["b"])):
				var more: Array = run + [k]
				more.sort()
				edge.append(more)
	return out


## The target that `at` names, or null. Keys a target does not have must be empty.
func _find(d: Dictionary, all: Array, at: Dictionary) -> Variant:
	var want := _plain(d, at)
	for t: Dictionary in all:
		if _plain(d, t) == want:
			return t
	return null


func _plain(d: Dictionary, at: Dictionary) -> String:
	var keys := at.keys().filter(func(k): return k != "plus" and str(at[k]) != "" and str(at[k]) != "[]")
	keys.sort()
	var out := []
	for k in keys:
		var v = at[k]
		if v is Array:
			v = v.map(func(x): return str(x))
			if ANY_ORDER.has(d["fx"]):
				v.sort()
		elif v is float:
			v = int(v)          # JSON brings whole numbers back as floats
		out.append("%s=%s" % [k, v])
	return ";".join(out)


# ================================================================== effects
## Carry the effect out. false: it could not happen, and nothing changed.
func _apply(p: PlayerState, d: Dictionary, at: Dictionary) -> bool:
	var q: Dictionary = d["p"]
	var pid := p.pid
	var n := _nation(pid)
	var mods: Dictionary = n["mods"]
	var tid := String(at.get("tid", ""))
	var rn := _rn_of(at)
	var link := String(at.get("link", ""))
	if rules.planning and LATER.has(d["fx"]):
		if d["fx"] == "expedition":
			s.stats["explored66|" + rn] = s.turn        # not offered a second time this round
		return true
	match d["fx"]:
		"deposit":
			var site := _site(tid)
			if q["mode"] == "seam":
				site["limit"] = int(site["limit"]) + 1
			site["level"] = mini(int(site["level"]) + 1, int(site["limit"]))
		"plant":
			if _free(pid, tid) <= 0:
				return false
			_add_build(tid, String(at["what"]), 1)
			_event(pid, "plant_built", {"tid": tid})
		"project":
			for job: Dictionary in _projects(pid):
				if job_ref(job) == String(at["what"]):
					add_works(job, int(q["n"]))
					return true
			return false
		"shift":
			_site(tid)["mods"]["shift"] = 1
			var content := int(_reg(rn)["mood"]) >= 3
			if not (q.get("spare_content", false) and content):
				_mood(rn, -1, "A second shift")
			if _opposed(pid, "Workers"):
				_mood(rn, -1, "The workers resent it")
			_event(pid, "second_shift", {"tid": tid})
		"refit":
			for b: Dictionary in _plants(tid):
				if b["id"] == at["name"]:
					if at["what"] == "II":
						b["level"] = 2
					else:
						b["id"] = at["what"]
					return true
			return false
		"region_mod":
			_reg(rn)["mods"][q["mod"]] = int(q["v"])
			if q["mod"] == "schools":
				_event(pid, "school", {"rn": rn})
		"nation_mod":
			mods[q["mod"]] = 1
		"combine":
			_reg(rn)["mods"]["combine"] = at["what"]
			for t: String in _tids(rn):
				if _plants(t).any(func(b): return b["id"] == at["what"]):
					_add_build(t, "combine", 1)
					break
		"salvage":
			_gain(p, "Materiel", int(q["rich"]) if tid != "" else int(q["n"]))
		"exhibition":
			p.gold += float(int(q["n"]) * _running(p).size())
			mods["exhibit"] = 1
		"building":
			if _free(pid, tid) <= 0:
				return false
			_add_build(tid, q["id"], int(q.get("level", 1)))
			if q["id"] == "housing":
				_event(pid, "housing", {"rn": rn})
		"garden":
			var home: Array = _tids(rn)
			_add_build(home[0], "garden", 1)
			if int(_reg(rn)["mood"]) < 3:
				_mood(rn, 3 - int(_reg(rn)["mood"]), "Garden towns")
		"settle":
			var from := _source(p, rn, int(q["n"]))
			if from == "":
				return false
			_people(from, -int(q["n"]))
			_people(rn, int(q["n"]))
			if not _reg(rn).has("claims"):
				_reg(rn)["claims"] = []
			_reg(rn)["claims"].append(pid)
			s.v66["claimed"].append([pid, rn])
		"mood_up":
			for r: String in at["rns"]:
				_mood(r, 1, "Harvest fair")
		"move":
			var a: String = at["rns"][0]
			var b: String = at["rns"][1]
			var k := mini(int(q["n"]), mini(int(_reg(a)["people"]) - 1, _space(b)))
			_people(a, -k)
			_people(b, k)
		"invite":
			var a: String = at["rns"][0]
			var b: String = at["rns"][1]
			var k := mini(int(q["n"]), mini(int(_reg(a)["people"]) - 1, _space(b)))
			_people(a, -k)
			_people(b, k)
			n["marks"]["abroad"] = int(n["marks"].get("abroad", 0)) + k
		"link":
			for key: String in at.get("links", [link]):
				_set_kind(key, q["to"])
		"trade_mission":
			for c: Dictionary in s.v66["contracts"]:
				if str(c["id"]) == String(at["what"]):
					c["extra"] = int(q["n"])
		"exclusive":
			for c: Dictionary in s.v66["contracts"]:
				if str(c["id"]) == String(at["what"]):
					c["exclusive"] = s.turn + int(q["rounds"]) - 1
					c["until"] = maxi(int(c["until"]), s.turn + int(q["rounds"]) - 1)
		"freight":
			# at once, or when the company is built
			mods["company"] = 1
			s.v66["links"][link]["bonus"] = int(s.v66["links"][link].get("bonus", 0)) + int(q["bonus"])
			_recap(link)
		"smuggle":
			mods["smuggle"] = {"good": at["good"], "n": int(q["n"])}
		"corner":
			mods["corner"] = {"good": at["good"], "until": s.turn + int(q["rounds"]) - 1}
		"raise":
			if not _raise(p, String(at["unit"]), rn, q.get("ready", false) or _backing(pid, "Army")):
				return false
			if link != "":
				_set_kind(link, "road")
		"engine":
			if not _raise(p, "Engine", rn, _backing(pid, "Army")):
				return false
			mods["engines"] = 1
		"fort":
			var f := _build_at(tid, "fort")
			if f.is_empty():
				_add_build(tid, "fort", 1)
			else:
				f["level"] = 2
		"army_mod":
			var a := _army(int(at["army"]))
			a[q["mod"]] = int(q["v"])
			if q.has("gun"):
				a["siege_gun"] = int(q["gun"])
		"hospital":
			var ids := [int(at["army"])]
			if at.has("what"):
				ids.append(int(at["what"]))
			for id: int in ids:
				for u: Dictionary in _army(id)["units"]:
					u["hp"] = minf(10.0, float(u["hp"]) + 5.0)
		"guards":
			var left := _guard_count(p, d, int(at["army"]))
			for u: Dictionary in _army(int(at["army"]))["units"]:
				if left > 0 and u["t"] == _v4("Infantry"):
					u["t"] = _v4("Guards")
					left -= 1
		"raid":
			for key: String in at.get("links", [link]):
				s.v66["links"][key]["cut"] = s.turn
				if e.war != null:
					for r: String in [s.v66["links"][key]["a"], s.v66["links"][key]["b"]]:
						if _hostile_to(pid, r):
							e.war.on_hostile(pid, int(s.regions[r]["owner"]))
		"mobilise":
			for a: Dictionary in _armies(pid):
				if a.get("reserve", false):
					a["reserve"] = false
					a["ready_at"] = s.turn
			for r: String in _own(p):
				_mood(r, -1, "General mobilisation")
				if _opposed(pid, "Workers"):
					_mood(r, -1, "The workers resent it")
			_event(pid, "mobilised", {})
		"partisans":
			# they rise on the occupied ground itself; failing room there, anywhere in the region
			for i in int(q["n"]):
				var asked := p.pending.size()
				var stood: bool = rules.war != null and not rules.war.add_unit(pid, tid, _v4("Militia")).is_empty()
				p.pending.resize(asked)          # a militia's captain is not chosen by popup
				if not stood and e.war != null:
					e.war.raise(p, "Militia", rn)
			_reg(rn)["mods"]["partisans"] = s.turn
		"bonds":
			p.gold += float(q["gold"])
			n["loans"].append([int(q["rounds"]), int(q["pay"])])
		"envoy":
			var both := [at["name"]]
			if at.has("what"):
				both.append(at["what"])
			for name: String in both:
				if e.pol != null:
					e.pol.add_influence(name, pid, 1)
				else:
					s.v66["free"][name]["infl"][pid] = mini(3, int(s.v66["free"][name]["infl"][pid]) + 1)
		"agents":
			for r: String in at["rns"]:
				s.v66["agents"]["%d|%s" % [pid, r]] = s.turn + int(q["rounds"]) - 1
			_look()
		"amnesty":
			_mood(rn, 2 - int(_reg(rn)["mood"]), "Amnesty")
			_event(pid, "amnesty", {"rn": rn})
		"claim":
			s.v66["causes"]["%d|%d" % [pid, int(s.regions[rn]["owner"])]] = s.turn + int(q["rounds"]) - 1
		"guarantee":
			# the list is shared with guarantees made by deal: only the card's own promises are replaced
			var guard: Array = mods.get("guard", []).duplicate()
			var own: Array = mods.get("guard_card", []).duplicate()
			var named := [int(at["pid"]) if at.has("pid") else at["name"]]
			if at.has("what"):
				var w: String = at["what"]
				named.append(int(w) if w.is_valid_int() else w)
			guard.append_array(named)
			own.append_array(named)
			# the newest promises stand; the card holds one, or two once improved
			while own.size() > int(q["n"]):
				guard.erase(own.pop_front())
			mods["guard"] = guard
			mods["guard_card"] = own
		"sabotage":
			if tid != "":
				_site(tid)["mods"]["stopped"] = s.turn
				if q.get("damage", false):
					_plants(tid)[0]["state"] = "damaged"
			else:
				s.v66["links"][link]["stopped"] = s.turn
				if q.get("damage", false):
					s.v66["links"][link]["cut"] = s.turn + 1
		"mood_down":
			for r: String in at["rns"]:
				_mood(r, -1, "Pamphlets")
		"reshuffle":
			var count := 0
			for c: String in at["cards"]:
				if p.hand.has(c):
					p.hand.erase(c)
					p.discard.append(c)
					count += 1
			mods["reshuffled"] = s.turn
			if e.deck != null:
				e.deck.draw(p, count)
		"congress":
			if e.pol == null or not e.pol.has_method("congress"):
				return false
			e.pol.congress(pid)
		"survey":
			for r: String in at["rns"]:
				_reveal(pid, r)
				for t: String in _tids(r):
					_discover(pid, t)
				var lead := _lead(p, r)
				n["leads"].append({"card": lead[0], "why": "The survey of %s found %s" % [Names.place(r), lead[1]], "at": r})
				_event(pid, "survey", {"rn": r})
				s.emit("survey", {"pid": pid, "private": true, "at": r,
					"text": "The survey of %s reports a lead for %s." % [Names.place(r), lead[0]]})
		"expedition":
			_reveal(pid, rn)
			s.stats["explored66|" + rn] = s.turn
			p.pending.append({"kind": "find66", "rn": rn, "options": _finds(p, rn)})
		"prospect":
			if _hidden(tid):
				_discover(pid, tid)
				return true
			var site := _site(tid)
			site["good"] = GROUND[s.TT[tid]]
			site["level"] = 1
			site["limit"] = int(q["limit"])
		"almanac":
			rules.won.reveal(p, 1)
		"restore":
			s.wonders[tid]["restored"] = true
			_event(pid, "wonder", {"tid": tid})
		"plenty":
			_site(tid)["mods"]["plenty"] = int(q["n"])
		"silence":
			_reg(rn)["mods"]["silence"] = s.turn + int(q["rounds"]) - 1
		"seal":
			s.T[tid]["circle"]["sealed"] = true
			s.veil += float(q["veil"])
			_event(pid, "circle_sealed", {"tid": tid})
		"relief":
			_gain(p, "Grain", int(q["n"]))
		"policy":
			var old: String = p.policies.get(d["seat"], "")
			p.policies[d["seat"]] = d["id"]
			if old == "emergency":
				for est_: String in n["stance"]:
					n["stance"][est_] = maxi(-1, int(n["stance"][est_]) - 1)
			_event(pid, "policy", {"id": d["id"]})
	return true


# ================================================================== before and after
## Try the effect on a copy of the game and read off what is different.
func _preview(p: PlayerState, d: Dictionary, at: Dictionary, out: Dictionary) -> void:
	var copy: Rules = Snapshot.clone_rules(rules)
	var cp: PlayerState = copy.s.players[p.pid]
	copy.planning = true          # a quote uncovers no more than the order does
	var cards = copy.v66.cards
	var before: Dictionary = cards._measure(cp, d, at)
	cards._apply(cp, d, at)
	var after: Dictionary = cards._measure(cp, d, at)
	for key: String in after:
		var was: Variant = before.get(key, [after[key][0], 0 if after[key][1] is int else "none"])[1]
		var now: Variant = after[key][1]
		if str(was) == str(now):
			continue
		var label: String = after[key][0]
		out["before"].append("%s: %s" % [label, was])
		out["after"].append("%s → %s %s" % [was, now, label])
		if key.begins_with("jobs|") and int(now) > int(was):
			var k := int(now) - int(was)
			out["after"].append("Uses %d worker%s" % [k, "" if k == 1 else "s"])
	# a second shift only shows at Upkeep: say what the extra batch takes and makes
	if d["fx"] == "shift" and not _plants(String(at["tid"])).is_empty():
		var batch: Dictionary = Data66.table("economy").get("plants", {}).get(_plants(at["tid"])[0]["id"], {})
		if not batch.is_empty():
			out["after"].append("%s → %s this Upkeep" % [_goods_words(batch["in"]), _goods_words(batch["out"])])
	out["marks"] = _marks(d, at, out, before, after)
	copy.dispose()
	if LATER.has(d["fx"]):
		out["after"].append(LATER[d["fx"]])
	var left: float = s.veil - float(out["price"].get("veil", 0))
	if out["price"].has("veil"):
		if s.veil > float(Data66.table("land").get("magic", {}).get("circles_shown", 8)) \
				and left <= float(Data66.table("land").get("magic", {}).get("circles_shown", 8)):
			out["after"].append("Every Circle shows when the round resolves")
		if left <= 4.0:
			out["after"].append("A neighbour's mood falls when the round resolves")
	# what only shows at Upkeep or is hidden in a rule is said in the card's own printed words
	if out["after"].is_empty():
		out["after"].append(d["effect"] if not d.get("plus_on", false) or d.get("improved", "–") == "–" else "%s (%s)" % [d["effect"], d["improved"]])
	if d["fx"] in ["raise", "engine"] and at.get("unit", "") != "Militia":
		out["after"].append("Uses 1 person")
	if _is_project(p, d):
		out["after"].append("Project: %d Works, paid at Upkeep" % int(out["price"].get("works", 0)))


## The few results worth seeing, from the same measures as "after". What the option's name, the price or "uses" already
## says is left out. Also sets out["uses"].
func _marks(d: Dictionary, at: Dictionary, out: Dictionary, before: Dictionary, after: Dictionary) -> Array:
	var found: Array = []                 # [rank, order, mark]
	var add := func(rank: int, icon: String, text: String, tone: int, tip: String) -> void:
		for x: Array in found:
			if x[2]["icon"] == icon and x[2]["text"] == text:
				if not String(x[2]["tip"]).contains(tip):
					x[2]["tip"] += "\n" + tip
				return
		found.append([rank, found.size(), {"icon": icon, "text": text, "tone": tone, "tip": tip}])
	var signed := func(n: int) -> String: return "+%d" % n if n > 0 else "−%d" % -n

	var net := {}          # good -> change each round, free people's Works with it
	var net_tips := {}
	var uses := 0
	var rns := {}
	for key: String in after:
		var part: PackedStringArray = key.split("|")
		var now: Variant = after[key][1]
		var was: Variant = before.get(key, [after[key][0], 0 if now is int else "none"])[1]
		if str(was) == str(now):
			continue
		var tip := "%s → %s %s" % [was, now, after[key][0]]
		var up: int = int(now) - int(was) if now is int else 0
		var tone := 1 if up > 0 else -1
		match part[0]:
			"make", "hands":
				var g: String = part[1] if part[0] == "make" else "works"
				net[g] = int(net.get(g, 0)) + up
				net_tips[g] = (String(net_tips[g]) + "\n" if net_tips.has(g) else "") + tip
			"jobs":
				uses += up
			"units":
				var unit := ""
				for k: String in UNIT_ICON:
					if _v4(k) == part[2]:
						unit = k
				add.call(3, UNIT_ICON.get(unit, "men"), signed.call(up), tone, tip)
			"hurt":
				add.call(4, "men", "%d healed" % -up, 1, tip)
			"people", "mood":
				rns[part[1]] = true
			"level":
				add.call(6, "develop", ROMAN[clampi(int(now), 0, 8)], tone, tip)
			"limit":
				add.call(7, "upgrade", ROMAN[clampi(int(now), 0, 8)], tone, tip)
			"good":
				var icon := "land"
				for g: String in GOODS:
					if good_name(g) == now:
						icon = MARK_ICON.get(g, "land")
				add.call(8, icon, String(now), 1, tip)
			"builds":
				if not d["fx"] in ["plant", "building"]:
					var old: Array = String(was).split(", ")
					var said: String = ", ".join(Array(String(now).split(", ")).filter(func(x): return not old.has(x)))
					var harmed := String(now).contains("(damaged)")
					if harmed != String(was).contains("(damaged)"):
						add.call(9, "develop", "damaged" if harmed else "repaired", -1 if harmed else 1, tip)
					elif d["fx"] == "fort":
						add.call(9, "walls", "II" if said.ends_with(" II") else "I", 1, tip)
					elif said != "" and said != "none":
						add.call(9, "develop", said, 0, tip)
			"kind":
				var cut := String(now) == "cut"
				add.call(10, "cutoff" if cut else ("railway" if String(now) == "Rail" else "route"), String(now), -1 if cut else 1, tip)
			"cap":
				add.call(11, "trade", "%s→%s" % [was, now], tone, tip)
			"room":
				add.call(12, "house", signed.call(up), tone, tip)
			"stage":
				add.call(14, "claim", String(now), 1, tip)
			"stock", "gold", "veil":
				var paid := int(out["now"].get(part[1] if part[0] == "stock" else part[0], 0))
				if up != -paid:
					var icon: String = MARK_ICON.get(part[1], "land") if part[0] == "stock" else part[0]
					add.call(15 if part[0] == "stock" else 16, icon, signed.call(up), tone, tip)
			"contract":
				add.call(18, "trade", signed.call(up), tone, tip)
			"reserve":
				if before.has(key) or now != "ready":          # a newly raised army is ready: nothing to say
					add.call(18, "timer", String(now), 1, tip)
			"boost":
				add.call(18, "move", signed.call(up), tone, tip)
			"siege":
				add.call(18, "walls", "−%d" % int(now), 1, tip)
			"infl":
				add.call(19, "favour", signed.call(up), tone, tip)
			"project":
				add.call(20, "plans", signed.call(up), 1, tip)
			"policy":
				add.call(21, "estates", String(now), 0, tip)
	for key: String in before:
		if key.begins_with("project|") and not after.has(key):
			add.call(20, "plans", "done", 1, "%s: finished" % String(before[key][0]).trim_prefix("Works still needed for "))

	for g: String in ["works"] + GOODS:
		var n := int(net.get(g, 0))
		if n != 0:
			add.call(1 if n > 0 else 17, MARK_ICON.get(g, "land"), signed.call(n), 1 if n > 0 else -1, net_tips[g])

	uses = maxi(0, uses)
	if d["fx"] in ["raise", "engine"] and at.get("unit", "") != "Militia":
		uses += 1
	out["uses"] = uses

	# people and mood, region by region; several regions that move alike make one mark
	for rn: String in rns:
		for what: String in ["people", "mood"]:
			var key := "%s|%s" % [what, rn]
			if not after.has(key) or not before.has(key) or str(before[key][1]) == str(after[key][1]):
				continue
			var tip := "%s → %s %s" % [before[key][1], after[key][1], after[key][0]]
			if what == "people":
				var k := int(after[key][1]) - int(before[key][1])
				if k != -uses:
					add.call(5, "people", signed.call(k), 1 if k > 0 else -1, tip)
			else:
				var k: int = MOODS.find(after[key][1]) - MOODS.find(before[key][1])
				add.call(13, "morale", String(after[key][1]) if rns.size() == 1 else signed.call(k), 1 if k > 0 else -1, tip)

	var fx := String(d["fx"])
	var brings := fx
	if fx in ["region_mod", "nation_mod", "army_mod"]:
		brings = String(d["p"].get("mod", ""))
	elif fx == "building":
		brings = String(d["p"].get("id", ""))
	if SHORT.has(brings):
		var short: Array = SHORT[brings]
		var words: String = short[1]
		if words.contains("%d"):
			words = words % int(d["p"].get("holds", 0))
		add.call(22, short[0], words, short[2], String(d["effect"]))
	# a second shift only shows at Upkeep: what the extra batch takes and makes
	if fx == "shift" and not _plants(String(at.get("tid", ""))).is_empty():
		var batch: Dictionary = Data66.table("economy").get("plants", {}).get(_plants(at["tid"])[0]["id"], {})
		for side: Array in [["out", 1, -1], ["in", -1, 0]]:
			for g: String in batch.get(side[0], {}):
				found.append([side[2], found.size(), {"icon": MARK_ICON.get(g, "land"),
					"text": signed.call(int(side[1]) * int(batch[side[0]][g])), "tone": side[1], "tip": out["after"][-1]}])
	# what the new batches take each round; a refit nets the old plant against the new
	if fx in ["plant", "refit"]:
		var recipes: Dictionary = Data66.table("economy").get("plants", {})
		var tid := String(at.get("tid", ""))
		var takes := {}          # good -> more of it used each round
		var changes: Array = []          # [plant, batches]
		if fx == "plant":
			changes.append([String(at.get("what", "")), 1])
		else:
			for b: Dictionary in _plants(tid):
				if b["id"] != String(at.get("name", "")):
					continue
				if String(at.get("what", "")) == "II":
					changes.append([b["id"], 1])
				else:
					var n: int = int(b.get("level", 1)) if int(_reg(s.T[tid]["h"]).get("stage", 0)) >= 3 else 1
					changes.append([String(at.get("what", "")), n])
					changes.append([b["id"], -n])
				break
		for c: Array in changes:
			var batch: Dictionary = recipes.get(c[0], {}).get("in", {})
			for g: String in batch:
				takes[g] = int(takes.get(g, 0)) + int(c[1]) * int(batch[g])
		for g: String in GOODS:
			var n := int(takes.get(g, 0))
			if n != 0:
				add.call(2, MARK_ICON.get(g, "land"), signed.call(-n), 0,
					"Uses %d %s %s each round it runs" % [absi(n), "more" if n > 0 else "less", good_name(g)] if fx == "refit"
					else "Uses %d %s each round it runs" % [n, good_name(g)])
	if SHORT_LATER.has(fx):
		add.call(23, SHORT_LATER[fx][0], SHORT_LATER[fx][1], 0, LATER[fx])
	# the two warnings of a thinning Veil, never pushed out of sight
	if out["price"].has("veil"):
		var shown := float(Data66.table("land").get("magic", {}).get("circles_shown", 8))
		var left: float = s.veil - float(out["price"]["veil"])
		if s.veil > shown and left <= shown:
			add.call(-2, "veil", "every Circle shows", -1, "Every Circle shows when the round resolves")
		if left <= 4.0:
			add.call(-2, "veil", "neighbour's mood falls", -1, "A neighbour's mood falls when the round resolves")

	found.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var marks: Array = found.map(func(x): return x[2])
	if fx in ["plant", "refit"] and marks.size() > 5:
		marks.resize(5)
	# nothing to measure: that it builds, or the start of the card's printed words
	if marks.is_empty():
		var effect := String(d["effect"]).trim_suffix(".")
		var words: PackedStringArray = effect.split(" ")
		if fx in ["plant", "building", "fort"]:
			marks.append({"icon": "develop", "text": "build", "tone": 1, "tip": String(d["effect"])})
		else:
			marks.append({"icon": "card", "text": effect if words.size() <= 6 else " ".join(words.slice(0, 5)) + "…",
				"tone": 0, "tip": String(d["effect"])})
	return marks


## {key: [words, value]} of everything a card aimed at `at` could change.
func _measure(p: PlayerState, d: Dictionary, at: Dictionary) -> Dictionary:
	var m := {"gold": ["Gold", int(p.gold)], "veil": ["Veil", int(maxf(0.0, s.veil))]}
	for g: String in GOODS:
		m["stock|" + g] = [good_name(g) + " in store", int(p.stock.get(g, 0))]
	var rns := []
	for r in [_rn_of(at)] + at.get("rns", []):
		if r != "" and s.v66["regions"].has(r):
			rns.append(r)
	if d["fx"] in ["mobilise", "policy"]:
		rns = _own(p)
	for rn: String in rns:
		var r := _reg(rn)
		var where := " in " + Names.place(rn)
		m["people|" + rn] = ["people" + where, int(r.get("people", 0))]
		m["mood|" + rn] = ["mood" + where, MOODS[clampi(int(r.get("mood", 2)), 0, 4)]]
		m["stage|" + rn] = ["stage" + where, STAGES[clampi(int(r.get("stage", 0)), 0, 3)]]
		if e.land != null:
			m["room|" + rn] = ["room" + where, int(e.land.room(rn))]
		if e.eco != null and int(s.regions[rn]["owner"]) == p.pid:
			var made: Dictionary = e.eco.out(rn)
			for g: String in ["works"] + GOODS:
				m["make|%s|%s" % [g, rn]] = [good_name(g) + " each round" + where, int(made.get(g, 0))]
			var j: Dictionary = e.eco.jobs(rn)
			m["jobs|" + rn] = ["jobs" + where, _count(j.get("deposits", 0)) + _count(j.get("plants", 0))]
			m["hands|" + rn] = ["Works from free people" + where, int(j.get("works", 0))]
	var tid := String(at.get("tid", ""))
	if tid != "" and s.v66["sites"].has(tid):
		var site := _site(tid)
		var name := Names.territory(s, tid)
		m["level|" + tid] = ["deposit level at " + name, int(site.get("level", 0))]
		m["limit|" + tid] = ["deposit limit at " + name, int(site.get("limit", 0))]
		m["good|" + tid] = ["deposit at " + name, good_name(site["good"]) if site.get("good", "") != "" else "none"]
		var built := []
		for b: Dictionary in site.get("builds", []):
			var id: String = b["id"]
			built.append(PLANT_NAMES.get(id, id.capitalize()) + (" II" if int(b["level"]) > 1 else "") + (" (damaged)" if b["state"] == "damaged" else ""))
		m["builds|" + tid] = ["buildings at " + name, ", ".join(built) if not built.is_empty() else "none"]
	for key: String in at.get("links", [at.get("link", "")]):
		if s.v66["links"].has(key):
			var l: Dictionary = s.v66["links"][key]
			var name := "%s – %s" % [Names.place(l["a"]), Names.place(l["b"])]
			m["kind|" + key] = ["link " + name, "cut" if int(l.get("cut", -1)) >= s.turn else String(l["kind"]).capitalize()]
			m["cap|" + key] = ["goods a round on " + name, _cap(key)]
	for a: Dictionary in _armies(p.pid):
		var count := {}
		var hurt := 0
		for u: Dictionary in a["units"]:
			count[u["t"]] = int(count.get(u["t"], 0)) + 1
			hurt += 1 if float(u["hp"]) < 10.0 else 0
		for t: String in count:
			m["units|%s|%s" % [a["id"], t]] = [t, count[t]]
		m["hurt|%s" % a["id"]] = ["hurt units", hurt]
		m["reserve|%s" % a["id"]] = ["army", "in reserve" if a.get("reserve", false) else "ready"]
		m["boost|%s" % a["id"]] = ["extra march", int(a.get("boost", 0))]
		m["siege|%s" % a["id"]] = ["Fort levels ignored", int(a.get("siege_train", 0))]
	for c: Dictionary in s.v66["contracts"]:
		if str(c["id"]) == String(at.get("what", "")):
			m["contract"] = ["units a round on the contract", int(c["n"]) + int(c.get("extra", 0))]
	for job: Dictionary in _projects(p.pid):
		m["project|" + job_ref(job)] = ["Works still needed for " + String(job["card"]).trim_prefix("C:"), int(job["left"])]
	for name: String in s.v66["free"]:
		m["infl|" + name] = ["influence with " + name, int(s.v66["free"][name]["infl"][p.pid])]
	for seat: String in p.policies:
		m["policy|" + seat] = [seat + " policy", String(p.policies[seat]).capitalize()]
	return m


func _goods_words(goods: Dictionary) -> String:
	return " + ".join(goods.keys().map(func(k): return "%d %s" % [int(goods[k]), good_name(k)]))


func _count(v: Variant) -> int:
	return v.size() if v is Array or v is Dictionary else int(v)


# ================================================================== paths to a card
## Could p use this card within two rounds: somewhere to aim it, and the price within reach? `flow` is p's forecast.
func usable_soon(p: PlayerState, name: String, flow: Dictionary = {}) -> bool:
	var d := data_for(p, name)
	if d.is_empty():
		return false
	var all := _all(p, d)
	# a card that swaps cards always has others beside it
	if d["fx"] == "reshuffle":
		return true
	if all.is_empty():
		return false
	if flow.is_empty() and e.eco != null:
		flow = e.eco.forecast(p.pid)
	for at: Dictionary in all:
		var ok := true
		var price := _now(p, d, _price(p, d, at))
		for k: String in price:
			var have := 0.0
			match k:
				"veil":
					have = s.veil
				"works":
					have = 2.0 * maxf(p.works, _num(flow.get("works", 0)))
				"gold":
					have = p.gold + 2.0 * maxf(0.0, _num(flow.get("gold", 0)))
				_:
					have = float(p.stock.get(k, 0)) + 2.0 * _num(flow.get("goods", {}).get(k, {}).get("make", 0))
			if have < float(price[k]):
				ok = false
		if ok:
			return true
	return false


func _num(v: Variant) -> float:
	if v is Dictionary:
		return float(v.get("make", v.get("in", 0)))
	return float(v)


## A Circle is known once found, or to everyone while the Veil is thin.
func circle_known(tid: String) -> bool:
	return s.T.get(tid, {}).has("circle") and (bool(s.T[tid]["circle"].get("found", false)) \
			or (not rules.planning and s.veil <= float(Data66.table("land").get("magic", {}).get("circles_shown", 8))))


func _hidden(tid: String) -> bool:
	return (s.wonders.has(tid) and not s.wonders[tid]["found"]) or (s.T[tid].has("circle") and not circle_known(tid))


func _discover(pid: int, tid: String) -> void:
	if s.wonders.has(tid) and rules.won != null:
		rules.won.find(tid, pid)
	if s.T[tid].has("circle") and not s.T[tid]["circle"]["found"]:
		s.T[tid]["circle"]["found"] = true
		s.emit("circle", {"pid": pid, "text": "%s finds the %s in %s" % [s.players[pid].civ, s.T[tid]["circle"]["name"], Names.territory(s, tid)]})


## [card, what was found] for a survey of rn.
func _lead(p: PlayerState, rn: String) -> Array:
	var tids := _tids(rn)
	var o := int(s.regions[rn]["owner"])
	if tids.any(func(t): return s.wonders.has(t) and s.wonders[t]["found"]):
		return ["Restore a Wonder", "a Wonder"]
	if tids.any(func(t): return circle_known(t)):
		return ["Seal the Circle", "a stone circle"]
	if _ruin(rn):
		return ["Far Expedition", "old ruins"]
	if o >= 0 and o != p.pid:
		return ["Press a Claim", "an old frontier"]
	if tids.any(func(t): return _site(t).get("good", "") == "Fuel"):
		return ["Deep Seam", "coal"]
	for key: String in s.v66["links"]:
		var l: Dictionary = s.v66["links"][key]
		if l.get("river", false) and l["kind"] == "track" and (l["a"] == rn or l["b"] == rn):
			return ["River Barges", "a navigable river"]
	if tids.any(func(t): return _coastal(t)):
		return ["Port Works", "a harbour site"]
	if tids.any(func(t): return s.TT.get(t, "") == "forest"):
		return ["Charcoal Process", "deep woods"]
	if tids.any(func(t): return _site(t).get("good", "") == "Materiel"):
		return ["Salvage", "old workings"]
	return ["Settlement Charter", "open land"]


## Far Expedition: two finds to choose from.
func _finds(p: PlayerState, rn: String) -> Array:
	var pool := [{"words": "A buried treasury: 5 Gold", "give": {"gold": 5}}, {"words": "Old engines: 2 Machines", "give": {"Machines": 2}},
		{"words": "A sealed armoury: 2 Arms", "give": {"Arms": 2}}, {"words": "Dressed stone and iron: 3 Ore", "give": {"Materiel": 3}},
		{"words": "Silver plate: 3 Luxuries", "give": {"Luxuries": 3}}]
	# a find that points at a card is only offered while the card can still be used
	if s.veil >= 1.0:
		pool.append({"words": "A rite of plenty", "lead": "Rite of Plenty"})
	if s.wonders.values().any(func(w): return not w["found"]):
		pool.append({"words": "A surveyor's almanac", "lead": "Old Almanac"})
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn, "find", p.pid, rn])
	var out := []
	for i in 2:
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


# ================================================================== reading the map
func _nation(pid: int) -> Dictionary:
	return s.v66["nations"][pid]


func _reg(rn: String) -> Dictionary:
	return s.v66["regions"].get(rn, {})


func _site(tid: String) -> Dictionary:
	return s.v66["sites"].get(tid, {})


func _tids(rn: String) -> Array:
	var out: Array = s.regions[rn]["terr"].keys()
	out.sort()
	return out


func _rn_of(at: Dictionary) -> String:
	if String(at.get("rn", "")) != "":
		return at["rn"]
	var tid := String(at.get("tid", ""))
	return String(s.T[tid]["h"]) if s.T.has(tid) else ""


func _own(p: PlayerState) -> Array:
	return Array(s.owned_names(p.pid)).filter(func(rn): return s.v66["regions"].has(rn))


func _mine(p: PlayerState, tid: String) -> bool:
	return s.T.has(tid) and int(s.regions[s.T[tid]["h"]]["owner"]) == p.pid and not s.occ.has(tid)


## p's own unoccupied territories in regions of at least this stage.
func _lands(p: PlayerState, stage: int) -> Array:
	var out := []
	for rn: String in _own(p):
		if int(_reg(rn).get("stage", 0)) >= stage:
			out.append_array(_tids(rn).filter(func(t): return not s.occ.has(t) and s.v66["sites"].has(t)))
	return out


func _adj(rn: String) -> Array:
	var near: Array = e.land.neighbours(rn) if e.land != null else s.regions[rn]["adj"]
	return near.filter(func(m): return s.regions.has(m))


func _borders(pid: int, rn: String) -> bool:
	return _adj(rn).any(func(m): return int(s.regions[m]["owner"]) == pid)


func _is_free(rn: String) -> bool:
	return int(s.regions[rn]["owner"]) < 0 and String(s.regions[rn].get("npc", "")) == "" and int(_reg(rn).get("stage", 0)) == 0


func _foreign(pid: int, rn: String) -> bool:
	var o := int(s.regions[rn]["owner"])
	return o != pid and (o >= 0 or String(s.regions[rn].get("npc", "")) != "")


func _source(p: PlayerState, rn: String, n: int) -> String:
	var best := ""
	for m: String in _adj(rn):
		if int(s.regions[m]["owner"]) == p.pid and int(_reg(m).get("people", 0)) > n \
				and (best == "" or int(_reg(m)["people"]) > int(_reg(best)["people"])):
			best = m
	return best


func _key(a: String, b: String) -> String:
	return "%s|%s" % [a, b] if a < b else "%s|%s" % [b, a]


func _linked(a: String, b: String) -> bool:
	var l: Dictionary = s.v66["links"].get(_key(a, b), {})
	return not l.is_empty() and int(l.get("cut", -1)) < s.turn


func _touches(key: String, pid: int) -> bool:
	var l: Dictionary = s.v66["links"][key]
	return int(s.regions[l["a"]]["owner"]) == pid or int(s.regions[l["b"]]["owner"]) == pid


func _cap(key: String) -> int:
	if e.eco != null:
		return int(e.eco.cap(key))
	var l: Dictionary = s.v66["links"][key]
	return {"track": 2, "barge": 4, "road": 4, "sea": 5, "rail": 8}[l["kind"]] + int(l.get("bonus", 0))


func _recap(key: String) -> void:
	s.v66["links"][key]["cap"] = _cap(key)


func _set_kind(key: String, kind: String) -> void:
	s.v66["links"][key]["kind"] = kind
	_recap(key)


func _space(rn: String) -> int:
	var room: int = int(e.land.room(rn)) if e.land != null else 99
	return maxi(0, room - int(_reg(rn).get("people", 0)))


func _people(rn: String, n: int) -> void:
	if e.land != null:
		e.land.add_people(rn, n)
	else:
		_reg(rn)["people"] = maxi(0, int(_reg(rn).get("people", 0)) + n)


func _mood(rn: String, step: int, why: String) -> void:
	if e.land != null:
		e.land.mood(rn, step, why)
	else:
		var r := _reg(rn)
		r["mood"] = clampi(int(r["mood"]) + step, 0, 4)
		r["why"].append([why, step])


func _free(pid: int, tid: String) -> int:
	var site := _site(tid)
	if site.is_empty():
		return 0
	var free: int
	if e.land != null:
		free = int(e.land.free_slots(tid))
	else:
		free = int(site.get("slots", 1)) - site.get("builds", []).filter(func(b): return not NO_SLOT.has(b["id"])).size()
	# the land counts what is being built, but not a second building of a kind that already stands
	for job: Dictionary in s.v66["projects"]:
		if int(job["pid"]) == pid and job.get("tid", "") == tid and (e.land == null or not _build_at(tid, String(job.get("what", ""))).is_empty()) \
				and data(String(job.get("card", ""))).get("fx", "") in ["plant", "building"]:
			free -= 1
	return maxi(0, free)


func _add_build(tid: String, id: String, level: int) -> void:
	_site(tid)["builds"].append({"id": id, "level": level, "state": "ok", "why": "", "ran": 0})


func _build_at(tid: String, id: String) -> Dictionary:
	for b: Dictionary in _site(tid).get("builds", []):
		if b["id"] == id:
			return b
	return {}


func _has_build(rn: String, id: String) -> bool:
	return _tids(rn).any(func(t): return not _build_at(t, id).is_empty())


func _plants(tid: String) -> Array:
	return _site(tid).get("builds", []).filter(func(b): return PLANTS.has(b["id"]))


func _region_plants(rn: String) -> Array:
	var out := []
	for tid: String in _tids(rn):
		out.append_array(_plants(tid))
	return out


## The kinds of plant p has running.
func _running(p: PlayerState) -> Dictionary:
	var out := {}
	for tid: String in _lands(p, 2):
		for b: Dictionary in _plants(tid):
			if b["state"] == "ok":
				out[b["id"]] = true
	return out


func _projects(pid: int) -> Array:
	return s.v66["projects"].filter(func(j): return int(j["pid"]) == pid and int(j["left"]) > 0)


## Is pid already building this card there ("" = anywhere)?
func _building(pid: int, card: String, where: String) -> bool:
	for j: Dictionary in s.v66["projects"]:
		if int(j["pid"]) == pid and j.get("card", "") == card and (where == "" or j.get("rn", "") == where or j.get("tid", "") == where):
			return true
	return false


func _ruin(rn: String) -> bool:
	return bool(s.regions[rn].get("ruins", false)) or _tids(rn).any(func(t): return s.TTYPE.get(t, "") == "Ruin")


func _rich(tid: String) -> bool:
	return s.TTYPE.get(tid, "") == "Ruin" or bool(s.regions[s.T[tid]["h"]].get("ruins", false)) or s.stats.has("battle|" + tid)


func _coastal(tid: String) -> bool:
	var mh: MiniHex = s.mhex
	for i in mh.hexes_of.get(tid, []):
		for k in MiniHex.neighbours(mh.keys[i]):
			var j: int = mh.index.get(k, -1)
			if j >= 0 and mh.sea_of.values().any(func(hexes): return hexes.has(j)):
				return true
	return false


func _seen(pid: int, rn: String) -> bool:
	var mem: Dictionary = s.explored.get(pid, {})
	return _tids(rn).any(func(t): return s.mhex.hexes_of.get(t, []).any(func(i): return mem.has(s.mhex.keys[i])))


## Next to what pid sees, and not yet seen all over.
func _scoutable(pid: int, rn: String) -> bool:
	if int(s.regions[rn]["owner"]) == pid:
		return false
	var mem: Dictionary = s.explored.get(pid, {})
	var whole := _tids(rn).all(func(t): return s.mhex.hexes_of.get(t, []).all(func(i): return mem.has(s.mhex.keys[i])))
	return not whole and _adj(rn).any(func(m): return int(s.regions[m]["owner"]) == pid or _seen(pid, m))


func _reveal(pid: int, rn: String) -> void:
	var mem: Dictionary = s.explored.get_or_add(pid, {})
	for tid: String in _tids(rn):
		for i in s.mhex.hexes_of.get(tid, []):
			mem[s.mhex.keys[i]] = true
	_look()


func _look() -> void:
	if rules.war != null:
		rules.war.seen.clear()


func _distances(p: PlayerState, limit: int) -> Array:
	var seen := {}
	var edge: Array = _own(p)
	for rn: String in edge:
		seen[rn] = true
	var out: Array = edge.duplicate()
	for i in limit:
		var next := []
		for rn: String in edge:
			for m: String in _adj(rn):
				if not seen.has(m):
					seen[m] = true
					next.append(m)
		out.append_array(next)
		edge = next
	return out


## Independent peoples p borders or has seen.
func _peoples(pid: int) -> Array:
	var out: Array = s.v66["free"].keys().filter(func(name):
		return s.v66["regions"].keys().any(func(rn):
			return String(s.regions[rn].get("npc", "")) == name and (_borders(pid, rn) or _seen(pid, rn))))
	out.sort()
	return out


## Every way to take k of the list (all of it when there are fewer).
func _sets(list: Array, k: int) -> Array:
	var out := [[]]
	var want := mini(k, list.size())
	if want <= 0:
		return []
	for i in want:
		var next := []
		for set_: Array in out:
			var from: int = 0 if set_.is_empty() else list.find(set_.back()) + 1
			for j in range(from, list.size()):
				next.append(set_ + [list[j]])
		out = next
	return out


# ================================================================== the other parts
func _gain(p: PlayerState, good: String, n: int) -> void:
	p.stock[good] = float(p.stock.get(good, 0)) + n


func _event(pid: int, kind: String, d: Dictionary) -> void:
	if e.est != null:
		e.est.event(pid, kind, d)


func _backing(pid: int, estate: String) -> bool:
	return e.est != null and e.est.backing(pid, estate)


func _opposed(pid: int, estate: String) -> bool:
	return e.est != null and e.est.opposed(pid, estate)


func _policy(pid: int, id: String) -> bool:
	return e.deck != null and e.deck.policy(pid, id)


func _trust(a: int, b: int) -> int:
	return int(e.pol.trust(a, b)) if e.pol != null else int(s.v66["trust"].get("%d|%d" % [mini(a, b), maxi(a, b)], 0))


func _at_war(a: int, b: int) -> bool:
	return b >= 0 and a != b and rules.war != null and rules.war.hostile(a, b)


func _hostile_to(pid: int, rn: String) -> bool:
	return _at_war(pid, int(s.regions[rn]["owner"]))


func _armies(pid: int) -> Array:
	return s.armies.filter(func(a): return a["owner"] == pid and not a["units"].is_empty())


func _army(id: int) -> Dictionary:
	for a: Dictionary in s.armies:
		if a["id"] == id:
			return a
	return {}


func _v4(unit: String) -> String:
	var u: Variant = Data66.table("war").get("units", {}).get(unit, {})
	return String(u.get("v4", V4_UNIT[unit])) if u is Dictionary else String(u)


func _guard_count(p: PlayerState, d: Dictionary, army: int) -> int:
	var a := _army(army)
	if a.is_empty() or a["owner"] != p.pid:
		return 0
	return mini(int(d["p"]["n"]), a["units"].filter(func(u): return u["t"] == _v4("Infantry")).size())


## The regions where p may raise a regiment: Integrated, its own, with a person to spare.
func _muster(p: PlayerState) -> Array:
	if _policy(p.pid, "professional"):
		var regulars := 0
		for a: Dictionary in _armies(p.pid):
			regulars += a["units"].filter(func(u): return u["t"] != _v4("Militia")).size()
		if regulars >= int(Data66.table("war").get("professional_max", 6)):
			return []
	var fit := func(rn: String) -> bool:
		return int(_reg(rn).get("stage", 0)) >= 3 and int(_reg(rn).get("people", 0)) >= 2 \
				and _tids(rn).any(func(t): return not s.occ.has(t))
	return _own(p).filter(fit)


func _raise(p: PlayerState, unit: String, rn: String, ready: bool) -> bool:
	if e.war == null:
		return false
	return e.war.raise(p, unit, rn, ready)


# ------------------------------------------------------------------ Wonders (§14)
## {} where there is no Wonder. "held" and "restored" are the two texts, "text" the one that applies now.
func wonder(tid: String) -> Dictionary:
	if not e.s.wonders.has(tid):
		return {}
	var w: Dictionary = e.s.wonders[tid]
	var d: Dictionary = Data66.table("wonders").get("wonders", {}).get(w["name"], {})
	var held := String(d.get("held_text", ""))
	var restored := String(d.get("restored_text", ""))
	return {"name": w["name"], "held": held, "restored": restored, "text": restored if w["restored"] else held,
		"known": bool(w["found"])}


## A pid sums over its regions; a region id gives its own. Nothing from a Wonder unknown, occupied or cut off.
func wonder_effect(pid_or_rn: Variant, key: String) -> int:
	var n := 0
	for tid: String in e.s.wonders:
		var w: Dictionary = e.s.wonders[tid]
		if not w["found"]:
			continue
		# the key first: the Upkeep asks this for every link, and what follows is dear
		var d: Dictionary = Data66.table("wonders").get("wonders", {}).get(w["name"], {})
		if d.get("key", "") != key:
			continue
		var rn: String = e.s.T[tid]["h"] if e.s.T[tid]["h"] is String else ""
		var owner: int = e.s.regions[rn]["owner"] if e.s.regions.has(rn) else -1
		if owner < 0 or (pid_or_rn != owner if pid_or_rn is int else pid_or_rn != rn):
			continue
		if e.eco._taken(tid, owner) or e.eco._overrun(rn) or int(e.s.v66["regions"].get(rn, {}).get("cut", 0)) > 0:
			continue
		n += int(d["restored" if w["restored"] else "held"])
	return n


func wonder_name(rn: String) -> String:
	for tid: String in e.s.wonders:
		if e.s.wonders[tid]["found"] and e.s.T[tid]["h"] is String and e.s.T[tid]["h"] == rn:
			return e.s.wonders[tid]["name"]
	return ""
