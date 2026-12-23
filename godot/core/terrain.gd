## Terrain (port of v10/terrain.py): what each territory is made of, and what lies between territories.
##
## Terrain: plains, steppe, urban, forest, hills, marsh, jungle (far shores), mountains. Move cost 1/1/1/2/2/3/3/3.
## Battles fight on the terrain of the territory attacked. Rough land costs extra Industry to Expand into.
## Mountain Pass regions need Steel for tier 2; marsh stays tier 1 until the Drainage Act.
## Armies outside their own land lose 1 hp per unit each round in marsh, jungle and mountains.
## Edges: mountains are impassable except at passes; rivers run along region borders (+1 to cross; attacking
## across one gives the defender +1 morale and the attacker -1 edge unless bridged by rail or a Pontoon Bridge);
## roads and rail make steps between your own holdings cheaper. Lakes take a territory out of its region.
## Movement: 3 move points (4 all-cavalry); heavy units +1 in rough land; mountain troops cross hills and
## mountains at 1; entering a territory next to an enemy army at war ends the move; an army that has not
## moved may always take one step. An army may deploy anywhere in the holding it stands in to attack.
class_name Terrain
extends RefCounted

const COST := {"plains": 1.0, "steppe": 1.0, "urban": 1.0, "forest": 2.0, "hills": 2.0, "marsh": 3.0, "jungle": 3.0, "mountains": 3.0}
const ROUGH := ["forest", "hills", "marsh", "jungle", "mountains"]
const ATTRITION := ["marsh", "jungle", "mountains"]
const EXPAND_EXTRA := {"forest": 1, "hills": 1, "marsh": 2, "jungle": 2, "mountains": 2}
const BATTLE := {"plains": "open", "steppe": "steppe", "urban": "open", "forest": "forest", "hills": "hills", "marsh": "marsh",
	"jungle": "jungle", "mountains": "mountain"}
const MOUNTAIN_TROOPS := ["Highland Spearmen", "Mountain Runners", "Mountain Gunners", "Free Pike Companies", "Frontier Rangers", "Jager"]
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
	assign_types(rng, tids)
	s.stats["rivers"] = s.river_list.size()
	s.stats["passes"] = s.passes.size()
	tm.recompute()


const URBAN_TYPE := {"Market Town": "Market Town", "University Town": "University Town", "Garrison Town": "Garrison Town",
	"Cathedral City": "Cathedral Town", "Railway Hub": "Mill Town", "Fortress City": "Garrison Town", "Old Mint": "Market Town"}
const TYPE_ODDS := {
	"plains": [["Farmland", 45], ["Pasture", 12], ["Mill Town", 9], ["Prospect", 4], ["Post Town", 4], ["University Town", 3], ["Wilds", 23]],
	"steppe": [["Pasture", 50], ["Farmland", 15], ["Prospect", 8], ["Wilds", 27]],
	"forest": [["Forest", 65], ["Wilds", 25], ["Farmland", 10]],
	"jungle": [["Forest", 45], ["Plantation", 35], ["Wilds", 20]],
	"hills": [["Mine", 30], ["Quarry", 20], ["Vineyard", 15], ["Pasture", 10], ["Wilds", 25]],
	"mountains": [["Mine", 55], ["Wilds", 45]],
	"marsh": [["Marsh", 100]],
	"urban": [["Market Town", 40], ["University Town", 15], ["Mill Town", 20], ["Garrison Town", 12], ["Cathedral Town", 13]]}


