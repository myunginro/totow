## V6.6 view models (core/v66/look.gd): what each seat may read about its own, a rival's, an independent, a free and an
## unseen region; alert order; the forecast line; lens colours; and the time of a full pass.
##   Godot --headless --path . -s res://tests/test_v66_look.gd
extends SceneTree

const GOOD_WORDS := ["Grain", "Materiel", "Fuel", "Luxuries", "Machines", "Arms"]

var fails := 0
var rules
var s: GameState
var e
var look


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	load("res://core/content.gd").load_all()
	var m = load("res://core/match.gd").from_setup({"edition": "v66", "seats": 4, "seed": 5000, "rounds": 8,
		"world": {"size": 0.5}, "seat_kinds": range(4).map(func(_i): return {"kind": "human"})})
	rules = load("res://core/snapshot.gd").clone_rules(m.rules)
	rules.planning = true
	s = rules.s
	e = rules.v66
	look = e.look
	check(look != null, "the facade holds look")
	if look == null:
		quit(1)
		return
	rules.start_turn(s.players[0])
	_unchanged()
	_own()
	_others()
	_remembered()
	_armies()
	_alerts()
	_words()
	_views()
	_opening(m)
	_magic()
	_colours()
	_time()
	print("%d failed" % fails)
	quit(1 if fails > 0 else 0)


func _regions(test: Callable) -> Array:
	return Array(s.region_names).filter(test)


func _mine(pid: int) -> Array:
	return _regions(func(rn): return int(s.regions[rn]["owner"]) == pid)


## Put one of pid 0's armies into a territory, so that the region comes into sight.
func _send(tid: String) -> Dictionary:
	for a in s.armies:
		if a["owner"] == 0:
			a["ter"] = tid
			a.erase("hex")
			a.erase("cover")
			rules.war.seen.clear()
			return a
	return {}


func _tid(rn: String) -> String:
	var tids: Array = s.regions[rn]["terr"].keys()
	tids.sort()
	return tids[0]


func _state_text() -> String:
	return var_to_str([s.v66, s.armies, s.occ, s.turn, s.offers, s.treaties,
		s.players.map(func(p): return [p.gold, p.works, p.stock, p.hand, p.deck, p.discard, p.pending])])


## Every public view, once.
func _all(pid: int) -> void:
	for rn in s.region_names:
		look.region(pid, rn)
		for lens in ["realm", "supply", "trade", "people", "war", "future"]:
			look.plaque(pid, rn, lens)
	for lens in ["realm", "supply", "trade", "people", "war", "future"]:
		look.lens(pid, lens)
		look.paint(pid, lens)
	look.sites(pid)
	look.links(pid)
	for a in s.armies:
		look.army(pid, a["id"])
	look.store(pid)
	look.slips(pid)
	look.forecast_line(pid)
	look.warnings(pid)
	look.report(pid)
	for other in s.players.size():
		look.nation(pid, other)
	for good in GOOD_WORDS:
		look.good_users(pid, good)
		look.tip(pid, "good", good)
	for measure in ["Industry", "Prosperity", "Commerce", "Dominion"]:
		look.tip(pid, "measure", measure)
	for estate in s.players[pid].estates:
		look.tip(pid, "estate", estate)
	for key in s.v66["links"]:
		look.tip(pid, "link", key)
	for a in s.armies:
		look.tip(pid, "army", a["id"])
	for tid in s.T:
		look.tip(pid, "site", tid)


func _unchanged() -> void:
	var before := _state_text()
	_all(0)
	check(_state_text() == before, "reading every view changes nothing")


func _own() -> void:
	var rn: String = s.players[0].capital
	var v: Dictionary = look.region(0, rn)
	check(look.know(0, rn) == 3 and v["know"] == 3 and v["who"] == "You", "own region is inside")
	check(v["people"] == int(s.v66["regions"][rn]["people"]) and v["room"] == e.land.room(rn), "own people and room")
	check(v["jobs"] == e.eco.jobs(rn) and not v["sites"].is_empty() and not v["links"].is_empty(), "own jobs, sites, links")
	var made: Dictionary = e.eco.out(rn)
	made.erase("works")
	check(v["makes"] == made, "own output is what the economy says")
	check(v["stage_name"] == "Integrated" and v["next"] == "Integrated", "own stage words")
	var p: Dictionary = look.plaque(0, rn)
	check(p["tone"] == "own" and p["ring"] == 3 and p["title"] != "", "own plaque")


