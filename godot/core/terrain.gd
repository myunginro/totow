## Terrain (port of v10/terrain.py): what each territory is made of, and what lies between territories.
##
## Terrain: plains, steppe, urban, forest, hills, marsh, jungle (far shores), mountains. Rough land costs extra Industry to Expand into.
## Mountain Pass regions need Steel for tier 2; marsh stays tier 1 until the Drainage Act.
## Edges: mountains are impassable except at passes; rivers run along region borders (+1 to cross);
## roads halve a march's cost and the army's own rail quarters it (tuning in data/v4/war.json).
class_name Terrain
extends RefCounted

const ROUGH := ["forest", "hills", "marsh", "jungle", "mountains"]
const EXPAND_EXTRA := {"forest": 1, "hills": 1, "marsh": 2, "jungle": 2, "mountains": 2}
const BATTLE := {"plains": "open", "steppe": "steppe", "urban": "open", "forest": "forest", "hills": "hills", "marsh": "marsh",
	"jungle": "jungle", "mountains": "mountain"}
const HEAVY := ["Artillery", "Landship", "Foundry Guns", "Steam Walkers", "Rocket Batteries", "Rail Guns", "Mountain Gunners", "Giant"]
const CAV_BASE := ["Uhlans", "Cuirassiers", "Mamluks"]
const RTYPE_BIOME := {"Mountain Pass": "mountains", "Tea Hills": "hills", "Vineyard Hills": "hills", "Old Castle": "hills",
	"Coal Valley": "hills", "Ironworks": "hills", "Forest March": "forest", "Rubber Forest": "jungle",
	"Wild Moor": "marsh", "Horse Plains": "steppe", "Breadbasket": "plains", "Noble Estates": "plains",
	"Poor Farm": "plains", "Canal Junction": "plains"}
const URBAN := ["Market Town", "University Town", "Garrison Town", "Old Mint", "Railway Hub", "Fortress City", "Cathedral City",
	"Residenz", "Arsenal Town", "Hanseatic Harbor", "Pilgrim Shrine"]

var s: GameState
var rules
var q: Dictionary
var tm: Territories


func _init(state: GameState, r) -> void:
	s = state
	rules = r
	q = r.q
	tm = r.tm


func on() -> bool:
	return bool(q.get("territories", false)) and bool(q.get("terrain", false))


static func ekey(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


# ================================================================== generation
func init_terrain() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s.world_seed * 977 + 3
	var geos: Array = s.region_names.duplicate()
	var gadj := {}
	for g in geos:
		gadj[g] = {}
	for tid in s.T:
		var t: Dictionary = s.T[tid]
		for u in t["adj"]:
			if s.T[u]["geo"] != t["geo"]:
				gadj[t["geo"]][s.T[u]["geo"]] = true
	var elev := _field(rng, geos, gadj, 2)
	var moist := _field(rng, geos, gadj, 2)
	var rough_k := float(q.get("mountainousness", 1.0))
	if q.get("mtn_by_seats", false):
		rough_k *= s.seats / 6.0
	var home := {}
	for g in geos:
		if s.regions[g]["kind"] == "capital" or (g.length() > 1 and g[0] == "P" and g[1].is_valid_int()):
			home[g] = true
	_make_lakes(rng, geos, moist, home)
	var raw: Array = []
	for t in s.T:
		raw.append(clampf(elev[s.T[t]["geo"]], 0.0, 1.0))
	raw.sort()
	var e_mtn: float = raw[int(raw.size() * (1.0 - 0.11 * rough_k))] if raw.size() > 0 else 2.0
	var e_hill: float = raw[int(raw.size() * (1.0 - 0.26 * rough_k))] if raw.size() > 0 else 2.0
	s.TT = {}
	s.elev = {}
	var tids: Array = s.T.keys()
	tids.sort()
	for tid in tids:
		var t: Dictionary = s.T[tid]
		var g: String = t["geo"]
		var r0: Dictionary = s.regions[g]
		var e := clampf(elev[g] + rng.randf_range(-0.12, 0.12), 0.0, 1.0)
		var m: float = moist[g]
		s.elev[tid] = e
		var rt: String = r0["rtype"]
		var ter := "plains"
		if t["k"] == 0 and (URBAN.has(rt) or r0["kind"] in ["capital", "kingdom", "gp"]):
			ter = "urban"
		elif t["k"] == 0 and RTYPE_BIOME.has(rt):
			ter = RTYPE_BIOME[rt]
			if ter == "mountains":
				ter = "hills"                     # a Mountain Pass region's heart is the pass itself
		elif RTYPE_BIOME.has(rt) and rng.randf() < 0.4:
			ter = RTYPE_BIOME[rt]
		elif e > e_mtn:
			ter = "mountains"
		elif e > e_hill:
			ter = "hills"
		elif m > 0.68:
			ter = "jungle" if r0["far"] and rng.randf() < 0.6 else "forest"
		elif m > 0.55 and e < 0.3:
			ter = "marsh"
		elif m < 0.28 and e < 0.55:
			ter = "steppe"
		if home.has(g) and ter in ["mountains", "marsh", "jungle"]:
			ter = "hills" if ter == "mountains" else "forest"
		s.TT[tid] = ter
	# passes: mountain edges are blocked except 1-2 per mountain territory
	s.blocked = {}
	s.passes = {}
	for tid in tids:
		if s.TT[tid] != "mountains":
			continue
		var outs: Array = []
		var adj: Array = s.T[tid]["adj"].keys()
		adj.sort()
		for u in adj:
			if s.TT[u] != "mountains":
				outs.append(ekey(tid, u))
		_shuffle(outs, rng)
		var k := 1 if rng.randf() < 0.5 else (2 if rng.randf() < 0.7 else 0)
		for i in mini(k, outs.size()):
			s.passes[outs[i]] = true
	for tid in tids:
		for u in s.T[tid]["adj"]:
			var e := ekey(tid, u)
			if (s.TT[tid] == "mountains" or s.TT[u] == "mountains") and not s.passes.has(e):
				s.blocked[e] = true
	_repair_connectivity()
	_make_rivers(rng, geos, gadj, elev)
	s.stats["rivers"] = s.river_list.size()
	s.stats["passes"] = s.passes.size()
	tm.recompute()


# ================================================================== what the land gives
## Every territory's output and special place, from the world seed alone. Comes after the hex grid (for the coast) and
## the homes (for a fair start).
func assign_land() -> void:
	var L: Dictionary = Content.table("LAND")
	s.land_out = {}
	s.TTYPE = {}
	var coast := _coast()
	var tids: Array = s.T.keys()
	tids.sort()
	for tid in tids:
		var rich: bool = posmod(hash([s.world_seed, tid, "rich"]), 1000) < int(float(L["rich_share"]) * 1000.0)
		s.TTYPE[tid] = _roll_place(tid, coast.has(tid))
		s.land_out[tid] = roll_out(tid, int(L["points"]["seat" if s.cities.has(tid) else ("rich" if rich else "land")]), coast.has(tid))
	_capitals(coast)
	for p in s.players:
		_fair_home(p, coast)
	var cnt := {}
	for tid in tids:
		if s.TTYPE[tid] != "":
			cnt[s.TTYPE[tid]] = cnt.get(s.TTYPE[tid], 0) + 1
	for k in cnt:
		s.stats["ttype_" + k] = cnt[k]


## One territory's output of `points`: a main good by its ground, often with 1 of a second.
func roll_out(tid: String, points: int, coastal := false) -> Dictionary:
	var L: Dictionary = Content.table("LAND")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.world_seed, tid, "out"])
	var w := _tilt(tid, coastal)
	var main: String = _weighted(rng, w)
	var out := {main: points}
	if rng.randf() < float(L["second_share"]):
		w.erase(main)
		out[main] -= 1
		out[_weighted(rng, w)] = 1
	return out


