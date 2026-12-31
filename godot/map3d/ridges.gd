## Elevation mode: mountain ranges as one faceted mesh. Every mountain mini-hex has a summit over its centre; crest
## lines run through the shared side to the neighbours it is linked with (a spanning tree over the massif, so ridges
## branch instead of making a honeycomb), and the flanks fall to the ground at its rim. Hexes with a road, rail,
## structure or army stay flat: they are the passes. Unexplored hexes get nothing.
extends RefCounted

const Tiles := preload("res://map3d/tiles/terrain_tiles.gd")

const SUMMIT := 0.17         # summit height above the hex top
const SUMMIT_STEP := 0.035   # more per hex of depth into the massif
const SUMMIT_VARY := 0.12    # spread between neighbouring summits
const CREST := 0.86          # saddle height on a crest, as a share of the lower summit
const GULLY := 0.08          # the same between mountain hexes that no crest joins
const SNOW := 0.25           # rock above this height over the ground is snow
const ALIGN := 0.12          # how strongly crests follow one heading, so a massif makes ranges, not a clump
const FOOT := 0.9            # how far out (share of the radius) a range ends against other ground
const ROCK_LOW := Color("#7b7267")
const ROCK_HIGH := Color("#9b9993")
const SNOW_COL := Color("#f8f6ee")


static func build(mh, state, fog: PackedByteArray, clear: Dictionary, owners: Dictionary) -> ArrayMesh:
	var peak: PackedFloat32Array = mh.surface["peak"]
	peak.fill(0.0)
	var noise := FastNoiseLite.new()
	noise.seed = int(state.world_seed) + 7
	noise.frequency = 2.3
	var mount := {}
	for i in mh.keys.size():
		if mh.water[i] == 0 and state.TT.get(mh.tid[i], "") == "mountains" and (i >= fog.size() or fog[i] > 0):
			mount[i] = true
	for i in mount:
		var nbs := _neigh(mh, i)
		var depth := 0
		var crowded := false
		for j in nbs:
			if mount.has(j):
				depth += 1
			if j >= 0 and clear.has(j):
				crowded = true
		var p: Vector2 = mh.centre[i]
		var v: float = SUMMIT + SUMMIT_STEP * maxf(0.0, depth - 3.0) + noise.get_noise_2d(p.x, p.y) * SUMMIT_VARY
		if depth == 0:
			v *= 0.7
		if crowded:
			v *= 0.55        # keep what stands beside it in view
		peak[i] = 0.0 if clear.has(i) else maxf(v, 0.06)
	mh.surface["peak"] = peak
	var linked := _crests(mh, mount, peak, noise)
	var g := Tiles.Geo.new()
	for i in mount:
		if not clear.has(i):
			_hex(g, mh, state, i, mount, peak, linked, owners)
	return g.mesh() if not g.v.is_empty() else null


static func _neigh(mh, i: int) -> Array:
	return MiniHex.neighbours(mh.keys[i]).map(func(c): return mh.index.get(c, -1))


## Maximum spanning tree: join the highest pairs first, never closing a loop.
static func _crests(mh, mount: Dictionary, peak: PackedFloat32Array, noise: FastNoiseLite) -> Dictionary:
	var pairs: Array = []
	for i in mount:
		for j in _neigh(mh, i):
			if j > i and mount.has(j):
				var w := minf(peak[i], peak[j]) + float(absi(hash(Vector2i(i, j))) % 100) * 0.0004
				var mid: Vector2 = (mh.centre[i] + mh.centre[j]) * 0.5
				var heading := noise.get_noise_2d(mid.x * 0.06 + 11.0, mid.y * 0.06) * TAU
				w += ALIGN * absf((mh.centre[j] - mh.centre[i]).normalized().dot(Vector2.from_angle(heading)))
				pairs.append([w, i, j])
	pairs.sort_custom(func(a, b): return a[0] > b[0])
	var up := {}
	var find := func(x: int) -> int:
		while up.get(x, x) != x:
			up[x] = up.get(up[x], up[x])
			x = up[x]
		return x
	var out := {}
	for pr in pairs:
		var a: int = find.call(pr[1])
		var b: int = find.call(pr[2])
		if a != b and minf(peak[pr[1]], peak[pr[2]]) > 0.0:
			up[a] = b
			out[Vector2i(pr[1], pr[2])] = true
	return out


## The hex side (MiniHex.neighbours order) lying between corner k and corner k + 1.
static func _side(k: int) -> int:
	return (6 - k) % 6


static func _jit(k: Variant, salt: int) -> float:
	return float(absi(hash([k, salt])) % 1000) / 1000.0 - 0.5


