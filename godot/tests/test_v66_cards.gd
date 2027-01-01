## V6.6 cards and deck: the pool, every card's quote, price and effect (plain and improved), Basic Orders, the three
## orders, keeping one, the deck minimum and what Dispatch offers.
extends SceneTree

const ME := 0
const THEM := 1
const FAMILIES := {"Industry": 11, "People": 10, "Links": 12, "War": 14, "State": 9, "Discovery": 9}
const GOODS := ["Grain", "Materiel", "Fuel", "Luxuries", "Machines", "Arms"]

var failures := 0
var passed := 0
var tried := {}          # card label -> true once its quote, price and effect were all reached
var untested := []
var base: Match


func _initialize() -> void:
	Content.load_all()
	base = Match.create(4, 5000, range(4), {}, {"edition": "v66"})
	var v = base.rules.v66
	if v == null or v.cards == null or v.deck == null or v.land == null or v.eco == null:
		print("FAIL the V6.6 engine or a part it needs did not load")
		quit(1)
		return
	for part: String in ["war", "pol", "est"]:
		if v.get(part) == null:
			print("note: e.%s is missing" % part)
	_pool()
	for name: String in v.cards.names():
		for plus in [false, true]:
			_card(name, plus)
	_level_three()
	_policies()
	_basics()
	_orders()
	_keeping()
	_deck_minimum()
	_replay()
	_plant_uses()
	_dispatch()
	_offered_when_needed()
	_wonder_effects()
	_hidden_magic()
	_no_peeking()
	var due: int = v.cards.names().size()
	for name: String in v.cards.names():
		due += 1 if v.cards.data(name).has("plus") else 0
	check(tried.size() == due, "every card was played through: %d of %d plain and improved" % [tried.size(), due])
	for line: String in untested:
		print("NOT TESTED ", line)
	print("%d checks: %d passed, %d failed, %d not tested" % [passed + failures, passed, failures, untested.size()])
	quit(1 if failures > 0 else 0)


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
		print("ok   ", what)
	else:
		failures += 1
		print("FAIL ", what)


func _pool() -> void:
	var cards = base.rules.v66.cards
	var count := {}
	for name: String in cards.names():
		var d: Dictionary = cards.data(name)
		count[d["family"]] = int(count.get(d["family"], 0)) + 1
		check(FileAccess.file_exists("res://art/fm/%s.png" % d["art"]), "%s: picture %s exists" % [name, d["art"]])
		check(String(d["text"]).length() < 90, "%s: text under 90 characters" % name)
		check(d["kind"] in ["Order", "Program", "Gambit"] and d["rarity"] in ["common", "uncommon", "rare"], "%s: a known kind and rarity" % name)
	check(cards.names().size() == 65, "the pool has 65 cards")
	check(count == FAMILIES, "families 11, 10, 12, 14, 9, 9: %s" % count)
	check(cards.policy_names().size() == 12, "12 policies")
	for name: String in cards.policy_names():
		check(FileAccess.file_exists("res://art/fm/%s.png" % cards.data(name)["art"]), "%s: picture exists" % name)


# ================================================================== a position
## A fresh copy of the game with p rich and holding the card.
func _table(name := "", plus := false) -> Array:
	var r: Rules = Snapshot.clone_rules(base.rules)
	var p: PlayerState = r.s.players[ME]
	p.works = 40.0
	p.gold = 40.0
	for g: String in GOODS:
		p.stock[g] = 20.0
	r.s.veil = 12.0
	p.hand.clear()
	r.v66.s.v66["nations"][ME]["orders"] = []
	if name != "":
		p.hand.append("C:" + name)
		if plus:
			p.upgrades["C:" + name] = "plus"
	return [r, p]


func _home(r: Rules) -> Array:
	return Array(r.s.owned_names(ME))


func _tid(r: Rules, rn: String) -> String:
	var t: Array = r.s.regions[rn]["terr"].keys()
	t.sort()
	return t[0]


## A region beside one of mine that is not mine, made the rival's. Returns [mine, theirs].
func _rival(r: Rules) -> Array:
	for a: String in _home(r):
		for b: String in r.v66.land.neighbours(a):
			if int(r.s.regions[b]["owner"]) != ME and not r.v66.land.link(a, b).is_empty():
				r.s.regions[b]["owner"] = THEM
				r.s.regions[b]["npc"] = ""
				var reg: Dictionary = r.s.v66["regions"][b]
				reg["stage"] = 3
				reg["people"] = 4
				reg["mood"] = 2
				return [a, b]
	return ["", ""]


## Hand me the region of a territory.
func _take(r: Rules, tid: String) -> void:
	var rn: String = r.s.T[tid]["h"]
	r.s.regions[rn]["owner"] = ME
	r.s.regions[rn]["npc"] = ""
	r.s.v66["regions"][rn]["stage"] = 3


func _known_wonder(r: Rules) -> String:
	for tid: String in r.s.wonders:
		if r.s.wonders[tid]["found"]:
			return tid
	return ""


## Held, restored, occupied, cut off and lost, read where the economy reads it.
func _wonder_effects() -> void:
	var names: Array = Content.table("WONDERS4").keys()
	var table: Dictionary = Data66.table("wonders").get("wonders", {})
	check(names.all(func(n): return table.has(n)) and table.size() == names.size(), "every Wonder the opening can place has one effect")
	for name: String in names:
		var d: Dictionary = table.get(name, {})
		if d.is_empty():
			continue
		var t := _table()
		var r: Rules = t[0]
		var v = r.v66
		var home := _home(r)
		var rn: String = home[1] if home.size() > 1 else home[0]
		var tid := _tid(r, rn)
		var key: String = d["key"]
		r.s.wonders.clear()
		var before := _reading(r, rn, key)
		r.s.wonders[tid] = {"name": name, "found": true, "restored": false}
		var w: Dictionary = v.cards.wonder(tid)
		check(w["name"] == name and w["known"] and w["text"] == w["held"] and String(w["held"]).length() < 90 \
				and String(w["restored"]).length() < 90, "%s: named, both texts under 90" % name)
		var held := _reading(r, rn, key)
		r.s.wonders[tid]["restored"] = true
		var full := _reading(r, rn, key)
		check(v.cards.wonder(tid)["text"] == w["restored"], "%s: restored shows the full text" % name)
		check(v.cards.wonder_effect(rn, key) == int(d["restored"]) and v.cards.wonder_effect(ME, key) == int(d["restored"]) \
				and int(d["restored"]) == 2 * int(d["held"]), "%s: restored is twice held" % name)
		if key != "mood":
			check(held - before >= int(d["held"]) and full - before >= int(d["restored"]),
					"%s: %s %d, held %d, restored %d" % [name, key, before, held, full])
		var rival: int = (ME + 1) % r.s.players.size()
		r.s.occ[tid] = rival
		check(v.cards.wonder_effect(ME, key) == 0, "%s: nothing while occupied" % name)
		r.s.occ.erase(tid)
		r.s.v66["regions"][rn]["cut"] = 1
		check(v.cards.wonder_effect(ME, key) == 0, "%s: nothing while cut off" % name)
		r.s.v66["regions"][rn]["cut"] = 0
		r.s.regions[rn]["owner"] = rival
		check(v.cards.wonder_effect(ME, key) == 0 and v.cards.wonder_effect(rival, key) == int(d["restored"]),
				"%s: lost with the land, and works for the new owner" % name)
	# the floor: a crowded, hungry region drifting down stops at it
	for row: Array in [[false, 1], [true, 2]]:
		var t := _table()
		var r: Rules = t[0]
		var rn: String = _home(r)[0]
		r.s.wonders.clear()
		r.s.wonders[_tid(r, rn)] = {"name": "The Forgotten City", "found": true, "restored": row[0]}
		var region: Dictionary = r.s.v66["regions"][rn]
		region["people"] = 99
		region["mood"] = 3
		for i in 4:
			r.s.players[ME].stock["Grain"] = 0.0
			r.v66.eco.run()
		check(int(region["mood"]) == row[1], "Forgotten City %s: mood %d stops at %d" % ["restored" if row[0] else "held", region["mood"], row[1]])
	var none := _table()
	check(none[0].v66.cards.wonder("nowhere").is_empty(), "no Wonder, nothing to say")


