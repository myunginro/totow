## The mini-hex layer: the whole map as small hexes. Each mini-hex takes the territory (or sea) at its centre,
## a terrain and a height level (-1 water, 0 lowland .. 3 peaks). Territories are clumps of mini-hexes and regions
## are clumps of territories; only territory and region outlines are drawn. Fog of war is kept per mini-hex.
class_name MiniHex
extends RefCounted

const Relief := preload("res://map3d/relief.gd")

const SQ3 := 1.7320508
const NO_HEX := Vector2i(-9999, -9999)
const COVER_MAX := 5              # the widest an army can be, in hexes
const BORDER_SIGHT := 2           # an army this many hexes from one's border is always seen
const SHIP_SIGHT := 2             # how far inland a fleet sees from its sea
const LEVEL_H := 0.075            # world height per level
const DIRS_EVEN := [Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)]
const DIRS_ODD := [Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 1)]
const BASE_LEVEL := {"mountains": 3, "hills": 2, "forest": 1, "jungle": 1, "urban": 1, "plains": 0, "steppe": 0, "marsh": 0}

var r := 0.19                     # mini-hex radius
var om: OrganicMap
var keys: Array[Vector2i] = []    # index -> offset coords
var index := {}                   # Vector2i -> index
var centre := PackedVector2Array()
var slot := PackedInt32Array()    # palette slot (territory or sea)
var tid: Array[String] = []       # territory id ("" for water)
var level := PackedInt32Array()
var relief := PackedFloat32Array()  # decoration only: peaks inside mountain territories, bumps in hills
var tlevel := {}                    # territory id -> its one height level
var water := PackedByteArray()
var smooth := false               # prototype: per-hex elevation on a continuous surface (map3d/relief.gd)
var surface := {}
var flow = null                   # map3d/ink/flow_terrain.gd when it draws the ground: heights and picking follow it
var hexes_of := {}                # territory id -> [indices]
var rid := PackedInt32Array()     # organic-map id (region or sea index, -2 open ocean)
var geo := []                     # index -> Vector2i hex cell of its region or sea (rivers and region lookups)
var lo := Vector2i.ZERO           # offset-coordinate origin of the data texture
var size := Vector2i.ZERO
var sea_of := {}                  # sea name -> [indices]
var _mid := {}                    # territory id -> its middle hex (grid key)
var sites := {}                   # territory id -> its building sites (map3d/structures)
var quays := {}                   # a shore site moved to the drawn water's edge, by [hex, yaw]
var beside: Array[PackedInt32Array] = []  # hex -> the hexes round it; filled by around()
var links: Array[PackedInt32Array] = []   # hex -> where a merchant may step next; filled by core/v4/trade.gd


static func neighbours(c: Vector2i) -> Array:
	var out: Array = []
	for d in (DIRS_ODD if c.y & 1 else DIRS_EVEN):
		out.append(c + d)
	return out


func cell_of(p: Vector2) -> Vector2i:
	return OrganicMap.pixel_to_cell(p / r)


func index_at(p: Vector2) -> int:
	if flow != null:
		return flow.pick(p)
	return index.get(cell_of(p), -1)


func build(m: OrganicMap, state, radius: float) -> void:
	om = m
	r = radius
	lo = cell_of(om.origin) - Vector2i(1, 1)
	var hi := cell_of(om.origin + Vector2(om.nx, om.nz) * om.step) + Vector2i(1, 1)
	size = hi - lo + Vector2i(1, 1)
	var lakes := {}
	for body in state.lakes:
		for t in body:
			lakes[t] = true
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var c := Vector2i(x, y)
			var pc := OrganicMap.hex_center(c) * r
			var w := Vector2(om.noise_x.get_noise_2dv(pc), om.noise_y.get_noise_2dv(pc)) * om.warp * 2.0
			var id := om._assign(pc, w)
			var sl := om.slot_of(id, om._best_cell, om._best_q)
			var t: String = om.slot_tid[sl] if sl < om.slot_tid.size() else ""
			var wet = id < 0 or om.is_sea[id] or lakes.has(t) or (t != "" and not state.T.is_empty() and not state.T.has(t))
			var lv := -1
			if not wet:
				var ter: String = state.TT.get(t, "plains")
				lv = BASE_LEVEL.get(ter, 0)
				var n := om.noise_x.get_noise_2d(pc.x * 4.3 + 17.0, pc.y * 4.3) + 0.6 * om.noise_y.get_noise_2d(pc.x * 9.0, pc.y * 9.0 - 5.0)
				lv += int(round(n * 1.1))
				lv = clampi(lv, 2 if ter == "mountains" else 0, 3 if ter in ["mountains", "hills"] else 2)
			index[c] = keys.size()
			keys.append(c)
			centre.append(pc)
			slot.append(sl)
			tid.append("" if wet else t)
			level.append(lv)
			water.append(1 if wet else 0)
			rid.append(id)
			geo.append(om._best_cell)
			if id >= 0 and om.is_sea[id]:
				if not sea_of.has(om.names[id]):
					sea_of[om.names[id]] = []
				sea_of[om.names[id]].append(keys.size() - 1)
			if not wet and t != "":
				if not hexes_of.has(t):
					hexes_of[t] = []
				hexes_of[t].append(keys.size() - 1)
	_grow_fragments(state)
	_flatten(state)