static func _hex(g, mh, state, i: int, mount: Dictionary, peak: PackedFloat32Array, linked: Dictionary, owners: Dictionary) -> void:
	var c: Vector2 = mh.centre[i]
	var nb := _neigh(mh, i)
	var own: Color = owners.get(i, Color.BLACK)
	var base: float = mh.height(i)
	var ap: Vector2 = c + Vector2(_jit(i, 1), _jit(i, 2)) * mh.r * 0.35
	var apex := Vector3(ap.x, mh.ground(i, ap) + peak[i], ap.y)
	# the ring: corner 0, side 0, corner 1, ... each shared exactly with the hexes that touch it
	var ring: Array = []
	for k in 6:
		var at: Vector2 = c + Vector2.from_angle(-PI / 6.0 + k * PI / 3.0) * mh.r
		var rise := 9.0
		var y: float = mh.ground(i, at)
		for d in [(6 - k) % 6, (7 - k) % 6]:
			var j: int = nb[d]
			if mount.has(j):
				rise = minf(rise, peak[j])
				y = maxf(y, mh.ground(j, at))
			else:
				rise = 0.0
		rise = minf(rise, peak[i]) * 0.3
		if rise <= 0.001:
			at = c + (at - c) * FOOT
			y = mh.ground(i, at) - 0.004
		ring.append(Vector3(at.x, y + rise, at.y))
		# the side after corner k: the one between corner k and k + 1
		var d2: int = _side(k)
		var j2: int = nb[d2]
		var turn := -d2 * PI / 3.0
		var mid: Vector2 = c + Vector2.from_angle(turn) * mh.r * 0.866
		if mount.has(j2) and minf(peak[i], peak[j2]) > 0.0:
			var key := Vector2i(mini(i, j2), maxi(i, j2))
			var on: bool = linked.has(key)
			mid += Vector2.from_angle(turn + PI / 2.0) * _jit(key, 3) * mh.r * 0.35
			var s: float = minf(peak[i], peak[j2]) * (CREST if on else GULLY) * (1.0 + _jit(key, 4) * 0.3)
			ring.append(Vector3(mid.x, maxf(mh.ground(i, mid), mh.ground(j2, mid)) + s, mid.y))
		else:
			mid = c + (mid - c) * (FOOT + _jit(i, 10 + d2) * 0.25)
			ring.append(Vector3(mid.x, mh.ground(i, mid) - 0.004, mid.y))
	# a broken middle ring gives the flanks their facets
	var inner: Array = []
	for k in 12:
		var q: Vector3 = ring[k]
		var f := 0.52 + _jit(i, 20 + k) * 0.3
		var m := q.lerp(apex, f)
		var crest_side := false
		if k & 1:
			var d3: int = _side((k - 1) / 2)
			var j3: int = nb[d3]
			crest_side = j3 >= 0 and linked.has(Vector2i(mini(i, j3), maxi(i, j3)))
		if not crest_side:
			m.y -= peak[i] * (0.10 + _jit(i, 40 + k) * 0.2)     # gullies bite, ridges hold
		m.y = maxf(m.y, mh.ground(i, Vector2(m.x, m.z)) + 0.003)
		inner.append(m)
	for k in 12:
		var a: Vector3 = ring[k]
		var b: Vector3 = ring[(k + 1) % 12]
		var p: Vector3 = inner[k]
		var q: Vector3 = inner[(k + 1) % 12]
		_facet(g, a, b, q, base, own)
		_facet(g, a, q, p, base, own)
		_facet(g, p, q, apex, base, own)
	# ink down the crests, as the printed peaks have it
	for k in range(1, 12, 2):
		var d4: int = _side((k - 1) / 2)
		var j4: int = nb[d4]
		if j4 >= 0 and linked.has(Vector2i(mini(i, j4), maxi(i, j4))):
			_stroke(g, apex, inner[k], 0.012, Tiles.INK)
			_stroke(g, inner[k], ring[k], 0.010, Tiles.INK)
	# the outlines the range would bury are inked again on top of it
	for side in 6:
		var k0: int = side * 2 + 1              # ring index of this side's middle
		var j5: int = nb[_side((k0 - 1) / 2)]
		if j5 < 0 or mh.water[j5] == 1 or mh.tid[j5] == mh.tid[i] or not mount.has(j5):
			continue
		var holding: bool = state.T.has(mh.tid[i]) and state.T.has(mh.tid[j5]) and state.T[mh.tid[i]]["h"] != state.T[mh.tid[j5]]["h"]
		var col: Color = Tiles.INK if holding else Tiles.INK_SOFT
		_stroke(g, ring[k0 - 1], ring[k0], 0.011 if holding else 0.008, col)
		_stroke(g, ring[k0], ring[(k0 + 1) % 12], 0.011 if holding else 0.008, col)


static func _facet(g, a: Vector3, b: Vector3, d: Vector3, base: float, own: Color) -> void:
	var h := (a.y + b.y + d.y) / 3.0 - base
	var n := (b - a).cross(d - a).normalized()
	if n.y < 0.0:
		n = -n
	var lit := clampf(0.5 + (n.x * -0.75 + n.z * -0.55) * 0.75, 0.0, 1.0)
	var col := ROCK_LOW.lerp(ROCK_HIGH, clampf(h / SNOW, 0.0, 1.0))
	if own != Color.BLACK:
		col = col.lerp(own, 0.2 * (1.0 - clampf(h / SNOW, 0.0, 0.7)))
	if h > SNOW - 0.04 + n.x * 0.03:
		col = SNOW_COL.darkened(0.22).lerp(SNOW_COL, lit)
	else:
		col = col.darkened(0.30).lerp(col.lightened(0.16), lit)
	g.tri(a, b, d, col)


static func _stroke(g, a: Vector3, b: Vector3, w: float, col: Color) -> void:
	var side := Vector3(-(b.z - a.z), 0.0, b.x - a.x).normalized() * w * 0.5
	var up := Vector3(0, 0.004, 0)
	g.quad(a - side + up, a + side + up, b + side * 0.6 + up, b - side * 0.6 + up, col)