## The number the economy would use for one key in region rn.
func _reading(r: Rules, rn: String, key: String) -> int:
	var v = r.v66
	match key:
		"works":
			return int(v.eco.jobs(rn)["works"])
		"cap":
			for k: String in r.s.v66["links"]:
				if r.s.v66["links"][k]["a"] == rn or r.s.v66["links"][k]["b"] == rn:
					return int(v.eco.cap(k))
			return 0
		"gold":
			var c: Rules = Snapshot.clone_rules(r)
			var gold := float(c.s.players[ME].gold)
			c.v66.eco.run()
			return int(c.s.players[ME].gold - gold)
		"mood":
			return 0
		_:
			return int(v.eco.out(rn).get(key, 0))


## No card, line or reason gives away a Wonder or Circle nobody has found.
func _hidden_magic() -> void:
	var t := _table("Restore a Wonder")
	var r: Rules = t[0]
	var p: PlayerState = t[1]
	var v = r.v66
	var rn: String = _home(r)[0]
	var tid := _tid(r, rn)
	r.s.wonders = {tid: {"name": "The Imperial Mint", "found": false, "restored": false}}
	var other := _tid(r, _home(r)[1])
	var plain: String = v.cards.check(p, "C:Restore a Wonder", {"tid": other})["why"]
	check(v.cards.targets(p, "C:Restore a Wonder").is_empty() and v.cards.check(p, "C:Restore a Wonder", {"tid": tid})["why"] == plain,
			"a hidden Wonder cannot be restored, and is refused like any wrong place")
	check(v.cards.wonder_effect(ME, "gold") == 0 and v.cards.wonder_name(rn) == "", "an unknown Wonder gives nothing and has no name")
	r.s.T[tid]["circle"] = {"name": "Ring", "found": false, "favour": {}}
	p.hand.append("C:Seal the Circle")
	check(v.cards.targets(p, "C:Seal the Circle").is_empty() and v.cards.check(p, "C:Seal the Circle", {"tid": tid})["why"] == plain,
			"a hidden Circle cannot be sealed")
	r.s.veil = 8.0
	check(v.cards.targets(p, "C:Seal the Circle").any(func(a): return a["tid"] == tid), "at Veil 8 it can")
	r.s.veil = 12.0
	r.s.T[tid].erase("circle")
	v.eco.run()
	check(r.s.wonders[tid]["found"], "owning the region reveals the Wonder at Upkeep")
	check(r.s.log_lines.back().contains("yours to restore") or r.s.log_lines.any(func(l): return l.contains("yours to restore")),
			"and says so")
	check(r.s.log_who.back() != null, "to the owner alone")
	check(v.cards.wonder_effect(ME, "gold") == 1 and not v.cards.targets(p, "C:Restore a Wonder").is_empty(), "then it works and can be restored")
	r.dispose()

	for kind: String in ["wonder", "circle"]:
		t = _table("Prospectors")
		r = t[0]
		p = t[1]
		v = r.v66
		tid = _tid(r, _home(r)[1])
		r.s.wonders = {}
		for u: String in r.s.T:
			r.s.T[u].erase("circle")
		r.s.TT[tid] = "hills"
		r.s.TTYPE[tid] = ""
		r.s.v66["sites"][tid]["good"] = ""
		var ordinary: Dictionary = v.cards.check(p, "C:Prospectors", {"tid": tid})
		if kind == "wonder":
			r.s.wonders[tid] = {"name": "The Imperial Mint", "found": false, "restored": false}
		else:
			r.s.T[tid]["circle"] = {"name": "Ring", "found": false, "favour": {}}
		var q: Dictionary = v.cards.check(p, "C:Prospectors", {"tid": tid})
		check(v.cards.targets(p, "C:Prospectors").any(func(a): return a["tid"] == tid) and str(q) == str(ordinary),
				"prospecting hidden %s land looks like any other" % kind)
		var works := p.works
		var found: bool = v.cards.play(p, "C:Prospectors", {"tid": tid}) and r.s.v66["sites"][tid]["good"] == "" \
				and (r.s.wonders[tid]["found"] if kind == "wonder" else r.s.T[tid]["circle"]["found"])
		check(found and p.works == works and not p.hand.has("C:Prospectors"), "and turns up the %s, the price returned" % kind)
		r.dispose()

	t = _table("Survey Expedition")
	r = t[0]
	p = t[1]
	v = r.v66
	var at: Dictionary = v.cards.targets(p, "C:Survey Expedition")[0]
	rn = at["rns"][0]
	tid = _tid(r, rn)
	r.s.wonders = {tid: {"name": "The Imperial Mint", "found": false, "restored": false}}
	v.cards.check(p, "C:Survey Expedition", at)
	check(not r.s.wonders[tid]["found"], "checking a survey finds nothing")
	check(v.cards._lead(p, rn)[1] != "a Wonder", "a lead names no Wonder that has not been found")
	check(v.cards.play(p, "C:Survey Expedition", at) and r.s.wonders[tid]["found"]
			and r.s.v66["nations"][ME]["leads"].back()["why"].ends_with("a Wonder"), "a survey finds it and then says so")
	r.dispose()