## Every territory sits at one height. Its level comes from its terrain; coastal territories stay low; and
## neighbours differ by at most one step (lowlands beside mountains rise into foothills). On top of that flat
## footing the mesh gets decorative relief: mountain territories rise into peaks away from their borders, hills
## get gentle bumps, so chains of mountain territories read as ranges without changing any territory's height.
func _flatten(state) -> void:
	var adj := {}
	var coastal := {}
	for i in keys.size():
		var t: String = tid[i]
		if t == "":
			continue
		if not tlevel.has(t):
			tlevel[t] = BASE_LEVEL.get(state.TT.get(t, "plains"), 0)
			adj[t] = {}
		for n2 in neighbours(keys[i]):
			var j: int = index.get(n2, -1)
			if j < 0:
				continue
			if water[j] == 1:
				coastal[t] = true
			elif tid[j] != "" and tid[j] != t:
				adj[t][tid[j]] = true
	for t in coastal:
		tlevel[t] = mini(tlevel[t], 1)
	for _pass in 8:
		var changed := false
		for t in tlevel:
			for u in adj.get(t, {}):
				if not tlevel.has(u):
					continue
				if tlevel[u] - tlevel[t] > 1:
					if coastal.has(t):
						tlevel[u] = tlevel[t] + 1      # a coast can't rise: the inland neighbour comes down
					else:
						tlevel[t] = tlevel[u] - 1      # foothills
					changed = true
		if not changed:
			break
	relief.resize(keys.size())
	for i in keys.size():
		relief[i] = 0.0
		var t: String = tid[i]
		if t == "":
			continue
		level[i] = tlevel[t]
		var ter: String = state.TT.get(t, "plains")
		if not ter in ["mountains", "hills"]:
			continue
		# distance (in hexes, up to 3) from this hex to the territory's edge
		var d := 0
		var ring := [i]
		var seen := {i: true}
		var edge := false
		while d < 3 and not edge:
			var nxt := []
			for k in ring:
				for n2 in neighbours(keys[k]):
					var j: int = index.get(n2, -1)
					if j < 0 or tid[j] != t:
						edge = true
						break
					if not seen.has(j):
						seen[j] = true
						nxt.append(j)
				if edge:
					break
			if not edge:
				d += 1
				ring = nxt
		var pc: Vector2 = centre[i]
		var n := 0.5 + 0.5 * om.noise_x.get_noise_2d(pc.x * 7.0 + 3.0, pc.y * 7.0)
		if ter == "mountains":
			relief[i] = (0.05 + 0.07 * d) * (0.6 + 0.8 * n)
		else:
			relief[i] = 0.025 * d * n


## Terrain changed (a drained marsh, a Wilds that became something else): redo the territory levels.
func refresh_terrain(state) -> void:
	tlevel.clear()
	_flatten(state)


func height(i: int) -> float:
	if i < 0:
		return -0.06
	if flow != null:
		return flow.height(centre[i])
	if smooth and not surface.is_empty():
		return surface["hex"][i]
	return -0.06 if water[i] == 1 else 0.05 + LEVEL_H * level[i] + (relief[i] if i < relief.size() else 0.0)


## The territory's own height, without decorative relief.
func flat_height(i: int) -> float:
	if i < 0:
		return -0.06
	return -0.06 if water[i] == 1 else 0.05 + LEVEL_H * level[i]


