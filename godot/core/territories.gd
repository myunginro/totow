## Territories (port of v10/territories.py): each region is 2-5 territories; nations hold *holdings* of a region.
##
## - A holding is what the rest of the rules call a region: its own card, improvements and development offer.
##   Several nations can hold the same region at once; the first holding keeps the region's name, others are
##   named "<region>~<pid>".
## - A holding that is gone stays in s.regions marked "gone" (with "alias" = the holding that absorbed it) so old
##   references still resolve; it leaves s.region_names.
## - Developments are keyed by territory, so they stay with the land. Armies stand on territories ("ter").
class_name Territories
extends RefCounted

const SIDES := {2: [0, 0, 0, 1, 1, 1], 3: [0, 0, 1, 1, 2, 2], 4: [0, 0, 1, 2, 2, 3], 5: [0, 0, 1, 2, 3, 4]}

var s: GameState
var rules
var q: Dictionary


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
func size_of(r: Dictionary) -> int:
	return int(s.gsize.get(r.get("geo", r["name"]), 3))


## Does this holding cover its whole region?
func whole(r: Dictionary) -> bool:
	return r["terr"].size() >= size_of(r)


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
		a.erase("hex")
		a.erase("cover")


func new_holding(geo: String, owner: int, src: Dictionary) -> Dictionary:
	var key := geo
	if s.regions.has(key) and not s.regions[key].get("gone", false):
		key = "%s~%d" % [geo, owner]
	var i := 2
	while s.regions.has(key) and not s.regions[key].get("gone", false):
		key = "%s~%d.%d" % [geo, owner, i]
		i += 1
	var h := src.duplicate(true)
	h.merge({"name": key, "owner": owner, "level": 1, "imps": [], "enh": [], "city": "", "fort": "", "offer": [], "charter": "",
		"extra": "", "garrison": [], "rail": false, "circle": {}, "terr": {}, "landmark": "", "gone": false, "alias": ""}, true)
	s.regions[key] = h
	if not s.region_names.has(key):
		s.region_names.append(key)
		s.region_names.sort()
	return h


# ================================================================== taking land
## Hand one territory to p: "expand", "conquest" (of an old kingdom) or "ceded". Callers raise the events.
func take_territory(p: PlayerState, tid: String, _how: String) -> void:
	var t: Dictionary = s.T[tid]
	var old: Dictionary = s.regions[t["h"]]
	if old["owner"] == p.pid:
		return
	var mine := holding_of(t["geo"], p.pid)
	if old["terr"].size() == 1 and mine.is_empty():
		rules.take_region(p, old["name"])             # the whole holding, card and all
		recompute()
		_settled(tid, [s.regions[t["h"]]])
		return
	if mine.is_empty():
		mine = new_holding(t["geo"], p.pid, old)
		p.discard.append("R:" + mine["name"])
	_move(tid, old, mine)
	_settled(tid, [mine, old])


## A territory breaks away: to the old kingdom `npc`, or to the wild.
func release(tid: String, npc: String) -> void:
	var t: Dictionary = s.T[tid]
	var old: Dictionary = s.regions[t["h"]]
	var into := {}
	for n in s.region_names:
		var h: Dictionary = s.regions[n]
		if h["geo"] == t["geo"] and h["owner"] == -1 and h["npc"] == npc:
			into = h
	if into.is_empty():
		into = new_holding(t["geo"], -1, old)
		into["npc"] = npc
		into["kind"] = "wild" if npc == "" else "kingdom"
	_move(tid, old, into)
	_settled(tid, [into, old])


## Move a territory between holdings; an emptied holding passes on what stood on it and retires.
func _move(tid: String, old: Dictionary, into: Dictionary) -> void:
	old["terr"].erase(tid)
	into["terr"][tid] = true
	s.T[tid]["h"] = into["name"]
	for key in ["city", "fort"]:
		if old.get(key, "") == tid:
			var imp: String = key.capitalize()
			old[key] = ""
			old["imps"].erase(imp)
			if into.get(key, "") == "":
				into[key] = tid
				into["imps"].append(imp)
	if s.T[tid]["k"] == 0:                              # the region's heart carries its circle and landmark
		for key in ["circle", "landmark"]:
			if old[key]:
				into[key] = old[key]
				old[key] = {} if key == "circle" else ""
	if old["terr"].is_empty():
		_retire(old, into)
	s.stat("territories_taken")
	recompute()


func _retire(old: Dictionary, into: Dictionary) -> void:
	for slot in ["charter", "extra"]:
		if into.get(slot, "") == "":
			into[slot] = old.get(slot, "")
	into["rail"] = into["rail"] or old["rail"]
	var owner: int = old["owner"]
	if owner >= 0:
		var po: PlayerState = s.players[owner]
		var card := "R:" + String(old["name"])
		for pile in [po.deck, po.hand, po.discard]:
			while pile.has(card):
				pile.erase(card)
	old["gone"] = true
	old["alias"] = into["name"]
	old["owner"] = into["owner"]
	s.region_names.erase(old["name"])


## After land changes hands: the old owner's projects there are lost, marks are cleared, offers redrawn and the
## mini-hexes follow (sync_hexes gives newly settled land its first person).
func _settled(tid: String, holdings: Array) -> void:
	s.occ.erase(tid)
	s.restless.erase(tid)
	s.T[tid].erase("ceded_to")        # a peace's marks go with the owner who got them
	s.T[tid].erase("fresh")
	var owner: int = rules.owner_of(tid)
	s.projects = s.projects.filter(func(j): return j["tid"] != tid or j["pid"] == owner)
	if rules.dev != null:
		for h in holdings:
			if not h.get("gone", false):
				rules.dev.refill(h)
	rules.sync_hexes()
