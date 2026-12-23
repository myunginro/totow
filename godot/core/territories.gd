## Territories (port of v10/territories.py): each region is 2-5 territories; nations hold *holdings* of a region.
##
## - A holding is what the rest of the rules call a region: its own card, tier, improvements, enhancements.
##   Several nations can hold the same region at once; the first holding keeps the region's name, others are
##   named "<region>~<pid>".
## - Tier 3 needs the whole region, tier 2 a majority. A partial holding yields 25% + 75% x its share of the goods,
##   keeps at most one enhancement; a whole region yields +25%.
## - Taking the last territory of a holding takes it (developments and all) or merges it into ours. A holding that
##   is gone stays in s.regions marked "gone" (with "alias" = the holding that absorbed it) so old references
##   still resolve; it leaves s.region_names.
## - Armies stand on territories ("ter").
class_name Territories
extends RefCounted

const SIDES := {2: [0, 0, 0, 1, 1, 1], 3: [0, 0, 1, 1, 2, 2], 4: [0, 0, 1, 2, 2, 3], 5: [0, 0, 1, 2, 3, 4]}

var s: GameState
var rules
var q: Dictionary
# per-action switches set by the rules around a take()
var take_n := 0
var take_whole := false
var attack_tid := ""
var claim_tid := ""


func _init(state: GameState, r) -> void:
	s = state
	rules = r
	q = r.q


func on() -> bool:
	return bool(q.get("territories", false))


# ================================================================== setup
func init_territories() -> void:
	s.T = {}
	s.gsize = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = s.world_seed * 31 + 7
	var sizes: Dictionary = q.get("terr_sizes", {})
	var cell := {}
	for n in s.region_names:
		cell[s.regions[n]["cell"]] = n
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		var k := 3
		if not sizes.is_empty() and r["kind"] != "capital":
			var x := rng.randf()
			var acc := 0.0
			var keys: Array = sizes.keys()
			keys.sort_custom(func(a, b): return int(a) < int(b))
			for sz in keys:
				acc += float(sizes[sz])
				if x < acc:
					k = int(sz)
					break
		s.gsize[n] = k
		r["geo"] = n
		r["terr"] = {}
		for j in k:
			var tid := "%s#%d" % [n, j]
			s.T[tid] = {"geo": n, "k": j, "h": n, "adj": {}}
			r["terr"][tid] = true
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		var k: int = s.gsize[n]
		var nb: Array = OrganicMap.neighbours(r["cell"])
		var linked := {}
		for d in 6:
			var m: String = cell.get(nb[d], "")
			if m == "" or m == n or not r["adj"].has(m):
				continue
			var a := "%s#%d" % [n, SIDES[k][d]]
			var b := "%s#%d" % [m, SIDES[s.gsize[m]][(d + 3) % 6]]
			s.T[a]["adj"][b] = true
			s.T[b]["adj"][a] = true
			linked[m] = true
		for m in r["adj"]:
			if not linked.has(m) and s.regions.has(m):          # straits: heart to heart
				s.T[n + "#0"]["adj"][m + "#0"] = true
				s.T[m + "#0"]["adj"][n + "#0"] = true
		for a in k:
			for b in k:
				if a != b and (k <= 3 or a == 0 or b == 0 or absi(a - b) == 1 or absi(a - b) == k - 1):
					s.T["%s#%d" % [n, a]]["adj"]["%s#%d" % [n, b]] = true
	s.orig_size = s.gsize.duplicate()
	recompute()


# ================================================================== queries
func land(pid: int) -> float:
	if not on():
		return float(s.owned_names(pid).size())
	var t := 0.0
	for r in s.owned(pid):
		t += float(r["terr"].size()) / float(s.gsize.get(r["geo"], 3))
	return t


func size_of(r: Dictionary) -> int:
	return int(s.gsize.get(r.get("geo", r["name"]), 3)) if on() else 1


func whole(r: Dictionary) -> bool:
	return not on() or r["terr"].size() >= size_of(r)


func level_cap(r: Dictionary) -> int:
	if not on():
		return 3
	if q.get("terrain", false) and not s.TT.is_empty() and rules.ter.heart_terrain(r) == "marsh":
		var o: int = r["owner"]
		if not (o >= 0 and s.players[o].policies.has("Drainage Act")):
			return 1
	var n: int = r["terr"].size()
	var k := size_of(r)
	return 3 if n >= k else (2 if 2 * n > k else 1)