func _rival_region() -> String:
	return _mine(1)[0]


func _empty_goods(v: Dictionary) -> bool:
	var sites_ok: bool = v["sites"].all(func(x): return x["gives"].is_empty() and x["why"] in ["", "Held by you"] \
			and x["builds"].all(func(b): return b["takes"].is_empty() and b["makes"].is_empty() and b["why"] == ""))
	return v["makes"].is_empty() and v["needs"].is_empty() and v["net"].is_empty() and v["main"].is_empty() \
			and v["jobs"].is_empty() and v["why"].is_empty() and v["projects"].is_empty() and v["alerts"].is_empty() \
			and v["people"] == -1 and sites_ok \
			and v["links"].all(func(l): return l["goods"].is_empty() or look.know(0, l["a"]) == 3 or look.know(0, l["b"]) == 3)


func _others() -> void:
	var rival := _rival_region()
	var r: Dictionary = s.v66["regions"][rival]
	var tid := _tid(rival)
	r["net"] = {"Fuel": 6, "Grain": -2}
	r["why"] = [["Hunger", -1]]
	r["mood"] = 2
	s.v66["projects"].append({"id": 900, "pid": 1, "card": "C:Raise a Plant", "what": "power", "rn": rival, "tid": tid,
		"link": "", "arg": {}, "left": 3, "total": 6, "program": true})
	s.v66["sites"][tid]["builds"].append({"id": "arsenal", "level": 1, "state": "idle", "why": "no Fuel", "ran": 0})

	# unseen: blank paper
	var unseen: Array = _regions(func(rn): return look.know(0, rn) == 0)
	check(not unseen.is_empty(), "there is unseen land")
	var blank: Dictionary = look.region(0, unseen[0])
	check(blank["know"] == 0 and blank["name"] == "" and blank["owner"] == -1 and blank["sites"].is_empty() \
			and blank["prize"] == "" and blank["identity"] == "", "an unseen region says nothing")
	check(look.plaque(0, unseen[0]).is_empty() and look.site(0, _tid(unseen[0]))["name"] == "", "no plaque or site for it")

	_send(tid)
	check(look.know(0, rival) == 2, "an army there puts a rival region in sight")
	var v: Dictionary = look.region(0, rival)
	check(v["owner"] == 1 and v["stage"] >= 1 and not v["sites"].is_empty(), "seen: owner, stage, sites")
	check(_empty_goods(v), "seen without agents: no goods, projects or mood causes")
	check(v["mood"] == -1, "seen: a calm region shows no mood")
	var st: Dictionary = look.site(0, tid)
	check(st["builds"].size() > 0 and st["state"] == "idle" and st["project"].get("left", 0) == -1,
			"seen: buildings and the building site, not the Works behind it")
	check(look.plaque(0, rival)["number"] == "" and look.plaque(0, rival, "people")["number"] == "", "no numbers on its plaque")
	r["mood"] = 0
	check(look.region(0, rival)["mood"] == 0, "seen: red flags show")
	r["mood"] = 2
	check(look.nation(0, 1)["spare"].is_empty(), "no spare goods of a rival without agents")

	s.v66["agents"]["0|" + rival] = s.turn + 2
	v = look.region(0, rival)
	check(v["know"] == 3 and v["net"].get("Fuel", 0) == 6 and v["why"].size() == 1 and v["projects"].size() == 1,
			"agents see goods, causes and projects")
	check(v["alerts"].is_empty(), "a rival's troubles are not the viewer's alerts")
	s.v66["regions"][rival]["mods"]["silence"] = s.turn + 1
	check(look.know(0, rival) <= 1 and look.region(0, rival)["sites"].all(func(x): return x["builds"].is_empty()),
			"the Rite of Silence shuts it")
	s.v66["regions"][rival]["mods"].erase("silence")
	s.v66["agents"].erase("0|" + rival)

	var npc: Array = _regions(func(rn): return String(s.regions[rn]["npc"]) != "")
	_send(_tid(npc[0]))
	var n: Dictionary = look.region(0, npc[0])
	check(n["know"] == 2 and n["npc"] != "" and n["owner"] == -1 and _empty_goods(n), "an independent in sight")
	check(look.plaque(0, npc[0])["tone"] == "npc" and n.has("want"), "its tone, and what it wants")

	var free: Array = _regions(func(rn): return int(s.regions[rn]["owner"]) < 0 and String(s.regions[rn]["npc"]) == "")
	_send(_tid(free[0]))
	var f: Dictionary = look.region(0, free[0])
	check(f["know"] == 2 and f["who"] == "Free land" and f["stage_name"] == "Unclaimed" and _empty_goods(f), "free land in sight")
	check(look.plaque(0, free[0])["tone"] == "free", "free tone")