## {good: weight} for a territory's ground; a coast leans to Gold and Works.
func _tilt(tid: String, coastal: bool) -> Dictionary:
	var L: Dictionary = Content.table("LAND")
	var w: Dictionary = L["weights"].get(s.TT.get(tid, "plains"), L["weights"]["plains"]).duplicate()
	if coastal:
		for g in L["coast"]:
			w[g] = float(w.get(g, 0)) + float(L["coast"][g])
	return w


## A key of {key: weight}. The order of the table's keys is the order in the file, the same everywhere.
static func _weighted(rng: RandomNumberGenerator, w: Dictionary) -> String:
	var tot := 0.0
	for k in w:
		tot += float(w[k])
	var x := rng.randf() * tot
	var last := ""
	for k in w:
		if float(w[k]) <= 0.0:
			continue
		last = k
		x -= float(w[k])
		if x < 0.0:
			break
	return last


func _roll_place(tid: String, coastal: bool) -> String:
	var L: Dictionary = Content.table("LAND")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.world_seed, tid, "place"])
	if not s.cities.has(tid) and rng.randf() >= float(L["place_share"]):
		return ""
	var w := {}
	for k in L["places"]:
		if coastal or k != "Harbour":
			w[k] = float(L["places"][k].get("weight", 0))
	return _weighted(rng, w)


## Territories that touch a sea ships can sail, as navy.seas_of judges it.
func _coast() -> Dictionary:
	var mh: MiniHex = s.mhex
	var wet := {}
	for sea in mh.sea_of:
		for i in mh.sea_of[sea]:
			wet[i] = true
	var out := {}
	for tid in mh.hexes_of:
		if mh.hexes_of[tid].any(func(i): return MiniHex.neighbours(mh.keys[i]).any(func(k): return wet.has(mh.index.get(k, -1)))):
			out[tid] = true
	return out


## Exactly one Capital in each capital region: in the town, but not on the only coast a home has.
func _capitals(coast: Dictionary) -> void:
	var names: Array = s.regions.keys()
	names.sort()
	for n in names:
		var r: Dictionary = s.regions[n]
		if r["kind"] != "capital" or r["terr"].is_empty():
			continue
		var shores := 0
		for other in (s.owned(r["owner"]) if int(r["owner"]) >= 0 else [r]):
			shores += other["terr"].keys().filter(func(t): return coast.has(t)).size()
		var terr: Array = r["terr"].keys()
		terr.sort_custom(func(a, b): return [coast.has(a) and shores < 2, s.TT.get(a, "") != "urban", a] \
				< [coast.has(b) and shores < 2, s.TT.get(b, "") != "urban", b])
		var cap: String = terr[0]
		s.TTYPE[cap] = "Capital"
		s.land_out[cap] = roll_out(cap, int(Content.table("LAND")["points"]["Capital"]), coast.has(cap))