func yield_share(r: Dictionary) -> float:
	if not on():
		return 1.0
	var n: int = r["terr"].size()
	var k := size_of(r)
	return 1.0 + float(q.get("whole_out", 0.0)) if n >= k else 0.25 + 0.75 * float(n) / float(k)


func holding_of(geo: String, owner: int) -> Dictionary:
	for n in s.region_names:
		var h: Dictionary = s.regions[n]
		if h["geo"] == geo and h["owner"] == owner:
			return h
	return {}


## The live holding a (possibly gone) name now answers as.
func resolve(name: String) -> String:
	var seen := 0
	while s.regions.has(name) and s.regions[name].get("gone", false) and seen < 20:
		name = s.regions[name]["alias"]
		seen += 1
	return name


# ================================================================== bookkeeping
func recompute() -> void:
	for n in s.region_names:
		s.regions[n]["_adj"] = {}
		s.regions[n]["_padj"] = {}
	var blocked: Dictionary = s.blocked
	for tid in s.T:
		var t: Dictionary = s.T[tid]
		var a: String = t["h"]
		for u in t["adj"]:
			var b: String = s.T[u]["h"]
			if a != b:
				s.regions[a]["_adj"][b] = true
				if not blocked.has(ekey(tid, u)):
					s.regions[a]["_padj"][b] = true
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		var adj: Array = r["_adj"].keys()
		adj.sort()
		r["adj"] = PackedStringArray(adj)
		var padj: Array = r["_padj"].keys()
		padj.sort()
		r["padj"] = PackedStringArray(padj)
		r.erase("_adj")
		r.erase("_padj")
	for a in s.armies:
		if s.T.has(a.get("ter", "")):
			a["reg"] = s.T[a["ter"]]["h"]
	for sz in s.seas:
		var lst: Array = []
		for n in s.region_names:
			if s.regions[n]["seas"].has(sz):
				lst.append(n)
		s.seas[sz]["regions"] = PackedStringArray(lst)
	s.epoch += 1


