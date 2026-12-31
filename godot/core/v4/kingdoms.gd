## The old kingdoms and city-states (rulebook v4: Diplomacy, City-states): relations, arrears, Patrons, annexing
## and the kingdoms' slow decline. A city-state's name ends " (city)", so it can be told apart without the state.
## A kingdom's land is every holding nobody owns that carries its name. Standing lives in s.minor_info,
## relations in s.rel.
extends RefCounted

const Names := preload("res://ui/names.gd")

const KINDS := ["kingdom", "militarist", "gp", "city"]

var s: GameState
var rules


func _init(state: GameState, r) -> void:
	s = state
	rules = r


func _q() -> Dictionary:
	return Content.table("KINGDOMS")


# ------------------------------------------------------------------ city-states
func _c() -> Dictionary:
	return Content.table("CITIES")


static func is_city(name: String) -> bool:
	return name.ends_with(" (city)")


## The city's name if this territory is a city-state's seat, else "". The seat stays one whoever holds it.
func city_of(tid: String) -> String:
	return String(s.cities.get(tid, ""))


## Setup, after the land is rolled: one city per player on free land in the borderlands. From the world seed alone.
func place_cities() -> void:
	s.cities = {}
	var q := _c()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.world_seed, "cities"])
	# land steps over free land from each nation
	var steps: Array = s.players.map(func(p): return _steps(rules.territories_of(p.pid)))
	var taken := {}        # city land and what touches it: no two cities side by side
	var regions_used := {}
	var chosen: Array = []
	var covered := {}      # nations with a city in reach
	var coast: Dictionary = rules.ter._coast()
	for i in roundi(float(q["per_player"]) * s.seats):
		var want := int(_weighted_key(rng, q["sizes"]))
		var best := {}
		# the decided reach first; the wider one only where the map leaves no such land
		for far in [int(q["max_dist"]), 999]:
			var sizes: Array = range(want, 0, -1) + range(want + 1, 4)
			for k in sizes:
				for c in _clusters(k, steps, taken, regions_used, far):
					var fresh: int = c["near"].filter(func(pid): return not covered.has(pid)).size()
					var key := [fresh, -mini(c["gap"], 9), _apart(c["tids"], chosen), rng.randf()]
					if best.is_empty() or key > best["key"]:
						best = c
						best["key"] = key
				if not best.is_empty():
					break
			if not best.is_empty():
				break
		if best.is_empty():
			break
		for pid in best["near"]:
			covered[pid] = true
		for tid in best["tids"]:
			taken[tid] = true
			for u in rules.settle._beside(tid):
				taken[u] = true
		regions_used[s.T[best["tids"][0]]["geo"]] = true
		chosen.append(best["tids"])
		_found(best["tids"], coast, rng)
	rules.tm.recompute()


static func _weighted_key(rng: RandomNumberGenerator, w: Dictionary) -> String:
	var tot := 0.0
	for k in w:
		tot += float(w[k])
	var x := rng.randf() * tot
	for k in w:
		x -= float(w[k])
		if x < 0.0:
			return k
	return w.keys().back()


## {tid: land steps} over free land from a nation's territories.
func _steps(from: Array) -> Dictionary:
	var out := {}
	var edge: Array = from.duplicate()
	edge.sort()
	var d := 0
	while not edge.is_empty():
		d += 1
		var next: Array = []
		for tid in edge:
			for u in rules.settle._beside(tid):
				if not out.has(u) and rules.settle._open(u):
					out[u] = d
					next.append(u)
		edge = next
	return out


