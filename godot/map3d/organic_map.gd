## Turns the hex grid into organic, puzzle-piece regions. Rules still use hexes: this only decides which
## hex every point of the ground belongs to, so region shapes are oblong, lumpy and of varied size,
## while neighbours stay the same as on the hex grid.
##
## How: each hex gets a jittered centre and a weight. A ground point is first pushed by smooth noise
## (domain warp), then given to whichever of the nearby hexes has the lowest
## |point - centre|^2 - weight (a power diagram). The output is a sample grid of ids plus distance fields
## (to the nearest border, to the coast) that the mesh and shader use.
class_name OrganicMap
extends RefCounted

const SQ3 := 1.7320508
const OCEAN := -2

var step := 0.2                  # sample spacing in hex radii
var margin := 1.6                # open ocean around the map, in hex radii
var warp := 0.42                 # domain-warp strength
var warp_freq := 0.33
var jitter := 0.34               # centre jitter
var weight := 0.38               # size variety
var minihex := 0.0               # > 0: mini-hex mode, small-hex radius (each small hex takes the territory at its centre)

var W := 0
var H := 0
var nx := 0
var nz := 0
var origin := Vector2.ZERO
var ids := PackedInt32Array()          # sample -> region index, sea index + R, or OCEAN
var warps := PackedVector2Array()      # sample -> domain-warp offset (the shader reads the same values)
var border := PackedFloat32Array()     # samples to the nearest different id
var coast := PackedFloat32Array()      # samples to the nearest water (land) or land (water)
var names: Array = []                  # id -> region (geo) or sea name
# territories: every region is cut into k slots (k = 1 when the territories rules are off); the palette has one
# colour per slot. A sample's slot is its region's slot for the hex side it faces from the region's centre.
var tbase := {}                        # geo -> first slot
var tsize := {}                        # geo -> slots
var slot_tid: Array = []               # slot -> territory id ("" for seas and the open ocean)
var slots := PackedInt32Array()        # sample -> slot
var _best_cell := Vector2i.ZERO
var _best_q := Vector2.ZERO
var _adj := {}
var is_sea: Array = []
var R := 0
var cell_id := {}                      # Vector2i -> id
var centre := {}                       # Vector2i -> jittered centre
var wgt := {}
var noise_x := FastNoiseLite.new()
var noise_y := FastNoiseLite.new()


static func hex_center(c: Vector2i) -> Vector2:
	return Vector2(SQ3 * (c.x + 0.5 * (c.y & 1)), 1.5 * c.y)


static func pixel_to_cell(p: Vector2) -> Vector2i:
	var q := (SQ3 / 3.0 * p.x - p.y / 3.0)
	var r := 2.0 / 3.0 * p.y
	var s := -q - r
	var rq := roundf(q)
	var rr := roundf(r)
	var rs := roundf(s)
	var dq := absf(rq - q)
	var dr := absf(rr - r)
	var ds := absf(rs - s)
	if dq > dr and dq > ds:
		rq = -rr - rs
	elif dr > ds:
		rr = -rq - rs
	var row := int(rr)
	return Vector2i(int(rq) + (row - (row & 1)) / 2, row)


static func neighbours(c: Vector2i) -> Array:
	var odd := c.y & 1
	var d: Array = [[1, 0], [odd, -1], [odd - 1, -1], [-1, 0], [odd - 1, 1], [odd, 1]]
	var out: Array = []
	for e in d:
		out.append(Vector2i(c.x + e[0], c.y + e[1]))
	return out


## Builds, then calms the shapes around any rules-neighbours that failed to touch, and rebuilds.
static func geos_of(state) -> Array:
	var g: Array = state.orig_size.keys() if not state.T.is_empty() else Array(state.region_names)
	g.sort()
	return g