## Every territory gets a type (what it does): from its terrain, its region's character and whether it is coastal.
func assign_types(rng: RandomNumberGenerator, tids: Array) -> void:
	s.TTYPE = {}
	for tid in tids:
		var t: Dictionary = s.T[tid]
		var r0: Dictionary = s.regions[t["geo"]]
		var ter: String = s.TT[tid]
		var ty := ""
		if ter == "urban" and r0["kind"] == "capital":
			ty = "Capital"
		elif ter == "urban" and URBAN_TYPE.has(r0["rtype"]):
			ty = URBAN_TYPE[r0["rtype"]]
		elif not r0["seas"].is_empty() and ter in ["plains", "steppe", "urban", "forest"] and rng.randf() < 0.3:
			ty = "Harbour" if rng.randf() < 0.45 else "Fishery"
		else:
			var odds: Array = TYPE_ODDS.get(ter, TYPE_ODDS["plains"])
			var tot := 0
			for o in odds:
				tot += int(o[1])
			var x := rng.randi_range(1, tot)
			for o in odds:
				x -= int(o[1])
				if x <= 0:
					ty = o[0]
					break
		s.TTYPE[tid] = ty
	var cnt := {}
	for tid in s.TTYPE:
		cnt[s.TTYPE[tid]] = cnt.get(s.TTYPE[tid], 0) + 1
	for k in cnt:
		s.stats["ttype_" + k] = cnt[k]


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


func bridged(e: String, p: PlayerState) -> bool:
	if p != null and p.pontoon_t == s.turn:
		return true
	for t in e.split("|"):
		var h: Dictionary = s.regions.get(s.T[t]["h"], {})
		if not h.is_empty() and (h["rail"] or h["imps"].has("Bridge")):
			return true
	return false


func _base(t: String) -> String:
	return Content.table("NATIONAL_LAND").get(t, {}).get("base", t)


func army_kinds(a: Dictionary) -> Array:
	var cav = not a["units"].is_empty()
	var heavy := false
	var mtn = not a["units"].is_empty()
	for u in a["units"]:
		var t: String = u["t"]
		if not CAV_BASE.has(_base(t)):
			cav = false
		if HEAVY.has(t) or HEAVY.has(_base(t)):
			heavy = true
		if not MOUNTAIN_TROOPS.has(t):
			mtn = false
	return [cav, heavy, mtn]


const MOVE := {"Levy": 4, "Conscripts": 4, "Jager": 5, "Uhlans": 7, "Cuirassiers": 6, "Mamluks": 6, "Artillery": 3,
	"Landship": 3, "Grenadiers": 4, "Battle Wizards": 4, "Giant": 3, "Legend": 5}
const FORM_MOVE := {"column": 2, "massed": -1, "cordon": -2, "entrenched": -99}


## A unit's own move in mini-hexes: its definition, else the table, else its base type.
func unit_move(t: String) -> int:
	var d: Dictionary = rules.mil.unit_def(t)
	if d.has("move"):
		return maxi(1, int(d["move"]))
	return int(MOVE.get(t, MOVE.get(_base(t), 4)))


func army_mp(a: Dictionary) -> float:
	if rules.hex_rules():
		# v3: move in mini-hexes = the slowest unit's move stat, plus the formation's bonus
		var m := 99
		for u in a["units"]:
			var t: String = u["t"]
			var b: String = _base(t)
			m = mini(m, unit_move(t))
		if m == 99:
			m = 4
		var mp := maxf(0.0, float(m + int(FORM_MOVE.get(a.get("formation", "line"), 0))))
		if int(a.get("dt", -1)) == s.turn:
			mp *= 1.5                       # double time
		return mp
	return float(q.get("mp_base", 3)) + (1.0 if army_kinds(a)[0] else 0.0)


var _hd := {}


## Mini-hexes between the middles of two neighbouring territories (move cost scale under hex rules).
func hex_dist(t: String, u: String) -> float:
	var k := t + "|" + u
	if _hd.has(k):
		return _hd[k]
	var mh = s.mhex
	var d := 2.0
	if mh != null and mh.hexes_of.has(t) and mh.hexes_of.has(u):
		var ct := Vector2.ZERO
		var cu := Vector2.ZERO
		for i in mh.hexes_of[t]:
			ct += mh.centre[i]
		for i in mh.hexes_of[u]:
			cu += mh.centre[i]
		ct /= mh.hexes_of[t].size()
		cu /= mh.hexes_of[u].size()
		d = maxf(1.0, ct.distance_to(cu) / (mh.r * 1.7320508))
	_hd[k] = d
	return d


func _owner_p(a: Dictionary) -> PlayerState:
	var o: int = a["owner"]
	return s.players[o] if o >= 0 and o < s.players.size() else null


