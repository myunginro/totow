## Prototype: every mini-hex has its own elevation. Each hex keeps a flat top at its own height; its rim eases towards
## its neighbours, stopping short by FACET so that a small riser is left and the hexes read one by one. Geography
## decides the heights: high ground under the mountains, valleys along rivers, low coasts except where they are cliffs,
## level lakes. Purely how the map looks: the rules still use territory levels.
extends RefCounted

const FACET := 0.4          # 0 = one continuous surface, 1 = each hex a separate step
const MAX_LIP := 0.018      # and no rim stops further than this short of its neighbours, so slopes do not become walls
const PLATEAU := 0.55       # share of the hex radius that stays flat (tile.gdshader is told)
const CLIFF := 0.6          # neighbours further apart than this do not ease towards each other: a true cliff
const BASE := {"mountains": 0.34, "hills": 0.37, "forest": 0.19, "jungle": 0.19, "urban": 0.14, "plains": 0.10, "steppe": 0.21, "marsh": 0.015}
const RANGE_STEP := 0.065   # extra height per hex of depth into a mountain mass
const RIVER_Y := 0.02       # floor of a river valley
const JITTER := 0.016       # small difference between like neighbours
const SCALE := 1.3           # overall exaggeration of land heights
const SEA := -0.06


static func build(mh, state) -> Dictionary:
	var n: int = mh.keys.size()
	var noise := FastNoiseLite.new()
	noise.seed = int(state.world_seed)
	noise.frequency = 0.45
	var sea := _open_sea(mh)
	var to_sea := _steps_from(mh, sea.keys(), 6)
	var river := []
	for i in n:
		if mh.water[i] == 1:
			continue
		for nb in MiniHex.neighbours(mh.keys[i]):
			var j: int = mh.index.get(nb, -1)
			if j >= 0 and mh.water[j] == 0 and mh.tid[i] != mh.tid[j] and state.rivers.has(Terrain.ekey(mh.tid[i], mh.tid[j])):
				river.append(i)
				break
	var to_river := _steps_from(mh, river, 4)
	# how deep inside the mountain mass (across territory borders, so touching mountains make one ridge)
	var low_edge := []
	for i in n:
		if state.TT.get(mh.tid[i], "") != "mountains":
			low_edge.append(i)
	var into_range := _steps_from(mh, low_edge, 5)

	var h := PackedFloat32Array()
	h.resize(n)
	for i in n:
		h[i] = SEA
		if mh.water[i] == 1:
			continue
		var p: Vector2 = mh.centre[i]
		var ter: String = state.TT.get(mh.tid[i], "plains")
		var rough := noise.get_noise_2d(p.x * 3.1, p.y * 3.1)
		var v: float = BASE.get(ter, 0.11)
		if ter == "mountains":
			var ridge := 1.0 - absf(noise.get_noise_2d(p.x * 1.4 + 40.0, p.y * 1.4)) * 2.2
			v += RANGE_STEP * mini(3, into_range.get(i, 5)) * clampf(0.45 + ridge, 0.2, 1.25) + rough * 0.12
		elif ter == "hills":
			v += rough * 0.2
		else:
			v += rough * 0.035                 # flat country stays flat from region to region
		# valleys: the ground falls towards a river
		var dr: int = to_river.get(i, 5)
		if dr < 4:
			v = lerpf(RIVER_Y, v, [0.0, 0.3, 0.65, 0.9][dr])
		# lowlands along the coast, except where it stands as a cliff
		var ds: int = to_sea.get(i, 7)
		if ds <= 5:
			var cliff := noise.get_noise_2d(p.x * 0.9 - 70.0, p.y * 0.9) > 0.28
			if cliff:
				v = maxf(v, 0.27 + rough * 0.05)
			else:
				v = lerpf(0.0, v, smoothstep(0.5, 5.0, float(ds)))
		if dr > 0 and ds > 1:
			v += (float(absi(hash(mh.keys[i])) % 1000) / 1000.0 - 0.5) * 2.0 * JITTER
		h[i] = v * SCALE
	# ease the steps between neighbours; cliffs and the water's edge keep their footing
	for _pass in 2:
		var next := h.duplicate()
		for i in n:
			if mh.water[i] == 1:
				continue
			var sum := h[i] * 4.0
			var count := 4.0
			for nb in MiniHex.neighbours(mh.keys[i]):
				var j: int = mh.index.get(nb, -1)
				if j >= 0 and mh.water[j] == 0:
					sum += h[j]
					count += 1.0
			next[i] = sum / count
		h = next
	_level_lakes(mh, sea, h)
	var out := {"hex": h, "corner": _corners(mh, h), "peak": PackedFloat32Array()}
	out["peak"].resize(n)
	return out