## Region adjacency (by region, not holding): from territories when they exist.
static func geo_adj(state) -> Dictionary:
	var out := {}
	if state.T.is_empty():
		for n in state.region_names:
			out[n] = Array(state.regions[n]["adj"])
		return out
	for tid in state.T:
		var g: String = state.T[tid]["geo"]
		if not out.has(g):
			out[g] = []
		for u in state.T[tid]["adj"]:
			var h: String = state.T[u]["geo"]
			if h != g and not out[g].has(h):
				out[g].append(h)
	return out


func build(state, seed: int) -> void:
	_build(state, seed, {})
	for attempt in 3:
		var miss: Array = missing_pairs(state)
		if miss.is_empty():
			return
		var calm := {}
		for pr in miss:
			calm[state.regions[pr[0]]["cell"]] = true
			calm[state.regions[pr[1]]["cell"]] = true
		_build(state, seed, calm)


func _build(state, seed: int, calm: Dictionary) -> void:
	W = state.W
	H = state.H
	names.clear()
	is_sea.clear()
	cell_id.clear()
	tbase.clear()
	tsize.clear()
	slot_tid.clear()
	_adj = geo_adj(state)
	for n in geos_of(state):
		cell_id[state.regions[n]["cell"]] = names.size()
		names.append(n)
		is_sea.append(false)
		var k: int = int(state.orig_size.get(n, 1)) if not state.T.is_empty() else 1
		tbase[n] = slot_tid.size()
		tsize[n] = k
		for j in k:
			slot_tid.append("%s#%d" % [n, j] if not state.T.is_empty() else "")
	R = names.size()
	for sz in state.seas:
		for c in state.seas[sz]["cells"]:
			cell_id[Vector2i(c[0], c[1])] = names.size()
		names.append(sz)
		is_sea.append(true)
		tbase[sz] = slot_tid.size()
		tsize[sz] = 1
		slot_tid.append("")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7919 + 17
	centre.clear()
	wgt.clear()
	for y in range(-2, H + 2):
		for x in range(-2, W + 2):
			var c := Vector2i(x, y)
			var a := rng.randf() * TAU
			var land = cell_id.has(c) and not is_sea[cell_id[c]]
			var j := jitter * sqrt(rng.randf()) * (1.0 if land else 0.5)
			centre[c] = hex_center(c) + Vector2(cos(a), sin(a)) * j
			wgt[c] = (rng.randf() * 2.0 - 1.0) * weight * (1.0 if land else 0.3)
			if calm.has(c):
				centre[c] = hex_center(c)
				wgt[c] = weight * 0.5
	for nz_ in [noise_x, noise_y]:
		nz_.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		nz_.frequency = warp_freq
		nz_.fractal_octaves = 2
	noise_x.seed = seed
	noise_y.seed = seed + 101
	origin = Vector2(-SQ3 * 0.5 - margin, -1.0 - margin)
	var size := Vector2(SQ3 * (W + 0.5) + 2.0 * margin, 1.5 * (H - 1) + 2.0 + 2.0 * margin)
	nx = int(ceil(size.x / step)) + 1
	nz = int(ceil(size.y / step)) + 1
	ids.resize(nx * nz)
	warps.resize(nx * nz)
	slots.resize(nx * nz)
	for k in nz:
		for i in nx:
			var p := origin + Vector2(i, k) * step
			warps[k * nx + i] = Vector2(noise_x.get_noise_2dv(p), noise_y.get_noise_2dv(p)) * warp * 2.0
			var id := 0
			if minihex > 0.0:
				var pc := hex_center(pixel_to_cell(p / minihex)) * minihex
				id = _assign(pc, Vector2(noise_x.get_noise_2dv(pc), noise_y.get_noise_2dv(pc)) * warp * 2.0)
			else:
				id = _assign(p, warps[k * nx + i])
			ids[k * nx + i] = id
			slots[k * nx + i] = slot_of(id, _best_cell, _best_q)
	border = _distance(func(a: int, b: int): return a != b)
	coast = _distance(func(a: int, b: int): return _water(a) != _water(b))


func _water(id: int) -> bool:
	return id < 0 or is_sea[id]