func _remembered() -> void:
	_send(_tid(s.players[0].capital))
	var far: Array = _regions(func(rn): return look.know(0, rn) == 0 and int(s.regions[rn]["owner"]) < 0)
	var rn: String = far[0]
	var tid := _tid(rn)
	var marks: Dictionary = s.v66["nations"][0]["marks"]
	marks["look"][rn] = {"round": 3, "owner": 2, "npc": "", "identity": "coalfield", "prize": "",
		"sites": {tid: {"good": "Fuel", "level": 2, "limit": 3, "place": ""}}}
	s.v66["sites"][tid]["good"] = "Grain"
	var v: Dictionary = look.region(0, rn)
	check(v["know"] == 1 and v["round_seen"] == 3 and v["owner"] == 2, "remembered: the old owner and round")
	var row: Array = v["sites"].filter(func(x): return x["tid"] == tid)
	check(row[0]["good"] == "Fuel" and row[0]["level"] == 2 and row[0]["builds"].is_empty(), "remembered: the old deposit")
	check(v["stage"] == -1 and v["mood"] == -1 and _empty_goods(v), "remembered: nothing newer")
	var p: Dictionary = look.plaque(0, rn)
	check(p["faded"] and p["number"] == "round 3" and p["ring"] == 0, "a faded plaque")
	# remember() keeps what is in sight
	_send(tid)
	look.remember(0)
	check(int(marks["look"][rn]["round"]) == s.turn and marks["look"][rn]["sites"][tid]["good"] == "Grain",
			"remember() writes what is seen")
	_send(_tid(s.players[0].capital))


func _armies() -> void:
	var own: Dictionary = s.armies.filter(func(a): return a["owner"] == 0)[0]
	var v: Dictionary = look.army(0, own["id"])
	check(v["units"].size() == own["units"].size() and v["ready"] != null and v["supplied"] != null, "own army in full")
	var other: Dictionary = s.armies.filter(func(a): return a["owner"] == 1)[0]
	_send(other["ter"])
	var w: Dictionary = look.army(0, other["id"])
	check(not w.is_empty() and w["units"].is_empty() and w["general"].is_empty() and w["order"].is_empty() \
			and w["size"] == other["units"].size() and w["power"].size() == 2 and w["ready"] == null, "a rival army: size and a range")
	_send(_tid(s.players[0].capital))