## Elevation mode: the height of hex i's top at point p (flat in the middle, easing to the six rim heights).
## tile.gdshader does the same sum.
func ground(i: int, p: Vector2) -> float:
	var h: float = surface["hex"][i]
	var q := p - centre[i]
	var k := posmod(floori((q.angle() + PI / 6.0) / (PI / 3.0)), 6)
	var a := Vector2.from_angle(-PI / 6.0 + k * PI / 3.0) * r
	var b := Vector2.from_angle(PI / 6.0 + k * PI / 3.0) * r
	var det := a.cross(b)
	var u := q.cross(b) / det
	var v := a.cross(q) / det
	var t := u + v
	if t <= Relief.PLATEAU:
		return h
	var c: PackedFloat32Array = surface["corner"]
	var rim := lerpf(c[i * 6 + k], c[i * 6 + (k + 1) % 6], clampf(v / t, 0.0, 1.0))
	return lerpf(h, rim, clampf((t - Relief.PLATEAU) / (1.0 - Relief.PLATEAU), 0.0, 1.0))


## The highest ground within a ribbon's half width of p, so that lines crossing a riser are not buried in it.
func top_at(p: Vector2) -> float:
	var y := height_at(p)
	var i := index_at(p)
	if i >= 0 and p.distance_squared_to(centre[i]) < r * r * 0.5:
		return y                  # well inside a hex: no riser within reach
	for o in [Vector2(0.025, 0.0), Vector2(-0.025, 0.0), Vector2(0.0, 0.025), Vector2(0.0, -0.025)]:
		y = maxf(y, height_at(p + o))
	return y


func height_at(p: Vector2) -> float:
	if flow != null:
		return flow.height(p)
	var i := index_at(p)
	if smooth and not surface.is_empty() and i >= 0 and water[i] == 0:
		return ground(i, p)
	return height(i)


## Mini-hexes per territory: {count, min, max, mean}.
func territory_sizes() -> Dictionary:
	var cnt := {}
	for i in keys.size():
		if tid[i] != "":
			cnt[tid[i]] = cnt.get(tid[i], 0) + 1
	var v: Array = cnt.values()
	if v.is_empty():
		return {}
	v.sort()
	var tot := 0
	for x in v:
		tot += x
	return {"territories": v.size(), "min": v[0], "p10": v[int(v.size() * 0.1)], "median": v[v.size() / 2], "p90": v[int(v.size() * 0.9)], "max": v[-1], "mean": float(tot) / v.size()}


# ------------------------------------------------------------------ fog of war
## Fog for one player: 0 unexplored, 1 explored (remembered), 2 in sight. Updates state.explored[pid],
## which is kept by grid key: the rules' grid and the map's number their hexes differently.
func fog(state, pid: int) -> PackedByteArray:
	var vis := PackedByteArray()                    # 1 = in sight
	vis.resize(keys.size())
	var team := {pid: true}
	for tr in state.treaties:                       # an Open Border shows what its giver sees
		if tr["kind"] == "Open Border" and (tr["a"] == pid or tr["b"] == pid):
			var other: int = tr["b"] if tr["a"] == pid else tr["a"]
			if tr["data"].get("giver", []).any(func(x): return int(x) == other):
				team[other] = true
	var own := PackedInt32Array()
	for t in hexes_of:
		if t != "" and state.T.has(t) and team.has(_owner(state, t)):
			own.append_array(PackedInt32Array(hexes_of[t]))
	vis = _spread(own, 1, vis)
	var near := PackedByteArray()                   # an army this near one's border is always seen
	near.resize(keys.size())
	near = _spread(own, BORDER_SIGHT, near)
	for a in state.armies:
		if not team.has(a["owner"]) and not a["units"].is_empty():
			var at: Array = footprint(a)
			if at.any(func(k): return near[index[k]] == 1):
				for k in at:
					vis[index[k]] = 1
	for a in state.armies:
		if team.has(a["owner"]) and not a["units"].is_empty():
			vis = _look_from(footprint(a), sight_of(a), vis)
	for f in state.fleets:
		if team.has(f["owner"]) and not f["ships"].is_empty():
			vis = _spread(PackedInt32Array(sea_of.get(f["sea"], [])), SHIP_SIGHT, vis)
	var road := PackedInt32Array()                  # merchants see the way they travel
	for r in state.trade:
		if r["owner"] == pid:
			for c in r["path"]:
				var i: int = index.get(Vector2i(c[0], c[1]), -1)
				if i >= 0:
					road.append(i)
	vis = _reach(road, 1, vis)
	var posts := _lookouts(state)
	for t2 in posts:                     # observatories and the like
		if team.has(_owner(state, t2)):
			vis = _reach(PackedInt32Array(hexes_of.get(t2, [])), posts[t2], vis)
	var mem: Dictionary = state.explored.get(pid, {})
	var out := PackedByteArray()
	out.resize(keys.size())
	for k in mem:
		var i: int = index.get(k, -1)
		if i >= 0:
			out[i] = 1
	var i := vis.find(1)
	while i >= 0:
		out[i] = 2
		mem[keys[i]] = true
		i = vis.find(1, i + 1)
	state.explored[pid] = mem
	return out