## Move points for army a to step from territory t to u; -1 if it cannot.
func step_cost(a: Dictionary, t: String, u: String) -> float:
	var e := ekey(t, u)
	var p := _owner_p(a)
	var alpine := p != null and p.alpine_t == s.turn
	if s.blocked.has(e) and not alpine:
		return -1.0
	var ter: String = s.TT[u]
	var k := army_kinds(a)
	var c: float = COST[ter]
	if k[2] and ter in ["hills", "mountains"]:
		c = 1.0
	if alpine and ter == "mountains":
		c = minf(c, 2.0)
	if k[1] and ROUGH.has(ter):
		c += 1.0
	if s.rivers.has(e) and not bridged(e, p):
		c += 1.0
	var h1: Dictionary = s.regions.get(s.T[t]["h"], {})
	var h2: Dictionary = s.regions.get(s.T[u]["h"], {})
	if s.mhex != null and not s.road.is_empty():
		# mini-hex roads: anyone may march on a road; rails carry only their owner's armies
		var own = p != null and not h1.is_empty() and not h2.is_empty() and h1["owner"] == p.pid and h2["owner"] == p.pid
		if own and road_link(t, u, true):
			c *= 0.25
		elif road_link(t, u):
			c *= 0.5
	elif p != null and not h1.is_empty() and not h2.is_empty() and h1["owner"] == p.pid and h2["owner"] == p.pid:
		if h1["rail"] and h2["rail"]:
			c *= 0.25
		elif (h1["imps"].has("Road") or h1["rail"]) and (h2["imps"].has("Road") or h2["rail"]):
			c *= 0.5
	if rules.hex_rules():
		c *= hex_dist(t, u)
	return c


func enemy_near(a: Dictionary, u: String) -> bool:
	var o: int = a["owner"]
	for v in s.T[u]["adj"]:
		if s.blocked.has(ekey(u, v)):
			continue
		for b in s.armies:
			if b.get("ter", "") == v and b["owner"] != o and not b["units"].is_empty() and b["owner"] >= 0 and rules.at_war(o, b["owner"]):
				# v3 footprints: only a Cordon reaches over into neighbouring territories
				if not rules.hex_rules() or b.get("formation", "line") == "cordon":
					return true
	return false


func _walkable(a: Dictionary, tid: String) -> bool:
	var h: Dictionary = s.regions.get(s.T[tid]["h"], {})
	return not h.is_empty() and (h["owner"] == a["owner"] or (h["owner"] == -1 and h["kind"] == "wild"))


func refresh_mp(a: Dictionary) -> void:
	if a.get("mp_t", "") != "%d/%d" % [s.turn, a["owner"]]:
		a["mp"] = army_mp(a)
		a["mp_t"] = "%d/%d" % [s.turn, a["owner"]]
		a["moved"] = false


## One step along the cheapest path toward `to_holding` (into it if we may walk there, else to its border).
func terrain_move(a: Dictionary, to_holding: String) -> bool:
	tm.t_sync()
	var t: String = a.get("ter", "")
	if not s.T.has(t) or not s.regions.has(to_holding):
		return false
	refresh_mp(a)
	var th: Dictionary = s.regions[to_holding]
	var tgt: Dictionary = th["terr"]
	var enter: bool = th["owner"] == a["owner"] or (th["owner"] == -1 and th["kind"] == "wild")
	var goal := func(x: String) -> bool:
		if enter:
			return tgt.has(x)
		for v in s.T[x]["adj"]:
			if tgt.has(v) and not s.blocked.has(ekey(x, v)):
				return true
		return false
	if goal.call(t) and not (enter and not tgt.has(t)):
		return false
	var dist := {t: 0.0}
	var first := {t: ""}
	var open: Array = [[0.0, t]]
	var found := ""
	while not open.is_empty():
		open.sort()
		var cur: Array = open.pop_front()
		var d: float = cur[0]
		var x: String = cur[1]
		if d > dist.get(x, 1e9):
			continue
		if x != t and goal.call(x):
			found = x
			break
		if d > 12.0:
			break
		for u in s.T[x]["adj"]:
			if not _walkable(a, u) and not (enter and tgt.has(u)):
				continue
			var c := step_cost(a, x, u)
			if c < 0:
				continue
			var nd := d + c
			if nd < dist.get(u, 1e9):
				dist[u] = nd
				first[u] = u if x == t else first[x]
				open.append([nd, u])
	if found == "":
		s.stat("moves_blocked")
		return false
	var u: String = first[found]
	var c2 := step_cost(a, t, u)
	if c2 > a["mp"] and a.get("moved", false):
		s.stat("moves_out_of_mp")
		return false
	a["mp"] = maxf(0.0, a["mp"] - c2)
	a["moved"] = true
	if s.rivers.has(ekey(t, u)):
		s.stat("river_crossings")
	a["ter"] = u
	a["reg"] = s.T[u]["h"]
	s.stat("mp_spent", c2)
	if enemy_near(a, u):
		a["mp"] = 0.0
		s.stat("zoc_stops")
	return true