func _alerts() -> void:
	var rn: String = _mine(0).filter(func(x): return x != s.players[0].capital)[0]
	var r: Dictionary = s.v66["regions"][rn]
	var tid := _tid(rn)
	var kinds := func(): return look.region(0, rn)["alerts"].map(func(a): return a["kind"])
	r["mood"] = 0
	r["cut"] = 1
	r["idle"] = [[tid, "arsenal", "no Fuel"]]
	r["left"] = {"Fuel": 2}
	r["people"] = 99
	s.v66["sites"][tid]["builds"] = []
	check(kinds.call() == ["mutinous", "cut", "idle", "full", "crowded", "slot"], "alerts in order: %s" % [kinds.call()])
	r["short"] = {"Grain": 2}
	check(kinds.call()[0] == "starving", "hunger comes before mutiny")
	s.occ[tid] = 1
	check(kinds.call().slice(0, 2) == ["enemy", "starving"], "an enemy inside comes first")
	r["mut"] = 1
	check(look.region(0, rn)["alerts"].any(func(a): return a["words"].begins_with("About to rebel")), "about to rebel, in words")
	r["mut"] = 0
	var v: Dictionary = look.region(0, rn)
	check(v["alert"]["kind"] == "enemy" and look.plaque(0, rn)["alert"] == v["alert"]["icon"], "the plaque carries the worst")
	check(v["alerts"].all(func(a): return a["words"] != "" and (not a["fix"].is_empty() or a["words"].contains("No fix"))),
			"every problem has a fix or says there is none")
	var good_fix: bool = true
	for a in v["alerts"]:
		for f in a["fix"]:
			good_fix = good_fix and f.has("label") and (f.has("cmd") or f.has("lens") or f.has("card"))
			if f.has("card"):
				good_fix = good_fix and s.players[0].hand.has(f["card"])
			if f.has("cmd"):
				var copy = load("res://core/snapshot.gd").clone_rules(rules)
				copy.planning = true
				var args: Dictionary = f["cmd"].duplicate(true)
				args.erase("type")
				good_fix = good_fix and copy.order(copy.s.players[0], f["cmd"]["type"], args)
				copy.dispose()
	check(good_fix, "every fix offered can be carried out")
	rules.planning = false
	check(not kinds.call().has("slot"), "a free slot is an alert only while planning")
	rules.planning = true
	var slips: Array = look.slips(0)
	check(slips.size() <= 4 and not slips.is_empty() and slips[0]["rn"] == rn, "slips: four at most, worst first")
	s.occ.erase(tid)


## At the opening nothing shouts: no red alert, no ringed plaque, one quiet hint at most for the free slots.
func _opening(m) -> void:
	var copy = load("res://core/snapshot.gd").clone_rules(m.rules)
	copy.planning = true
	var v = copy.v66.look
	var loud: Array = []
	for pid in 4:
		copy.start_turn(copy.s.players[pid])
		for rn in copy.s.owned_names(pid):
			var r: Dictionary = v.region(pid, rn)
			loud.append_array(r["alerts"].filter(func(a): return not a["quiet"]).map(func(a): return a["words"]))
			var p: Dictionary = v.plaque(pid, rn)
			if p["alert"] != "" or String(p["number"]).begins_with("-"):
				loud.append("plaque of " + rn)
		var goods: Dictionary = v.store(pid)["goods"]
		for good in goods:
			if goods[good]["red"]:
				loud.append("%d: %s is red" % [pid, good])
		var slips: Array = v.slips(pid)
		if slips.filter(func(x): return x.get("quiet", false)).size() > 0 and slips.size() > 1:
			loud.append("%d: a slot slip beside others" % pid)
	check(loud.is_empty(), "no red sign at the opening %s" % [loud])
	copy.dispose()


func _views() -> void:
	var rn: String = _mine(0)[0]
	var view: Dictionary = look.estates(0)
	check(view["estates"].size() == 3 and view["estates"][0].has("word") and view["petition"].has("needs"), "estates: stances and petition")
	var at: Dictionary = view["petition"]["needs"]
	check(at.keys().all(func(k): return s.regions.has(k) or s.T.has(k)), "a petition lights real places")
	var o: Dictionary = look.orders(0)
	check(o["most"] == 3 and o["left"] == 3 and o["filled"].is_empty(), "three seals, empty")
	s.v66["nations"][0]["orders"].append({"card": "C:Housing", "what": "", "at": {"rn": rn}})
	o = look.orders(0)
	check(o["filled"][0]["title"] == "Housing" and o["filled"][0]["where"] != "" and o["left"] == 2, "a filled seal")
	s.v66["nations"][0]["orders"].clear()
	var npc: Array = _regions(func(x): return String(s.regions[x]["npc"]) != "")
	_send(_tid(npc[0]))
	var n: Dictionary = look.region(0, npc[0])
	check(n["want"] != "" and n["offer"] != "" and n["budget"] > 0 and n["influence"] == 0, "an independent's want, offer, budget, Influence")
	_send(_tid(s.players[0].capital))