func _owner(state, t: String) -> int:
	var h: String = state.T[t]["h"]
	var reg: Dictionary = state.regions.get(h, {})
	return int(reg.get("owner", -1)) if not reg.is_empty() and reg.get("owner") != null else -1


## Territories whose development or wonder sees far: {tid: hexes}.
func _lookouts(state) -> Dictionary:
	var out := {}
	for t in state.devs:
		if state.occ.has(t):
			continue
		for d in state.devs[t]:
			if d["ruin"] or d["cold"] or int(d["from"]) > state.turn:
				continue
			var e: Dictionary = Content.table("DEVELOPMENTS").get(d["id"], {}).get("effect", {})
			if e.has("sight"):
				out[t] = maxi(out.get(t, 0), int(e["sight"]))
	for t in state.wonders:
		if state.occ.has(t):
			continue
		var w: Dictionary = state.wonders[t]
		var e: Dictionary = Content.table("WONDERS4").get(w.get("name", ""), {}).get("held", {})
		if e.has("sight"):
			out[t] = maxi(out.get(t, 0), int(e["sight"]))
	return out


## _spread that does not stop at what is already seen.
func _reach(from: PackedInt32Array, n: int, vis: PackedByteArray) -> PackedByteArray:
	var near := around()
	var got := {}
	for i in from:
		got[i] = true
	for _s in n:
		var nxt := PackedInt32Array()
		for i in from:
			for j in near[i]:
				if not got.has(j):
					got[j] = true
					nxt.append(j)
		from = nxt
	for i in got:
		vis[i] = 1
	return vis


## How far an army sees, in hexes: 2, one more with horse or balloons, one more under a Pathfinder.
static func sight_of(a: Dictionary) -> int:
	var far := 2
	for u in a["units"]:
		var tags: Array = Content.table("UNITS4").get(str(u.get("t", "")), {}).get("tags", [])
		if "cavalry" in tags or "spotter" in tags:
			far = 3
	var g: Dictionary = a.get("general", {})
	return far + int(g.get("spec", "") == "Pathfinder" or g.get("vet", "") == "Pathfinder")


## What is seen from these hexes (grid keys); one hex farther from high ground.
func _look_from(from: Array, sight: int, vis: PackedByteArray) -> PackedByteArray:
	var low := PackedInt32Array()
	var high := PackedInt32Array()
	for k in from:
		var i: int = index.get(k, -1)
		if i >= 0:
			if level[i] >= 2:
				high.append(i)
			else:
				low.append(i)
	return _reach(high, sight + 1, _reach(low, sight, vis))


## An army has passed over these hexes (grid keys): remember what it saw on the way.
func scout(state, a: Dictionary, way: Array) -> void:
	if a["owner"] < 0:
		return
	var vis := PackedByteArray()
	vis.resize(keys.size())
	vis = _look_from(way, sight_of(a), vis)
	var mem: Dictionary = state.explored.get(a["owner"], {})
	var i := vis.find(1)
	while i >= 0:
		mem[keys[i]] = true
		i = vis.find(1, i + 1)
	state.explored[a["owner"]] = mem


# ------------------------------------------------------------------ where armies stand
## The most hexes an army may cover: one a unit, five at the widest.
static func cover_max(a: Dictionary) -> int:
	return clampi(a["units"].size(), 1, COVER_MAX)