## A nation's home land makes the same staples as every other's, plus what its size adds, and has one Harbour if
## it touches the sea anywhere but at the Capital.
func _fair_home(p: PlayerState, coast: Dictionary) -> void:
	var L: Dictionary = Content.table("LAND")
	var tids: Array = []
	for r in s.owned(p.pid):
		tids.append_array(r["terr"].keys())
	if tids.is_empty():
		return
	tids.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.world_seed, p.capital, "home"])

	var ports: Array = []
	for tid in tids:
		if s.TTYPE[tid] == "Harbour":
			s.TTYPE[tid] = ""
		if coast.has(tid) and s.TTYPE[tid] != "Capital":
			ports.append(tid)
	if not ports.is_empty():
		s.TTYPE[ports[rng.randi_range(0, ports.size() - 1)]] = "Harbour"

	# how much each territory gives, and how much of each good that makes
	var size := {}
	var sum := 0
	for tid in tids:
		size[tid] = 0
		for g in s.land_out[tid]:
			size[tid] += int(s.land_out[tid][g])
		sum += size[tid]
	var goods: Dictionary = L["home"].duplicate()
	var least := 0
	for g in goods:
		goods[g] = int(goods[g])
		least += goods[g]
	var order: Array = tids.filter(func(t): return s.TTYPE[t] != "Capital")
	_shuffle(order, rng)
	for i in maxi(0, least - sum):
		size[order[i % order.size()] if not order.is_empty() else tids[0]] += 1
	var extras: Array = L["goods"].duplicate()
	_shuffle(extras, rng)
	for i in maxi(0, sum - least):
		var g: String = extras[i % extras.size()]
		goods[g] = int(goods.get(g, 0)) + 1

	# the best of many ways to share it out: few territories with three goods, each good where the ground favours it
	order.sort_custom(func(a, b): return [size[a], b] > [size[b], a])
	var caps: Array = tids.filter(func(t): return s.TTYPE[t] == "Capital")
	var best := {}
	var best_score := -INF
	for _try in int(L["home_tries"]):
		var left: Dictionary = goods.duplicate()
		var got := {}
		var score := 0.0
		for tid in caps + order:
			var w := _tilt(tid, coast.has(tid))
			var tot := 0.0
			for g in w:
				tot += float(w[g])
			var out: Dictionary = {}
			var need: int = size[tid]
			if caps.has(tid):
				for g in L["capital_least"]:
					var n := mini(mini(int(L["capital_least"][g]), int(left.get(g, 0))), need)
					out[g] = n
					left[g] -= n
					need -= n
			var second := 1 if need > 2 and rng.randf() < float(L["second_share"]) else 0
			while need > 0:
				var chunk := maxi(1, need - second)
				var pick := {}
				for g in left:
					if left[g] > 0:
						pick[g] = (float(w.get(g, 0)) + 0.2) * left[g] * (1.0 if left[g] >= chunk else 0.2)
				if pick.is_empty():
					break
				var g: String = _weighted(rng, pick)
				var n := mini(chunk, int(left[g]))
				out[g] = int(out.get(g, 0)) + n
				left[g] -= n
				need -= n
				second = 0
			for g in out:
				score += out[g] * float(w.get(g, 0)) / tot
			if not caps.has(tid):
				score -= 3.0 * maxi(0, out.size() - 2)
				if out.values().max() < 2:
					score -= 3.0
			got[tid] = out
		if score > best_score:
			best_score = score
			best = got
	for tid in tids:
		s.land_out[tid] = best[tid]


func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


func _field(rng: RandomNumberGenerator, geos: Array, gadj: Dictionary, passes: int) -> Dictionary:
	var v := {}
	for g in geos:
		v[g] = rng.randf()
	for _i in passes:
		var nv := {}
		for g in geos:
			var nb: Array = gadj[g].keys()
			var avg: float = v[g]
			if not nb.is_empty():
				avg = 0.0
				for n in nb:
					avg += v[n]
				avg /= nb.size()
			nv[g] = 0.5 * v[g] + 0.5 * avg
		v = nv
	var lo := 1e9
	var hi := -1e9
	for g in geos:
		lo = minf(lo, v[g])
		hi = maxf(hi, v[g])
	for g in geos:
		v[g] = (v[g] - lo) / (hi - lo + 1e-9)
	return v


## Inland lakes: a territory (sometimes two, across a region border) becomes water and leaves its region.
func _make_lakes(rng: RandomNumberGenerator, geos: Array, moist: Dictionary, home: Dictionary) -> void:
	s.lakes = []
	s.lake_banks = {}
	var n := int(geos.size() * float(q.get("lake_density", 1.0)) / 22.0)
	var cands: Array = []
	for tid in s.T:
		var t: Dictionary = s.T[tid]
		var r: Dictionary = s.regions[t["h"]]
		if t["k"] != 0 and not home.has(t["geo"]) and int(s.gsize.get(t["geo"], 3)) >= 3 and r["seas"].is_empty() and r["kind"] == "wild":
			cands.append(tid)
	cands.sort()
	_shuffle(cands, rng)
	cands.sort_custom(func(a, b): return moist[s.T[a]["geo"]] > moist[s.T[b]["geo"]])
	var used := {}
	for tid in cands:
		if s.lakes.size() >= n:
			break
		if not s.T.has(tid) or used.has(tid) or s.T[tid]["adj"].keys().any(func(u): return used.has(u)):
			continue
		var body := [tid]
		var more: Array = s.T[tid]["adj"].keys().filter(func(u): return cands.has(u) and s.T[u]["geo"] != s.T[tid]["geo"] and int(s.gsize.get(s.T[u]["geo"], 3)) >= 3)
		more.sort()
		if not more.is_empty() and rng.randf() < 0.45:
			body.append(more[0])
		for x in body:
			var t: Dictionary = s.T[x]
			s.T.erase(x)
			for u in t["adj"]:
				if s.T.has(u):
					s.T[u]["adj"].erase(x)
					s.lake_banks[u] = true
			s.regions[t["h"]]["terr"].erase(x)
			s.gsize[t["geo"]] = int(s.gsize[t["geo"]]) - 1
			used[x] = true
		s.lakes.append(body)
	for x in used:
		s.lake_banks.erase(x)
	s.stats["lakes"] = s.lakes.size()


## Open passes until every landmass that touches by land is one piece for armies.
func _repair_connectivity() -> void:
	var parent := {}
	for t in s.T:
		parent[t] = t
	var find := func(x):
		while parent[x] != x:
			parent[x] = parent[parent[x]]
			x = parent[x]
		return x
	for t in s.T:
		for u in s.T[t]["adj"]:
			if not s.blocked.has(ekey(t, u)):
				parent[find.call(t)] = find.call(u)
	var keys: Array = s.blocked.keys()
	keys.sort()
	for e in keys:
		var ab: PackedStringArray = e.split("|")
		if find.call(ab[0]) != find.call(ab[1]):
			parent[find.call(ab[0])] = find.call(ab[1])
			s.blocked.erase(e)
			s.passes[e] = true
			s.stat("passes_opened")