## Every place a city of k territories could stand: connected free land of one region, neither on a nation's doorstep
## nor farther than `far` from all of them. {"tids", "gap": how uneven the two nearest nations are, "near": pids in reach}.
func _clusters(k: int, steps: Array, taken: Dictionary, used: Dictionary, far: int) -> Array:
	var q := _c()
	var out: Array = []
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		if r["owner"] >= 0 or r["kind"] != "wild" or used.has(r["geo"]):
			continue
		var terr: Array = r["terr"].keys().filter(func(t): return not taken.has(t) and s.mhex.hexes_of.has(t))
		terr.sort()
		var sets: Array = terr.map(func(t): return [t])
		for _i in k - 1:
			var grown := {}
			for set_ in sets:
				for t in terr:
					if not set_.has(t) and set_.any(func(u): return rules.settle._beside(u).has(t)):
						var bigger: Array = set_ + [t]
						bigger.sort()
						grown[bigger] = true
			sets = grown.keys()
		for tids in sets:
			var dists: Array = []
			var ok := true
			var near: Array = []
			for pid in steps.size():
				var d := 999
				for t in tids:
					d = mini(d, int(steps[pid].get(t, 999)))
				dists.append(d)
				if d <= int(q["max_dist"]):
					near.append(pid)
			dists.sort()
			ok = dists[0] >= int(q["min_dist"]) and dists[0] <= far and dists[0] < 999
			if ok:
				out.append({"tids": tids, "gap": (dists[1] - dists[0]) if dists.size() > 1 else 0, "near": near})
	return out


## How far these territories lie from the nearest city already placed, in rough map steps.
func _apart(tids: Array, chosen: Array) -> int:
	var best := 12
	var at: Vector2 = s.mhex.centre[s.mhex.hexes_of[tids[0]][0]]
	for other in chosen:
		best = mini(best, int(at.distance_to(s.mhex.centre[s.mhex.hexes_of[other[0]][0]])))
	return best


## Make a city of these territories: their own holding, a rich great town at the seat and rich land around it.
func _found(tids: Array, coast: Dictionary, rng: RandomNumberGenerator) -> void:
	var q := _c()
	var geo: String = s.T[tids[0]]["geo"]
	var name := "%s (city)" % geo
	var old: Dictionary = s.regions[s.T[tids[0]]["h"]]
	var into := old
	if tids.size() < old["terr"].size():
		into = rules.tm.new_holding(geo, -1, old)
		for tid in tids:
			old["terr"].erase(tid)
			into["terr"][tid] = true
			s.T[tid]["h"] = into["name"]
	into["kind"] = "city"
	into["npc"] = name
	into["seat"] = false
	var shore: Array = tids.filter(func(t): return coast.has(t))
	var pool: Array = shore if rng.randf() < float(q["coast_share"]) and not shore.is_empty() else tids
	var seat: String = pool[rng.randi_range(0, pool.size() - 1)]
	s.cities[seat] = name
	for tid in tids:
		if tid == seat:
			s.TTYPE[tid] = "Harbour" if coast.has(tid) else q["places"][rng.randi_range(0, q["places"].size() - 1)]
			var out: Dictionary = rules.ter.roll_out(tid, int(Content.table("LAND")["points"]["seat"]) - int(q["seat_gold"]), coast.has(tid))
			out["gold"] = int(out.get("gold", 0)) + int(q["seat_gold"])
			s.land_out[tid] = out
		else:
			s.TTYPE[tid] = ""
			s.land_out[tid] = rules.ter.roll_out(tid, int(Content.table("LAND")["points"]["rich"]), coast.has(tid))


## Setup, after developments and people: what already stands in the cities and who lives there.
func furnish_cities() -> void:
	var q := _c()
	var table: Dictionary = Content.table("DEVELOPMENTS")
	var ids: Array = table.keys()
	ids.sort()
	for tid in s.T:
		var r: Dictionary = s.regions[s.T[tid]["h"]]
		if r["kind"] != "city":
			continue
		s.prebuilt.erase(tid)
		var seat: bool = s.cities.has(tid)
		var builds: Array = []
		if seat:
			builds = q["devs"][s.TTYPE[tid]]
		else:
			var good: String = rules.dev.main_good(tid)
			var fits: Array = ids.filter(func(id): return table[id].get("family", "") == "yield" and not table[id].get("national", false) \
					and not table[id].get("commission_only", false) and table[id].get("types", []).has(good))
			if not fits.is_empty():
				builds = [fits[posmod(hash([s.world_seed, tid, "city dev"]), fits.size())]]
		s.devs[tid] = builds.map(func(id): return {"id": id, "by": -1, "from": 0, "ruin": false, "cold": false})
		s.people[tid] = int(q["people" if seat else "people_other"])