func _assign(p: Vector2, w: Vector2) -> int:
	var q := p + w
	var c0 := pixel_to_cell(q)
	var best := c0
	var bd := INF
	for c in [c0] + neighbours(c0):
		if not centre.has(c):
			continue
		var d: float = q.distance_squared_to(centre[c]) - wgt[c]
		if d < bd:
			bd = d
			best = c
	_best_cell = best
	_best_q = q
	return cell_id.get(best, OCEAN)


## The palette slot of a point of region id, standing at warped point q in cell c.
func slot_of(id: int, c: Vector2i, q: Vector2) -> int:
	if id < 0:
		return slot_tid.size()                              # the open ocean
	var n: String = names[id]
	var k: int = tsize[n]
	if k <= 1:
		return tbase[n]
	var v: Vector2 = q - centre[c]
	var d := posmod(int(round(-rad_to_deg(v.angle()) / 60.0)), 6)
	return tbase[n] + Territories.SIDES[k][d]


func slot_at(p: Vector2) -> int:
	var i := clampi(int(round((p.x - origin.x) / step)), 0, nx - 1)
	var k := clampi(int(round((p.y - origin.y) / step)), 0, nz - 1)
	return slots[k * nx + i]


## Sample centroid of every slot (where armies, towns and labels stand).
func slot_centroids() -> Dictionary:
	var sum := {}
	var cnt := {}
	for k in nz:
		for i in nx:
			var j := k * nx + i
			var sl := slots[j]
			if ids[j] < 0:
				continue
			var w := minf(border[j], 6.0) + 0.2
			sum[sl] = sum.get(sl, Vector2.ZERO) + sample_pos(i, k) * w
			cnt[sl] = cnt.get(sl, 0.0) + w
	var out := {}
	for sl in sum:
		out[sl] = sum[sl] / maxf(cnt[sl], 0.001)
	return out


## Two-pass chamfer distance (in samples) to the nearest sample whose neighbour differs by `differs`.
func _distance(differs: Callable) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(nx * nz)
	for k in nz:
		for i in nx:
			var a := ids[k * nx + i]
			var edge := false
			if i + 1 < nx and differs.call(a, ids[k * nx + i + 1]): edge = true
			elif i > 0 and differs.call(a, ids[k * nx + i - 1]): edge = true
			elif k + 1 < nz and differs.call(a, ids[(k + 1) * nx + i]): edge = true
			elif k > 0 and differs.call(a, ids[(k - 1) * nx + i]): edge = true
			d[k * nx + i] = 0.5 if edge else 1e6
	for k in nz:
		for i in nx:
			var v := d[k * nx + i]
			if i > 0: v = minf(v, d[k * nx + i - 1] + 1.0)
			if k > 0:
				v = minf(v, d[(k - 1) * nx + i] + 1.0)
				if i > 0: v = minf(v, d[(k - 1) * nx + i - 1] + 1.414)
				if i + 1 < nx: v = minf(v, d[(k - 1) * nx + i + 1] + 1.414)
			d[k * nx + i] = v
	for k in range(nz - 1, -1, -1):
		for i in range(nx - 1, -1, -1):
			var v := d[k * nx + i]
			if i + 1 < nx: v = minf(v, d[k * nx + i + 1] + 1.0)
			if k + 1 < nz:
				v = minf(v, d[(k + 1) * nx + i] + 1.0)
				if i + 1 < nx: v = minf(v, d[(k + 1) * nx + i + 1] + 1.414)
				if i > 0: v = minf(v, d[(k + 1) * nx + i - 1] + 1.414)
			d[k * nx + i] = v
	return d


func id_at(p: Vector2) -> int:
	var i := clampi(int(round((p.x - origin.x) / step)), 0, nx - 1)
	var k := clampi(int(round((p.y - origin.y) / step)), 0, nz - 1)
	return ids[k * nx + i]


func sample_pos(i: int, k: int) -> Vector2:
	return origin + Vector2(i, k) * step


