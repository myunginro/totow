## V6.6 setup pass over the generator's output (design §16): seats in contact, borderlands, independents, deposits and
## each nation's start. The arrangement comes from the world seed (deals and decks from the secret seed). Numbers in
## data/v66/land.json and nations.json. What a map cannot give is written to s.v66["opening_faults"].
extends RefCounted

const GOODS := ["Grain", "Materiel", "Fuel", "Luxuries"]

var e
var s: GameState
var q: Dictionary
var profiles: Dictionary
var rng := RandomNumberGenerator.new()

# the region graph: passable land borders only
var names: Array = []          # region ids, sorted
var idx := {}                  # id -> index
var nbs: Array = []            # index -> [index]
var coastal := {}              # tid -> true
var base_sites := {}           # tid -> the deposit and special place the land would have unclaimed
var base_place := {}


static func apply(engine) -> void:
	var o = load("res://core/v66/opening.gd").new()
	o._run(engine)


func _run(engine) -> void:
	e = engine
	s = e.s
	q = Data66.table("land")
	profiles = Data66.table("nations")
	rng.seed = hash([s.world_seed, "v66opening"])
	if s.mhex == null:
		e.rules.init_hexes()
	if s.land_out.is_empty():
		e.rules.ter.assign_land()
	coastal = e.rules.ter._coast()
	_graph()
	_roll_free_land()
	var best := _place_magic(_arrange())
	_write(best)


# ================================================================== the graph
func _graph() -> void:
	names = Array(s.region_names)
	names.sort()
	for i in names.size():
		idx[names[i]] = i
	for n: String in names:
		var list: Array = []
		for m: String in s.regions[n]["padj"]:
			if idx.has(m):
				list.append(idx[m])
		nbs.append(list)


func _tids(i: int) -> Array:
	var out: Array = s.regions[names[i]]["terr"].keys()
	out.sort()
	return out


func _room(tids: Array, capital := "") -> int:
	var n := 0
	for tid: String in tids:
		n += int(q["room"]["urban" if s.TT.get(tid, "") == "urban" or tid == capital else "land"])
	return n


## Region steps from a set of regions.
func _dist(from: Array) -> Dictionary:
	var d := {}
	for i in from:
		d[i] = 0
	var front: Array = from.duplicate()
	var k := 0
	while k < front.size():
		var i: int = front[k]
		k += 1
		for j: int in nbs[i]:
			if not d.has(j):
				d[j] = d[i] + 1
				front.append(j)
	return d


# ================================================================== the land before anyone holds it
## The deposit or special place of every territory, as it lies when unclaimed.
func _roll_free_land() -> void:
	for n: String in names:
		var tids: Array = s.regions[n]["terr"].keys()
		tids.sort()
		var ruined: bool = s.regions[n]["ruins"] and tids.size() > 1
		for tid: String in tids:
			var place: String = s.TTYPE.get(tid, "")
			if place == "Capital" or q["places_dropped"].has(place):
				place = ""
			if ruined and place == "":
				place = "Ruin"
				ruined = false
			base_place[tid] = place
			var st := {"good": "", "level": 0, "limit": 0, "slots": 1, "builds": [], "mods": {}}
			if place == "" and not s.wonders.has(tid):
				var r := RandomNumberGenerator.new()
				r.seed = hash([s.world_seed, tid, "v66deposit"])
				var w: Dictionary = q["deposits"].get(s.TT.get(tid, "plains"), q["deposits"]["plains"])
				st["good"] = Terrain._weighted(r, w)
				st["level"] = 2 if r.randf() < float(q["rich_share"]) else 1
				st["limit"] = mini(int(q["level_max"]), int(st["level"]) + r.randi_range(0, 1))
			base_sites[tid] = st


# ================================================================== where the seats go
## Connected sets of three regions that could be a nation's home.
func _homes(room_min: int) -> Array:
	var usable := func(i: int) -> bool:
		var r: Dictionary = s.regions[names[i]]
		return not r["island"] and not r["far"] and r["kind"] != "city"
	var seen := {}
	var out: Array = []
	for c in names.size():
		if not usable.call(c):
			continue
		for a in nbs[c].size():
			for b in range(a + 1, nbs[c].size()):
				var set_: Array = [c, nbs[c][a], nbs[c][b]]
				if not usable.call(set_[1]) or not usable.call(set_[2]):
					continue
				var key: Array = set_.duplicate()
				key.sort()
				if seen.has(key):
					continue
				seen[key] = true
				var tids: Array = []
				var held_by_others := 0
				var urban := false
				for i: int in set_:
					tids += _tids(i)
					if s.regions[names[i]]["npc"] != "" and s.regions[names[i]]["kind"] != "lordship":
						held_by_others += 1
				for tid: String in _tids(c):
					urban = urban or s.TT.get(tid, "") == "urban"
				if _room(tids) + (0 if urban else 2) < room_min:
					continue
				var mask := _mask(set_)
				var near: Array = set_.duplicate()
				for i: int in set_:
					near += nbs[i]
				out.append({"set": set_, "mask": mask, "near": _mask(near), "npc": held_by_others, "tids": tids.size()})
	return out


