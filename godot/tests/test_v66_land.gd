## V6.6 opening and land: 20 seeds at size 0.5 with four seats, stage rise and fall, a disputed claim, determinism
## and the V4 mirrors. Seeds "from..to" as user args split the run: -- 1 10
extends SceneTree

const SIZE := 0.5
const SEATS := 4

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", what)


func _init() -> void:
	load("res://core/content.gd").load_all()
	var args := OS.get_cmdline_user_args()
	var from := int(args[0]) if args.size() > 0 else 1
	var to := int(args[1]) if args.size() > 1 else 20
	var clean := 0
	var start := Time.get_ticks_msec()
	for seed_v in range(from, to + 1):
		var m = _make(seed_v)
		var faults: Array = m.state.v66.get("opening_faults", ["no opening ran"])
		if faults.is_empty():
			clean += 1
		var lines: Array = []
		for r: Dictionary in m.state.v66.get("opening_report", []):
			lines.append("%s gaps %s free %d %s" % [r["profile"].get_slice(" ", 0), r["gaps"], r["free"], r["answers"]])
		print("seed %d: %s\n    %s" % [seed_v, "all conditions met" if faults.is_empty() else "FAULTS " + str(faults), "\n    ".join(lines)])
		_check_opening(m, seed_v)
		_check_frame(m, seed_v)
		m.rules.dispose()
	print("two steps from home: %.0f%% of hexes show (%d regions, %d in full, %d not at all)" % [
			100.0 * two[1] / maxi(1, two[0]), two[2], two[3], two[4]])
	print("%d of %d seeds meet every condition (%.1f s)" % [clean, to - from + 1, (Time.get_ticks_msec() - start) / 1000.0])
	if from == 1:
		_check_determinism()
		_check_stages()
		_check_claims()
		_check_give()
	print("ok " if fails == 0 else "FAIL ", "%d of %d checks passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


var two := [0, 0, 0, 0, 0]     # hexes, known hexes, regions, fully known, unknown


## §18: the start shows the borderlands and the near edge of the rivals, and gives nothing else away.
func _check_frame(m, seed_v: int) -> void:
	var s = m.state
	var v = m.rules.v66
	var homes := {}
	for p in s.players:
		homes[p.pid] = Array(s.owned_names(p.pid))
	for p in s.players:
		var mem: Dictionary = s.explored.get(p.pid, {})
		var far := _region_dist(s, homes[p.pid])
		var beside: Array = far.keys().filter(func(rn): return far[rn] == 1)
		ok(beside.all(func(rn): return _share(s, mem, rn) == 1.0), "seed %d seat %d: every region beside home in full" % [seed_v, p.pid])
		var rivals := 0
		var edges: Array = []
		for o in s.players:
			if o.pid == p.pid:
				continue
			var near: int = homes[o.pid].map(func(rn): return far.get(rn, 99)).min()
			var shown: Array = homes[o.pid].filter(func(rn): return far.get(rn, 99) == near and _share(s, mem, rn) == 1.0 \
					and v.look.know(p.pid, rn) >= 1)
			if not shown.is_empty():
				rivals += 1
				edges.append_array(shown)
		ok(rivals >= 2, "seed %d seat %d: knows the near edge of %d rivals" % [seed_v, p.pid, rivals])
		var sight: PackedByteArray = s.mhex.fog(s, p.pid)
		var allowed := {}
		for rn in beside + edges + homes[p.pid]:
			for tid: String in s.regions[rn]["terr"]:
				for h: int in s.mhex.hexes_of.get(tid, []):
					allowed[s.mhex.keys[h]] = true
		ok(s.explored[p.pid].keys().all(func(k): return allowed.has(k) or sight[s.mhex.index[k]] == 2),
				"seed %d seat %d: nothing else is known" % [seed_v, p.pid])
		var memory: Dictionary = s.v66["nations"][p.pid]["marks"].get("look", {})
		ok(memory.keys().all(func(rn): return v.look.know(p.pid, rn) >= 2 or (memory[rn]["sites"].is_empty() and memory[rn]["prize"] == "")),
				"seed %d seat %d: remembered land gives no goods or prizes away" % [seed_v, p.pid])
		for rn in far:
			if far[rn] != 2:
				continue
			var share := _share(s, s.explored[p.pid], rn)
			var n := 0
			for tid: String in s.regions[rn]["terr"]:
				n += s.mhex.hexes_of.get(tid, []).size()
			two[0] += n
			two[1] += share * n
			two[2] += 1
			two[3] += 1 if share == 1.0 else 0
			two[4] += 1 if share == 0.0 else 0
	m.rules.won.scan()
	m.rules.veil.scan()
	ok(s.wonders.values().filter(func(w): return not w["found"]).size() == 1, "seed %d: the hidden Wonder stays hidden" % seed_v)
	var circles: Array = m.rules.veil.circles()
	ok(circles.size() == 2 and circles.all(func(t): return not s.T[t]["circle"]["found"]), "seed %d: two Circles, both unfound" % seed_v)


func _share(s, mem: Dictionary, rn: String) -> float:
	var n := 0
	var got := 0
	for tid: String in s.regions[rn]["terr"]:
		if s.T[tid].has("circle"):       # a Circle's ground stays blank until it is found
			continue
		for h: int in s.mhex.hexes_of.get(tid, []):
			n += 1
			got += 1 if mem.has(s.mhex.keys[h]) else 0
	return float(got) / n if n > 0 else 0.0


func _make(seed_v: int):
	var world := WorldGen.generate(SEATS, seed_v, {"size": SIZE})
	return load("res://core/match.gd").create(SEATS, seed_v, range(SEATS), world, {"edition": "v66"})


func _region_dist(s, from: Array) -> Dictionary:
	var d := {}
	for rn in from:
		d[rn] = 0
	var front: Array = from.duplicate()
	while not front.is_empty():
		var a: String = front.pop_front()
		for b: String in s.regions[a]["padj"]:
			if not d.has(b):
				d[b] = d[a] + 1
				front.append(b)
	return d


## Read back from the state itself, not from the opening's own report.
func _check_opening(m, seed_v: int) -> void:
	var s = m.state
	var land = m.rules.v66.land
	var tag := "seed %d: " % seed_v
	var faults: Array = s.v66["opening_faults"]
	var profiles: Dictionary = Data66.table("nations")["profiles"]
	ok(s.v66["regions"].size() == s.region_names.size(), tag + "a record for every region")
	ok(s.v66["sites"].size() == s.T.size(), tag + "a site for every territory")
	var homes: Array = []
	for p in s.players:
		var n: Dictionary = s.v66["nations"][p.pid]
		var mine: Array = land.regions_of(p.pid)
		homes.append(mine)
		var people := 0
		var works := 0
		var levels := {}
		for rn: String in mine:
			var r: Dictionary = land.region(rn)
			ok(int(r["stage"]) == 3, tag + "home Integrated")
			ok(int(r["people"]) <= land.room(rn), tag + "people fit room in " + rn)
			people += int(r["people"])
			for tid: String in s.regions[rn]["terr"]:
				var st: Dictionary = land.site(tid)
				if st["good"] != "":
					levels[st["good"]] = int(levels.get(st["good"], 0)) + int(st["level"])
					works += int(st["level"])
					ok(int(st["limit"]) >= int(st["level"]) and int(st["limit"]) <= 3, tag + "limit")
		ok(mine.size() == 3, tag + "three regions")
		ok(people == 12, tag + "12 people, has %d" % people)
		ok(people - works == 6, tag + "6 free hands")
		var want: Dictionary = profiles[n["profile"]]["deposits"]
		ok(levels.size() == want.size() and want.keys().all(func(g): return int(levels.get(g, 0)) == int(want[g])), tag + "deposits %s are %s" % [n["profile"], levels])
		ok(mine.has(p.capital) and mine.any(func(rn): return s.regions[rn]["terr"].keys().any(func(t): return s.TTYPE.get(t, "") == "Capital")), tag + "capital")
		var roads: int = mine.filter(func(rn): return rn != p.capital and (land.link(p.capital, rn).get("kind", "") == "road" \
				or mine.any(func(o): return o != rn and land.link(o, rn).get("kind", "") == "road"))).size()
		ok(roads == 2, tag + "home roads")
		ok(p.gold == 6.0 and p.stock["Grain"] == 4.0 and p.stock["Materiel"] == 2.0 and p.stock["Arms"] == 2.0, tag + "stores")
		ok(p.deck.size() + p.hand.size() == 10, tag + "ten cards, has %d" % (p.deck.size() + p.hand.size()))
		var units := 0
		for a: Dictionary in s.armies:
			if a["owner"] == p.pid:
				units += a["units"].size()
				ok(a.get("reserve", false), tag + "army in reserve")
		ok(units == 2, tag + "two Infantry, has %d" % units)
	var all_home: Array = []
	for h: Array in homes:
		all_home.append_array(h)
	# neighbours, borderlands and free land, unless the opening said it could not
	if faults.is_empty():
		for i in SEATS:
			var d := _region_dist(s, homes[i])
			var near := 0
			var beside_free := 0
			for j in SEATS:
				if i == j:
					continue
				var step := 99
				for rn: String in homes[j]:
					step = mini(step, int(d.get(rn, 99)))
				ok(step >= 2, tag + "no two homes touch")
				if step != 2:
					continue
				# a second neighbour-but-one across the ring may hold an independent people: count those that are borderlands
				var d2 := _region_dist(s, homes[j])
				if s.region_names.any(func(rn):
					if all_home.has(rn) or d.get(rn, 99) != 1 or d2.get(rn, 99) != 1:
						return false
					if land.region(rn)["prize"] != "":
						return true
					return s.regions[rn]["terr"].keys().any(func(t):
						var g: String = land.site(t)["good"]
						return g != "" and (not profiles[s.v66["nations"][i]["profile"]]["deposits"].has(g) \
								or not profiles[s.v66["nations"][j]["profile"]]["deposits"].has(g)))):
					near += 1
			ok(near >= 2, tag + "two neighbours one region away, with something wanted between")
			for rn: String in s.region_names:
				if d.get(rn, 99) == 1 and not all_home.has(rn) and s.regions[rn]["npc"] == "":
					beside_free += 1
			ok(beside_free >= 2, tag + "two free regions beside")
	_check_mirror(m, tag)


func _check_mirror(m, tag: String) -> void:
	var s = m.state
	var bad: Array = []
	for rn: String in s.region_names:
		var n := 0
		for tid: String in s.regions[rn]["terr"]:
			n += int(s.people.get(tid, 0))
		if n != int(s.v66["regions"][rn]["people"]):
			bad.append(rn)
	ok(bad.is_empty(), tag + "mirrored people match %s" % [bad])
	ok(not s.road.is_empty() and s.rail.is_empty(), tag + "roads mirrored")


func _check_determinism() -> void:
	var a = _make(7)
	var b = _make(7)
	ok(var_to_str(a.state.v66) == var_to_str(b.state.v66), "same seed, same s.v66")
	ok(a.state.players[0].deck == b.state.players[0].deck, "same seed, same deck")
	a.rules.dispose()
	b.rules.dispose()


func _check_stages() -> void:
	var m = _make(3)
	var s = m.state
	var land = m.rules.v66.land
	var p = s.players[0]
	var free := ""
	for rn: String in land.neighbours(p.capital) + land.regions_of(0).reduce(func(acc, h): return acc + land.neighbours(h), []):
		if int(s.regions[rn]["owner"]) < 0 and s.regions[rn]["npc"] == "":
			free = rn
			break
	ok(free != "", "a free region beside home")
	var r: Dictionary = land.region(free)
	r["claims"] = [0]
	land.settle_claims()
	ok(int(s.regions[free]["owner"]) == 0 and r["stage"] == 1, "a lone claim is Claimed")
	s.turn = 2
	land.stages()
	ok(r["stage"] == 1 and land.stage_need(free).has("2 people"), "no people, no rise")
	land.add_people(free, 2)
	land.stages()
	ok(r["stage"] == 2 and r["since"] == 2, "Secured: %d %s" % [r["stage"], land.stage_need(free)])
	s.turn = 3
	r["built"] = true
	land.stages()
	ok(r["stage"] == 2, "one Upkeep Secured is not enough")
	s.turn = 4
	land.stages()
	ok(r["stage"] == 3, "Integrated after two: %d %s" % [r["stage"], land.stage_need(free)])
	r["people"] = 6
	ok(land.is_town(free), "a town")
	r["mut"] = 1
	land.stages()
	ok(r["stage"] == 3, "one round Mutinous holds")
	ok(r["why"].any(func(w): return w[0] == "Will rebel if still Mutinous"), "and warns that it will rebel")
	var seat: Dictionary = land.region(s.players[0].capital)
	var top: int = seat["stage"]
	seat["mut"] = 2
	r["mut"] = 2
	var folk: int = r["people"]
	s.occ[s.regions[free]["terr"].keys()[0]] = 1
	land.stages()
	ok(int(s.regions[free]["owner"]) == -1 and r["stage"] == 0 and r["people"] == folk,
		"two rounds Mutinous: it rebels, free and Unclaimed, with its people")
	ok(s.occ.has(s.regions[free]["terr"].keys()[0]), "an occupier stays")
	ok(int(s.regions[s.players[0].capital]["owner"]) == 0 and seat["stage"] == top - 1, "the capital loses a stage instead")
	s.occ.clear()
	seat["mut"] = 0
	seat["stage"] = top
	land.give(free, 0, 3, 2)
	r["built"] = true
	r["mut"] = 0
	r["cut"] = 2
	var was: int = r["stage"]
	land.stages()
	ok(r["stage"] == was - 1, "cut off two rounds drops one stage")
	var tids: Array = s.regions[free]["terr"].keys()
	r["cut"] = 0
	was = r["stage"]
	for tid: String in tids:
		s.occ[tid] = 1
	land.stages()
	ok(land.held(free, 1) and not land.secure(free) and r["stage"] == was, "occupied land keeps its stage")
	for tid: String in tids:
		s.occ.erase(tid)
	m.rules.v66.mirror()
	_check_mirror(m, "after stages: ")
	m.rules.dispose()


func _check_claims() -> void:
	var m = _make(3)
	var s = m.state
	var land = m.rules.v66.land
	var free := ""
	for rn: String in s.region_names:
		if int(s.regions[rn]["owner"]) < 0 and s.regions[rn]["npc"] == "":
			free = rn
			break
	var r: Dictionary = land.region(free)
	r["claims"] = [0, 1]
	land.settle_claims()
	ok(int(s.regions[free]["owner"]) == -1 and r["claims"].size() == 2 and r["stage"] == 1, "two claims both stand")
	ok(land.stage_need(free) == ["a settled dispute"], "disputed land waits")
	ok(not land.drop_claim(s.players[2], free), "no claim to withdraw")
	ok(land.drop_claim(s.players[1], free), "a claimant withdraws")
	land.settle_claims()
	ok(int(s.regions[free]["owner"]) == 0 and r["claims"].is_empty() and r["stage"] == 1, "the other takes it")
	ok(land.drop_claim(s.players[0], free) and int(s.regions[free]["owner"]) == -1 and r["stage"] == 0, "a Claimed region can be given up")
	r["claims"] = [0, 1]
	for tid: String in s.regions[free]["terr"]:
		s.occ[tid] = 1
	land.stages()
	ok(int(s.regions[free]["owner"]) == 1, "a dispute is settled by force")
	m.rules.dispose()


func _check_give() -> void:
	var m = _make(3)
	var s = m.state
	var land = m.rules.v66.land
	var p = s.players[0]
	var cap: String = p.capital
	land.give(cap, 1, 1, 1)
	ok(int(s.regions[cap]["owner"]) == 1 and land.region(cap)["stage"] == 1 and land.region(cap)["mood"] == 1, "title changes")
	ok(p.capital != cap and int(s.regions[p.capital]["owner"]) == 0, "the capital moves")
	ok(land.identity(p.capital) == "capital", "identity follows the seat")
	var tid: String = s.regions[p.capital]["terr"].keys()[0]
	var before: int = land.room(p.capital)
	var slots: int = land.free_slots(tid)
	land.site(tid)["builds"].append({"id": "housing", "level": 1, "state": "ok", "why": "", "ran": 0})
	ok(land.room(p.capital) == before + 3 and land.free_slots(tid) == slots, "Housing adds room and takes no slot")
	land.site(tid)["builds"].append({"id": "fort", "level": 1, "state": "ok", "why": "", "ran": 0})
	ok(land.free_slots(tid) == slots - 1, "a Fort takes a slot")
	m.rules.v66.mirror()
	ok(s.regions[p.capital]["imps"].has("Fort") and s.devs.get(tid, []).size() == 2, "buildings mirrored")
	m.rules.dispose()