## The pairs of ids that touch on the ground, and each id's sample count and centroid.
func touching() -> Dictionary:
	var pairs := {}
	for k in nz - 1:
		for i in nx - 1:
			var a := ids[k * nx + i]
			for b in [ids[k * nx + i + 1], ids[(k + 1) * nx + i]]:
				if a != b and a >= 0 and b >= 0:
					pairs[Vector2i(mini(a, b), maxi(a, b))] = true
	return pairs


func centroids() -> Dictionary:
	var sum := {}
	var cnt := {}
	for k in nz:
		for i in nx:
			var a := ids[k * nx + i]
			if a < 0:
				continue
			# weight interior samples more, so the centroid sits well inside the shape
			var w := minf(border[k * nx + i], 6.0)
			sum[a] = sum.get(a, Vector2.ZERO) + sample_pos(i, k) * w
			cnt[a] = cnt.get(a, 0.0) + w
	var out := {}
	for a in sum:
		out[a] = sum[a] / maxf(cnt[a], 0.001)
	return out


## Region adjacency the rules use vs what touches on the ground: [missing, extra] land pairs.
func check(state) -> Array:
	var t := touching()
	var missing := 0
	var extra := 0
	var adj := geo_adj(state)
	for n in adj:
		var a: int = names.find(n)
		for m in adj[n]:
			var b: int = names.find(m)
			if b >= 0 and a < b and not t.has(Vector2i(a, b)):
				missing += 1
	for pr in t:
		if pr.x < R and pr.y < R and not adj.get(names[pr.y], []).has(names[pr.x]):
			extra += 1
	return [missing, extra]


func missing_pairs(state) -> Array:
	var t := touching()
	var out: Array = []
	var adj := geo_adj(state)
	for n in adj:
		var a: int = names.find(n)
		for m in adj[n]:
			var b: int = names.find(m)
			if b >= 0 and a < b and not t.has(Vector2i(a, b)):
				out.append([n, m])
	return out


## Textures for the shader: per-cell [centre.x, centre.y, weight, id] and per-sample warp.
func cell_image(ocean_id: int) -> Image:
	var img := Image.create(W + 4, H + 4, false, Image.FORMAT_RGBAF)
	for y in range(-2, H + 2):
		for x in range(-2, W + 2):
			var c := Vector2i(x, y)
			var ce: Vector2 = centre[c]
			img.set_pixel(x + 2, y + 2, Color(ce.x, ce.y, wgt[c], float(cell_id.get(c, ocean_id))))
	return img


## Per-cell [first slot, slots, river-side mask] for the shader (rivers along hex sides of a region).
func cell_image2(state) -> Image:
	var img := Image.create(W + 4, H + 4, false, Image.FORMAT_RGBAF)
	var cellof := {}
	for n in names.slice(0, R):
		cellof[state.regions[n]["cell"]] = n
	for y in range(-2, H + 2):
		for x in range(-2, W + 2):
			var c := Vector2i(x, y)
			var n: String = names[cell_id[c]] if cell_id.has(c) else ""
			var base := float(tbase.get(n, slot_tid.size()))
			var k := float(tsize.get(n, 1))
			var mask := 0
			if n != "" and cell_id[c] < R and not state.rivers.is_empty():
				var nb := neighbours(c)
				for d in 6:
					var m: String = cellof.get(nb[d], "")
					if m == "":
						continue
					var ta := "%s#%d" % [n, Territories.SIDES[int(state.orig_size[n])][d]]
					var tb := "%s#%d" % [m, Territories.SIDES[int(state.orig_size[m])][(d + 3) % 6]]
					if state.rivers.has(Terrain.ekey(ta, tb)):
						mask |= 1 << d
			img.set_pixel(x + 2, y + 2, Color(base, k, float(mask), 0.0))
	return img


func warp_image() -> Image:
	var img := Image.create(nx, nz, false, Image.FORMAT_RGF)
	for k in nz:
		for i in nx:
			var w := warps[k * nx + i]
			img.set_pixel(i, k, Color(w.x, w.y, 0))
	return img