func _mask(list: Array) -> PackedInt64Array:
	var m := PackedInt64Array()
	m.resize(names.size() / 62 + 1)
	for i: int in list:
		m[i / 62] |= 1 << (i % 62)
	return m


static func _meet(a: PackedInt64Array, b: PackedInt64Array) -> bool:
	for k in a.size():
		if a[k] & b[k]:
			return true
	return false


## 0 overlapping, 1 touching, 2 exactly one region between, 3 farther.
static func _gap(a: Dictionary, b: Dictionary) -> int:
	if _meet(a["mask"], b["mask"]):
		return 0
	if _meet(a["near"], b["mask"]):
		return 1
	return 2 if _meet(a["near"], b["near"]) else 3


## A ring of `n` homes: each neighbouring pair with one region between, no two touching. `loose` allows wider gaps.
func _ring(cands: Array, n: int, loose: bool) -> Array:
	var ring: Array = []
	var pool: Array = cands
	for k in n:
		var fit: Array = []
		for c: Dictionary in pool:
			var ok := true
			for i in ring.size():
				var g := _gap(c, ring[i])
				var beside := i == k - 1 or (k == n - 1 and i == 0)
				if g < 2 or (beside and not loose and g != 2):
					ok = false
					break
			if ok:
				fit.append(c)
		if fit.is_empty():
			return []
		# homes that take least from others come up most often
		var pick: Dictionary = fit[rng.randi_range(0, fit.size() - 1)]
		var other: Dictionary = fit[rng.randi_range(0, fit.size() - 1)]
		if other["npc"] < pick["npc"]:
			pick = other
		ring.append(pick)
	return ring


## Which profile each seat plays: its civ's if that is one of the four, else dealt.
func _profiles_of_seats() -> Array:
	var order: Array = profiles["order"]
	var out: Array = []
	var deal := RandomNumberGenerator.new()
	deal.seed = hash([s.secret_seed, "v66profiles"])
	for p: PlayerState in s.players:
		out.append(p.civ if order.has(p.civ) else "")
	var bag: Array = []
	for i in out.size():
		if out[i] != "":
			continue
		if bag.is_empty():
			bag = order.filter(func(x): return not out.has(x))
			if bag.is_empty():
				bag = order.duplicate()
		out[i] = bag.pop_at(deal.randi_range(0, bag.size() - 1))
	return out