# ------------------------------------------------------------------ standing
## Every kingdom and city on the map starts with no Patron and cool relations with everyone.
func setup() -> void:
	var names := {}
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		if r["owner"] < 0 and r["kind"] in KINDS:
			names[r["npc"]] = true
	s.minors = names.keys()
	s.minors.sort()
	for k in s.minors:
		var info: Dictionary = s.minor_info.get(k, {})
		info.merge({"patron": -1, "since": -1, "paid": {}, "attacked": {}}, true)
		s.minor_info[k] = info
		for p in s.players:
			s.set_rel(p.pid, k, int(_q()["start_relation"]))


## The holdings still under the kingdom.
func provinces(k: String) -> Array:
	return s.region_names.filter(func(n):
		var r: Dictionary = s.regions[n]
		return r["owner"] < 0 and r["npc"] == k and r["kind"] in KINDS)


func territories(k: String) -> Array:
	var out: Array = []
	for n in provinces(k):
		out.append_array(s.regions[n]["terr"].keys())
	out.sort()
	return out


## The kingdom holding this territory, or "".
func kingdom_of(tid: String) -> String:
	var r: Dictionary = s.regions[s.T[tid]["h"]]
	return r["npc"] if r["owner"] < 0 and r["kind"] in KINDS else ""


## The kingdom's Patron, or -1.
func patron(k: String) -> int:
	return int(s.minor_info.get(k, {}).get("patron", -1))


## Why p can't pay this kingdom's or city's arrears now, or "".
func why_arrears(p: PlayerState, k: String) -> String:
	if not s.minors.has(k):
		return _gone(k)
	if int(s.minor_info[k]["paid"].get(p.pid, -1)) == s.turn:
		return "Already paid this round."
	if p.gold < int(_q()["arrears_gold"]):
		return "You need %d Gold." % int(_q()["arrears_gold"])
	return ""


func _gone(k: String) -> String:
	return "That city is gone." if is_city(k) else "That kingdom is gone."


## Cover a kingdom's back pay: once a round for each nation.
func pay_arrears(p: PlayerState, k: String) -> bool:
	if why_arrears(p, k) != "":
		return false
	rules.pay(p, {"gold": int(_q()["arrears_gold"])})
	s.minor_info[k]["paid"][p.pid] = s.turn
	_shift(p.pid, k, int(_q()["arrears_relation"]))
	rules.dip.reputation(p, int(_q()["arrears_reputation"]), "paid the arrears of %s" % Names.kingdom(k))
	rules.event("kingdom_paid", p.pid, {"kingdom": k})
	return true


## Attacking a kingdom ends good terms with it and cools its neighbours. Counts once a round.
func attacked(p: PlayerState, k: String) -> void:
	if not s.minors.has(k) or int(s.minor_info[k]["attacked"].get(p.pid, -1)) == s.turn:
		return
	s.minor_info[k]["attacked"][p.pid] = s.turn
	var was := patron(k)        # before the blow moves anyone's standing
	for other in friends(k):
		_shift(p.pid, other, int(_q()["friend_relation"]))
	_shift(p.pid, k, int(_q()["attack_relation"]))
	# a city's Patron takes it personally
	if is_city(k) and was >= 0 and was != p.pid:
		rules.dip.add_grievance(was, p.pid, "an attack on %s" % Names.kingdom(k))


## Kingdoms that share a border with k.
func friends(k: String) -> Array:
	var out := {}
	for tid in territories(k):
		for u in s.T[tid]["adj"]:
			var other := kingdom_of(u)
			if other != "" and other != k:
				out[other] = true
	return out.keys()