func _words() -> void:
	var f: Dictionary = e.eco.forecast(0)
	var line: String = look.forecast_line(0)
	var want := true
	var grows: int = f["grow"].size() * int(Data66.table("economy")["growth_grain"])
	for good in f["goods"]:
		var delta: int = int(f["goods"][good]["after"]) - int(f["goods"][good]["now"]) + (grows if good == "Grain" else 0)
		var name_: String = "Ore" if good == "Materiel" else good
		if delta == 0:
			want = want and not line.contains(" " + name_)
		else:
			want = want and line.contains("%s%d %s" % ["+" if delta > 0 else "−", absi(delta), name_])
	if int(f["gold"]) != 0:
		want = want and line.contains("%d Gold" % absi(int(f["gold"])))
	check(want and line.begins_with("Next round: ") and not line.contains("Materiel"), "forecast line = eco.forecast: " + line)
	var st: Dictionary = look.store(0)
	check(st["goods"].keys() == f["goods"].keys() and st["goods"]["Fuel"]["after"] == f["goods"]["Fuel"]["after"] \
			and st["words"].size() == f["goods"].size(), "store = forecast with words")
	check(grows == 0 or ((line.contains("grows: ") and line.contains("(−%d Grain)" % grows)) and st["goods"]["Grain"]["grows"] == grows), "growth is said as growth")
	check(st["supply"] == ["armies", "rail", "plants"] and st["exchange"].is_empty(), "store: supply order, no Exchange yet")
	check(look.warnings(0).any(func(w): return w.contains("unused")), "unused orders are warned of")
	var tips := true
	for kind in [["good", "Grain"], ["measure", "Dominion"], ["estate", s.players[0].estates[0]],
			["region", s.players[0].capital], ["site", _tid(s.players[0].capital)], ["link", s.v66["links"].keys()[0]]]:
		var t: Array = look.tip(0, kind[0], kind[1])
		tips = tips and t.size() <= 4
	check(tips and look.tip(0, "good", "Grain").size() >= 2, "tips of at most four lines")
	var rep: Dictionary = look.report(0)
	check(rep["you"].size() <= 5 and rep["world"].size() <= 3, "a short report")


## Machado 2009, full deuteranopia and protanopia, on linear light.
func _sim(c: Color, m: Array) -> Vector3:
	var l := c.srgb_to_linear()
	var v := Vector3(l.r, l.g, l.b)
	var out := Color(clampf(v.dot(m[0]), 0, 1), clampf(v.dot(m[1]), 0, 1), clampf(v.dot(m[2]), 0, 1)).linear_to_srgb()
	return Vector3(out.r, out.g, out.b)


func _colours() -> void:
	var sims := [[Vector3(0.367, 0.861, -0.228), Vector3(0.280, 0.673, 0.047), Vector3(-0.012, 0.043, 0.969)],
		[Vector3(0.152, 1.053, -0.205), Vector3(0.115, 0.786, 0.099), Vector3(-0.004, -0.048, 1.052)]]
	for lens in ["supply", "trade", "people", "war", "future"]:
		var legend: Array = look.lens(0, lens)["legend"]
		var worst := 9.0
		for i in legend.size():
			for j in range(i + 1, legend.size()):
				for m in sims:
					worst = minf(worst, _sim(legend[i][0], m).distance_to(_sim(legend[j][0], m)))
		check(legend.size() >= 3 and worst > 0.2, "%s legend told apart without red-green sight (%.2f)" % [lens, worst])
	var paint: Dictionary = look.paint(0)
	var ok: bool = not paint["lens"] and not paint["wash"].is_empty()
	for tid in paint["over"]:
		ok = ok and paint["over"][tid][0] in ["claimed", "integrated", "occupied", "disputed"]
	for tid in paint["wash"]:
		ok = ok and look.know(0, s.T[tid]["h"]) > 0
	check(ok and look.paint(0, "supply")["lens"], "paint covers known land only")


func _ms(what: Callable) -> float:
	what.call()
	var best := 1e9
	for i in 3:
		var t := Time.get_ticks_usec()
		what.call()
		best = minf(best, (Time.get_ticks_usec() - t) / 1000.0)
	return best


## Every hex of rn seen, so that pid 0 knows the region.
func _show_region(rn: String) -> void:
	var mem: Dictionary = s.explored.get_or_add(0, {})
	for tid: String in s.regions[rn]["terr"].keys():
		for i in s.mhex.hexes_of.get(tid, []):
			mem[s.mhex.keys[i]] = true
	rules.war.seen.clear()


func _said(pid: int, rn: String, tid: String) -> String:
	return str([look.region(pid, rn), look.site(pid, tid), look.tip(pid, "region", rn), look.tip(pid, "site", tid),
		look.plaque(pid, rn), look.sites(pid).get(tid, {})])


