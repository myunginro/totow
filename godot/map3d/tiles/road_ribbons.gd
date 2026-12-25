## Roads and rails as smooth ribbons over the terrain, drawn from the hex links the rules keep.
## A network is chains of hexes between junctions; each chain is eased into a winding line. Where a link crosses a
## river the line is pinned square to the crossing and a small bridge is drawn.
extends RefCounted

const LIFT := 0.011
const ROAD_EDGE := Color("#5a4128")
const ROAD_FILL := Color("#d2b57e")
const RAIL := Color("#2b2418")
const STONE := Color("#b9ad96")
const BANK := Color("#4b6470")
const WATER := Color("#7fa9bd")

static var _noise: FastNoiseLite
static var _ys := {}       # point -> height, for one build: strips ask for the same points over and over


## The wandering of roads and rivers is a property of the ground, not of any one line: lines that meet stay joined.
static func _meander(p: Vector2, amp: float, calm: Array) -> Vector2:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.fractal_octaves = 2
		_noise.frequency = 1.9
	var k := 1.0
	for c in calm:                      # hold still where a bridge stands
		k = minf(k, smoothstep(0.05, 0.22, p.distance_to(c)))
	return p + Vector2(_noise.get_noise_2d(p.x, p.y), _noise.get_noise_2d(p.x + 37.0, p.y - 19.0)) * amp * k


## Rivers follow the hex sides they are ruled along, but wander about them.
static func rivers(mh, state, fog := PackedByteArray()) -> ArrayMesh:
	_ys.clear()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides: Array = []
	var bridges: Array = []
	for i in mh.keys.size():
		if mh.water[i] == 1:
			continue
		var nb: Array = MiniHex.neighbours(mh.keys[i])
		for d in 6:
			var j: int = mh.index.get(nb[d], -1)
			if j <= i or mh.water[j] == 1 or mh.tid[i] == mh.tid[j] or not state.rivers.has(Terrain.ekey(mh.tid[i], mh.tid[j])):
				continue
			if not fog.is_empty() and fog[i] == 0 and fog[j] == 0:
				continue
			sides.append([i, j])
			if state.mhex != null:
				var a: int = state.mhex.index.get(mh.keys[i], -1)
				var b: int = state.mhex.index.get(mh.keys[j], -1)
				if state.road_links.has(Vector2i(mini(a, b), maxi(a, b))):
					bridges.append((mh.centre[i] + mh.centre[j]) * 0.5)
	var lines: Array = []
	for side in sides:
		var i: int = side[0]
		var j: int = side[1]
		var ci: Vector2 = mh.centre[i]
		var cj: Vector2 = mh.centre[j]
		var mid := (ci + cj) * 0.5
		var along := Vector2(-(cj - ci).y, (cj - ci).x).normalized() * ci.distance_to(cj) / sqrt(3.0) * 0.5
		var line := PackedVector2Array()
		for n in 7:
			var p := (mid - along).lerp(mid + along, n / 6.0)
			line.append(_meander(p, 0.085, bridges))
		lines.append(line)
	# every bank first, then every water, so no side's bank is painted across its neighbour
	for line in lines:
		_strip(st, mh, line, 0.064, BANK, 0.006)
	for line in lines:
		_strip(st, mh, line, 0.048, WATER, 0.007)
	return st.commit() if not sides.is_empty() else null


## A strip lying on the ground, rounded off at both ends so that neighbouring sides join without notches.
static func _strip(st: SurfaceTool, mh, line: PackedVector2Array, width: float, col: Color, lift: float) -> void:
	var tri := func(a: Vector2, b: Vector2, c: Vector2):
		for v in [a, b, c]:
			st.set_color(col)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(v.x, _y(mh, v) + lift, v.y))
	for k in line.size() - 1:
		var d := (line[k + 1] - line[k]).normalized()
		var n := Vector2(-d.y, d.x) * width * 0.5
		tri.call(line[k] + n, line[k] - n, line[k + 1] - n)
		tri.call(line[k] + n, line[k + 1] - n, line[k + 1] + n)
	for p in line:
		for k in 8:
			tri.call(p, p + Vector2.from_angle(k * TAU / 8.0) * width * 0.5, p + Vector2.from_angle((k + 1) * TAU / 8.0) * width * 0.5)


## state.road / rail are keyed by the rules' mini-hex indices; fog by the indices of `mh`.
static func build(mh, state, fog := PackedByteArray()) -> ArrayMesh:
	if state.mhex == null:
		return null
	_ys.clear()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for rail in [false, true]:
		var net: Dictionary = state.rail if rail else state.road
		var links: Dictionary = state.rail_links if rail else state.road_links
		var adj := {}
		var crossing := {}
		var keys: Array = links.keys()
		keys.sort()
		for key in keys:
			if not net.has(key.x) or not net.has(key.y) or (not rail and state.rail_links.has(key)):
				continue
			var i: int = mh.index.get(state.mhex.keys[key.x], -1)
			var j: int = mh.index.get(state.mhex.keys[key.y], -1)
			if i < 0 or j < 0 or (not fog.is_empty() and (fog[i] == 0 or fog[j] == 0)):
				continue
			if not adj.has(i):
				adj[i] = []
			if not adj.has(j):
				adj[j] = []
			adj[i].append(j)
			adj[j].append(i)
			var a: String = mh.tid[i]
			var b: String = mh.tid[j]
			if a != b and state.rivers.has(Terrain.ekey(a, b)):
				crossing[Vector2i(mini(i, j), maxi(i, j))] = true
		# both banks of a crossing sit on the true centres (so the road meets the river squarely), for every branch
		var banks := {}
		var calm: Array = []
		for c in crossing:
			banks[c.x] = true
			banks[c.y] = true
			calm.append((mh.centre[c.x] + mh.centre[c.y]) * 0.5)
		for chain in _chains(adj):
			var line := _smooth(mh, chain, crossing, banks)
			for k in line.size():
				line[k] = _meander(line[k], 0.1, calm)
			if rail:
				_ribbon(st, mh, line, 0.016, RAIL, LIFT + 0.001)
				_ties(st, mh, line)
			else:
				_ribbon(st, mh, line, 0.040, ROAD_EDGE, LIFT)
				_ribbon(st, mh, line, 0.022, ROAD_FILL, LIFT + 0.0012)
			count += 1
		for c in crossing:
			_bridge(st, mh, c.x, c.y)
	return st.commit() if count > 0 else null


