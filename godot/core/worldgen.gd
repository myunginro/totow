## World generator (port of world8.py) with setup options:
##   size        map scale: "small" 0.75, "standard" 1.0, "large" 1.35, "huge" 1.75 (or any float)
##   land_frac   share of the home half that is land (0.4 .. 0.75)
##   far_frac    share of the far half that is land (0 = no far shores)
##   islands     extra islands in the open sea
##   minors      city-states per seat on the home continent
##   far_minors  native city-states on the far shores
##   great_powers 0..3 neutral great powers
##   gp_size     regions per great power
##   ocean_gap   columns of open sea between the home continent and the far shores
##   min_cap_dist minimum steps between capitals
##   coast_rough  long waves in the coastline (0 = the old round blobs)
##   bays         inlets cut into the coasts
##   peninsulas   arms of land reaching out from the home continent
## (mountainousness, river_density and lake_density are rules settings: the terrain is laid out by the rules)
## Output matches the exported JSON worlds (regions, seas, minors, seats).
class_name WorldGen
extends RefCounted

const SYL_A := ["Ka", "Mor", "Vel", "Ash", "Tan", "Qu", "Ber", "Lu", "Sai", "Or", "Zar", "Hal", "Ny", "Ost", "Ri", "Dun",
	"Em", "Pa", "Sel", "Tor", "Ul", "Vi", "Yen", "Ko", "Mal", "Ar", "Bel", "Cas", "Dor", "Fen", "Gal", "Hes", "Iz", "Jor"]
const SYL_B := ["ra", "len", "mir", "dan", "gu", "vo", "sha", "tel", "ka", "ros", "mbe", "lin", "zu", "ver", "qa", "nor",
	"bad", "ta", "wen", "ssa", "ho", "rim", "gar", "del"]
const SYL_C := ["", "", "a", "o", "heim", "abad", "pur", "ga", "ville", "stad", "ko", "ia", "mar", "tan"]
const GP_NAMES := ["Aurelian Republic", "Velikan Empire", "Jade Throne"]
const SIZES := {"small": 0.75, "standard": 1.0, "large": 1.35, "huge": 1.75}
const DEFAULTS := {"size": "standard", "land_frac": 0.58, "far_frac": 0.45, "islands": 3, "minors": 2.2, "far_minors": 2,
	"great_powers": -1, "gp_size": 7, "ocean_gap": 3, "min_cap_dist": 4, "fair": 0.5,
	"coast_rough": 1.0, "bays": 6, "peninsulas": 3}

var rng := RandomNumberGenerator.new()
var W: int
var H: int


static func generate(seats: int, seed: int, opts: Dictionary = {}) -> Dictionary:
	var g := WorldGen.new()
	g.rng.seed = seed
	var P := DEFAULTS.duplicate()
	P.merge(opts, true)
	var scale: float = SIZES.get(P["size"], 1.0) if P["size"] is String else float(P["size"])
	P["min_cap_dist"] = min(int(P["min_cap_dist"]), max(3, roundi(4 * sqrt(scale))))
	for attempt in 400:
		if attempt > 0 and attempt % (20 if scale < 0.9 else 60) == 0:      # relax the hardest constraints step by step
			P["fair"] = max(0.25, float(P["fair"]) - 0.08)
			P["min_cap_dist"] = max(2, int(P["min_cap_dist"]) - 1)
			P["land_frac"] = min(0.75, float(P["land_frac"]) + 0.03)
		var w := g._gen(seats, P)
		if not w.is_empty():
			w["seed"] = seed
			w["seats"] = seats
			w["options"] = P
			return w
	push_error("map generation failed")
	return {}


func nb(c: Vector2i) -> Array:
	var x := c.x
	var y := c.y
	var cand: Array
	if y % 2 == 0:
		cand = [Vector2i(x - 1, y), Vector2i(x + 1, y), Vector2i(x - 1, y - 1), Vector2i(x, y - 1), Vector2i(x - 1, y + 1), Vector2i(x, y + 1)]
	else:
		cand = [Vector2i(x - 1, y), Vector2i(x + 1, y), Vector2i(x, y - 1), Vector2i(x + 1, y - 1), Vector2i(x, y + 1), Vector2i(x + 1, y + 1)]
	return cand.filter(func(k): return k.x >= 0 and k.x < W and k.y >= 0 and k.y < H)