## A planning copy pays and takes the order and learns nothing; the replay on the real table finds it.
func _no_peeking() -> void:
	for row: Array in [["Survey Expedition", 12.0], ["Far Expedition", 12.0], ["Prospectors", 12.0], ["Old Almanac", 9.0],
			["Old Almanac", 4.0], ["Agents", 12.0], ["Rite of Plenty", 9.0], ["scout", 12.0]]:
		var name: String = row[0]
		var t := _table("Housing" if name == "scout" else name)
		var real: Rules = t[0]
		var p: PlayerState = t[1]
		real.s.veil = row[1]
		if name != "scout":
			_arrange(name, real, p)
		for tid: String in real.veil.circles():
			real.s.T[tid]["circle"]["found"] = false
		for tid: String in real.s.wonders:
			real.s.wonders[tid]["found"] = false
		var plan: Rules = Match.replan(real, [])
		var pp: PlayerState = plan.s.players[ME]
		var args := {"card": "C:Housing", "what": "scout"} if name == "scout" else {"card": "C:" + name}
		var targets: Array = plan.v66.deck.basic_targets(pp, "scout") if name == "scout" else plan.v66.cards.targets(pp, args["card"])
		check(not targets.is_empty(), "%s: has something to aim at" % name)
		if targets.is_empty():
			continue
		args["at"] = targets[0]
		if name == "Prospectors":
			var mine := _tid(plan, _home(plan)[1])
			args["at"] = targets.filter(func(a): return a["tid"] == mine)[0]
		var said := []
		plan.s.event.connect(func(ev): said.append(ev["kind"]))
		if name != "scout":
			var q: Dictionary = plan.v66.cards.check(pp, args["card"], args["at"])
			check(q["after"].any(func(l): return l.contains("when the round resolves")) or name == "Rite of Plenty",
					"%s: the quote says when it will be known" % name)
		var before := _unseen(plan)
		var played: bool = plan.order(pp, "basic" if name == "scout" else "card", args)
		var after := _unseen(plan)
		check(played and before == after and said.is_empty(), "%s: planning it shows nothing %s" % [name, said])
		var line: Dictionary = plan.s.v66["nations"][ME]["orders"].back()
		check(line.get("note", "").contains("when the round resolves") or name == "Rite of Plenty", "%s: the order says so" % name)
		var table: Rules = Snapshot.clone_rules(real)
		check(table.replay(plan.plan_log.back()) and _unseen(table) != _unseen(real), "%s: the real table finds it" % name)
		plan.dispose()
		table.dispose()
		real.dispose()

	# survey, undo, survey elsewhere: the same as only the second survey
	var t := _table("Survey Expedition")
	var real: Rules = t[0]
	real.s.players[ME].hand.append("C:Survey Expedition")
	var first: Rules = Match.replan(real, [])
	var ats: Array = first.v66.cards.targets(first.s.players[ME], "C:Survey Expedition")
	first.order(first.s.players[ME], "card", {"card": "C:Survey Expedition", "at": ats[0]})
	var log: Array = first.plan_log.duplicate(true)
	log.pop_back()
	var undone: Rules = Match.replan(real, log)
	var straight: Rules = Match.replan(real, [])
	for plan: Rules in [undone, straight]:
		plan.order(plan.s.players[ME], "card", {"card": "C:Survey Expedition", "at": ats[-1]})
	check(_unseen(undone) == _unseen(real) and _picture(undone) == _picture(straight), "after an undo nothing of the first survey is left")
	var one: Rules = Snapshot.clone_rules(real)
	var two: Rules = Snapshot.clone_rules(real)
	for e: Dictionary in undone.plan_log:
		one.replay(e)
	for e: Dictionary in straight.plan_log:
		two.replay(e)
	check(_unseen(one) == _unseen(two) and _unseen(one) != _unseen(real), "and both resolve alike")


## Everything that was hidden: what is explored, found, under the ground, reported or said.
func _unseen(r: Rules) -> String:
	var v: Dictionary = r.s.v66
	var circles: Array = r.veil.circles().map(func(t): return [t, r.s.T[t]["circle"]["found"]])
	var deposits: Array = v["sites"].keys().map(func(t): return [t, v["sites"][t]["good"], v["sites"][t]["level"]])
	var moods: Array = v["regions"].keys().filter(func(rn): return int(r.s.regions[rn]["owner"]) != ME).map(func(rn): return v["regions"][rn]["mood"])
	return var_to_str([r.s.explored, r.s.wonders, circles, deposits, v["nations"][ME]["leads"], v["agents"], moods,
			r.s.players[ME].pending, r.s.log_lines])


## Crisis cards in their crisis, rites and leads: whatever is put before a nation can be used.
func _offered_when_needed() -> void:
	var r: Rules = base.rules
	check(r.s.veil == 12.0, "the Veil reserve starts at 12")
	var hidden: Array = r.s.wonders.keys().filter(func(t): return not r.s.wonders[t]["found"])
	check(r.s.wonders.size() >= 2 and r.s.wonders.size() <= 3 and hidden.size() == 1, "%d Wonders, one hidden" % r.s.wonders.size())
	check(r.veil.circles().size() == 2, "2 Circles")
	var at_home: Array = (r.s.wonders.keys() + r.veil.circles()).filter(func(t): return r.owner_of(t) >= 0)
	check(at_home.is_empty(), "no Wonder or Circle in a home region")
	check(r.s.players.all(func(p): return r.v66.cards.usable_soon(p, "Old Almanac")), "Old Almanac has a use from the start")
	for row: Array in [["Relief Trains", "hungry"], ["Partisans", "occupied"]]:
		var t := _table()
		var c: Rules = t[0]
		var p: PlayerState = t[1]
		var rn: String = _home(c)[0]
		if row[1] == "hungry":
			c.s.v66["regions"][rn]["hungry"] = 1
		else:
			c.s.occ[_tid(c, rn)] = THEM
		var seen := false
		for seed_ in 40:
			c.s.secret_seed = 100 + seed_
			p.pending = []
			c.v66.deck.offer(p)
			for o: Dictionary in p.pending[0]["options"]:
				seen = seen or o["card"] == "C:" + row[0]
		p.hand.append("C:" + row[0])
		check(seen and not c.v66.cards.targets(p, "C:" + row[0]).is_empty(), "%s is offered when %s, and can be played" % [row[0], row[1]])
		c.dispose()
	# leads: a card that cannot be used yet waits, a usable one is the situation card
	var t := _table()
	var c: Rules = t[0]
	var p: PlayerState = t[1]
	var n: Dictionary = c.s.v66["nations"][ME]
	n["leads"] = [{"card": "Restore a Wonder", "why": "A lead for a Wonder not held", "at": ""},
		{"card": "Old Almanac", "why": "A surveyor's almanac", "at": ""}]
	p.pending = []
	c.v66.deck.offer(p)
	var lead: Array = p.pending[0]["options"].filter(func(o): return o["slot"] == "situation")
	check(lead.size() == 1 and lead[0]["card"] == "C:Old Almanac" and n["leads"].size() == 1,
			"a usable lead is offered and an unusable one waits")
	_take(c, _known_wonder(c))
	p.pending = []
	c.v66.deck.offer(p)
	lead = p.pending[0]["options"].filter(func(o): return o["slot"] == "situation")
	p.hand.append("C:Restore a Wonder")
	check(lead.size() == 1 and lead[0]["card"] == "C:Restore a Wonder"
			and not c.v66.cards.targets(p, "C:Restore a Wonder").is_empty(), "once the Wonder is held, its lead is offered")
	# rites: usable with a Reserve, gone without one
	for name: String in ["Rite of Passage", "Rite of Plenty", "Rite of Silence"]:
		c.s.veil = 12.0
		var with: bool = c.v66.cards.usable_soon(p, name)
		c.s.veil = 0.0
		check(with and not c.v66.cards.usable_soon(p, name), "%s: usable with a Reserve, ended at 0" % name)
	c.s.veil = 9.0
	p.hand.append("C:Rite of Silence")
	check(c.v66.cards.play(p, "C:Rite of Silence", c.v66.cards.targets(p, "C:Rite of Silence")[0]) and c.s.veil == 7.0
			and c.veil.circles().all(func(tid): return c.s.T[tid]["circle"]["found"]), "a Reserve of 8 or less shows every Circle")
	c.dispose()