## §14: a known, a hidden and a restored Wonder, and a Circle at a Veil of 9 and of 8.
func _magic() -> void:
	var veil_was: float = s.veil
	var known := ""
	var hidden := ""
	var circle := ""
	for tid: String in s.wonders:
		if s.wonders[tid]["found"] and known == "":
			known = tid
		elif not s.wonders[tid]["found"]:
			hidden = tid
	for tid: String in s.T:
		if s.T[tid].has("circle"):
			circle = tid
			break
	check(known != "" and hidden != "" and circle != "", "the world holds a known and a hidden Wonder and a Circle")
	for tid: String in [known, hidden, circle]:
		_show_region(s.T[tid]["h"])

	var rn: String = s.T[known]["h"]
	var name_: String = s.wonders[known]["name"]
	var r: Dictionary = look.region(0, rn)
	check(r["wonder"].get("name", "") == name_ and r["wonder"]["restore"] != "" and r["wonder"]["now"] != r["wonder"]["restore"],
		"a known Wonder: name, effect now and what restoring gives")
	check(name_ in " ".join(look.tip(0, "region", rn)) and name_ in " ".join(look.tip(0, "site", known))
		and look.tip(0, "region", rn).size() <= 4, "both tips name it")
	var hand: Array = s.players[0].hand
	hand.append("C:Restore a Wonder")
	check(look.region(0, rn)["wonder"]["card"] == "Restore a Wonder", "the card that restores it, when in hand")
	hand.erase("C:Restore a Wonder")

	var secret: String = s.wonders[hidden]["name"]
	var at: String = s.T[hidden]["h"]
	var owner_was: int = s.regions[at]["owner"]
	s.regions[at]["owner"] = 0
	s.v66["regions"][at]["why"] = [[secret, 1]]
	hand.append("C:Restore a Wonder")
	check(not secret in _said(0, at, hidden) and look.region(0, at)["wonder"].is_empty(), "a hidden Wonder appears nowhere")
	check(look.known_targets("C:Restore a Wonder", [{"tid": hidden}]).is_empty()
		and not "Restore a Wonder" in look.site(0, hidden)["can"], "nor is it offered as a target")
	var view: Dictionary = load("res://core/net/view.gd").for_seat(s, 0, rules, {}, [], [])
	check(view["state"].has("wonders") and not view["state"]["wonders"].has(hidden), "nor does a seat's view carry it")
	hand.erase("C:Restore a Wonder")
	s.regions[at]["owner"] = owner_was
	s.v66["regions"][at]["why"] = []

	s.wonders[known]["restored"] = true
	r = look.region(0, rn)
	check(r["wonder"]["done"] and r["wonder"]["restore"] == "" and r["wonder"]["card"] == "", "a restored Wonder offers no more")

	var cn: String = s.T[circle]["h"]
	var circle_name: String = s.T[circle]["circle"]["name"]
	s.T[circle]["circle"]["found"] = false
	s.veil = 9.0
	check(look.region(0, cn)["circle"].is_empty() and not circle_name in _said(0, cn, circle), "Veil 9: an unfound Circle is not shown")
	s.veil = 8.0
	e.cards.show_circles()
	r = look.region(0, cn)
	check(r["circle"].get("name", "") == circle_name and "2 Veil" in r["circle"]["words"], "Veil 8: it is named, with what sealing gives")
	check(circle_name in " ".join(look.tip(0, "site", circle)) and "2 Veil" in " ".join(look.tip(0, "region", cn)), "and the tips say so")
	s.veil = veil_was
	s.wonders[known]["restored"] = false


func _time() -> void:
	var a := _ms(func(): look.regions(0))
	var b := _ms(func(): look.plaques(0))
	var c := _ms(func():
		for rn in s.region_names:
			if look.know(0, rn) > 0:
				look.region(0, rn))
	var d := _ms(func():
		for rn in s.region_names:
			look.plaque(0, rn))
	print("     full pass over %d regions: regions() %.1f ms, plaques() %.1f ms; one call each %.1f and %.1f ms" \
			% [s.region_names.size(), a, b, c, d])
	check(a < 15.0 and b < 15.0, "a full pass gathered once is under 15 ms")