## Rivers run along region borders (hex sides), vertex to vertex, downhill to the coast or a lake.
func _make_rivers(rng: RandomNumberGenerator, geos: Array, gadj: Dictionary, elev: Dictionary) -> void:
	s.rivers = {}
	s.river_banks = {}
	s.river_list = []
	var cellof := {}
	for g in geos:
		cellof[s.regions[g]["cell"]] = g
	var side_dir := func(A: String, B: String) -> int:
		var nb: Array = OrganicMap.neighbours(s.regions[A]["cell"])
		for d in 6:
			if cellof.get(nb[d], "") == B:
				return d
		return -1
	var tid_on := func(A: String, d: int) -> String:
		var t := "%s#%d" % [A, Territories.SIDES[int(s.orig_size[A])][d]]
		return t if s.T.has(t) else ""
	var common := func(X: String, Y: String) -> Array:
		var out: Array = []
		for Z in gadj[X]:
			if gadj[Y].has(Z):
				out.append(Z)
		out.sort()
		return out
	var coast := {}
	for g in geos:
		if not s.regions[g]["seas"].is_empty():
			coast[g] = true
	var n_rivers := maxi(1, int(geos.size() * float(q.get("river_density", 1.0)) / 7.0))
	var starts: Array = geos.filter(func(g): return elev[g] > 0.55 and not coast.has(g))
	starts.sort_custom(func(a, b): return elev[a] > elev[b])
	_shuffle(starts, rng)
	var used_sides := {}
	for g0 in starts:
		if s.river_list.size() >= n_rivers:
			break
		var nb: Array = gadj[g0].keys()
		if nb.is_empty():
			continue
		nb.sort_custom(func(a, b): return elev[a] < elev[b])
		var A: String = g0
		var B: String = nb[0]
		var cs: Array = common.call(A, B)
		if cs.is_empty():
			continue
		cs.sort_custom(func(a, b): return elev[a] < elev[b])
		var C: String = cs[0]
		var sides: Array = []
		var seenv := {}
		for _i in 16:
			var d: int = side_dir.call(A, B)
			if d < 0 or used_sides.has(ekey(A, B)):
				break
			var ta: String = tid_on.call(A, d)
			var tb: String = tid_on.call(B, (d + 3) % 6)
			if ta == "" or tb == "":
				break                                        # runs into a lake
			if s.TT.get(ta) == "mountains" and s.TT.get(tb) == "mountains":
				break
			sides.append([ekey(A, B), ekey(ta, tb)])
			var far: Array = common.call(A, B).filter(func(X): return X != C)
			if far.is_empty():
				break                                        # the far vertex touches the sea: the mouth
			var X: String = far[0]
			var opts: Array = []
			for pq in [[A, X], [B, X]]:
				var other: String = B if pq[0] == A else A
				var nxt: Array = common.call(pq[0], pq[1]).filter(func(Y): return Y != other)
				if nxt.is_empty():
					opts.append([-1.0, pq[0], pq[1]])
				else:
					var v: String = _vkey(pq[0], pq[1], nxt[0])
					if not seenv.has(v):
						opts.append([elev[pq[0]] + elev[pq[1]] + elev[nxt[0]], pq[0], pq[1]])
			if opts.is_empty():
				break
			opts.sort()
			var best: Array = opts[0]
			if best[0] > elev[A] + elev[B] + elev[X] + 0.15:
				break                                        # would run uphill
			seenv[_vkey(A, B, X)] = true
			C = B if best[1] == A else A
			A = best[1]
			B = best[2]
		if sides.size() >= 3:
			var path: Array = []
			for sd in sides:
				used_sides[sd[0]] = true
				path.append(sd[1])
				s.rivers[sd[1]] = true
				for t in sd[1].split("|"):
					s.river_banks[t] = true
			s.river_list.append(path)


func _vkey(a: String, b: String, c: String) -> String:
	var l := [a, b, c]
	l.sort()
	return "|".join(l)


# ================================================================== queries
func heart_terrain(r: Dictionary) -> String:
	return s.TT.get("%s#0" % r.get("geo", r["name"]), "plains")


func on_river(r: Dictionary) -> bool:
	for t in r["terr"]:
		if s.river_banks.has(t) or s.lake_banks.has(t):
			return true
	return false


func _base(t: String) -> String:
	return Content.table("NATIONAL_LAND").get(t, {}).get("base", t)


# ------------------------------------------------------------------ marching hex by hex
const NO_HEX := MiniHex.NO_HEX


func unit_move(t: String) -> int:
	return int(Content.table("UNITS4").get(t, {}).get("move", 4))


## Move points of an army this round: its slowest unit's.
func army_mp(a: Dictionary) -> float:
	var cavalier := has_spec(a, "Cavalier")
	var m := 99.0
	for u in a["units"]:
		var move := float(unit_move(u["t"]))
		if cavalier and has_tag(u["t"], "cavalry"):
			move += 1.0
		if u.get("cold", false):
			move *= float(Content.table("WAR")["cold_share"])
		m = minf(m, move)
	# a marching card adds to this round's move
	return float((4 if m == 99 else m) + int(a.get("boost", 0)))


## The interface shows a["mp"]; keep it current.
func refresh_mp(a: Dictionary) -> void:
	a["mp"] = army_mp(a)


static func has_tag(unit: String, tag: String) -> bool:
	return Content.table("UNITS4").get(unit, {}).get("tags", []).has(tag)


static func has_spec(a: Dictionary, spec: String) -> bool:
	var g: Dictionary = a.get("general", {})
	return g.get("spec", "") == spec or g.get("vet", "") == spec


## Who holds a territory: a player's number, an old kingdom's name, or null for wild land.
func holder(tid: String) -> Variant:
	var r: Dictionary = s.regions.get(s.T[tid]["h"], {})
	if r.is_empty():
		return null
	var o: Variant = r.get("owner", -1)
	if o != null and int(o) >= 0:
		return int(o)
	var npc: Variant = r.get("npc", "")
	return String(npc) if npc != null and String(npc) != "" else null