func _plant(r: Rules, tid: String, id: String) -> void:
	var site: Dictionary = r.s.v66["sites"][tid]
	site["slots"] = maxi(int(site["slots"]), site["builds"].size() + 1)
	site["builds"].append({"id": id, "level": 1, "state": "ok", "why": "", "ran": 1})


func _free_slot(r: Rules, tid: String) -> void:
	r.s.v66["sites"][tid]["slots"] = 3
	r.s.v66["sites"][tid]["builds"] = []


func _war(r: Rules) -> void:
	r.s.wars["%d|%d" % [ME, THEM]] = {"a": ME, "b": THEM, "from": 0, "last": 0, "att": ME, "battles": 0, "score": [0, 0], "why": "test"}


func _army(r: Rules) -> Dictionary:
	for a: Dictionary in r.s.armies:
		if a["owner"] == ME and not a["units"].is_empty():
			return a
	return {}


func _units(r: Rules, unit: String) -> int:
	var v4: String = r.v66.cards._v4(unit)
	var n := 0
	for a: Dictionary in r.s.armies:
		if a["owner"] == ME:
			n += a["units"].filter(func(u): return u["t"] == v4).size()
	return n


func _wipe_links(r: Rules, kind: String) -> void:
	for key: String in r.s.v66["links"]:
		r.s.v66["links"][key]["kind"] = kind


## Arrange what the card needs. Returns false when a part it needs is not there.
func _arrange(name: String, r: Rules, p: PlayerState) -> bool:
	var v = r.v66
	var s := r.s
	var home := _home(r)
	var rn: String = home[1] if home.size() > 1 else home[0]
	var tid := _tid(r, rn)
	var regs: Dictionary = s.v66["regions"]
	var needs_war := ["Raise Regiment", "Gun Batteries", "Engineers", "Engine Corps"]
	if needs_war.has(name) and v.war == null:
		return false
	if name == "Great Congress" and (v.pol == null or not v.pol.has_method("congress")):
		return false
	# room for buildings, people to spare
	for m: String in home:
		regs[m]["people"] = 6
		regs[m]["mood"] = 2
		regs[m]["stage"] = 3
		for t: String in s.regions[m]["terr"]:
			_free_slot(r, t)
	match name:
		"Improve Works", "Deep Seam", "Rite of Plenty":
			var site: Dictionary = s.v66["sites"][tid]
			site.merge({"good": "Fuel", "level": 1, "limit": 2}, true)
		"Public Works":
			v.eco.project(p, {"card": "C:Raise a Plant", "what": "power", "rn": rn, "tid": tid, "arg": {"what": "power", "tid": tid},
				"left": 30, "total": 30, "program": true})
		"Second Shift", "Refit Plant", "Fuel-saving Engines", "Great Exhibition":
			_plant(r, tid, "power")
		"Combine":
			_plant(r, tid, "power")
			_plant(r, tid, "power")
		"Charcoal Process":
			s.TT[tid] = "forest"
		"Prospectors":
			s.v66["sites"][tid].merge({"good": "", "level": 0, "limit": 0}, true)
			s.TTYPE[tid] = ""
			s.TT[tid] = "hills"
		"Housing", "Resettlement":
			pass
		"Port Works":
			var wet := ""
			for t: String in s.v66["sites"]:
				if v.cards._coastal(t):
					wet = t
					break
			var m: String = s.T[wet]["h"]
			s.regions[m]["owner"] = ME
			s.regions[m]["npc"] = ""
			regs[m]["stage"] = 3
			regs[m]["people"] = 4
			_free_slot(r, wet)
		"Settlement Charter":
			for m: String in v.land.neighbours(rn):
				if int(s.regions[m]["owner"]) < 0:
					s.regions[m]["npc"] = ""
					regs[m].merge({"stage": 0, "people": 0, "claims": []}, true)
					break
		"Harvest Fair":
			for m: String in home:
				regs[m]["mood"] = 2
		"Open Invitation":
			var pair := _rival(r)
			regs[pair[1]]["mood"] = 1
		"Relief Trains":
			regs[rn]["hungry"] = 1
		"Road Gang":
			_wipe_links(r, "track")
		"River Barges":
			_wipe_links(r, "track")
			for key: String in s.v66["links"]:
				s.v66["links"][key]["river"] = true
		"Railway":
			_wipe_links(r, "road")
		"Trade Mission", "Exclusive Contract":
			s.v66["contracts"].append({"id": 900, "from": THEM, "to": ME, "good": "Fuel", "n": 2, "price": 2, "until": s.turn + 1,
				"extra": 0, "sent": 0, "used": 0, "notice": false})
		"Field Works":
			pass
		"Forced March", "Siege Train", "Rite of Passage":
			pass
		"Field Hospital":
			for a: Dictionary in s.armies:
				if a["owner"] == ME:
					for u: Dictionary in a["units"]:
						u["hp"] = 5.0
		"Guards":
			var a := _army(r)
			for i in 2:
				a["units"].append({"t": v.cards._v4("Infantry"), "hp": 10.0})
		"Raiders":
			var pair := _rival(r)
			_war(r)
			var a := _army(r)
			a["ter"] = _tid(r, pair[0])
			a.erase("hex")
			a["units"].append({"t": v.cards._v4("Cavalry"), "hp": 10.0})
		"General Mobilisation":
			_army(r)["reserve"] = true
		"Partisans":
			s.occ[tid] = THEM
		"Envoy":
			var who: Array = s.v66["free"].keys()
			who.sort()
			for m: String in regs:
				if String(s.regions[m]["npc"]) in [who[0], who[1]]:
					v.cards._reveal(ME, m)
		"Agents", "Press a Claim":
			_rival(r)
		"Pamphlets":
			var pair := _rival(r)
			regs[pair[1]]["mood"] = 1
		"Sabotage":
			var pair := _rival(r)
			s.v66["agents"]["%d|%s" % [ME, pair[1]]] = s.turn + 2
			_plant(r, _tid(r, pair[1]), "power")
		"Amnesty":
			regs[rn]["mood"] = 1
		"Great Congress":
			_rival(r)
			_war(r)
		"Far Expedition":
			var pair := _rival(r)
			s.regions[pair[1]]["ruins"] = true
		"Restore a Wonder":
			_take(r, _known_wonder(r))
		"Seal the Circle":
			_take(r, r.veil.circles()[0])
			s.T[r.veil.circles()[0]]["circle"]["found"] = true
		"Cabinet Reshuffle":
			p.hand.append("C:Housing")
			p.hand.append("C:Road Gang")
	return true