## Six rim heights per hex (corner k at -30 + 60k degrees). Corner k lies between sides (6 - k) % 6 and (7 - k) % 6.
static func _corners(mh, h: PackedFloat32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(mh.keys.size() * 6)
	for i in mh.keys.size():
		var nb: Array = MiniHex.neighbours(mh.keys[i])
		for k in 6:
			var v := h[i]
			if mh.water[i] == 0:
				var sum := h[i]
				var count := 1.0
				for d in [(6 - k) % 6, (7 - k) % 6]:
					var j: int = mh.index.get(nb[d], -1)
					if j >= 0 and mh.water[j] == 0 and absf(h[j] - h[i]) < CLIFF:
						sum += h[j]
						count += 1.0
				var smooth := sum / count
				v = smooth + clampf((h[i] - smooth) * FACET, -MAX_LIP, MAX_LIP)
			out[i * 6 + k] = v
	return out


## The heights as the tile shader reads them: two texels per hex (centre, corners 0-2; corners 3-5). Unexplored land
## is written flat so the walls of known hexes reach down to it and nothing shows through.
static func data_image(mh, fog: PackedByteArray, flat_y: float) -> Image:
	var img := Image.create(mh.size.x * 2, mh.size.y, false, Image.FORMAT_RGBAF)
	img.fill(Color(SEA, SEA, SEA, SEA))
	var h: PackedFloat32Array = mh.surface["hex"]
	var c: PackedFloat32Array = mh.surface["corner"]
	for i in mh.keys.size():
		var at: Vector2i = mh.keys[i] - mh.lo
		var hidden: bool = mh.water[i] == 0 and i < fog.size() and fog[i] == 0
		var v: Array = [h[i], c[i * 6], c[i * 6 + 1], c[i * 6 + 2], c[i * 6 + 3], c[i * 6 + 4], c[i * 6 + 5]]
		if hidden:
			v = [flat_y, flat_y, flat_y, flat_y, flat_y, flat_y, flat_y]
		img.set_pixel(at.x * 2, at.y, Color(v[0], v[1], v[2], v[3]))
		img.set_pixel(at.x * 2 + 1, at.y, Color(v[4], v[5], v[6], 0.0))
	return img


## Water connected to the edge of the map.
static func _open_sea(mh) -> Dictionary:
	var out := {}
	var front: Array = []
	for i in mh.keys.size():
		if mh.water[i] == 1 and mh.tid[i] == "":
			for nb in MiniHex.neighbours(mh.keys[i]):
				if not mh.index.has(nb):
					out[i] = true
					front.append(i)
					break
	while not front.is_empty():
		var i: int = front.pop_back()
		for nb in MiniHex.neighbours(mh.keys[i]):
			var j: int = mh.index.get(nb, -1)
			if j >= 0 and mh.water[j] == 1 and not out.has(j):
				out[j] = true
				front.append(j)
	return out


## hex -> steps (up to `limit`) from the nearest of the starting hexes.
static func _steps_from(mh, starts: Array, limit: int) -> Dictionary:
	var out := {}
	for i in starts:
		out[i] = 0
	var front := starts
	for d in range(1, limit + 1):
		var next: Array = []
		for i in front:
			for nb in MiniHex.neighbours(mh.keys[i]):
				var j: int = mh.index.get(nb, -1)
				if j >= 0 and not out.has(j):
					out[j] = d
					next.append(j)
		front = next
	return out


## A lake's surface lies just under the lowest ground on its shore.
static func _level_lakes(mh, sea: Dictionary, h: PackedFloat32Array) -> void:
	var done := {}
	for start in mh.keys.size():
		if mh.water[start] == 0 or sea.has(start) or done.has(start):
			continue
		var body: Array = [start]
		done[start] = true
		var low := 10.0
		var k := 0
		while k < body.size():
			for nb in MiniHex.neighbours(mh.keys[body[k]]):
				var j: int = mh.index.get(nb, -1)
				if j < 0:
					continue
				if mh.water[j] == 0:
					low = minf(low, h[j])
				elif not done.has(j):
					done[j] = true
					body.append(j)
			k += 1
		for i in body:
			h[i] = maxf(SEA, low - 0.03) if low < 10.0 else SEA