## The mini-hex (grid key of s.mhex) army a stands on.
func army_hex(a: Dictionary) -> Vector2i:
	var mh: MiniHex = s.mhex
	return NO_HEX if mh == null else mh.army_key(a)


## The name of the wonder in a territory's region, if a nation hostile to pid holds it there.
func _enemy_wonder(pid: int, tid: String, wonder: String) -> bool:
	var geo: String = s.T[tid]["geo"]
	for t in s.wonders:
		if s.wonders[t]["name"] == wonder and s.T[t]["geo"] == geo:
			var h: Variant = holder(t)
			return h != null and not (h is int and rules.war.passes(pid, h))
	return false


## Is tid in the region of another's Ancient Wall, where no army marches in column?
func walled_out(pid: int, tid: String) -> bool:
	return _enemy_wonder(pid, tid, "The Ancient Wall")


## The Bridge of Olt serves while somebody holds it.
func _olt(tid: String) -> bool:
	return s.wonders.get(tid, {}).get("name", "") == "The Bridge of Olt" and holder(tid) != null and not s.occ.has(tid)


## Does a road join mini-hexes i and j?
func road_step(i: int, j: int) -> bool:
	return s.road.has(i) and s.road.has(j) and s.road_links.has(Vector2i(mini(i, j), maxi(i, j)))


func rail_step(i: int, j: int) -> bool:
	return s.rail.has(i) and s.rail.has(j) and s.rail_links.has(Vector2i(mini(i, j), maxi(i, j)))


## Can army a cross from mini-hex i to its neighbour j at all?
func passable(a: Dictionary, i: int, j: int) -> bool:
	var mh: MiniHex = s.mhex
	if mh.water[j] == 1 or not s.T.has(mh.tid[j]) or not s.T.has(mh.tid[i]):
		return false
	var t: String = mh.tid[i]
	var u: String = mh.tid[j]
	if t != u and (not s.T[t]["adj"].has(u) or s.blocked.has(ekey(t, u))):
		return false
	return rail_step(i, j) or not a["units"].any(func(x): return has_tag(x["t"], "rail_only"))


## Move points to cross from i to j before any road: terrain, a climb, a river.
func ground_cost(a: Dictionary, i: int, j: int) -> float:
	var mh: MiniHex = s.mhex
	var w: Dictionary = Content.table("WAR")
	var t: String = mh.tid[i]
	var u: String = mh.tid[j]
	var ter: String = s.TT[u]
	var c: float = w["move_cost"].get(ter, 1)
	if has_spec(a, "Pathfinder") and ter in ["forest", "jungle", "hills"]:
		c = 1.0
	elif ter in ["hills", "mountains"] and not a["units"].is_empty() and a["units"].all(func(x): return has_tag(x["t"], "mountain")):
		c = 1.0
	if mh.level[j] > mh.level[i]:
		c += float(w["climb"])
	if t != u and s.rivers.has(ekey(t, u)) and not rail_step(i, j) and not _olt(t) and not _olt(u):
		c += float(w["river"])
	# V6.6 Rite of Passage: all ground is as easy as open land
	if rules.has_v66_rules() and a.get("passage", 0):
		return 1.0
	return c


## The full cost of one step of a march: roads halve it, the army's own rail quarters it (unless it has no Fuel).
func hex_step(a: Dictionary, i: int, j: int) -> float:
	var mh: MiniHex = s.mhex
	var w: Dictionary = Content.table("WAR")
	var c := ground_cost(a, i, j)
	var t: String = mh.tid[i]
	var u: String = mh.tid[j]
	var pid: int = a["owner"]
	if _enemy_wonder(pid, u, "The Ancient Wall"):
		return c                                  # no marching in column there
	if rules.has_v66_rules() and a.get("passage", 0):
		return c * float(w["rail"])
	if rail_step(i, j) and _is_holder(t, pid) and _is_holder(u, pid):
		return c * float(w["road" if s.players[pid].rail_cold else "rail"])
	if road_step(i, j) or _olt(u):
		return c * float(w["road"])
	return c


func _is_holder(tid: String, pid: int) -> bool:
	var h: Variant = holder(tid)
	return h is int and h == pid


## Cheapest ways from army a's hex over the mini-hexes, as far as it can get this round. "cost" and "prev" are keyed
## by grid key, "range" holds the hexes a march may end on, "own" the hexes the army covers now. Enemies the owner
## can see block the way; the rest are met on the road.
func march_field(a: Dictionary) -> Dictionary:
	var out := {"army": a.get("id", -1), "from": NO_HEX, "cost": {}, "prev": {}, "range": {}, "own": {}, "mp": 0.0, "moved": false}
	var mh: MiniHex = s.mhex
	var from := army_hex(a)
	if from == NO_HEX or not s.T.has(a.get("ter", "")):
		return out
	var mp := army_mp(a)
	var sight: PackedByteArray = rules.war.sight(a["owner"]) if a["owner"] >= 0 else PackedByteArray()
	var shut := {}      # enemy hexes in sight: may be aimed at, never passed
	var taken := {}     # hexes another friendly or neutral army covers: may be passed, not held
	for b in s.armies:
		if b["id"] == a["id"] or b["units"].is_empty():
			continue
		# only what the player sees shuts a hex or takes it: the order must not say what is hidden. The round
		# itself sorts out who is met on the way
		if not sight.is_empty() and b["owner"] != a["owner"] and not army_seen(a["owner"], sight, b):
			continue
		var foe: bool = b["owner"] != a["owner"] and rules.war.hostile(a["owner"], b["owner"])
		# a march may be ordered onto the army of a nation at peace: that attacks it
		if not foe and b["owner"] >= 0 and b["owner"] != a["owner"] and not rules.war.passes(a["owner"], b["owner"]) \
				and not rules.war.passes(b["owner"], a["owner"]) and not rules.war.shut_out(a["owner"], b["owner"]):
			continue
		for k in mh.footprint(b):
			if not foe:
				taken[k] = true
			elif not sight.is_empty() and sight[mh.index[k]] == 2:
				shut[k] = true
	var i0: int = mh.index[from]
	var dist := {i0: 0.0}
	var came := {}
	var open: Array = [i0]
	var done := {}
	while not open.is_empty():
		var best := 0
		for n in range(1, open.size()):
			if dist[open[n]] < dist[open[best]]:
				best = n
		var x: int = open.pop_at(best)
		done[x] = true
		if shut.has(mh.keys[x]):
			continue
		for nb in MiniHex.neighbours(mh.keys[x]):
			var j: int = mh.index.get(nb, -1)
			if j < 0 or done.has(j) or not passable(a, x, j):
				continue
			# a region left by deal is not entered again
			if s.T[mh.tid[j]]["h"] != s.T[mh.tid[x]]["h"] and rules.war.barred(a["owner"], mh.tid[j]):
				continue
			var nd: float = dist[x] + hex_step(a, x, j)
			# this round only, but an army may always take one step
			if (nd <= mp + 1e-6 or x == i0) and nd < dist.get(j, INF):
				if not dist.has(j):
					open.append(j)
				dist[j] = nd
				came[j] = x
	out["from"] = from
	out["mp"] = mp
	for k in mh.footprint(a):
		out["own"][k] = true
	for i in done:
		var k: Vector2i = mh.keys[i]
		out["cost"][k] = dist[i]
		if i != i0:
			out["prev"][k] = mh.keys[came[i]]
		if not taken.has(k) and i != i0:
			out["range"][k] = true
	out["taken"] = taken
	return out