## Has the printed effect happened? `was` is the position before the card was played.
func _done(name: String, plus: bool, r: Rules, p: PlayerState, at: Dictionary, was: Rules) -> bool:
	var s := r.s
	var o := was.s
	var regs: Dictionary = s.v66["regions"]
	var old: Dictionary = o.v66["regions"]
	var sites: Dictionary = s.v66["sites"]
	var links: Dictionary = s.v66["links"]
	var mods: Dictionary = s.v66["nations"][ME]["mods"]
	var tid: String = at.get("tid", "")
	var rn: String = at.get("rn", "")
	var has := func(t: String, id: String) -> bool: return sites[t]["builds"].any(func(b): return b["id"] == id)
	var has_in := func(m: String, id: String) -> bool: return s.regions[m]["terr"].keys().any(func(t): return has.call(t, id))
	var army := func() -> Dictionary: return r.v66.cards._army(int(at["army"]))
	match name:
		"Improve Works":
			return int(sites[tid]["level"]) == int(o.v66["sites"][tid]["level"]) + 1
		"Raise a Plant":
			return has.call(tid, String(at["what"]))
		"Public Works":
			return int(s.v66["projects"][0]["left"]) == 30 - (6 if plus else 4)
		"Second Shift":
			return int(sites[tid]["mods"]["shift"]) == 1 and int(regs[s.T[tid]["h"]]["mood"]) == int(old[s.T[tid]["h"]]["mood"]) - 1
		"Refit Plant":
			var b: Dictionary = sites[tid]["builds"][0]
			return int(b["level"]) == 2 if at["what"] == "II" else b["id"] == at["what"]
		"Deep Seam":
			return int(sites[tid]["level"]) == 2 and int(sites[tid]["limit"]) == 3
		"Charcoal Process":
			return int(regs[rn]["mods"]["charcoal"]) == (2 if plus else 1)
		"Salvage":
			return true         # the goods are checked with the price
		"Fuel-saving Engines":
			return int(regs[rn]["mods"]["saving"]) == 1
		"Combine":
			return regs[rn]["mods"]["combine"] == "power" and has_in.call(rn, "combine")
		"Great Exhibition":
			return int(mods["exhibit"]) == 1
		"Housing":
			return has.call(tid, "housing") and r.v66.land.room(s.T[tid]["h"]) == was.v66.land.room(s.T[tid]["h"]) + 3
		"Settlement Charter":
			return regs[rn]["claims"].has(ME) and int(regs[rn]["people"]) == (2 if plus else 1) and s.v66["claimed"].size() == 1
		"Granary":
			return has.call(tid, "granary") and sites[tid]["builds"].back()["level"] == (2 if plus else 1)
		"Harvest Fair":
			return at["rns"].size() == (3 if plus else 2) and at["rns"].all(func(m): return int(regs[m]["mood"]) == int(old[m]["mood"]) + 1)
		"Resettlement", "Open Invitation":
			var a: String = at["rns"][0]
			var b: String = at["rns"][1]
			var moved := int(regs[b]["people"]) - int(old[b]["people"])
			return moved >= 1 and moved <= (3 if plus else 2) and int(old[a]["people"]) - int(regs[a]["people"]) == moved
		"Garden Towns":
			return int(regs[rn]["mood"]) >= 3 and r.v66.land.room(rn) == was.v66.land.room(rn) + 4
		"Public Schools":
			return int(regs[rn]["mods"]["schools"]) == 1
		"Land Reform":
			return int(mods["reform"]) == 1
		"Relief Trains", "War Bonds":
			return name == "Relief Trains" or s.v66["nations"][ME]["loans"] == [[4, 2]]
		"Road Gang":
			var keys: Array = at.get("links", [at.get("link")])
			return keys.size() == (2 if plus else 1) and keys.all(func(k): return links[k]["kind"] == "road")
		"River Barges":
			return links[at["link"]]["kind"] == "barge"
		"Trade Mission":
			return int(s.v66["contracts"][0]["extra"]) == (3 if plus else 2)
		"Port Works":
			return has.call(tid, "port")
		"Railway":
			return links[at["link"]]["kind"] == "rail"
		"Depot":
			return has.call(tid, "depot")
		"Freight Company":
			return int(mods["company"]) == 1 and int(links[at["link"]]["bonus"]) == 2
		"Exclusive Contract":
			return int(s.v66["contracts"][0]["exclusive"]) == s.turn + 2
		"Smugglers":
			return mods["smuggle"] == {"good": at["good"], "n": 3}
		"Commodity Exchange":
			return r.v66.eco.exchange(p, "Grain", "Fuel")
		"Corner the Market":
			return mods["corner"] == {"good": at["good"], "until": s.turn + 1}
		"Transcontinental Line":
			return at["links"].size() <= 3 and at["links"].all(func(k): return links[k]["kind"] == "rail")
		"Raise Regiment":
			var waiting: bool = s.armies.any(func(a): return a["owner"] == ME and a.has("ready_at"))
			return _units(r, at["unit"]) == _units(was, at["unit"]) + 1 and waiting == (not plus) \
					and int(regs[rn]["people"]) == int(old[rn]["people"]) - 1
		"Gun Batteries":
			return _units(r, "Guns") == _units(was, "Guns") + 1
		"Field Works":
			return has.call(tid, "fort")
		"Forced March":
			return int(army.call()["boost"]) == (3 if plus else 2)
		"Field Hospital":
			return army.call()["units"].all(func(u): return float(u["hp"]) == 10.0)
		"Engineers":
			return _units(r, "Engineers") == _units(was, "Engineers") + 1 and (not plus or links[at["link"]]["kind"] == "road")
		"Guards":
			return _units(r, "Guards") == _units(was, "Guards") + (2 if plus else 1)
		"Siege Train":
			return int(army.call()["siege_train"]) == 2 and (not plus or int(army.call()["siege_gun"]) == 1)
		"Raiders":
			var keys: Array = at.get("links", [at.get("link")])
			return keys.all(func(k): return int(links[k]["cut"]) == s.turn)
		"General Mobilisation":
			return s.armies.all(func(a): return a["owner"] != ME or not a.get("reserve", false)) \
					and _home(r).all(func(m): return int(regs[m]["mood"]) == int(old[m]["mood"]) - 1)
		"Partisans":
			return _units(r, "Militia") == _units(was, "Militia") + 2 and int(regs[s.T[tid]["h"]]["mods"]["partisans"]) == s.turn
		"Engine Corps":
			return int(mods["engines"]) == 1 and _units(r, "Engine") == 1 and p.discard.has("C:Engine Corps")
		"General Staff":
			return int(mods["staff"]) == 1
		"Envoy":
			var named := [at["name"]]
			if at.has("what"):
				named.append(at["what"])
			return named.size() == (2 if plus else 1) and named.all(func(w): return int(s.v66["free"][w]["infl"][ME]) == int(o.v66["free"][w]["infl"][ME]) + 1)
		"Agents":
			return at["rns"].all(func(m): return int(s.v66["agents"]["%d|%s" % [ME, m]]) == s.turn + 2)
		"Amnesty":
			return int(regs[rn]["mood"]) == 2
		"Press a Claim":
			return int(s.v66["causes"]["%d|%d" % [ME, THEM]]) == s.turn + (98 if plus else 1)
		"Guarantee":
			return mods["guard_card"].size() == (2 if plus else 1) and mods["guard_card"].all(func(g): return mods["guard"].has(g))
		"Sabotage":
			if tid != "":
				return int(sites[tid]["mods"]["stopped"]) == s.turn and (not plus or sites[tid]["builds"].any(func(b): return b["state"] == "damaged"))
			return int(links[at["link"]]["stopped"]) == s.turn
		"Pamphlets":
			return at["rns"].all(func(m): return int(regs[m]["mood"]) == int(old[m]["mood"]) - 1)
		"Cabinet Reshuffle":
			return int(mods["reshuffled"]) == s.turn and p.hand.size() == was.s.players[ME].hand.size() - 1 \
					and s.v66["nations"][ME]["orders"].is_empty()
		"Great Congress":
			return true
		"Survey Expedition":
			return at["rns"].all(func(m): return r.v66.cards._seen(ME, m)) and s.v66["nations"][ME]["leads"].size() == at["rns"].size()
		"Far Expedition":
			return p.pending.any(func(c): return c["kind"] == "find66" and c["options"].size() == 2) \
					and r.v66.deck.choose(p, 0, [])
		"Prospectors":
			return sites[tid]["good"] == "Materiel" and int(sites[tid]["level"]) == 1 and int(sites[tid]["limit"]) == (2 if plus else 1)
		"Old Almanac":
			return s.wonders.values().all(func(w): return w["found"])
		"Restore a Wonder":
			return s.wonders[tid]["restored"]
		"Rite of Passage":
			return int(army.call()["passage"]) == 1
		"Rite of Plenty":
			return int(sites[tid]["mods"]["plenty"]) == 4
		"Rite of Silence":
			return int(regs[rn]["mods"]["silence"]) == s.turn + 1
		"Seal the Circle":
			return bool(s.T[tid]["circle"]["sealed"]) and s.veil == o.veil + 2.0
	return false