func bfs(start: Vector2i, allowed: Dictionary) -> Dictionary:
	var d := {start: 0}
	var q: Array = [start]
	var i := 0
	while i < q.size():
		var c: Vector2i = q[i]
		i += 1
		for n in nb(c):
			if allowed.has(n) and not d.has(n):
				d[n] = d[c] + 1
				q.append(n)
	return d


func shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


func pick(a: Array):
	return a[rng.randi_range(0, a.size() - 1)]


func _gen(n: int, P: Dictionary) -> Dictionary:
	var scale: float = SIZES.get(P["size"], 1.0) if P["size"] is String else float(P["size"])
	H = roundi((9 if n <= 5 else 11) * sqrt(scale))
	var cps := 31.0 * scale
	var Wh: int = max(13, ceili(cps * n / H))
	var gap: int = int(P["ocean_gap"])
	var far_on: bool = float(P["far_frac"]) > 0.01
	var Wf: int = roundi(7 * sqrt(scale)) if far_on else 0
	W = Wh + (gap + Wf if far_on else 2)
	var cells: Array = []
	for x in W:
		for y in H:
			cells.append(Vector2i(x, y))
	# home continent from overlapping blobs
	var blobs: Array = []
	for i in 4 + n / 2 + roundi(scale * 2) - 2:
		blobs.append([rng.randf_range(1.5, Wh - 2.5), rng.randf_range(1.5, H - 2.5), rng.randf_range(2.0, 4.0) * sqrt(scale)])
	var elev := {}
	var home_cells: Array = cells.filter(func(c): return c.x < Wh)
	var rough := float(P.get("coast_rough", 0.0))
	var waves: Array = []
	if rough > 0.0:
		for i in 3:
			waves.append([rng.randf_range(0.7, 1.6), rng.randf_range(0, TAU), rng.randf_range(0, TAU)])
	for c in home_cells:
		var e := 0.0
		for b in blobs:
			e += exp(-((c.x - b[0]) ** 2 + (c.y - b[1]) ** 2) / (2 * b[2] * b[2]))
		for wv in waves:
			e += rough * 0.3 * sin(wv[0] * (c.x * cos(wv[1]) + c.y * sin(wv[1])) + wv[2]) / 3.0
		var edge: int = min(c.x, c.y, Wh - 1 - c.x, H - 1 - c.y)
		e -= 0.5 * max(0.0, 1.5 - edge) + rng.randf_range(-0.15, 0.15)
		elev[c] = e
	var ev: Array = elev.values()
	ev.sort()
	var thr: float = ev[clampi(int(home_cells.size() * (1 - float(P["land_frac"]))), 0, ev.size() - 1)]
	var land := {}
	for c in home_cells:
		if elev[c] > thr:
			land[c] = true
	var far := {}
	if far_on:
		var far_cells: Array = cells.filter(func(c): return c.x >= Wh + gap)
		var fblobs: Array = []
		for i in 2 + n / 4:
			fblobs.append([rng.randf_range(Wh + gap + 1, W - 1.5), rng.randf_range(1.5, H - 2.5), rng.randf_range(1.5, 2.6) * sqrt(scale)])
		var fe := {}
		for c in far_cells:
			var e2 := rng.randf_range(-0.1, 0.1)
			for b in fblobs:
				e2 += exp(-((c.x - b[0]) ** 2 + (c.y - b[1]) ** 2) / (2 * b[2] * b[2]))
			fe[c] = e2
		var fv: Array = fe.values()
		fv.sort()
		var fthr: float = fv[clampi(int(far_cells.size() * (1 - float(P["far_frac"]))), 0, fv.size() - 1)]
		for c in far_cells:
			if fe[c] > fthr:
				land[c] = true
	# irregular coasts: bays cut in, peninsulas reach out
	var n_bays := 0
	for i in int(P.get("bays", 0)):
		var coast: Array = land.keys().filter(func(c): return c.x >= 1 and c.x < W - 1 and c.y >= 1 and c.y < H - 1 and nb(c).any(func(k): return not land.has(k)))
		if coast.is_empty():
			break
		coast.sort()
		var c0: Vector2i = pick(coast)
		land.erase(c0)
		n_bays += 1
		var inner: Array = nb(c0).filter(func(k): return land.has(k) and nb(k).filter(func(m): return land.has(m)).size() >= 5)
		if not inner.is_empty() and rng.randf() < 0.7:
			var k0: Vector2i = pick(inner)
			land.erase(k0)
			var deeper: Array = nb(k0).filter(func(m): return land.has(m) and nb(m).filter(func(z): return land.has(z)).size() >= 6)
			if not deeper.is_empty() and rng.randf() < 0.4:
				land.erase(pick(deeper))
	var n_pen := 0
	for i in int(P.get("peninsulas", 0)):
		var coast2: Array = land.keys().filter(func(c): return c.x < Wh and nb(c).any(func(k): return not land.has(k)))
		if coast2.is_empty():
			break
		coast2.sort()
		var c1: Vector2i = pick(coast2)
		var out: Array = nb(c1).filter(func(k): return not land.has(k) and k.x >= 0 and k.x < Wh - 1 and k.y >= 0 and k.y < H)
		if out.is_empty():
			continue
		var cur: Vector2i = pick(out)
		var dxy := cur - c1
		n_pen += 1
		for st in rng.randi_range(2, 4):
			if cur.x < 0 or cur.x >= Wh or cur.y < 0 or cur.y >= H or land.has(cur):
				break
			land[cur] = true
			var nxt: Array = nb(cur).filter(func(k): return not land.has(k) and absi((k - cur).x - dxy.x) + absi((k - cur).y - dxy.y) <= 1 and k.x >= 0 and k.x < Wh and k.y >= 0 and k.y < H)
			if nxt.is_empty():
				break
			cur = pick(nxt)
	for i in int(P["islands"]) + n / 2:
		var opts: Array = cells.filter(func(c): return not land.has(c) and nb(c).all(func(k): return not land.has(k) and nb(k).all(func(m): return not land.has(m))))
		if opts.is_empty():
			break
		var ic: Vector2i = pick(opts)
		land[ic] = true
		if rng.randf() < 0.6:
			var ext: Array = nb(ic).filter(func(k): return not land.has(k))
			if not ext.is_empty():
				land[pick(ext)] = true
	# components
	var comps: Array = []
	var seen := {}
	for c in land:
		if seen.has(c):
			continue
		var d := bfs(c, land)
		for k in d:
			seen[k] = true
		comps.append(d)
	var home_comps: Array = comps.filter(func(cp): return cp.keys().any(func(c): return c.x < Wh))
	home_comps.sort_custom(func(a, b): return a.size() > b.size())
	if home_comps.is_empty():
		return {}
	var main: Dictionary = home_comps[0]
	if main.size() < cps * n * float(P["land_frac"]) * 0.75:
		return {}
	for cp in comps:
		if cp != main and cp.keys().all(func(c): return c.x >= Wh + gap):
			for c in cp:
				far[c] = true
	var islands := {}
	for c in land:
		if not main.has(c) and not far.has(c):
			islands[c] = true
	var ocean := {}
	for c in cells:
		if not land.has(c):
			ocean[c] = true
	var coastal := {}
	for c in land:
		if nb(c).any(func(k): return ocean.has(k)):
			coastal[c] = true
	var cache := {}
	var D := func(a: Vector2i, b: Vector2i) -> int:
		if not cache.has(a):
			cache[a] = bfs(a, main)
		return cache[a].get(b, 99)
	var main_nb := func(c: Vector2i) -> Array:
		return nb(c).filter(func(k): return main.has(k))
	# great powers on the edges, far apart
	var n_gp: int = int(P["great_powers"]) if int(P["great_powers"]) >= 0 else (2 if n <= 5 else 3)
	n_gp = clampi(n_gp, 0, 3)
	var edge_cells: Array = main.keys().filter(func(c): return min(c.x, c.y, Wh - 1 - c.x, H - 1 - c.y) <= 1)
	if edge_cells.size() < n_gp:
		return {}
	var gps: Array = []
	if n_gp > 0:
		gps.append(pick(edge_cells))
		while gps.size() < n_gp:
			var best_c: Vector2i = edge_cells[0]
			var bv := -1.0
			for c in edge_cells:
				var v := 999.0
				for g in gps:
					v = min(v, D.call(c, g))
				v += rng.randf()
				if v > bv:
					bv = v
					best_c = c
			gps.append(best_c)
		for i in gps.size():
			for j in range(i + 1, gps.size()):
				if D.call(gps[i], gps[j]) < 5:
					return {}
	# capitals: spread out, near the coast, away from great powers
	var cand: Array = main.keys().filter(func(c): return min(c.x, c.y, Wh - 1 - c.x, H - 1 - c.y) >= 1 and gps.all(func(g): return D.call(c, g) >= 4))
	var coastal_ok := func(p: Vector2i) -> bool:
		var around: Array = [p] + main_nb.call(p)
		for m in main_nb.call(p):
			around += main_nb.call(m)
		return around.any(func(k): return coastal.has(k))
	var ccand: Array = cand.filter(func(c): return coastal_ok.call(c))
	if ccand.size() < n:
		return {}
	var best: Array = []
	var best_bal := -1.0
	for attempt in 30:
		var pk: Array = [pick(ccand)]
		while pk.size() < n:
			var bc: Vector2i = ccand[0]
			var bv2 := -1.0
			for c in ccand:
				var v2 := 999.0
				for p0 in pk:
					v2 = min(v2, D.call(c, p0))
				v2 += rng.randf()
				if v2 > bv2:
					bv2 = v2
					bc = c
			pk.append(bc)
		var md := 999
		for i in pk.size():
			for j in range(i + 1, pk.size()):
				md = min(md, D.call(pk[i], pk[j]))
		if md < int(P["min_cap_dist"]):
			continue
		var share := {}
		for c in main:
			if gps.any(func(g): return D.call(g, c) <= 2):
				continue
			var ds: Array = []
			for j in pk.size():
				ds.append([D.call(pk[j], c), j])
			ds.sort()
			if ds[0][0] <= 4 and (ds.size() == 1 or ds[0][0] < ds[1][0]):
				share[ds[0][1]] = share.get(ds[0][1], 0) + 1
		var mx := 1
		var mn := 999
		for j in n:
			mx = max(mx, share.get(j, 0))
			mn = min(mn, share.get(j, 0))
		var bal := float(mn) / mx
		if bal > best_bal:
			best_bal = bal
			best = pk
	if best.is_empty():
		return {}
	var caps: Array = best.duplicate()
	for i in range(caps.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = caps[i]
		caps[i] = caps[j]
		caps[j] = t
	var owner := {}
	for i in caps.size():
		owner[caps[i]] = ["P", i]
	for gi in gps.size():
		var d := bfs(gps[gi], main)
		var claimed := 0
		var order: Array = d.keys()
		order.sort_custom(func(a, b): return d[a] < d[b])
		for c in order:
			if claimed >= int(P["gp_size"]):
				break
			if owner.has(c) or caps.any(func(k): return D.call(c, k) < 3):
				continue
			owner[c] = ["G", gi]
			claimed += 1
	var homes := {}
	for i in caps.size():
		var d := bfs(caps[i], main)
		var ring: Array = d.keys().filter(func(x): return not owner.has(x) and d[x] <= 2 and d[x] > 0)
		ring.sort_custom(func(a, b): return d[a] < d[b])
		var cst: Array = ring.filter(func(x): return coastal.has(x))
		var h: Array = []
		if not cst.is_empty() and not coastal.has(caps[i]):
			h.append(cst[0])
		for x in ring:
			if not h.has(x):
				h.append(x)
		h = h.slice(0, 3)
		if h.size() < 3:
			return {}
		homes[i] = h
		for x in h:
			owner[x] = ["H", i]
	for i in caps.size():
		if not (homes[i] + [caps[i]]).any(func(x): return coastal.has(x)):
			return {}
	var free: Array = main.keys().filter(func(c): return not owner.has(c))
	shuffle(free)
	var n_minors := roundi(float(P["minors"]) * n)
	var seeds: Array = []
	for c in free:
		if seeds.size() >= n_minors:
			break
		if seeds.all(func(s0): return D.call(c, s0) >= 2) and owner.keys().all(func(o): return not (owner[o][0] in ["P", "G"]) or D.call(c, o) >= 2):
			seeds.append(c)
	if seeds.size() < n_minors - 2:
		return {}
	var fl: Array = far.keys()
	shuffle(fl)
	var fseeds: Array = []
	for c in fl:
		if fseeds.size() >= int(P["far_minors"]) + n / 4:
			break
		if fseeds.all(func(s0): return abs(c.x - s0.x) + abs(c.y - s0.y) >= 3):
			fseeds.append(c)
	var pers_cycle := ["mercantile", "pious", "industrial", "militarist"]
	var minors := {}
	var all_seeds: Array = seeds + fseeds
	for mi in all_seeds.size():
		var sc: Vector2i = all_seeds[mi]
		owner[sc] = ["M", mi]
		var size: int = pick([1, 2, 2, 3])
		var fr: Array = nb(sc).filter(func(k): return land.has(k) and not owner.has(k) and main.has(k) == main.has(sc))
		shuffle(fr)
		for k in fr.slice(0, size - 1):
			owner[k] = ["M", mi]
		minors[mi] = pick(pers_cycle) if far.has(sc) else pers_cycle[mi % 4]
	var reach: Array = []
	for c in caps:
		var d := bfs(c, main)
		reach.append(d.keys().filter(func(x): return d[x] <= 4 and (not owner.has(x) or owner[x][0] == "M")).size())
	if reach.min() < float(P["fair"]) * reach.max():
		return {}
	# sea zones: ocean cells grouped in fours
	var zone_of := {}
	var zones: Array = []
	var ocean_sorted: Array = ocean.keys()
	ocean_sorted.sort_custom(func(a, b): return [a.x / 3, a.y, a.x] < [b.x / 3, b.y, b.x])
	for c in ocean_sorted:
		if zone_of.has(c):
			continue
		var zi := zones.size()
		var group: Array = [c]
		zone_of[c] = zi
		var q: Array = [c]
		var qi := 0
		while qi < q.size() and group.size() < 4:
			var x: Vector2i = q[qi]
			qi += 1
			for k in nb(x):
				if ocean.has(k) and not zone_of.has(k) and group.size() < 4:
					zone_of[k] = zi
					group.append(k)
					q.append(k)
		zones.append(group)
	# names and regions
	var used := {}
	var cname := {}
	var N := func(c: Vector2i) -> String:
		if not cname.has(c):
			var nm := ""
			for t in 1000:
				nm = pick(SYL_A) + pick(SYL_B) + pick(SYL_C)
				if not used.has(nm):
					break
			used[nm] = true
			cname[c] = nm
		return cname[c]
	var minor_names := {}
	for mi in all_seeds.size():
		minor_names[mi] = "%s (%s)" % [N.call(all_seeds[mi]), minors[mi]]
	var regions: Array = []
	var by_cell := {}
	for c in land:
		var o = owner.get(c)
		var seas: Array = []
		for k in nb(c):
			if zone_of.has(k) and not seas.has("Sea%d" % zone_of[k]):
				seas.append("Sea%d" % zone_of[k])
		seas.sort()
		var r := {"cell": [c.x, c.y], "seas": seas, "ruins": false, "island": islands.has(c), "far": far.has(c), "npc": null, "seat": false, "adj": []}
		if o != null and o[0] == "P":
			r.merge({"name": "P%d Capital" % o[1], "feat": "City", "prov": "P%d" % o[1], "slots": 3, "kind": "capital"}, true)
		elif o != null and o[0] == "H":
			var hl: Array = homes[o[1]]
			var coast: Array = hl.filter(func(x): return coastal.has(x))
			var port_cell = coast[0] if not coast.is_empty() else null
			var rest: Array = hl.filter(func(x): return x != port_cell)
			var feat: String = "Port" if c == port_cell else ("Farmland" if c == rest[0] else ("Coal" if c == rest[1] else "Cathedral"))
			r.merge({"name": "P%d %s" % [o[1], feat], "feat": feat, "prov": "P%d" % o[1], "slots": 2, "kind": "lordship", "npc": "P%d-%s" % [o[1], feat]}, true)
		elif o != null and o[0] == "G":
			var is_cap: bool = c == gps[o[1]]
			var gfeats: Array = ["Farmland", "Coal", "Oil", "Cathedral"] + (["Port"] if coastal.has(c) else [])
			r.merge({"name": N.call(c), "feat": "City" if is_cap else pick(gfeats), "prov": GP_NAMES[o[1]], "slots": 3 if is_cap else 2, "kind": "gp", "npc": GP_NAMES[o[1]]}, true)
		elif o != null and o[0] == "M":
			var mi: int = o[1]
			var pers: String = minors[mi]
			var is_seat: bool = c == all_seeds[mi]
			var feat2: String
			if is_seat:
				feat2 = {"mercantile": "Port" if coastal.has(c) else "City", "pious": "Cathedral", "industrial": pick(["Coal", "Oil"]), "militarist": "City"}[pers]
			else:
				feat2 = pick(["Farmland", "Coal", "Oil"] + (["Port"] if coastal.has(c) else []))
			r.merge({"name": N.call(c), "feat": feat2, "prov": minor_names[mi], "slots": 3 if is_seat else 2, "kind": "militarist" if pers == "militarist" else "kingdom", "npc": minor_names[mi], "seat": is_seat}, true)
		else:
			var feat3: String
			if far.has(c):
				feat3 = pick(["Spice", "Spice", "Farmland", "Port" if coastal.has(c) else "Oil", "Coal"])
			elif islands.has(c):
				feat3 = pick(["Oil", "Coal", "Port"] if coastal.has(c) else ["Oil", "Coal"])
			else:
				var pool: Array = []
				for t in 5: pool.append("Farmland")
				for t in 4: pool.append("Coal")
				for t in 4: pool.append("Oil")
				pool += ["Cathedral", "Cathedral"]
				if coastal.has(c):
					for t in 5: pool.append("Port")
				feat3 = pick(pool)
			r.merge({"name": N.call(c), "feat": feat3, "prov": "Wilds", "slots": 2, "kind": "wild", "ruins": rng.randf() < (0.45 if (islands.has(c) or far.has(c)) else 0.25)}, true)
		regions.append(r)
		by_cell[c] = r["name"]
	for r in regions:
		var c2 := Vector2i(r["cell"][0], r["cell"][1])
		for m in nb(c2):
			if by_cell.has(m):
				r["adj"].append(by_cell[m])
		r["adj"].sort()
	var seas_out: Array = []
	for zi in zones.size():
		var group: Array = zones[zi]
		var adjz := {}
		var regs := {}
		var minx := 999
		var gcells: Array = []
		for c in group:
			minx = min(minx, c.x)
			gcells.append([c.x, c.y])
			for k in nb(c):
				if zone_of.has(k) and zone_of[k] != zi:
					adjz["Sea%d" % zone_of[k]] = true
				if by_cell.has(k):
					regs[by_cell[k]] = true
		var ak: Array = adjz.keys()
		ak.sort()
		var rk: Array = regs.keys()
		rk.sort()
		seas_out.append({"name": "Sea%d" % zi, "adj": ak, "regions": rk, "far": minx >= Wh, "cells": gcells})
	var minor_info := {}
	for mi in all_seeds.size():
		minor_info[minor_names[mi]] = {"pers": minors[mi], "seat": by_cell[all_seeds[mi]], "far": far.has(all_seeds[mi])}
	regions.sort_custom(func(a, b): return a["name"] < b["name"])
	var seat_names: Array = []
	for i in n:
		seat_names.append("P%d" % i)
	return {"W": W, "H": H, "regions": regions, "seas": seas_out, "minors": minor_info, "seat_names": seat_names, "bays": n_bays, "peninsulas": n_pen}