## The first ring of homes that meets every condition, else the one that fails fewest.
func _arrange() -> Dictionary:
	var seats := s.players.size()
	var prof := _profiles_of_seats()
	var o: Dictionary = q["opening"]
	var best := {}
	var tried := 0
	for stage: Array in [[int(o["home_room_min"]), false], [int(profiles["start"]["people"]), false], [int(profiles["start"]["people"]), true], [0, true]]:
		var cands := _homes(stage[0])
		var seen := {}
		for attempt in int(o["attempts"]):
			var ring := _ring(cands, seats, stage[1])
			if ring.is_empty():
				continue
			# which seat sits where round the ring
			var at: Array = range(seats)
			for i in range(at.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var t = at[i]
				at[i] = at[j]
				at[j] = t
			var sets: Array = []
			sets.resize(seats)
			for k in seats:
				sets[at[k]] = ring[k]["set"]
			var key := str(sets)
			if seen.has(key):
				continue
			seen[key] = true
			var plan := _plan(sets, at, prof)
			tried += 1
			if best.is_empty() or plan["faults"].size() < best["faults"].size():
				best = plan
			if best["faults"].is_empty() or tried >= int(o["rings_tried"]) * (stage[1] as int + 1):
				break
		if not best.is_empty():
			break
	if best.is_empty():
		best = _last_resort(prof)
	return best


## No ring at all: seats as far apart as the map lets them.
func _last_resort(prof: Array) -> Dictionary:
	var sets: Array = []
	var used := {}
	for p: PlayerState in s.players:
		var d := _dist(used.keys())
		var free: Array = range(names.size()).filter(func(i): return not used.has(i) and not nbs[i].is_empty())
		free.sort_custom(func(a, b): return [-d.get(a, 99), a] < [-d.get(b, 99), b])
		var set_: Array = [free[0]]
		for i: int in set_:
			for j: int in nbs[i]:
				if set_.size() < 3 and not used.has(j) and not set_.has(j):
					set_.append(j)
		for i: int in set_:
			used[i] = true
		sets.append(set_)
	var plan := _plan(sets, range(sets.size()), prof)
	plan["faults"].append("no ring of homes fits the map")
	return plan


# ================================================================== one arrangement, weighed
## Borderlands, free land, independents, home deposits and every check, without touching the state.
func _plan(sets: Array, at: Array, prof: Array) -> Dictionary:
	var o: Dictionary = q["opening"]
	var faults: Array = []
	var seats := sets.size()
	var home := {}          # region index -> pid
	for pid in seats:
		for i: int in sets[pid]:
			home[i] = pid
	var npc := {}           # region index -> independent
	for i in names.size():
		var r: Dictionary = s.regions[names[i]]
		if not home.has(i) and r["npc"] != "" and r["kind"] != "lordship":
			npc[i] = r["npc"]
	var dists: Array = sets.map(func(set_): return _dist(set_))
	var touch: Array = []   # pid -> regions beside its home
	for pid in seats:
		touch.append(range(names.size()).filter(func(i): return not home.has(i) and dists[pid].get(i, 99) == 1))

	# the borderland of each neighbouring pair
	var pairs: Array = []
	if seats == 2:
		pairs.append([at[0], at[1]])
	elif seats > 2:
		for k in seats:
			pairs.append([at[k], at[(k + 1) % seats]])
	var border := {}        # region index -> [pid, pid]
	for pair: Array in pairs:
		var between: Array = touch[pair[0]].filter(func(i): return touch[pair[1]].has(i) and not border.has(i))
		if between.is_empty():
			faults.append("%s and %s have no single region between them" % [prof[pair[0]], prof[pair[1]]])
			continue
		between.sort_custom(func(a, b): return [int(npc.has(a)), -_open_tids(a).size(), a] < [int(npc.has(b)), -_open_tids(b).size(), b])
		border[between[0]] = pair
		npc.erase(between[0])

	# free land beside every nation
	for pid in seats:
		var free: Array = touch[pid].filter(func(i): return not npc.has(i))
		var held: Array = touch[pid].filter(func(i): return npc.has(i))
		held.sort_custom(func(a, b): return [int(s.regions[names[a]]["kind"] == "gp"), a] < [int(s.regions[names[b]]["kind"] == "gp"), b])
		while free.size() < int(o["free_touch"]) and not held.is_empty():
			var i: int = held.pop_front()
			npc.erase(i)
			free.append(i)
		if free.size() < int(o["free_touch"]):
			faults.append("%s touches only %d free regions" % [prof[pid], free.size()])

	var made := _independent_in_a_gap(npc, home, border, dists, touch)
	if seats > 1 and not _has_gap_independent(npc, dists):
		faults.append("no independent people holds a gap between nations")

	# deposits of the borderlands: what the neighbours are short of
	var sites := {}         # tid -> site, where it differs from the unclaimed land
	for i: int in border:
		var pair: Array = border[i]
		var wanted: Array = []
		for k in 2:
			var me: int = pair[k]
			var other: int = pair[1 - k]
			for g: String in profiles["profiles"][prof[me]]["short"]:
				if not wanted.has(g) and not _deposit_near(g, dists[me], home, sites, border):
					wanted.append(g)
		if wanted.is_empty():
			# at least one of the two lacks it
			for g: String in GOODS:
				if pair.any(func(pid): return int(profiles["profiles"][prof[pid]]["deposits"].get(g, 0)) == 0):
					wanted.append(g)
					break
		var open := _open_tids(i)
		for k in mini(wanted.size(), open.size()):
			sites[open[k]] = {"good": wanted[k], "level": int(o["borderland_level"]), "limit": int(o["borderland_limit"]),
				"slots": 1, "builds": [], "mods": {}}

	# prizes: borderlands whose ground names one
	var prizes := {}
	for i: int in border:
		if prizes.size() >= int(o["prizes_max"]):
			break
		var kind := _prize_kind(i, sites)
		var lacked := _lacked_deposit(i, border[i], prof, sites)
		if kind != "" or not lacked:
			var title: String = s.regions[names[i]].get("title", names[i])
			prizes[i] = String(q["prizes"][kind if kind != "" else "other"]) % title
		if not lacked and not prizes.has(i):
			faults.append("%s has neither Prize nor a wanted deposit" % names[i])
	# a few places worth fighting for on every map
	for i: int in border:
		if prizes.size() >= mini(int(o["prizes_min"]), border.size()):
			break
		if not prizes.has(i):
			prizes[i] = String(q["prizes"]["other"]) % s.regions[names[i]].get("title", names[i])

	var capitals: Array = []
	var people: Array = []
	for pid in seats:
		var h := _home_land(sets[pid], prof[pid], sites)
		capitals.append(h["capital"])
		people.append(h["people"])
		faults.append_array(h["faults"])

	# the checks a player would make: answers to the shortage, and a partner to reach
	var report: Array = []
	for pid in seats:
		var p: Dictionary = profiles["profiles"][prof[pid]]
		var partner := false
		var answers := {}
		for g: String in p["short"]:
			var list: Array = []
			if _seller_reached(g, pid, sets, prof, home, npc, sites):
				list.append("buy")
				partner = true
			if _deposit_near(g, dists[pid], home, sites, border):
				list.append("take")
			var deck: Array = profiles["start"]["deck"] + p["cards"]
			if o["workarounds"].get(g, []).any(func(c): return deck.has(c)):
				list.append("work around")
			answers[g] = list
			if list.size() < int(o["answers_needed"]):
				faults.append("%s has %d answer(s) to its lack of %s" % [prof[pid], list.size(), o["good_words"][g]])
		if not partner:
			for g: String in GOODS:
				if int(p["deposits"].get(g, 0)) == 0 and _seller_reached(g, pid, sets, prof, home, npc, sites):
					partner = true
		if not partner and seats > 1:
			faults.append("%s has no route to a trading partner" % prof[pid])
		var free_beside: Array = touch[pid].filter(func(i): return not npc.has(i))
		var gaps: Array = []
		for pair: Array in pairs:
			if pair.has(pid):
				var other: int = pair[1] if pair[0] == pid else pair[0]
				var step := 99
				for i: int in sets[other]:
					step = mini(step, dists[pid].get(i, 99))
				gaps.append(step - 1)
				if step != 2:
					faults.append("%s is %d regions from its neighbour %s" % [prof[pid], step - 1, prof[other]])
		report.append({"profile": prof[pid], "gaps": gaps, "answers": answers, "free": free_beside.size()})

	return {"faults": faults, "sets": sets, "at": at, "prof": prof, "npc": npc, "made": made, "border": border, "sites": sites,
		"prizes": prizes, "capitals": capitals, "people": people, "report": report}


## Territories of a region that can carry a deposit.
func _open_tids(i: int) -> Array:
	return _tids(i).filter(func(t): return base_place[t] == "" and not s.wonders.has(t))


func _site_of(tid: String, sites: Dictionary) -> Dictionary:
	return sites.get(tid, base_sites[tid])


## Is a deposit of g within reach of a nation, on land no nation starts with?
func _deposit_near(g: String, dist: Dictionary, home: Dictionary, sites: Dictionary, _border: Dictionary) -> bool:
	for i: int in dist:
		if dist[i] <= int(q["opening"]["take_reach"]) and not home.has(i):
			for tid: String in _tids(i):
				var st := _site_of(tid, sites)
				if st["good"] == g and int(st["level"]) > 0:
					return true
	return false


func _lacked_deposit(i: int, pair: Array, prof: Array, sites: Dictionary) -> bool:
	for tid: String in _tids(i):
		var g: String = _site_of(tid, sites)["good"]
		if g != "" and pair.any(func(pid): return int(profiles["profiles"][prof[pid]]["deposits"].get(g, 0)) == 0):
			return true
	return false


## Can pid buy g: from a nation that has it to spare, or an independent, over land that is no third nation's and no
## other independent's?
func _seller_reached(g: String, pid: int, sets: Array, prof: Array, home: Dictionary, npc: Dictionary, sites: Dictionary) -> bool:
	var spare: Dictionary = q["opening"]["spare_level"]
	var seen := {}
	var front: Array = []
	for i: int in sets[pid]:
		seen[i] = true
		front.append(i)
	var k := 0
	while k < front.size():
		var i: int = front[k]
		k += 1
		for j: int in nbs[i]:
			if seen.has(j):
				continue
			seen[j] = true
			if home.has(j):
				if home[j] != pid and int(profiles["profiles"][prof[home[j]]]["deposits"].get(g, 0)) >= int(spare.get(g, spare["default"])):
					return true
			elif npc.has(j):
				if _tids(j).any(func(t): return _site_of(t, sites)["good"] == g):
					return true
			else:
				front.append(j)
	return false


## "Some other gaps hold independent peoples": if none does, give one gap to a new people.
func _independent_in_a_gap(npc: Dictionary, home: Dictionary, border: Dictionary, dists: Array, touch: Array) -> int:
	if _has_gap_independent(npc, dists):
		return -1
	for i in names.size():
		if home.has(i) or border.has(i) or npc.has(i) or s.regions[names[i]]["island"] or s.regions[names[i]]["far"]:
			continue
		if not _is_gap(i, dists):
			continue
		# never at the cost of someone's free land
		var fine := true
		for t: Array in touch:
			if t.has(i) and t.filter(func(j): return not npc.has(j)).size() <= int(q["opening"]["free_touch"]):
				fine = false
		if fine:
			npc[i] = "%s (%s)" % [s.regions[names[i]].get("title", names[i]), q["independents"]["created"]]
			return i
	return -1


func _is_gap(i: int, dists: Array) -> bool:
	var near := 0
	for d: Dictionary in dists:
		if d.get(i, 99) <= int(q["opening"]["gap_reach"]):
			near += 1
	return near >= 2


func _has_gap_independent(npc: Dictionary, dists: Array) -> bool:
	return npc.keys().any(func(i): return _is_gap(i, dists))


func _prize_kind(i: int, sites: Dictionary) -> String:
	var tids := _tids(i)
	if tids.any(func(t): return base_place[t] == "Cathedral"):
		return "holy"
	for tid: String in tids:
		for u: String in s.T[tid]["adj"]:
			if s.passes.has(Terrain.ekey(tid, u)):
				return "pass"
	if tids.any(func(t): return _site_of(t, sites)["good"] == "Fuel" and int(_site_of(t, sites)["level"]) > 1):
		return "coalfield"
	if s.regions[names[i]]["seas"].size() > 1:
		return "strait"
	return ""


## A nation's three regions: the Capital, its exact deposits and its twelve people.
func _home_land(set_: Array, profile: String, sites: Dictionary) -> Dictionary:
	var faults: Array = []
	var p: Dictionary = profiles["profiles"][profile]
	var mid: int = set_[0]
	var all: Array = []
	for i: int in set_:
		all += _tids(i)
	var seat: Array = _tids(mid)
	var shores: int = all.filter(func(t): return coastal.has(t)).size()
	seat.sort_custom(func(a, b): return [s.TT.get(a, "") != "urban", coastal.has(a) and shores < 2, a] \
			< [s.TT.get(b, "") != "urban", coastal.has(b) and shores < 2, b])
	var capital: String = seat[0]
	for tid: String in all:
		var slots := 2 if s.TT.get(tid, "") == "urban" else 1
		sites[tid] = {"good": "", "level": 0, "limit": 0, "slots": slots, "builds": [], "mods": {}}
	sites[capital]["slots"] = int(q["slots"]["capital"])

	# the profile's levels in pieces of one or two, a region after the other, each where the ground suits it
	var chunks: Array = []
	var goods: Array = p["deposits"].keys()
	goods.sort_custom(func(a, b): return [-int(p["deposits"][a]), a] < [-int(p["deposits"][b]), b])
	for g: String in goods:
		var left := int(p["deposits"][g])
		while left > 0:
			chunks.append([g, mini(2, left)])
			left -= mini(2, left)
	var levels := {}          # region index -> levels placed in it
	for c: Array in chunks:
		var open: Array = all.filter(func(t): return t != capital and sites[t]["good"] == "" and not s.wonders.has(t))
		if open.is_empty():
			faults.append("%s has no ground for its %s" % [profile, c[0]])
			continue
		var weight := func(t: String) -> float:
			return float(q["deposits"].get(s.TT.get(t, "plains"), {}).get(c[0], 0))
		open.sort_custom(func(a, b):
			var ka := [int(levels.get(idx[s.T[a]["h"]], 0)), -weight.call(a), a]
			var kb := [int(levels.get(idx[s.T[b]["h"]], 0)), -weight.call(b), b]
			return ka < kb)
		var tid: String = open[0]
		sites[tid]["good"] = c[0]
		sites[tid]["level"] = c[1]
		sites[tid]["limit"] = mini(int(q["level_max"]), int(c[1]) + 1)
		var r: int = idx[s.T[tid]["h"]]
		levels[r] = int(levels.get(r, 0)) + int(c[1])

	# people: each region's workers, then the free hands shared out while there is room
	var people := {}
	var room := {}
	var left := int(profiles["start"]["people"])
	for i: int in set_:
		people[i] = int(levels.get(i, 0))
		room[i] = _room(_tids(i), capital)
		left -= people[i]
	while left > 0:
		var fit: Array = set_.filter(func(i): return people[i] < room[i])
		if fit.is_empty():
			faults.append("%s's homes hold only %d people" % [profile, int(profiles["start"]["people"]) - left])
			people[mid] += left
			break
		fit.sort_custom(func(a, b): return [people[a] - int(levels.get(a, 0)), a != mid, a] < [people[b] - int(levels.get(b, 0)), b != mid, b])
		people[fit[0]] += 1
		left -= 1
	return {"capital": capital, "people": people, "faults": faults}


# ================================================================== Wonders and Circles
## §14: a few Wonders, one of them hidden, and two Circles, in free or borderland regions. Each takes the place of a
## deposit, and only where the opening's conditions still hold without it (the arrangement is weighed again).
func _place_magic(plan: Dictionary) -> Dictionary:
	var m: Dictionary = q["magic"]
	var draw := RandomNumberGenerator.new()
	draw.seed = hash([s.world_seed, "v66magic"])
	plan["wonders"] = []          # [tid, hidden]
	plan["circles"] = []
	var used := {}                # region index -> true: one to a region
	var homes: Array = []
	for set_: Array in plan["sets"]:
		homes.append_array(set_)
	var far := _dist(homes)
	var seen := {}                # territories a nation looks onto from the start
	for i: int in homes:
		for tid: String in _tids(i):
			for u: String in s.T[tid]["adj"]:
				seen[u] = true
	# the hidden one first: it has the fewest places to go
	var hidden := int(m["wonders_hidden"])
	# Circles before the known Wonders: they must lie past what a nation knows at the start, a Wonder need not
	for k in hidden + int(m["circles"]) + int(m["wonders"]) - hidden:
		var circle := k >= hidden and k < hidden + int(m["circles"])
		var secret := k < hidden
		var at := _magic_site(plan, draw, used, func(i: int, tid: String) -> int:
			if secret:
				return -1 if far.get(i, 99) < 2 or seen.has(tid) else 0
			if circle:          # a crowded map may leave only borderland; _frame then leaves its ground blank
				return -1 if seen.has(tid) else (0 if far.get(i, 99) >= 2 else 1)
			return 0 if plan["border"].has(i) else 1)
		if at.is_empty():
			continue
		plan = at["plan"]
		if circle:
			plan["circles"].append(at["tid"])
		else:
			plan["wonders"].append([at["tid"], secret])
	return plan


## The best ranked free territory that can give up its deposit: {"tid", "plan"}, or {}. rank < 0 rules a place out.
func _magic_site(plan: Dictionary, draw: RandomNumberGenerator, used: Dictionary, rank: Callable) -> Dictionary:
	var home := {}
	for set_: Array in plan["sets"]:
		for i: int in set_:
			home[i] = true
	var list: Array = []
	for i in names.size():
		var r: Dictionary = s.regions[names[i]]
		if home.has(i) or used.has(i) or plan["npc"].has(i) or r["island"] or r["far"] or r["kind"] == "city":
			continue
		for tid: String in _tids(i):
			if base_place[tid] != "" or plan["sites"].has(tid):
				continue
			var k: int = rank.call(i, tid)
			if k >= 0:
				list.append([k, draw.randi(), tid, i])
	list.sort()
	for c: Array in list:
		var tid: String = c[2]
		var was: Dictionary = base_sites[tid]
		base_sites[tid] = {"good": "", "level": 0, "limit": 0, "slots": 1, "builds": [], "mods": {}}
		base_place[tid] = "Wonder"          # no borderland deposit may be laid on it
		var next := _plan(plan["sets"], plan["at"], plan["prof"])
		if next["faults"].size() <= plan["faults"].size():
			used[c[3]] = true
			next["wonders"] = plan["wonders"]
			next["circles"] = plan["circles"]
			return {"tid": tid, "plan": next}
		base_sites[tid] = was
		base_place[tid] = ""
	return {}


## The V4 records the fog, the map and the cards read: s.wonders, s.T[tid]["circle"] and the Reserve.
func _write_magic(plan: Dictionary) -> void:
	var m: Dictionary = q["magic"]
	var draw := RandomNumberGenerator.new()
	draw.seed = hash([s.world_seed, "v66magicnames"])
	s.veil = float(m["veil_per_seat"]) * s.seats
	s.wonders = {}
	for tid: String in s.T:
		s.T[tid].erase("circle")
	var wonders: Array = Content.table("WONDERS4").keys()
	for w: Array in plan.get("wonders", []):
		var tid: String = w[0]
		var name: String = wonders.pop_at(draw.randi_range(0, wonders.size() - 1))
		s.wonders[tid] = {"name": name, "found": not w[1], "restored": false}
		var region: Dictionary = s.v66["regions"][s.T[tid]["h"]]
		if not w[1] and region["prize"] == "":
			region["prize"] = name          # a Wonder is a Prize; a hidden one bears no seal
	var circles: Array = Content.table("CIRCLES4").keys()
	for tid: String in plan.get("circles", []):
		var name: String = circles.pop_at(draw.randi_range(0, circles.size() - 1))
		# a Reserve this thin from the start shows every Circle, and view.gd passes only found ones
		s.T[tid]["circle"] = {"name": name, "found": s.veil <= float(m["circles_shown"]), "favour": {}}


# ================================================================== writing it down
func _write(plan: Dictionary) -> void:
	var seats: int = plan["sets"].size()
	var home := {}
	for pid in seats:
		for i: int in plan["sets"][pid]:
			home[i] = pid
	var start: Dictionary = profiles["start"]
	var ind: Dictionary = q["independents"]
	s.armies = s.armies.filter(func(a): return int(a["owner"]) < 0)
	s.occ = {}
	s.prebuilt = {}
	s.prebuilt_cold = {}

	for i in names.size():
		var rn: String = names[i]
		var r: Dictionary = s.regions[rn]
		var was := str(r["npc"])
		r["imps"].erase("Fort")
		r["fort"] = ""
		if home.has(i):
			r["owner"] = home[i]
			r["npc"] = ""
			r["prov"] = "P%d" % home[i]
			r["kind"] = "capital" if i == plan["sets"][home[i]][0] else "lordship"
		else:
			r["owner"] = -1
			r["npc"] = plan["npc"].get(i, "")
			# former homes, and independents whose land was freed for the opening
			if r["npc"] == "" and (was != "" or r["kind"] in ["capital", "lordship"]):
				r["kind"] = "wild"
				r["prov"] = "Wilds"
			elif r["npc"] != "" and i == int(plan["made"]):
				r["kind"] = "kingdom"
				r["seat"] = true
				s.minor_info[r["npc"]] = {"pers": ind["created"], "seat": rn, "far": false}

		var stage := 0
		var folk := 0
		if home.has(i):
			stage = int(start["stage"])
			folk = int(plan["people"][home[i]][i])
		elif r["npc"] != "":
			stage = int(ind["stage"])
			folk = mini(_room(_tids(i)), int(ind["people_per_territory"]) * _tids(i).size())
		s.v66["regions"][rn] = {"stage": stage, "since": 0, "people": folk, "mood": int(start["mood"]), "why": [],
			"prize": plan["prizes"].get(i, ""), "claims": [], "cut": 0, "hungry": 0, "built": home.has(i), "fair": 0,
			"short": {}, "net": {}, "left": {}, "idle": [], "mut": 0, "mods": {}}

		for tid: String in _tids(i):
			var st: Dictionary = plan["sites"].get(tid, base_sites[tid]).duplicate(true)
			var place: String = base_place[tid]
			if place == "Wonder":          # the Wonder or Circle is its own record, not a special place of the land
				place = ""
			if home.has(i):
				place = "Capital" if tid == plan["capitals"][home[i]] else ""
			elif plan["sites"].has(tid):
				place = ""
			if place == "" and s.TT.get(tid, "") == "urban":
				st["slots"] = maxi(int(st["slots"]), int(q["slots"]["urban"]))
			s.TTYPE[tid] = place
			s.v66["sites"][tid] = st
			# the map draws land by what it gives
			s.land_out[tid] = {st["good"]: int(st["level"]) * 2} if st["good"] != "" else {}

	s.minors = []
	for rn: String in names:
		var who := str(s.regions[rn]["npc"])
		if who != "" and not s.minors.has(who):
			s.minors.append(who)
	s.minors.sort()

	for p: PlayerState in s.players:
		p.capital = names[plan["sets"][p.pid][0]]

	_write_magic(plan)
	_links(home)
	_independents()
	for p: PlayerState in s.players:
		_nation(p, plan["prof"][p.pid])
	_frame(plan)
	s.v66["opening_faults"] = plan["faults"]
	s.v66["opening_report"] = plan["report"]
	s.epoch += 1
	e.rules.tm.recompute()


## §18: each nation starts knowing its borderlands and the near edge of both ring neighbours, as remembered country:
## whose it is and how it lies, but no goods, prizes or works.
func _frame(plan: Dictionary) -> void:
	var at: Array = plan["at"]        # ring position -> seat
	for k in at.size():
		var pid: int = at[k]
		var mine: Array = plan["sets"][pid]
		var far := _dist(mine)
		var known := {}
		for i: int in mine:
			for j: int in nbs[i]:
				known[j] = true
		for other: int in [at[(k + 1) % at.size()], at[(k + at.size() - 1) % at.size()]]:
			if other == pid:
				continue
			var near: Array = plan["sets"][other].duplicate()
			near.sort_custom(func(a, b): return [far.get(a, 99), a] < [far.get(b, 99), b])
			known[near[0]] = true
		var seen: Dictionary = s.explored.get(pid, {})
		var marks: Dictionary = s.v66["nations"][pid]["marks"]
		var memory: Dictionary = marks.get("look", {})
		for i: int in known:
			if mine.has(i):
				continue
			var rn: String = names[i]
			for tid: String in _tids(i):
				if plan["circles"].has(tid):
					continue
				for h: int in s.mhex.hexes_of.get(tid, []):
					seen[s.mhex.keys[h]] = true
			memory[rn] = {"round": s.turn, "owner": int(s.regions[rn]["owner"]), "npc": String(s.regions[rn]["npc"]),
				"identity": "", "prize": "", "sites": {}}
		s.explored[pid] = seen
		marks["look"] = memory


## Every border a track (a barge can follow where it has a river), and roads between a nation's own regions.
func _links(home: Dictionary) -> void:
	s.v66["links"] = {}
	for i in names.size():
		for j: int in nbs[i]:
			if j <= i:
				continue
			var river := false
			for tid: String in _tids(i):
				for u: String in s.T[tid]["adj"]:
					if s.T[u]["h"] == names[j] and s.rivers.has(Terrain.ekey(tid, u)):
						river = true
			var road: bool = home.has(i) and home.has(j) and home[i] == home[j]
			e.land.new_link(names[i], names[j], "road" if road else "track", river)


func _independents() -> void:
	var ind: Dictionary = q["independents"]
	s.v66["free"] = {}
	for who: String in s.minors:
		var levels := {}
		for rn: String in names:
			if s.regions[rn]["npc"] == who:
				for tid: String in s.regions[rn]["terr"]:
					var st: Dictionary = s.v66["sites"][tid]
					if st["good"] != "":
						levels[st["good"]] = int(levels.get(st["good"], 0)) + int(st["level"])
		var by: Array = GOODS.duplicate()
		by.sort_custom(func(a, b): return [-int(levels.get(a, 0)), a] < [-int(levels.get(b, 0)), b])
		var lacks: Array = GOODS.filter(func(g): return not levels.has(g))
		var r := RandomNumberGenerator.new()
		r.seed = hash([s.world_seed, who, "v66people"])
		var want: String = lacks[r.randi_range(0, lacks.size() - 1)] if not lacks.is_empty() else by.back()
		var infl: Array = []
		for p: PlayerState in s.players:
			infl.append(0)
		# purse and character are politics' numbers
		var free: Dictionary = Data66.table("politics").get("free", ind)
		var characters: Array = free.get("characters", ind["characters"])
		s.v66["free"][who] = {"want": want, "offer": by[0] if not levels.is_empty() else "", "gold": int(free.get("gold", ind["gold"])),
			"infl": infl, "prot": -1, "since": 0, "character": characters[r.randi_range(0, characters.size() - 1)]}


func _nation(p: PlayerState, profile: String) -> void:
	var start: Dictionary = profiles["start"]
	var prof: Dictionary = profiles["profiles"][profile]
	var n: Dictionary = s.v66["nations"][p.pid]
	n["profile"] = profile
	n["estates"] = prof["estates"].duplicate()
	for est: String in prof["estates"]:
		n["stance"][est] = 0
		n["ignored"][est] = 0

	p.gold = float(start["gold"])
	p.works = float(start["works"])
	p.stock = {}
	for g: String in start["stock"]:
		p.stock[g] = float(start["stock"][g])
	p.hand = []
	p.discard = []
	p.completed_orders = []
	p.keep_cards = []
	p.upgrades = {}
	p.policies = {}
	p.pending = []
	p.deck = []
	for c: String in start["deck"] + prof["cards"]:
		p.deck.append("C:" + c)
	var r := RandomNumberGenerator.new()
	r.seed = hash([s.secret_seed, s.turn, "v66deck", p.pid])
	for i in range(p.deck.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t = p.deck[i]
		p.deck[i] = p.deck[j]
		p.deck[j] = t
	_army(p, start["army"])


## Two Infantry in reserve.
func _army(p: PlayerState, army: Dictionary) -> void:
	var before := s.armies.size()
	for k in int(army["n"]):
		var raised: bool = e.war != null and e.war.has_method("raise") and e.war.raise(p, army["unit"], p.capital)
		if not raised and e.rules.war != null:
			var v4: String = Data66.table("war").get("units", {}).get(army["unit"], {}).get("v4", army["v4"])
			e.rules.war.add_unit(p.pid, e.rules.capital_territory(p), v4)
	for i in range(before, s.armies.size()):
		s.armies[i]["reserve"] = true
	for a: Dictionary in s.armies:
		if a["owner"] == p.pid:
			a["reserve"] = true
			a.erase("ready_at")
	p.pending = []
