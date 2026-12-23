## The mini-hex layer: the whole map as small hexes. Each mini-hex takes the territory (or sea) at its centre,
## a terrain and a height level (-1 water, 0 lowland .. 3 peaks). Territories are clumps of mini-hexes and regions
## are clumps of territories; only territory and region outlines are drawn. Fog of war is kept per mini-hex.
class_name MiniHex
extends RefCounted

const SQ3 := 1.7320508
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
var hexes_of := {}                # territory id -> [indices]
var rid := PackedInt32Array()     # organic-map id (region or sea index, -2 open ocean)
var geo := []                     # index -> Vector2i hex cell of its region or sea (rivers and region lookups)
var lo := Vector2i.ZERO           # offset-coordinate origin of the data texture
var size := Vector2i.ZERO


static func neighbours(c: Vector2i) -> Array:
	var out: Array = []
	for d in (DIRS_ODD if c.y & 1 else DIRS_EVEN):
		out.append(c + d)
	return out


func cell_of(p: Vector2) -> Vector2i:
	return OrganicMap.pixel_to_cell(p / r)


func index_at(p: Vector2) -> int:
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
			if not wet and t != "":
				if not hexes_of.has(t):
					hexes_of[t] = []
				hexes_of[t].append(keys.size() - 1)
	_merge_fragments(state)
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


func height(i: int) -> float:
	if i < 0:
		return -0.06
	return -0.06 if water[i] == 1 else 0.05 + LEVEL_H * level[i] + (relief[i] if i < relief.size() else 0.0)


## The territory's own height, without decorative relief.
func flat_height(i: int) -> float:
	if i < 0:
		return -0.06
	return -0.06 if water[i] == 1 else 0.05 + LEVEL_H * level[i]


func height_at(p: Vector2) -> float:
	return height(index_at(p))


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
## Fog for one player: 0 unexplored, 1 explored (remembered), 2 in sight. Updates state.explored[pid].
func fog(state, pid: int) -> PackedByteArray:
	var vis := {}
	var own := {}
	var team := {pid: true}
	for k in state.alliances:
		var ab: PackedStringArray = k.split("|")
		if int(state.alliances[k]["until"]) >= state.turn and (int(ab[0]) == pid or int(ab[1]) == pid):
			team[int(ab[0])] = true
			team[int(ab[1])] = true
	for i in keys.size():
		var t: String = tid[i]
		if t != "" and state.T.has(t) and team.has(_owner(state, t)):
			own[i] = true
	_spread(own, 1, vis)
	for a in state.armies:
		if not team.has(a["owner"]):
			continue
		var p := _army_pos(state, a)
		var i0 := index_at(p)
		if i0 >= 0:
			var sight := 2
			for u in a["units"]:
				var nm := str(u.get("t", ""))
				if nm in ["Uhlans", "Cuirassiers", "Mamluks", "Jager", "Horse Archers", "Cossack Host", "Balloon Corps"]:
					sight = 3
			if level[i0] >= 2:
				sight += 1
			_spread({i0: true}, sight, vis)
	# trade routes show the partner's border
	var p_: Object = state.players[pid]
	var seen := {}
	for rn in p_.routes:
		for t2 in hexes_of:
			if state.T.has(t2) and (state.T[t2]["geo"] == rn or state.T[t2]["h"] == rn):
				for i in hexes_of[t2]:
					seen[i] = true
	_spread(seen, 1, vis)
	var mem: Dictionary = state.explored.get(pid, {})
	for i in vis:
		mem[i] = true
	state.explored[pid] = mem
	var out := PackedByteArray()
	out.resize(keys.size())
	for i in keys.size():
		out[i] = 2 if vis.has(i) else (1 if mem.has(i) else 0)
	return out


func _owner(state, t: String) -> int:
	var h: String = state.T[t]["h"]
	var reg: Dictionary = state.regions.get(h, {})
	return int(reg.get("owner", -1)) if not reg.is_empty() and reg.get("owner") != null else -1


func _army_pos(state, a: Dictionary) -> Vector2:
	var t: String = a.get("ter", "")
	if hexes_of.has(t):
		var l: Array = hexes_of[t]
		return centre[l[l.size() / 2]]
	var reg: String = a.get("reg", "")
	for t2 in hexes_of:
		if state.T.has(t2) and state.T[t2]["h"] == reg:
			return centre[hexes_of[t2][0]]
	return Vector2.INF


func _spread(seed: Dictionary, k: int, into: Dictionary) -> void:
	var front: Array = seed.keys()
	for i in front:
		into[i] = true
	for _s in k:
		var nxt: Array = []
		for i in front:
			for n2 in neighbours(keys[i]):
				var j: int = index.get(n2, -1)
				if j >= 0 and not into.has(j):
					into[j] = true
					nxt.append(j)
		front = nxt


## Territories cut into slivers of 1-3 mini-hexes by the organic borders join their best neighbour, so every
## territory reads as a clean clump (the rules' territories are unchanged: only the drawing is tidied).
func _merge_fragments(state) -> void:
	var slot_of_tid := {}
	for sl in om.slot_tid.size():
		slot_of_tid[om.slot_tid[sl]] = sl
	for _pass in 2:
		for t in hexes_of.keys():
			var l: Array = hexes_of[t]
			if l.size() >= 4:
				continue
			var votes := {}
			for i in l:
				for n2 in neighbours(keys[i]):
					var j: int = index.get(n2, -1)
					if j < 0 or water[j] == 1 or tid[j] == t:
						continue
					var same: bool = state.T.has(t) and state.T.has(tid[j]) and state.T[t]["geo"] == state.T[tid[j]]["geo"]
					votes[tid[j]] = votes.get(tid[j], 0) + (3 if same else 1)
			var best := ""
			for u in votes:
				if best == "" or votes[u] > votes[best]:
					best = u
			if best == "":
				continue
			var bi: int = hexes_of[best][0]
			for i in l:
				tid[i] = best
				slot[i] = slot_of_tid.get(best, slot[bi])
				rid[i] = rid[bi]
				geo[i] = geo[bi]
				hexes_of[best].append(i)
			hexes_of.erase(t)


## Data texture for the shader: one texel per mini-hex (offset coords - lo): RG = palette slot, BA = region cell + 2.
func data_image() -> Image:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for i in keys.size():
		var c := keys[i] - lo
		var sl := slot[i]
		var g: Vector2i = geo[i]
		img.set_pixel(c.x, c.y, Color8(sl % 256, sl / 256, clampi(g.x + 2, 0, 255), clampi(g.y + 2, 0, 255)))
	return img