static func ekey(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


## Armies whose holding was changed by the rules get a territory in it (the nearest to where they stood).
func t_sync() -> void:
	for a in s.armies:
		var reg: String = a.get("reg", "")
		if reg == "" or not s.regions.has(reg):
			continue
		reg = resolve(reg)
		a["reg"] = reg
		var t: String = a.get("ter", "")
		if s.T.has(t) and s.T[t]["h"] == reg:
			continue
		var terr: Array = s.regions[reg]["terr"].keys()
		if terr.is_empty():
			continue
		terr.sort()
		var near: Array = terr.filter(func(x): return s.T.has(t) and s.T[t]["adj"].has(x))
		a["ter"] = (near if not near.is_empty() else terr)[0]


func new_holding(geo: String, owner: int, src: Dictionary) -> Dictionary:
	var key := geo
	if s.regions.has(key) and not s.regions[key].get("gone", false):
		key = "%s~%d" % [geo, owner]
	var i := 2
	while s.regions.has(key) and not s.regions[key].get("gone", false):
		key = "%s~%d.%d" % [geo, owner, i]
		i += 1
	var h := src.duplicate(true)
	h.merge({"name": key, "owner": owner, "level": 1, "imps": [], "enh": [], "unrest": false, "unrest_t": 0, "restless": false,
		"conq": -1, "prev": -1, "garrison": [], "rail": false, "circle": {}, "content": true, "dormant": {}, "lean": null,
		"terr": {}, "cut_off": false, "landmark": "", "druid_ward": false, "gone": false, "alias": ""}, true)
	s.regions[key] = h
	if not s.region_names.has(key):
		s.region_names.append(key)
		s.region_names.sort()
	return h


# ================================================================== taking land
func pick_territory(p: PlayerState, h: Dictionary, how: String) -> String:
	var terr: Array = h["terr"].keys()
	terr.sort()
	if how == "conquest" and h["terr"].has(attack_tid):
		return attack_tid
	if how == "settle" and h["terr"].has(claim_tid):
		return claim_tid
	var mine := {}
	for r in s.owned(p.pid):
		for t in r["terr"]:
			mine[t] = true
	var near: Array = terr.filter(func(t): return s.T[t]["adj"].keys().any(func(u): return mine.has(u)))
	var pool: Array = near if not near.is_empty() else terr
	if how == "settle" and not s.TT.is_empty():
		pool.sort_custom(func(a, b): return [Terrain.EXPAND_EXTRA.get(s.TT[a], 0), a] < [Terrain.EXPAND_EXTRA.get(s.TT[b], 0), b])
	return pool[0]


func take(p: PlayerState, rname: String, how: String) -> void:
	if not on():
		rules._take_region(p, rname, how)
		return
	t_sync()
	rname = resolve(rname)
	if not s.regions.has(rname) or s.regions[rname].get("gone", false):
		return
	var h: Dictionary = s.regions[rname]
	var all := how in ["annex", "defect", "return", "sold"] or take_whole
	if all and holding_of(h["geo"], p.pid).is_empty():
		rules._take_region(p, rname, how)               # the whole holding changes hands, name and all
		recompute()
		return
	if all:
		var ts: Array = h["terr"].keys()
		ts.sort()
		for tid in ts:
			if s.regions[s.T[tid]["h"]]["owner"] != p.pid:
				take_territory(p, tid, how)
		return
	var k := take_n if take_n > 0 else 1
	for i in k:
		h = s.regions[resolve(rname)]
		if h.get("gone", false) or h["owner"] == p.pid or h["terr"].is_empty():
			break
		take_territory(p, pick_territory(p, h, how), how)
	h = s.regions[resolve(rname)]
	var mop := int(q.get("conquest_mopup", 0))
	if how == "conquest" and mop > 0 and not h.get("gone", false) and h["owner"] != p.pid and h["terr"].size() > 0 and h["terr"].size() <= mop:
		var rest: Array = h["terr"].keys()
		rest.sort()
		for tid in rest:
			take_territory(p, tid, how)
		s.stat("mopups")


func take_territory(p: PlayerState, tid: String, how: String) -> void:
	var t: Dictionary = s.T[tid]
	var old: Dictionary = s.regions[t["h"]]
	var geo: String = t["geo"]
	if old["owner"] == p.pid:
		return
	var mine := holding_of(geo, p.pid)
	if old["terr"].size() == 1 and mine.is_empty():
		rules._take_region(p, old["name"], how)       # the whole holding, developments and all
		recompute()
		return
	var old_owner: int = old["owner"]
	if mine.is_empty():
		mine = new_holding(geo, p.pid, old)
		p.discard.append("R:" + mine["name"])
	old["terr"].erase(tid)
	mine["terr"][tid] = true
	t["h"] = mine["name"]
	if how == "conquest" and q.get("conquest_inherit", false):
		mine["level"] = maxi(mine["level"], mini(old["level"], level_cap(mine)))
	if t["k"] == 0:                                     # the region's heart carries its circle and landmark
		if not old["circle"].is_empty():
			mine["circle"] = old["circle"]
			mine["circle"]["favour"] = 0
			old["circle"] = {}
		if old["landmark"] != "":
			mine["landmark"] = old["landmark"]
			old["landmark"] = ""
	if how == "conquest":
		mine["conq"] = s.turn
		mine["restless"] = true
		mine["prev"] = old_owner
		if old_owner >= 0:
			mine["lean"] = old_owner
			rules.est_add(s.players[old_owner], "Nobility", -0.5)
	if old_owner >= 0 and how in ["conquest", "defect"]:
		s.players[old_owner].claims[mine["name"]] = [p.pid, s.turn + 12]
	if old["terr"].is_empty():                          # their holding is gone: ours absorbs it
		mine["level"] = maxi(mine["level"], old["level"])
		for i in old["imps"]:
			if not mine["imps"].has(i):
				mine["imps"].append(i)
		mine["rail"] = mine["rail"] or old["rail"]
		for e in old["enh"]:
			if mine["enh"].size() < 5 and not mine["enh"].has(e):
				mine["enh"].append(e)
		if old_owner >= 0:
			var po: PlayerState = s.players[old_owner]
			for pile in [po.deck, po.hand, po.discard]:
				pile.erase("R:" + old["name"])
		for qq in s.players:
			qq.routes.erase(old["name"])
		old["gone"] = true
		old["alias"] = mine["name"]
		old["owner"] = p.pid
		s.region_names.erase(old["name"])
	for hh in [mine, old]:
		if not hh.get("gone", false) and hh["owner"] >= 0 and not hh["terr"].is_empty():
			hh["level"] = mini(hh["level"], maxi(1, level_cap(hh)))
	s.stat("territories_taken")
	recompute()