## Is territory tid watched by pid: its own side's, or with a hex in sight?
func land_seen(pid: int, sight: PackedByteArray, tid: String) -> bool:
	if not s.T.has(tid):
		return false
	return rules.war.sees(pid, rules.owner_of(tid)) or s.mhex.hexes_of.get(tid, []).any(func(i): return sight[i] == 2)


## Does pid see army b? The same rule as the online view (core/net/view.gd).
func army_seen(pid: int, sight: PackedByteArray, b: Dictionary) -> bool:
	var mh: MiniHex = s.mhex
	return rules.war.sees(pid, b["owner"]) or land_seen(pid, sight, b.get("ter", "")) \
		or mh.footprint(b).any(func(k): return mh.index.has(k) and sight[mh.index[k]] == 2)


## The route to a hex in range: "path" from the army's own hex on, "cost" the running total at each step, "reach"
## the number of steps. An empty path if the army cannot get there this round.
func march_path(field: Dictionary, to: Vector2i) -> Dictionary:
	var out := {"path": [], "cost": [], "reach": 0}
	if to != NO_HEX and to == field["from"]:
		out["path"] = [to]
		out["cost"] = [0.0]
		return out
	if not field["range"].has(to):
		return out
	var path: Array = [to]
	while path[0] != field["from"]:
		path.push_front(field["prev"][path[0]])
	out["path"] = path
	out["cost"] = path.map(func(k): return field["cost"][k])
	out["reach"] = path.size() - 1
	return out


## Move points to spread from `to` over the hexes of `cover` (off road at full terrain cost), by hex.
func _spread_cost(a: Dictionary, to: Vector2i, cover: Array) -> Dictionary:
	var mh: MiniHex = s.mhex
	var free := has_spec(a, "Drillmaster")
	var out := {to: 0.0}
	var changed := true
	while changed:
		changed = false
		for k in out.keys():
			var i: int = mh.index[k]
			for nb in MiniHex.neighbours(k):
				if not cover.has(nb) or not mh.index.has(nb) or not passable(a, i, mh.index[nb]):
					continue
				var j: int = mh.index[nb]
				var c := 0.0
				if not free:
					c = ground_cost(a, i, j) * (float(Content.table("WAR")["road"]) if road_step(i, j) else 1.0)
				if out[k] + c < out.get(nb, INF):
					out[nb] = out[k] + c
					changed = true
	return out


## May the army hold hex k when it deploys round `to`? `spread` is what reaching k from `to` costs.
func _holds(field: Dictionary, to: Vector2i, k: Vector2i, spread: float) -> bool:
	if k == to or field["own"].has(k):
		return true
	if field.get("taken", {}).has(k):
		return false
	return float(field["cost"].get(to, INF)) + spread <= float(field["mp"]) + 1e-6


## Those of `cover` the army can deploy on round `to`: `to` first, contiguous, no more than its units.
func cover_clean(a: Dictionary, field: Dictionary, to: Vector2i, cover: Array) -> Array:
	var spread := _spread_cost(a, to, cover)
	var fit: Array = cover.filter(func(k): return spread.has(k) and _holds(field, to, k, spread[k]))
	return MiniHex.joined(to, fit, MiniHex.cover_max(a))


## Hexes that may be added to a cover (`to` first).
func cover_options(a: Dictionary, field: Dictionary, to: Vector2i, cover: Array) -> Dictionary:
	var out := {}
	if cover.size() >= MiniHex.cover_max(a):
		return out
	var held: Array = cover if not cover.is_empty() else [to]
	for k in held:
		for nb in MiniHex.neighbours(k):
			if held.has(nb) or out.has(nb):
				continue
			if cover_clean(a, field, to, held + [nb]).has(nb):
				out[nb] = true
	return out


## The cover when none is chosen: a line round `to` inside its territory, as far as the army can spread.
func cover_default(a: Dictionary, field: Dictionary, to: Vector2i) -> Array:
	var mh: MiniHex = s.mhex
	var allowed := {}
	for i in mh.hexes_of.get(mh.tid[mh.index[to]], []):
		if not field.get("taken", {}).has(mh.keys[i]):
			allowed[mh.keys[i]] = true
	return cover_clean(a, field, to, MiniHex.grow(to, allowed, mini(MiniHex.cover_normal(a), MiniHex.cover_max(a))))