static func _chains(adj: Dictionary) -> Array:
	var done := {}
	var out: Array = []
	var starts: Array = adj.keys().filter(func(n): return adj[n].size() != 2)
	starts.append_array(adj.keys())          # whatever is left over is a closed loop
	for s in starts:
		for first in adj[s]:
			if done.has(Vector2i(mini(s, first), maxi(s, first))):
				continue
			var chain: Array = [s]
			var prev: int = s
			var cur: int = first
			while true:
				done[Vector2i(mini(prev, cur), maxi(prev, cur))] = true
				chain.append(cur)
				if adj[cur].size() != 2 or cur == s:
					break
				var nxt: int = adj[cur][0] if adj[cur][0] != prev else adj[cur][1]
				prev = cur
				cur = nxt
			out.append(chain)
	return out


## A wandering point near the hex centre, the same for every chain that passes through it.
static func _wander(mh, i: int) -> Vector2:
	var c: Vector2i = mh.keys[i]
	var h := hash(c)
	return mh.centre[i] + Vector2(float(h % 1000) / 1000.0 - 0.5, float((h / 1000) % 1000) / 1000.0 - 0.5) * mh.r * 0.8


static func _smooth(mh, chain: Array, crossing: Dictionary, banks: Dictionary) -> PackedVector2Array:
	var pts: Array[Vector2] = []
	var fixed: Array[bool] = []
	for k in chain.size():
		var i: int = chain[k]
		var wet_before := k > 0 and crossing.has(Vector2i(mini(chain[k - 1], i), maxi(chain[k - 1], i)))
		if wet_before:
			pts.append((mh.centre[chain[k - 1]] + mh.centre[i]) * 0.5)
			fixed.append(true)
		pts.append(mh.centre[i] if banks.has(i) else _wander(mh, i))
		fixed.append(banks.has(i) or k == 0 or k == chain.size() - 1)
	for _pass in 1:
		var next := pts.duplicate()
		for k in range(1, pts.size() - 1):
			if not fixed[k]:
				next[k] = pts[k - 1] * 0.25 + pts[k] * 0.5 + pts[k + 1] * 0.25
		pts = next
	var out := PackedVector2Array()
	for k in pts.size() - 1:
		var p0 := pts[maxi(k - 1, 0)]
		var p3 := pts[mini(k + 2, pts.size() - 1)]
		for n in 8:
			out.append(pts[k].cubic_interpolate(pts[k + 1], p0, p3, n / 6.0))
	out.append(pts[pts.size() - 1])
	return out


static func _y(mh, p: Vector2) -> float:
	var y = _ys.get(p)
	if y == null:
		y = maxf(mh.top_at(p), 0.0) + 0.004 if mh.smooth else maxf(mh.height_at(p), 0.0)
		_ys[p] = y
	return y


static func _ribbon(st: SurfaceTool, mh, line: PackedVector2Array, width: float, col: Color, lift: float) -> void:
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for k in line.size():
		var d := (line[mini(k + 1, line.size() - 1)] - line[maxi(k - 1, 0)]).normalized()
		var side := Vector2(-d.y, d.x) * width * 0.5
		var y := _y(mh, line[k]) + lift
		left.append(Vector3(line[k].x + side.x, y, line[k].y + side.y))
		right.append(Vector3(line[k].x - side.x, y, line[k].y - side.y))
	for k in line.size() - 1:
		for v in [left[k], right[k], right[k + 1], left[k], right[k + 1], left[k + 1]]:
			st.set_color(col)
			st.set_normal(Vector3.UP)
			st.add_vertex(v)


static func _ties(st: SurfaceTool, mh, line: PackedVector2Array) -> void:
	for k in range(1, line.size() - 1, 2):
		var d := (line[k + 1] - line[k - 1]).normalized()
		var side := Vector2(-d.y, d.x) * 0.026
		_ribbon(st, mh, PackedVector2Array([line[k] - side, line[k] + side]), 0.009, RAIL, LIFT + 0.0015)


static func _bridge(st: SurfaceTool, mh, i: int, j: int) -> void:
	var mid: Vector2 = (mh.centre[i] + mh.centre[j]) * 0.5
	var d: Vector2 = (mh.centre[j] - mh.centre[i]).normalized()
	var side := Vector2(-d.y, d.x)
	var y: float = _y(mh, mid) + LIFT
	var quad := func(a: Vector2, b: Vector2, w: float, col: Color, h: float):
		var n := Vector2(-(b - a).y, (b - a).x).normalized() * w * 0.5
		for v in [a + n, a - n, b - n, a + n, b - n, b + n]:
			st.set_color(col)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(v.x, h, v.y))
	quad.call(mid - d * 0.06, mid + d * 0.06, 0.066, STONE, y + 0.004)
	for s in [-1.0, 1.0]:
		var o: Vector2 = side * 0.033 * s
		quad.call(mid - d * 0.068 + o, mid + d * 0.068 + o, 0.012, ROAD_EDGE, y + 0.012)