## The territory of `target` this army can attack, or "" (it may deploy anywhere in its own holding first).
func attack_reach(a: Dictionary, target: String, commit: bool = true) -> String:
	var t: String = a.get("ter", "")
	if not s.T.has(t) or not s.regions.has(target):
		return ""
	var tgt: Dictionary = s.regions[target]["terr"]
	var opts := _adj_in(t, tgt)
	if opts.is_empty() and q.get("attack_from_holding", true) and s.regions.has(a["reg"]):
		var pick := ""
		var src := ""
		var srcs: Array = s.regions[a["reg"]]["terr"].keys()
		srcs.sort()
		for x in srcs:
			for u in _adj_in(x, tgt):
				if pick == "" or [COST[s.TT[u]], u] < [COST[s.TT[pick]], pick]:
					pick = u
					src = x
		if pick != "":
			if commit:
				a["ter"] = src
			t = src
			opts = _adj_in(t, tgt)
	if opts.is_empty():
		return ""
	var p := _owner_p(a)
	opts.sort_custom(func(x, y): return [_river_pen(t, x, p), COST[s.TT[x]], x] < [_river_pen(t, y, p), COST[s.TT[y]], y])
	return opts[0]


func _river_pen(t: String, u: String, p: PlayerState) -> int:
	var e := ekey(t, u)
	return 1 if s.rivers.has(e) and not bridged(e, p) else 0


func _adj_in(t: String, tgt: Dictionary) -> Array:
	var out: Array = []
	for u in s.T[t]["adj"]:
		if tgt.has(u) and not s.blocked.has(ekey(t, u)):
			out.append(u)
	out.sort()
	return out


func attrition_round() -> void:
	var loss := float(q.get("attrition", 1.0))
	for a in s.armies:
		var t: String = a.get("ter", "")
		if not s.T.has(t) or not ATTRITION.has(s.TT[t]):
			continue
		var h: Dictionary = s.regions.get(s.T[t]["h"], {})
		if not h.is_empty() and h["owner"] == a["owner"]:
			continue
		for u in a["units"]:
			u["hp"] = maxf(1.0, u["hp"] - loss)
			s.stat("attrition_hp", loss)
		a["units"] = a["units"].filter(func(u): return u["hp"] > 1.0)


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
const TOWN_TYPES := ["Market Town", "Mill Town", "Post Town", "Garrison Town", "Cathedral Town", "University Town", "Harbour"]
const WEAR_LIMIT := 3
var _road_link := {}


func _hex_cost(i: int, j: int) -> float:
	var mh: MiniHex = s.mhex
	if mh.water[j] == 1:
		return -1.0
	var t: String = mh.tid[j]
	var c: float = ROAD_COST.get(s.TT.get(t, "plains"), 1.5)
	var t0: String = mh.tid[i]
	if t0 != t and s.rivers.has(ekey(t0, t)):
		c += 2.5
	if s.road.has(j):
		c *= 0.3                       # join the existing highway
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
	while not open.is_empty() and guard < 6000:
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