## The width an army takes in its formation when nobody chooses its hexes.
static func cover_normal(a: Dictionary) -> int:
	var n: int = a["units"].size()
	match a.get("formation", "line"):
		"column":
			return 1
		"cordon":
			return cover_max(a)
		"massed":
			return 1 if n <= 3 else 2
	return clampi(ceili(n / 2.0), 1, 3)


## The hex an army is centred on (a grid key): where it marched to, else the middle of its territory.
func army_key(a: Dictionary) -> Vector2i:
	var t: String = a.get("ter", "")
	var h: Variant = a.get("hex")
	if h is Vector2i and index.has(h) and tid[index[h]] == t:
		return h
	if not _mid.has(t):
		var best := NO_HEX
		var c := Vector2.ZERO
		var hx: Array = hexes_of.get(t, [])
		for i in hx:
			c += _flat(keys[i])
		c /= maxf(1.0, hx.size())
		for i in hx:
			if best == NO_HEX or _flat(keys[i]).distance_squared_to(c) < _flat(best).distance_squared_to(c) - 1e-4:
				best = keys[i]
		_mid[t] = best
	return _mid[t]


## Find every territory's middle hex now, so that planners on other threads only read the cache.
func warm(state) -> void:
	around()
	for t in [""] + state.T.keys() + hexes_of.keys():
		army_key({"ter": t})


## A hex's place on the regular grid (the ink map bends `centre`), for a radius of 1.
static func _flat(k: Vector2i) -> Vector2:
	return Vector2(SQ3 * (k.x + 0.5 * (k.y & 1)), 1.5 * k.y)


## The hexes an army covers (grid keys, its own hex first, always contiguous): those chosen for it in a["cover"],
## else its formation's width, grown round its hex inside its territory.
func footprint(a: Dictionary) -> Array:
	var at := army_key(a)
	if at == NO_HEX:
		return []
	var cover: Variant = a.get("cover")
	if cover is Array and not cover.is_empty() and cover[0] == at:
		return joined(at, cover, cover_max(a))      # an army that has lost men draws in
	var here := {}
	for i in hexes_of.get(a["ter"], []):
		here[keys[i]] = true
	return grow(at, here, mini(cover_normal(a), cover_max(a)), a.get("formation", "") == "cordon")


## Those of `cover` that hang together with `at`, at most n, nearest first.
static func joined(at: Vector2i, cover: Array, n: int) -> Array:
	var out: Array = [at]
	var g := 0
	while g < out.size() and out.size() < n:
		for nb in neighbours(out[g]):
			if out.size() < n and cover.has(nb) and not out.has(nb):
				out.append(nb)
		g += 1
	return out


## n contiguous hexes out of `allowed`, grown from `at`: compact, or strung along the edge of `allowed`.
static func grow(at: Vector2i, allowed: Dictionary, n: int, along_edge := false) -> Array:
	var out: Array = [at]
	while out.size() < n:
		var best := NO_HEX
		var score := -INF
		for k in out:
			for nb in neighbours(k):
				if not allowed.has(nb) or out.has(nb):
					continue
				var sc := -_flat(nb).distance_squared_to(_flat(at)) * (0.05 if along_edge else 1.0)
				for m in neighbours(nb):
					if along_edge and not allowed.has(m):
						sc += 1.0
					elif not along_edge and out.has(m):
						sc += 0.5
				if sc > score + 1e-4:
					score = sc
					best = nb
		if best == NO_HEX:
			break
		out.append(best)
	return out


## Marks (1) the hexes within n of `front`; it stops at hexes `vis` already holds.
func _spread(front: PackedInt32Array, n: int, vis: PackedByteArray) -> PackedByteArray:
	var near := around()
	for i in front:
		vis[i] = 1
	for _s in n:
		var nxt := PackedInt32Array()
		for i in front:
			for j in near[i]:
				if vis[j] == 0:
					vis[j] = 1
					nxt.append(j)
		front = nxt
	return vis


## The hexes round each hex, worked out once: the grid never changes.
func around() -> Array[PackedInt32Array]:
	if beside.is_empty():
		var out: Array[PackedInt32Array] = []
		for k in keys:
			var l := PackedInt32Array()
			for n in neighbours(k):
				var j: int = index.get(n, -1)
				if j >= 0:
					l.append(j)
			out.append(l)
		beside = out
	return beside


const LEAST := 5                 # every territory of the rules has at least this many hexes, if its neighbours can spare them