func _gains(name: String, plus: bool, at: Dictionary, r: Rules) -> Dictionary:
	match name:
		"Salvage":
			return {"Materiel": (5 if plus else 4) if at.has("tid") else (3 if plus else 2)}
		"Great Exhibition":
			return {"gold": 2}
		"Relief Trains":
			return {"Grain": 5}
		"War Bonds":
			return {"gold": 6}
	return {}


func _purse(r: Rules) -> Dictionary:
	var p: PlayerState = r.s.players[ME]
	var out := {"works": p.works, "gold": p.gold, "veil": r.s.veil}
	for g: String in GOODS:
		out[g] = float(p.stock.get(g, 0))
	return out


func _picture(r: Rules) -> String:
	var p: PlayerState = r.s.players[ME]
	return var_to_str([r.s.v66, r.s.armies, r.s.wonders, r.s.occ, r.s.veil, r.s.stats, r.s.explored, r.s.next_id,
		p.hand, p.deck, p.discard, p.completed_orders, p.gold, p.works, p.stock, p.pending, p.policies])


func _card(name: String, plus: bool) -> void:
	var cards0 = base.rules.v66.cards
	if plus and not cards0.data(name).has("plus"):
		return
	var label := name + (" improved" if plus else "")
	var t := _table(name, plus)
	var r: Rules = t[0]
	var p: PlayerState = t[1]
	if not _arrange(name, r, p):
		untested.append("%s: the part it needs is not there" % label)
		r.dispose()
		return
	var cards = r.v66.cards
	var card := "C:" + name
	var targets: Array = cards.targets(p, card)
	check(not targets.is_empty(), "%s: has a legal target" % label)
	if targets.is_empty():
		r.dispose()
		return
	var at: Dictionary = targets[0]
	if name == "Sabotage":
		at = targets.filter(func(x): return x.has("tid"))[0]
	if name == "Salvage" and plus and targets.size() > 1:
		at = targets[1]
	# the cards that were arranged on one territory
	if name in ["Improve Works", "Deep Seam", "Prospectors"]:
		var mine: String = _tid(r, _home(r)[1])
		at = targets.filter(func(x): return x["tid"] == mine)[0]
	var copies := p.all_cards().count(card)
	var before := _picture(r)
	var q: Dictionary = cards.check(p, card, at)
	check(_picture(r) == before, "%s: check() leaves the state alone" % label)
	check(q["why"] == "", "%s: check() allows it %s" % [label, q["why"]])
	check(not q["after"].is_empty(), "%s: the result is said before playing: %s" % [label, "; ".join(q["after"])])
	var printed: Dictionary = cards.data_for(p, card)["price"].duplicate()
	for k in printed.keys():
		printed[k] = int(printed[k])
	if name == "Guards" and plus:
		printed["Arms"] = 2
	check(q["price"] == printed, "%s: quote %s is the printed price %s" % [label, q["price"], printed])
	var at_once: Dictionary = q["price"].duplicate()
	if cards.data(name)["kind"] == "Program" and int(cards.data(name)["price"].get("works", 0)) > 0:
		at_once.erase("works")          # paid into the project instead
	check(q["now"] == at_once, "%s: play() takes the whole quote, a Program's Works apart" % label)
	var was: Rules = Snapshot.clone_rules(r)
	var purse := _purse(r)
	var ok: bool = cards.play(p, card, at)
	check(ok, "%s: play() accepts it" % label)
	if not ok:
		return
	var now := _purse(r)
	var gains := _gains(name, plus, at, r)
	for k: String in now:
		var want: float = purse[k] - float(q["now"].get(k, 0)) + float(gains.get(k, 0))
		check(is_equal_approx(now[k], want), "%s: %s paid as quoted (%s, expected %s)" % [label, k, now[k], want])
	check(not p.hand.has(card), "%s: leaves the hand" % label)
	var d: Dictionary = cards.data(name)
	if d["kind"] == "Program" and int(d["price"].get("works", 0)) > 0:
		var jobs: Array = r.s.v66["projects"].filter(func(j): return j["card"] == card)
		check(jobs.size() == 1 and int(jobs[0]["left"]) == int(q["price"]["works"]) and p.completed_orders.has(card),
				"%s: a project is started at %s Works" % [label, q["price"].get("works")])
		if jobs.size() == 1:
			cards.add_works(jobs[0], int(jobs[0]["left"]))
		check(p.all_cards().count(card) == copies - (0 if name == "Engine Corps" else 1), "%s: a finished Program leaves the deck (the Engine Corps stays, to buy more)" % label)
	elif d["kind"] == "Order":
		check(p.discard.has(card) or name == "Cabinet Reshuffle", "%s: an Order goes to the discard pile" % label)
	else:
		check(p.all_cards().count(card) == copies - 1, "%s: leaves the deck" % label)
	check(_done(name, plus, r, p, at, was), "%s: the effect happens (at %s)" % [label, at])
	if name == "Engine Corps":
		# founded: the card now buys an Engine outright, at the same price
		p.discard.erase(card)
		p.hand.append(card)
		p.works = 40.0
		var again: Dictionary = cards.check(p, card, cards.targets(p, card)[0])
		var engines := _units(r, "Engine")
		var had := p.works
		check(again["now"] == again["price"] and cards.play(p, card, cards.targets(p, card)[0]) and _units(r, "Engine") == engines + 1
				and p.works == had - float(again["price"]["works"]), "%s: buys the next Engine at once for %s" % [label, again["price"]])
	tried[label] = true
	was.dispose()
	r.dispose()