## World generation: link every town, capital and seat to its nearest neighbours (a spanning tree plus one spare link
## each), then trace each link over the mini-hexes, preferring easy ground and existing road.
func build_roads() -> void:
	s.road = {}
	s.rail = {}
	_road_link = {}
	var mh: MiniHex = s.mhex
	if mh == null:
		return
	var nodes: Array = []
	for t in mh.hexes_of:
		if not s.T.has(t):
			continue
		var r: Dictionary = s.regions.get(s.T[t]["h"], {})
		var town = TOWN_TYPES.has(s.TTYPE.get(t, "")) or s.TT.get(t, "") == "urban"
		if town or (not r.is_empty() and (r["kind"] == "capital" or r.get("seat", false)) and s.T[t]["geo"] == r.get("geo", r["name"]) and hub_of(t) >= 0 and _is_main(t, r)):
			var h := hub_of(t)
			if h >= 0:
				nodes.append(h)
	if nodes.size() < 2:
		return
	# Prim's spanning tree on straight-line distance, then each node's nearest non-tree neighbour
	var pos := func(i): return mh.centre[i]
	var in_tree := {nodes[0]: true}
	var edges: Array = []
	var best := {}
	for n in nodes:
		best[n] = [INF, -1]
	var cur: int = nodes[0]
	while in_tree.size() < nodes.size():
		for n in nodes:
			if in_tree.has(n):
				continue
			var d: float = pos.call(cur).distance_to(pos.call(n))
			if d < best[n][0]:
				best[n] = [d, cur]
		var pick := -1
		var pd := INF
		for n in nodes:
			if not in_tree.has(n) and best[n][0] < pd:
				pd = best[n][0]
				pick = n
		if pick < 0:
			break
		in_tree[pick] = true
		if pd < 4.5:
			edges.append([best[pick][1], pick])
		cur = pick
	for n in nodes:
		var near := -1
		var nd := INF
		for m in nodes:
			if m == n:
				continue
			var d: float = pos.call(n).distance_to(pos.call(m))
			if d < nd and not edges.has([n, m]) and not edges.has([m, n]):
				nd = d
				near = m
		if near >= 0 and nd < 3.0:
			edges.append([n, near])
	edges.sort_custom(func(x, y): return pos.call(x[0]).distance_to(pos.call(x[1])) < pos.call(y[0]).distance_to(pos.call(y[1])))
	for e in edges:
		for i in hex_path(e[0], e[1]):
			s.road[i] = 0
	s.stats["road_hexes"] = s.road.size()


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
	for t in r["terr"]:
		for i in mh.hexes_of.get(t, []):
			if s.road.has(i):
				s.rail[i] = 0
		var h := hub_of(t)
		if h >= 0:
			hubs.append(h)
	for k in range(1, hubs.size()):
		for i in hex_path(hubs[k - 1], hubs[k], 25.0):
			s.rail[i] = 0
			if not s.road.has(i):
				s.road[i] = 0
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
		for i in hex_path(hubs[k - 1], hubs[k], 25.0):
			if not s.road.has(i):
				n += 1
			s.road[i] = 0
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
			for i in hex_path(hubs[0], best, 20.0):
				if not s.road.has(i):
					n += 1
				s.road[i] = 0
	roads_changed()
	s.stat("road_hexes_built", n)
	return n


## A battle wears out the road and rail under both armies' footprints (or the middle of the territory).
func battle_wear(a: Dictionary, d: Dictionary, tr: Dictionary) -> void:
	var mh: MiniHex = s.mhex
	if mh == null or s.road.is_empty():
		return
	var hx: Array = []
	for arm in [a, d]:
		if not arm.is_empty():
			hx.append_array(rules.s3.footprint(arm))
	if hx.is_empty():
		for t in (tr.get("terr", {}) as Dictionary).keys().slice(0, 1):
			var h := hub_of(t)
			if h >= 0:
				hx.append(h)
				for nb in MiniHex.neighbours(mh.keys[h]):
					var j: int = mh.index.get(nb, -1)
					if j >= 0 and mh.tid[j] == t:
						hx.append(j)
	var lost := false
	for i in hx:
		for net in [s.road, s.rail]:
			if net.has(i):
				net[i] = int(net[i]) + 1
				if int(net[i]) >= WEAR_LIMIT:
					net.erase(i)
					lost = true
					s.stat("road_hexes_destroyed")
	if lost:
		roads_changed()