## Is an army spread thin over n hexes, wider than a line?
static func thin(a: Dictionary, n: int) -> bool:
	return n > MiniHex.cover_normal(a)


## Extra Industry for the rough land an Expand of n territories into `target` would take.
func expand_extra(p: PlayerState, target: String, n: int) -> int:
	var h: Dictionary = s.regions[target]
	var mine := {}
	for r in s.owned(p.pid):
		for t in r["terr"]:
			mine[t] = true
	var terr: Array = h["terr"].keys()
	terr.sort_custom(func(a, b):
		var na := 0 if s.T[a]["adj"].keys().any(func(u): return mine.has(u)) else 1
		var nb := 0 if s.T[b]["adj"].keys().any(func(u): return mine.has(u)) else 1
		return [na, EXPAND_EXTRA.get(s.TT[a], 0), a] < [nb, EXPAND_EXTRA.get(s.TT[b], 0), b])
	var tot := 0
	for t in terr.slice(0, n):
		tot += EXPAND_EXTRA.get(s.TT[t], 0)
	return roundi(tot * float(q.get("terrain_expand", 0.5)))


# ================================================================== roads (from world generation) and rails (built in play)
## s.road and s.rail map a mini-hex index to its wear. Roads come with the world: old imperial highways linking the
## towns. Anyone may use a road. Rails are laid by their owner along the roads of a region. Fighting wears both out
## mini-hex by mini-hex: three battles over the same hex and it is gone until rebuilt.
const ROAD_COST := {"plains": 1.0, "steppe": 1.0, "urban": 1.0, "forest": 2.0, "hills": 2.0, "marsh": 3.0, "jungle": 3.0, "mountains": 4.5}
const WEAR_LIMIT := 3
var _road_link := {}


## Cost of running a road from hex i to hex j; -1 = impassable (water, or a mountain side with no pass).
func _hex_cost(i: int, j: int) -> float:
	var mh: MiniHex = s.mhex
	if mh.water[j] == 1:
		return -1.0
	var t: String = mh.tid[j]
	var t0: String = mh.tid[i]
	var c: float = ROAD_COST.get(s.TT.get(t, "plains"), 1.5)
	if t0 != t:
		var e := ekey(t0, t)
		if s.blocked.has(e):
			return -1.0
		if s.rivers.has(e):
			c += 0.8                       # worth a bridge rather than a long way round
	if s.road.has(j):
		return c * 0.25                    # join the existing highway
	for nb in MiniHex.neighbours(mh.keys[j]):
		var k: int = mh.index.get(nb, -1)
		if k >= 0 and k != i and s.road.has(k):
			c += 1.5                       # don't run a second road alongside the first
			break
	return c


## A* over mini-hexes from a to b (indices); [] if no land path within `cap` cost.
func hex_path(a: int, b: int, cap: float = 60.0) -> Array:
	var mh: MiniHex = s.mhex
	var goal: Vector2 = mh.centre[b]
	var step: float = mh.r * 1.7320508
	var open := {a: true}
	var g := {a: 0.0}
	var f := {a: mh.centre[a].distance_to(goal) / step}
	var came := {}
	var guard := 0
	while not open.is_empty() and guard < 12000:
		guard += 1
		var cur := -1
		var best := INF
		for k in open:
			if f[k] < best:
				best = f[k]
				cur = k
		if cur == b:
			var out: Array = [b]
			while came.has(cur):
				cur = came[cur]
				out.push_front(cur)
			return out
		open.erase(cur)
		for nb in MiniHex.neighbours(mh.keys[cur]):
			var j: int = mh.index.get(nb, -1)
			if j < 0:
				continue
			var c := _hex_cost(cur, j)
			if c < 0.0:
				continue
			var ng: float = g[cur] + c
			if ng > cap or ng >= g.get(j, INF):
				continue
			g[j] = ng
			f[j] = ng + mh.centre[j].distance_to(goal) / step
			came[j] = cur
			open[j] = true
	return []


func hub_of(t: String) -> int:
	var mh: MiniHex = s.mhex
	var hx: Array = mh.hexes_of.get(t, [])
	if hx.is_empty():
		return -1
	var c := Vector2.ZERO
	for i in hx:
		c += mh.centre[i]
	c /= float(hx.size())
	var best: int = hx[0]
	for i in hx:
		if mh.centre[i].distance_squared_to(c) < mh.centre[best].distance_squared_to(c):
			best = i
	return best


const TOWN_SPACING := 3.2        # a town this near a bigger node needs no highway of its own

## World generation: a highway web between capitals and major towns. Nodes on the same landmass are joined
## when no third node lies closer to both (a relative neighbourhood graph: connected, few loops).
func build_roads() -> void:
	s.road = {}
	s.rail = {}
	s.road_links = {}
	s.rail_links = {}
	_road_link = {}
	var mh: MiniHex = s.mhex
	if mh == null:
		return
	var nodes: Array = []
	var towns: Array = []
	var tids: Array = mh.hexes_of.keys()
	tids.sort()
	for t in tids:
		if not s.T.has(t):
			continue
		var r: Dictionary = s.regions.get(s.T[t]["h"], {})
		if not r.is_empty() and (r["kind"] == "capital" or r.get("seat", false)) and _is_main(t, r) and hub_of(t) >= 0:
			nodes.append(hub_of(t))
		elif s.TTYPE.get(t, "") != "" or s.TT.get(t, "") == "urban":
			towns.append(hub_of(t))
	for h in towns:
		if h >= 0 and nodes.all(func(n): return mh.centre[n].distance_to(mh.centre[h]) > TOWN_SPACING):
			nodes.append(h)

	var land := _landmasses()
	var edges: Array = []
	for i in nodes.size():
		for j in range(i + 1, nodes.size()):
			var a: int = nodes[i]
			var b: int = nodes[j]
			if land.get(a, -1) != land.get(b, -2):
				continue
			var d: float = mh.centre[a].distance_to(mh.centre[b])
			var direct := true
			for c in nodes:
				if c != a and c != b and land.get(c, -1) == land[a] \
						and mh.centre[a].distance_to(mh.centre[c]) < d and mh.centre[b].distance_to(mh.centre[c]) < d:
					direct = false
					break
			if direct:
				edges.append([d, a, b])
	edges.sort()
	for e in edges:
		lay_path(hex_path(e[1], e[2], 400.0))
	_prune_triangles(s.road_links)
	s.stats["road_hexes"] = s.road.size()