# ================================================================== prices that depend on the target
func _level_three() -> void:
	var t := _table("Improve Works")
	var r: Rules = t[0]
	var p: PlayerState = t[1]
	var tid := _tid(r, _home(r)[0])
	r.s.v66["sites"][tid].merge({"good": "Fuel", "level": 2, "limit": 3}, true)
	var machines: float = p.stock["Machines"]
	var q: Dictionary = r.v66.cards.check(p, "C:Improve Works", {"tid": tid})
	check(q["price"] == {"works": 2, "Machines": 1} and r.v66.cards.play(p, "C:Improve Works", {"tid": tid})
			and p.stock["Machines"] == machines - 1 and int(r.s.v66["sites"][tid]["level"]) == 3, "level III also costs 1 Machine")
	r.dispose()


# ================================================================== policies
func _policies() -> void:
	var t := _table("Factory Act")
	var r: Rules = t[0]
	var p: PlayerState = t[1]
	var cards = r.v66.cards
	check(cards.check(p, "C:Factory Act", {})["price"] == {"gold": 3}, "a first policy costs its price")
	check(cards.play(p, "C:Factory Act", {}) and r.v66.deck.policy(ME, "factory_act") and not p.all_cards().has("C:Factory Act"),
			"a policy takes its seat and leaves the deck")
	p.hand.append("C:Long Hours")
	check(cards.check(p, "C:Long Hours", {})["price"] == {"gold": 3}, "replacing a policy costs 1 more")
	check(cards.play(p, "C:Long Hours", {}) and not r.v66.deck.policy(ME, "factory_act") and r.v66.deck.policy(ME, "long_hours"),
			"one policy a seat")
	r.dispose()


# ================================================================== Basic Orders and limits
func _basics() -> void:
	var t := _table("Housing")
	var r: Rules = t[0]
	var p: PlayerState = t[1]
	var v = r.v66
	var rn: String = _home(r)[0]
	var tid := _tid(r, rn)
	v.eco.project(p, {"card": "C:Raise a Plant", "what": "power", "rn": rn, "tid": tid, "left": 10, "total": 10, "program": true})
	var at: Dictionary = v.deck.basic_targets(p, "labour")[0]
	check(v.deck.basic(p, "C:Housing", "labour", at) and int(r.s.v66["projects"][0]["left"]) == 8 and p.discard.has("C:Housing"),
			"a labour gang gives a project 2 Works")
	p.hand.append("C:Housing")
	_plant(r, tid, "power")
	r.s.v66["sites"][tid]["builds"].back()["state"] = "damaged"
	var works := p.works
	check(v.deck.basic(p, "C:Housing", "repair", {"tid": tid}) and r.s.v66["sites"][tid]["builds"].back()["state"] == "ok"
			and p.works == works - 1, "repair fixes a building for 1 Works")
	p.hand.append("C:Housing")
	var scout: Array = v.deck.basic_targets(p, "scout")
	check(not scout.is_empty() and v.deck.basic(p, "C:Housing", "scout", scout[0]) and v.cards._seen(ME, scout[0]["rn"]),
			"scout sees a region beside sight")
	p.hand.append("C:Housing")
	check(not v.deck.basic(p, "C:Housing", "scout", {"rn": _home(r)[0]}) and p.hand.has("C:Housing"), "a fourth order is refused")
	r.s.v66["nations"][ME]["orders"] = []
	if v.war == null:
		untested.append("Basic Order militia: e.war is not there")
	else:
		var units := _units(r, "Militia")
		works = p.works
		check(v.deck.basic(p, "C:Housing", "militia", {"rn": rn}) and _units(r, "Militia") == units + 1 and p.works == works - 1,
				"militia: 1 Works raises one")
	r.dispose()


func _orders() -> void:
	var t := _table()
	var r: Rules = t[0]
	var p: PlayerState = t[1]
	var v = r.v66
	for c: String in ["Smugglers", "Corner the Market", "War Bonds", "Commodity Exchange", "Land Reform"]:
		p.hand.append("C:" + c)
	check(v.deck.orders_left(p) == 3, "three orders a round")
	for c: String in ["C:Smugglers", "C:Corner the Market", "C:War Bonds"]:
		check(v.cards.play(p, c, v.cards.targets(p, c)[0]), "order " + c)
	check(v.deck.orders_left(p) == 0, "none left")
	check(not v.cards.play(p, "C:Land Reform", {}) and p.hand.has("C:Land Reform"), "a fourth card is refused")
	check(v.cards.check(p, "C:Land Reform", {})["why"] == "No orders left.", "and check() says why")
	p.policies["Realm"] = "central_control"
	check(v.deck.orders_left(p) == 1, "Central Control gives a fourth order")
	r.dispose()