func _shift(pid: int, k: String, n: int) -> void:
	s.set_rel(pid, k, s.get_rel(pid, k) + n)
	_update_patron(k)


## Highest relations at 6 or more; a tie leaves the sitting Patron, or nobody. "since" marks when the Patron reached 8.
func _update_patron(k: String) -> void:
	var info: Dictionary = s.minor_info[k]
	var best := int(_q()["patron_at"]) - 1
	var top: Array = []
	for p in s.players:
		var v := s.get_rel(p.pid, k)
		if v > best:
			best = v
			top = [p.pid]
		elif v == best and not top.is_empty():
			top.append(p.pid)
	var held: int = info["patron"]
	var now: int = held if top.has(held) else (top[0] if top.size() == 1 else -1)
	if now != held:
		info["patron"] = now
		info["since"] = -1
	if now < 0 or s.get_rel(now, k) < int(_q()["annex_at"]):
		info["since"] = -1
	elif info["since"] < 0:
		info["since"] = s.turn


## Gold it takes to annex what is left of k.
func annex_cost(k: String) -> int:
	return territories(k).size() * int((_c() if is_city(k) else _q())["annex_gold_each"])


## Why p can't annex k now, or "".
func why_annex(p: PlayerState, k: String) -> String:
	if not s.minors.has(k) or territories(k).is_empty():
		return _gone(k)
	if patron(k) != p.pid:
		return "Only its Patron may annex it."
	var since: int = s.minor_info[k]["since"]
	if since < 0:
		return "Your standing there must reach %d." % int(_q()["annex_at"])
	var wait := int(_q()["annex_rounds"]) - (s.turn - since)
	if wait > 0:
		return "Stay at standing %d for %d more round%s." % [int(_q()["annex_at"]), wait, "" if wait == 1 else "s"]
	var n := territories(k).size()
	if n > int(_q()["annex_max"]):
		return "It holds %d territories; only %d or fewer can be annexed." % [n, int(_q()["annex_max"])]
	if p.gold < annex_cost(k):
		return "You need %d Gold." % annex_cost(k)
	return ""


## A long-standing Patron takes a small kingdom whole, developments and all.
func annex(p: PlayerState, k: String) -> bool:
	if why_annex(p, k) != "":
		return false
	rules.pay(p, {"gold": annex_cost(k)})
	for tid in territories(k):
		rules.tm.take_territory(p, tid, "annex")
		rules.event("territory_gained", p.pid, {"tid": tid, "how": "annex"})
	s.minors.erase(k)
	s.emit("annex", {"pid": p.pid, "text": "%s annexes %s" % [p.civ, Names.kingdom(k)]})
	return true


## Each Upkeep: routes warm relations, and weakening kingdoms lose outer provinces to the wild.
func upkeep() -> void:
	for k in s.minors.duplicate():
		if provinces(k).is_empty():
			s.minors.erase(k)
			continue
		var traders := {}
		for route in s.trade:
			if route["state"] == "standing" and kingdom_of(route["to"]) == k:
				traders[route["owner"]] = true
		for pid in traders:
			_shift(pid, k, int(_q()["route_relation"]))
		_decline(k)
		_update_patron(k)


func _decline(k: String) -> void:
	if is_city(k):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.secret_seed, s.turn, k, "decline"])
	var late: bool = s.turn >= int(_q()["decline_late_round"])
	if rng.randf() >= float(_q()["decline_late_chance" if late else "decline_chance"]):
		return
	var all := provinces(k)
	var outer: Array = all.filter(func(n): return not s.regions[n]["seat"] and s.regions[n]["geo"] != k.get_slice(" (", 0))
	if outer.is_empty() or all.size() < 2:
		return
	var n: String = outer[rng.randi_range(0, outer.size() - 1)]
	var r: Dictionary = s.regions[n]
	r["kind"] = "wild"
	r["npc"] = ""
	r["garrison"] = []
	s.emit("decline", {"text": "%s breaks away from %s" % [Names.place(n), Names.kingdom(k)]})