## The organic borders leave some territories a sliver, or nothing. They are real places (they give goods, can be marched
## on and built up), so they grow: hex by hex from the larger territories round them, first those of their own region,
## and never so that a giver is cut in two or becomes small itself.
func _grow_fragments(state) -> void:
	var slot_of_tid := {}
	for sl in om.slot_tid.size():
		slot_of_tid[om.slot_tid[sl]] = sl
	for least in [LEAST, 3, 2]:       # where a whole region is cramped, all make do with less
		var small: Array = state.T.keys().filter(func(t): return hexes_of.get(t, []).size() < least)
		small.sort_custom(func(a, b):
			var na: int = hexes_of.get(a, []).size()
			var nb: int = hexes_of.get(b, []).size()
			return na > nb or (na == nb and String(a) < String(b)))
		for t in small:
			var own: Array = hexes_of.get(t, [])
			while own.size() < least:
				var i := _to_take(state, t, own, least)
				if i < 0:
					break
				var from: String = tid[i]
				hexes_of[from].erase(i)
				tid[i] = t
				slot[i] = slot_of_tid.get(t, slot[i])
				var kin: Array = own if not own.is_empty() else hexes_of.get(state.T[t]["geo"] + "#0", [])
				if not kin.is_empty():
					rid[i] = rid[kin[0]]
					geo[i] = geo[kin[0]]
				own.append(i)
				hexes_of[t] = own


## The hex t takes next: beside its own, else (it has none yet) at the edge of a neighbour in its region. -1 if none.
func _to_take(state, t: String, own: Array, least: int) -> int:
	var home: String = state.T[t]["geo"]
	var pool := {}
	if own.is_empty():
		for u in state.T[t]["adj"]:
			if state.T.has(u) and (least < LEAST or state.T[u]["geo"] == home):
				for i in hexes_of.get(u, []):
					pool[i] = true
	else:
		for i in own:
			for n in neighbours(keys[i]):
				var j: int = index.get(n, -1)
				if j >= 0 and water[j] == 0 and tid[j] != "" and tid[j] != t:
					pool[j] = true
	var mid := Vector2.ZERO
	for i in own:
		mid += centre[i] / own.size()
	var best := -1
	var key := []
	for i in pool:
		var u: String = tid[i]
		var same: bool = state.T.has(u) and state.T[u]["geo"] == home
		var spare: int = hexes_of[u].size() - least
		if spare <= (0 if same else 4):
			continue
		var by_own := 0
		var by_kin := 0          # sides on the territories t borders by the rules
		for n in neighbours(keys[i]):
			var j: int = index.get(n, -1)
			if j >= 0 and tid[j] == t:
				by_own += 1
			elif j >= 0 and tid[j] != u and state.T[t]["adj"].has(tid[j]):
				by_kin += 1
		var k := [0 if same else 1, -by_own, -by_kin, -mini(spare, 6), snappedf(centre[i].distance_squared_to(mid), 0.001) if not own.is_empty() else 0.0, i]
		if (best < 0 or k < key) and _whole_without(u, i):
			best = i
			key = k
	return best


func _whole_without(t: String, gone: int) -> bool:
	var left := {}
	for i in hexes_of[t]:
		if i != gone:
			left[i] = true
	if left.is_empty():
		return false
	# one already in pieces may lose a hex, but not fall into more
	return _pieces(left) <= _pieces_of(t)


func _pieces_of(t: String) -> int:
	var all := {}
	for i in hexes_of[t]:
		all[i] = true
	return _pieces(all)


func _pieces(set_: Dictionary) -> int:
	var seen := {}
	var n := 0
	for start in set_:
		if seen.has(start):
			continue
		n += 1
		seen[start] = true
		var stack := [start]
		while not stack.is_empty():
			for c in neighbours(keys[stack.pop_back()]):
				var j: int = index.get(c, -1)
				if set_.has(j) and not seen.has(j):
					seen[j] = true
					stack.append(j)
	return n


## Data texture for the shader: one texel per mini-hex (offset coords - lo): RG = palette slot, BA = region cell + 2.
func data_image() -> Image:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for i in keys.size():
		var c := keys[i] - lo
		var sl := slot[i]
		var g: Vector2i = geo[i]
		img.set_pixel(c.x, c.y, Color8(sl % 256, sl / 256, clampi(g.x + 2, 0, 255), clampi(g.y + 2, 0, 255)))
	return img