func _keeping() -> void:
	var t := _table()
	var r: Rules = t[0]
	var p: PlayerState = t[1]
	var v = r.v66
	p.deck.assign(["C:Envoy", "C:Agents", "C:Amnesty", "C:Salvage", "C:Housing", "C:Depot"])
	p.discard.clear()
	p.completed_orders.clear()
	r.s.turn += 1
	v.deck.draw_up(p)
	check(p.hand.size() == 5, "draw to five")
	var held: String = p.hand[0]
	var other: String = p.hand[1]
	check(v.deck.keep(p, held) and not v.deck.keep(p, "C:Nothing"), "keep one card in hand")
	r.s.turn += 1
	v.deck.draw_up(p)
	check(p.hand.size() == 5 and p.hand.has(held) and p.all_cards().size() == 6 and r.s.v66["nations"][ME]["keep"] == "",
			"the kept card stays, the rest are discarded")
	p.policies["Realm"] = "central_control"
	check(not v.deck.keep(p, other if p.hand.has(other) else p.hand[1]), "Central Control keeps no card")
	r.dispose()


func _deck_minimum() -> void:
	var t := _table()
	var r: Rules = t[0]
	var p: PlayerState = t[1]
	var v = r.v66
	p.deck.assign(["C:Envoy", "C:Agents", "C:Amnesty", "C:Salvage", "C:Housing", "C:Depot", "C:Guards", "C:Railway", "C:Granary"])
	p.discard.clear()
	p.completed_orders.clear()
	p.pending = [{"kind": "dispatch66", "options": []}]
	check(v.deck.choose(p, -2, ["remove", "C:Envoy"]) and p.all_cards().size() == 8, "a card can be removed down to 8")
	p.pending = [{"kind": "dispatch66", "options": []}]
	check(not v.deck.choose(p, -2, ["remove", "C:Agents"]) and p.all_cards().size() == 8, "the deck cannot go below 8")
	check(v.deck.choose(p, -2, ["improve", "C:Agents"]) and p.upgrades["C:Agents"] == "plus", "improve a card")
	p.pending = [{"kind": "dispatch66", "options": [{"card": "C:Depot", "slot": "wildcard", "why": ""}]}]
	check(v.deck.choose(p, 0, []) and p.deck.back() == "C:Depot" and p.pending.is_empty(), "a taken card goes on top")
	r.dispose()


## A plant's marks say what it takes each round, after what it makes.
func _plant_uses() -> void:
	var t := _table("Raise a Plant")
	var r: Rules = t[0]
	var p: PlayerState = t[1]
	var rn: String = _home(r)[0]
	var tid := _tid(r, rn)
	r.s.v66["regions"][rn]["stage"] = 3
	_free_slot(r, tid)
	var want := {"power": ["fuel −1"], "machine": ["steel −1", "fuel −1"], "arsenal": ["steel −1", "fuel −1"]}
	for what: String in want:
		var marks: Array = r.v66.cards.check(p, "C:Raise a Plant", {"tid": tid, "what": what})["marks"]
		var used := marks.filter(func(m): return String(m["tip"]).begins_with("Uses ") and String(m["tip"]).ends_with("it runs"))
		var got := used.map(func(m): return "%s %s" % [m["icon"], m["text"]])
		check(got == want[what] and used.all(func(m): return int(m["tone"]) == 0) and marks.size() <= 5,
				"the %s plant shows what it uses: %s of %d marks" % [what, got, marks.size()])
	r.dispose()


## The same orders on a planning copy and replayed on the real table must end alike.
func _replay() -> void:
	var t := _table("Raise a Plant")
	var r: Rules = t[0]
	var p: PlayerState = t[1]
	var rn: String = _home(r)[0]
	var tid := _tid(r, rn)
	r.s.v66["regions"][rn]["stage"] = 3
	_free_slot(r, tid)
	p.hand.append("C:Public Works")
	var copy: Rules = Snapshot.clone_rules(r)
	copy.s.next_id += 17          # a plan's ids are not the ids at resolution
	var cp: PlayerState = copy.s.players[ME]
	var orders := [["C:Raise a Plant", {"tid": tid, "what": "power"}]]
	check(copy.v66.cards.play(cp, orders[0][0], orders[0][1]), "the plant is planned")
	var at: Dictionary = copy.v66.cards.targets(cp, "C:Public Works")[0]
	check(copy.v66.cards.play(cp, "C:Public Works", at), "and Works put into it the same round")
	check(r.v66.cards.play(p, orders[0][0], orders[0][1]) and r.v66.cards.play(p, "C:Public Works", at),
			"both replay on the real table")
	check(r.s.v66["projects"].size() == 1 and r.s.v66["projects"][0]["left"] == copy.s.v66["projects"][0]["left"],
			"the same project, the same Works left")
	copy.dispose()
	r.dispose()


func _dispatch() -> void:
	var t := _table()
	var r: Rules = t[0]
	var v = r.v66
	var fields := ["Industry", "People", "Links", "War", "State", "Discovery"]
	var offered := 0
	var bad := []
	var short := 0
	var crisis := 0
	for seed_ in 30:
		r.s.secret_seed = 7000 + seed_
		for p: PlayerState in r.s.players:
			p.gold = 6.0 + seed_ % 5
			r.s.v66["nations"][p.pid]["field"] = fields[(seed_ + p.pid) % fields.size()]
			p.pending = []
			v.deck.offer(p)
			var options: Array = p.pending[0]["options"]
			if options.size() < 3:
				short += 1
			for o: Dictionary in options:
				offered += 1
				var d: Dictionary = v.cards.data(o["card"])
				if not v.cards.usable_soon(p, d["name"]):
					bad.append("%s to %s (seed %d)" % [d["name"], p.civ, seed_])
				if d.get("crisis", false):
					crisis += 1
	check(offered >= 300, "Dispatch offered %d cards over 30 seeds" % offered)
	check(bad.is_empty(), "no unusable card offered %s" % [bad.slice(0, 8)])
	check(short == 0, "every offer has three cards (%d short)" % short)
	check(crisis == 0, "no crisis card in calm times")
	var p: PlayerState = r.s.players[ME]
	r.s.v66["regions"][_home(r)[0]]["hungry"] = 1
	p.gold = 10.0
	var seen := {}
	for seed_ in 30:
		r.s.secret_seed = 9000 + seed_
		p.pending = []
		v.deck.offer(p)
		for o: Dictionary in p.pending[0]["options"]:
			if o["slot"] == "situation":
				seen[o["card"]] = o["why"]
	check(not seen.is_empty() and seen.values().all(func(w): return String(w).begins_with("Because ")),
			"the situation card names its cause: %s" % seen)
	r.dispose()