## hex index -> number of the landmass (ground joined without water or closed mountain sides).
func _landmasses() -> Dictionary:
	var mh: MiniHex = s.mhex
	var out := {}
	var n := 0
	for start in mh.keys.size():
		if out.has(start) or mh.water[start] == 1:
			continue
		var front: Array = [start]
		out[start] = n
		while not front.is_empty():
			var i: int = front.pop_back()
			for nb in MiniHex.neighbours(mh.keys[i]):
				var j: int = mh.index.get(nb, -1)
				if j < 0 or out.has(j) or mh.water[j] == 1:
					continue
				if mh.tid[i] != mh.tid[j] and s.blocked.has(ekey(mh.tid[i], mh.tid[j])):
					continue
				out[j] = n
				front.append(j)
		n += 1
	return out


## Mark a path as road (and as rail), remembering which hexes follow which.
func lay_path(path: Array, rail := false) -> void:
	for k in path.size():
		var i: int = path[k]
		s.road[i] = 0
		if rail:
			s.rail[i] = 0
		if k > 0:
			var key := Vector2i(mini(path[k - 1], i), maxi(path[k - 1], i))
			s.road_links[key] = true
			if rail:
				s.rail_links[key] = true


## Three hexes all linked to each other draw a little triangle: drop one side (the other two still join them).
func _prune_triangles(links: Dictionary) -> void:
	var mh: MiniHex = s.mhex
	var keys: Array = links.keys()
	keys.sort()
	for key in keys:
		for nb in MiniHex.neighbours(mh.keys[key.x]):
			var c: int = mh.index.get(nb, -1)
			if c >= 0 and c != key.y and links.has(Vector2i(mini(c, key.x), maxi(c, key.x))) and links.has(Vector2i(mini(c, key.y), maxi(c, key.y))):
				links.erase(key)
				break


func _is_main(t: String, r: Dictionary) -> bool:
	return r["terr"].size() > 0 and r["terr"].keys()[0] == t


## Roads cross between t and u when a road hex of one touches a road hex of the other.
func road_link(t: String, u: String, rail := false) -> bool:
	var k := ("R" if rail else "r") + ekey(t, u)
	if _road_link.has(k):
		return _road_link[k]
	var mh: MiniHex = s.mhex
	var net: Dictionary = s.rail if rail else s.road
	var ok := false
	if mh != null:
		for i in mh.hexes_of.get(t, []):
			if not net.has(i):
				continue
			for nb in MiniHex.neighbours(mh.keys[i]):
				var j: int = mh.index.get(nb, -1)
				if j >= 0 and net.has(j) and mh.tid[j] == u:
					ok = true
					break
			if ok:
				break
	_road_link[k] = ok
	return ok


func roads_changed() -> void:
	_road_link = {}


## A region gets a railway: rails along its roads, and track between its territories where no road runs.
func lay_rail(r: Dictionary) -> void:
	var mh: MiniHex = s.mhex
	if mh == null:
		return
	var hubs: Array = []
	var mine := {}
	for t in r["terr"]:
		mine[t] = true
		for i in mh.hexes_of.get(t, []):
			if s.road.has(i):
				s.rail[i] = 0
		var h := hub_of(t)
		if h >= 0:
			hubs.append(h)
	for key in s.road_links:
		if mine.has(mh.tid[key.x]) and mine.has(mh.tid[key.y]):
			s.rail_links[key] = true
	for k in range(1, hubs.size()):
		lay_path(hex_path(hubs[k - 1], hubs[k], 40.0), true)
	_prune_triangles(s.road_links)
	_prune_triangles(s.rail_links)
	roads_changed()


## Build or repair the roads of a region: link its territories to each other and to the nearest road outside.
func lay_road(r: Dictionary) -> int:
	var mh: MiniHex = s.mhex
	if mh == null:
		return 0
	var n := 0
	var hubs: Array = []
	for t in r["terr"]:
		var h := hub_of(t)
		if h >= 0:
			hubs.append(h)
		for i in mh.hexes_of.get(t, []):
			if s.road.has(i) and int(s.road[i]) > 0:
				s.road[i] = 0
	for k in range(1, hubs.size()):
		var path := hex_path(hubs[k - 1], hubs[k], 40.0)
		n += path.filter(func(i): return not s.road.has(i)).size()
		lay_path(path)
	# nearest outside road hex
	if not hubs.is_empty():
		var best := -1
		var bd := INF
		var mine := {}
		for t in r["terr"]:
			mine[t] = true
		for i in s.road:
			if mine.has(mh.tid[i]):
				continue
			var d: float = mh.centre[i].distance_squared_to(mh.centre[hubs[0]])
			if d < bd:
				bd = d
				best = i
		if best >= 0 and bd < 4.0:
			var link := hex_path(hubs[0], best, 30.0)
			n += link.filter(func(i): return not s.road.has(i)).size()
			lay_path(link)
	_prune_triangles(s.road_links)
	roads_changed()
	s.stat("road_hexes_built", n)
	return n


## Fighting wears out the roads and rails under these hexes (grid keys): three battles and they are gone.
func wear(hexes: Array) -> void:
	var mh: MiniHex = s.mhex
	var lost := false
	for k in hexes:
		var i: int = mh.index[k]
		for net in [s.road, s.rail]:
			if net.has(i):
				net[i] = int(net[i]) + 1
				if int(net[i]) >= WEAR_LIMIT:
					net.erase(i)
					lost = true
	if lost:
		roads_changed()
