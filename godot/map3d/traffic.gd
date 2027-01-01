## Goods on the move (V6.6), in the trade lens only: arrowheads in the goods' colours run along the ways. With `vehicles`
## small wagons, lorries, trains, barges and freighters take their place near by, with the load in view. What moves comes
## from `ask` (core/v66/look.gd traffic()); where it runs is the line the ground itself draws (flow_terrain.gd `ways`).
extends Node3D

const Carriers := preload("res://map3d/pieces/carriers.gd")
const Feel := preload("res://ui/feel.gd")
const SHADER := preload("res://map3d/flow_line.gdshader")

const NEAR := Vector2(6.6, 8.4)      # camera distances between which the vehicles give way to the arrowheads
const STEP := 0.05                   # map units between the points of a route
const MOST := 90                     # vehicles on the map at once
const SPEED := {"road": 0.13, "rail": 0.26, "sea": 0.16, "barge": 0.10}
const WIDE := {"road": 6.0, "rail": 6.5, "sea": 6.5, "barge": 6.0, "feed": 4.5}
const REACH := 12.0                  # pixels from a line that still count as on it

static var vehicles := false         # put away for now: arrowheads at every distance instead
static var size := 0.33              # of the models as carriers.gd builds them; App.settings "vehicle_size"

var map                              # Map3D
var ask := Callable()                # () -> look.traffic()
var on := false                      # the trade lens is up; nothing is shown in the others

var _runs: Array = []                # [{"key", "way", "pts": PackedVector3Array, "goods", "mesh", "feed"}]
var _rolling: Array = []             # [{"run", "nodes": [[node, behind]], "at", "speed", "aside"}]
var _stale := true
var _sig := 0
var _net: AStar2D                    # the built ways: hexes of the map, joined where a way is drawn
var _sea: AStar2D
var _ground: AStar2D
var _river: AStar2D
var _river_of := {}                  # corner -> its point in _river
var _net_sig := 0
var _paths := {}
var _mat: ShaderMaterial
var _hot := ""
var _flat := []                      # [[key, PackedVector2Array]] on the screen, for the pointer
var _flat_at := Transform3D()


func forget() -> void:
	_stale = true


func _process(delta: float) -> void:
	if map == null or map.cam == null or map.mh == null or map.flow == null or map.state == null:
		return
	visible = on
	if _stale:                 # also out of sight: the marks of full links follow the same courses
		_stale = false
		_build()
	if not on:
		return
	var near: float = 1.0 - smoothstep(NEAR.x, NEAR.y, map.dist) if vehicles else 0.0
	var still := Feel.reduced()
	for run in _runs:
		var mat: ShaderMaterial = run["mesh"].material_override
		run["mesh"].visible = near < 1.0
		mat.set_shader_parameter("show", 1.0 - near)
		mat.set_shader_parameter("beat", clampf(map.dist * 0.0135, 0.05, 0.42))
		mat.set_shader_parameter("hot", 1.0 if run["key"] == _hot and _hot != "" else 0.0)
		mat.set_shader_parameter("still", 1.0 if still else 0.0)
	for r in _rolling:
		_roll(r, 0.0 if still else delta, near)


# ------------------------------------------------------------------ what there is to show
func _build() -> void:
	var said: Dictionary = ask.call() if ask.is_valid() else {"links": [], "feeds": []}
	_lay_net()
	var sig := hash([said, _net_sig, map.fog_vals, map.viewer])
	if sig == _sig:
		return
	_sig = sig
	_flat.clear()
	_hot = ""
	for c in get_children():
		c.queue_free()
	_runs.clear()
	_rolling.clear()
	for l: Dictionary in said["links"]:
		if l["cut"]:
			continue
		for to: String in l["way"]:
			var ends := [l["from"], l["to"]] if to == l["b"] else [l["to"], l["from"]]
			_add(l["key"], ends[0], ends[1], l["kind"], l["way"][to], l["owner"], false)
	for f: Dictionary in said["feeds"]:
		if _built(f["from"], f["to"]):
			_add("", f["from"], f["to"], "road", f["goods"], f["owner"], true)


func _add(key: String, from: String, to: String, kind: String, goods: Dictionary, owner_: int, feed: bool) -> void:
	var found := _route(from, to, kind)
	var pts: PackedVector3Array = found[0]
	var way: String = found[1]
	if pts.size() < 6 or goods.is_empty():
		return
	var names: Array = goods.keys()
	names.sort_custom(func(a, b): return goods[a] > goods[b] if goods[a] != goods[b] else a < b)
	var mi := MeshInstance3D.new()
	mi.mesh = _ribbon(pts, way)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("goods", mini(3, names.size()))
	for i in mini(3, names.size()):
		mat.set_shader_parameter("good%d" % (i + 1), Carriers.COLOR.get(names[i], Color("#8a5a2c")))
	mat.set_shader_parameter("wide", WIDE["feed"] if feed else WIDE[way])
	mi.material_override = mat
	add_child(mi)
	var run := {"key": key, "way": way, "pts": pts, "mesh": mi, "feed": feed}
	_runs.append(run)
	_load_up(run, names, goods, map.state.players[owner_].color if owner_ >= 0 else Color("#8a7f6c"))


## One unit of goods is one load: a wagon or lorry each, a car in the train, a hold in the ship.
func _load_up(run: Dictionary, names: Array, goods: Dictionary, color: Color) -> void:
	if not vehicles:
		return
	var loads: Array = []
	var left := goods.duplicate()
	while loads.size() < 6 and names.any(func(g): return left[g] > 0):
		for g in names:
			if left[g] > 0 and loads.size() < 6:
				left[g] -= 1
				loads.append(g)
	var long: float = (run["pts"].size() - 1) * STEP
	var start := float(hash([run["key"], run["pts"][0]]) % 1000) / 1000.0
	match run["way"]:
		"rail":
			var nodes := [[_vehicle("engine", ["Fuel"], color), 0.0]]
			var behind: float = Carriers.LENGTH["engine"] * 0.5 + 0.03
			for g in loads.slice(0, clampi(int(long / 0.3), 1, 6)):
				nodes.append([_vehicle("car", [g], color), behind + Carriers.LENGTH["car"] * 0.5])
				behind += Carriers.LENGTH["car"] + 0.01
			_send(run, nodes, start * long, long + behind, 0.045)
		"sea", "barge":
			var holds := 3 if run["way"] == "sea" else 2
			var ships := mini(ceili(loads.size() / float(holds)), maxi(1, int(long / 1.2)))
			for i in ships:
				var hold := loads.slice(i * holds, i * holds + holds)
				_send(run, [[_vehicle("freighter" if run["way"] == "sea" else "barge", hold, color), 0.0]], (start + float(i) / ships) * long, long, 0.06 if run["way"] == "sea" else 0.0)
		_:
			var n := mini(loads.size(), maxi(1, int(long / 0.55)))
			for i in n:
				var kind := "wagon" if loads[i] in ["Grain", "Luxuries"] else "lorry"
				_send(run, [[_vehicle(kind, [loads[i]], color), 0.0]], (start + float(i) / n) * long, long, 0.045)


func _vehicle(kind: String, goods: Array, color: Color) -> MeshInstance3D:
	if _mat == null:
		_mat = map.InkLook.prop({"mute": 0.08, "lift": 0.16, "body": 1.0})
	var mi := MeshInstance3D.new()
	mi.mesh = Carriers.body_mesh(kind, goods, color)
	mi.material_override = _mat
	mi.visible = false
	return mi


func _send(run: Dictionary, nodes: Array, at: float, lap: float, aside: float) -> void:
	if _rolling.size() >= MOST:
		for n in nodes:
			n[0].free()
		return
	for n in nodes:
		add_child(n[0])
	_rolling.append({"run": run, "nodes": nodes, "at": fposmod(at, lap), "lap": lap, "speed": SPEED[run["way"]], "aside": aside})


# ------------------------------------------------------------------ moving
## A nation knows where its own ships are, also far from any coast it can see; on land the fog hides what it hides.
func _seen(way: String, p: Vector3) -> bool:
	return way == "sea" or map.fog_at(Vector2(p.x, p.z)) > 0


func _roll(r: Dictionary, delta: float, near: float) -> void:
	r["at"] = fposmod(r["at"] + delta * r["speed"], r["lap"])
	var pts: PackedVector3Array = r["run"]["pts"]
	var long := (pts.size() - 1) * STEP
	for n in r["nodes"]:
		var node: MeshInstance3D = n[0]
		var d: float = r["at"] - n[1] * size    # the cars close up as the train gets smaller
		if near <= 0.0 or d <= 0.0 or d >= long:
			node.visible = false
			continue
		var p := _on(pts, d)
		var ahead := _on(pts, minf(d + 0.07, long)) - _on(pts, maxf(d - 0.07, 0.0))
		if ahead.length_squared() < 1e-8 or not _seen(r["run"]["way"], p) or not map.cam.is_position_in_frustum(p):
			node.visible = false
			continue
		var right := ahead.cross(Vector3.UP).normalized()
		p += right * r["aside"]
		if r["run"]["way"] == "sea":
			p.y += sin(Time.get_ticks_msec() * 0.0017 + r["lap"] * 9.0) * 0.004
		# they grow out of the town they leave and shrink into the one they reach
		var grown := near * smoothstep(0.0, 0.16, d) * smoothstep(0.0, 0.16, long - d)
		node.visible = grown > 0.02
		if node.visible:
			node.transform = Transform3D(Basis.looking_at(-ahead, Vector3.UP).scaled(Vector3.ONE * grown * size), p)


func _on(pts: PackedVector3Array, d: float) -> Vector3:
	var at := clampf(d / STEP, 0.0, pts.size() - 1.001)
	var i := int(at)
	return pts[i].lerp(pts[i + 1], at - i)


# ------------------------------------------------------------------ routes
## The built ways as a net. Laid again when the ground has drawn other lines.
func _lay_net() -> void:
	var ways: Dictionary = map.flow.ways
	var sig := hash(ways.keys())
	if _net != null and sig == _net_sig:
		return
	_net_sig = sig
	_paths.clear()
	_net = AStar2D.new()
	for k: Vector2i in ways:
		for i in [k.x, k.y]:
			if not _net.has_point(i):
				_net.add_point(i, map.mh.centre[i])
		_net.connect_points(k.x, k.y)


func _hub(tid: String) -> int:
	var smh: MiniHex = map.state.mhex
	var i := -1 if smh == null else _middle(smh, tid)
	return -1 if i < 0 else map.mh.index.get(smh.keys[i], -1)


## As Terrain.hub_of().
func _middle(smh: MiniHex, tid: String) -> int:
	var hx: Array = smh.hexes_of.get(tid, [])
	var c := Vector2.ZERO
	for i in hx:
		c += smh.centre[i] / hx.size()
	var best := -1
	for i in hx:
		if best < 0 or smh.centre[i].distance_squared_to(c) < smh.centre[best].distance_squared_to(c):
			best = i
	return best


func _built(from: String, to: String) -> bool:
	var a := _hub(from)
	var b := _hub(to)
	return a >= 0 and b >= 0 and _net.has_point(a) and _net.has_point(b) and not _net.get_id_path(a, b).is_empty()


## [points, the way it goes: "road", "rail", "sea" or "barge"]
func _route(from: String, to: String, kind: String) -> Array:
	var key := "%s>%s|%s" % [from, to, kind]
	if _paths.has(key):
		return _paths[key]
	var back := "%s>%s|%s" % [to, from, kind]
	if _paths.has(back):
		var turned: PackedVector3Array = _paths[back][0].duplicate()
		turned.reverse()
		_paths[key] = [turned, _paths[back][1]]
		return _paths[key]
	var line := PackedVector2Array()
	var way := kind
	match kind:
		"sea":
			line = _by_sea(from, to)
		"barge":
			line = _by_river(from, to)
		"rail", "road":
			line = _by_net(from, to)
	if line.size() < 2 and kind != "sea":
		way = "road"
		line = _by_ground(from, to)
	if way == "track":
		way = "road"
	_paths[key] = [_drape(line, way), way]
	return _paths[key]


func _by_net(from: String, to: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	var a := _hub(from)
	var b := _hub(to)
	if a < 0 or b < 0 or not _net.has_point(a) or not _net.has_point(b):
		return out
	return _pieces(_net.get_id_path(a, b), map.flow.ways)


func _pieces(ids: PackedInt64Array, pieces: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for n in ids.size() - 1:
		var i := ids[n]
		var j := ids[n + 1]
		var piece: PackedVector2Array = pieces.get(Vector2i(mini(i, j), maxi(i, j)), PackedVector2Array()).duplicate()
		if i > j:
			piece.reverse()
		out.append_array(piece if out.is_empty() else piece.slice(1))
	return out


## A track nobody has built: over open ground, round the heights.
func _by_ground(from: String, to: String) -> PackedVector2Array:
	if _ground == null:
		_ground = _hexes(false)
	var a := _hub(from)
	var b := _hub(to)
	if a < 0 or b < 0 or not _ground.has_point(a) or not _ground.has_point(b):
		return PackedVector2Array()
	return _eased(_ground.get_point_path(a, b), 2)


func _by_sea(from: String, to: String) -> PackedVector2Array:
	if _sea == null:
		_sea = _hexes(true)
	var a := _shore(from)
	var b := _shore(to)
	# two ports may touch several waters: the nearest pair that is joined
	for i in a:
		for j in b:
			var path := _sea.get_point_path(i, j)
			if path.size() > 1:
				return _eased(path, 3)
	return PackedVector2Array()


## The water hexes off a territory's shore, one for each stretch of water, nearest to its middle first.
func _shore(tid: String) -> Array:
	var mh: MiniHex = map.mh
	var out := {}
	for i in mh.hexes_of.get(tid, []):
		for k in MiniHex.neighbours(mh.keys[i]):
			var j: int = mh.index.get(k, -1)
			if j >= 0 and mh.water[j] == 1:
				out[j] = true
	var hub := _hub(tid)
	var list: Array = out.keys()
	if hub >= 0:
		list.sort_custom(func(x, y): return mh.centre[x].distance_squared_to(mh.centre[hub]) < mh.centre[y].distance_squared_to(mh.centre[hub]))
	return list.slice(0, 4)


## All water, or all land, as a net: ships keep off the shore, carts off the heights.
func _hexes(wet: bool) -> AStar2D:
	var mh: MiniHex = map.mh
	var net := AStar2D.new()
	net.reserve_space(mh.keys.size())
	for i in mh.keys.size():
		if (mh.water[i] == 1) != wet:
			continue
		var cost := 1.0 + (0.0 if wet else 6.0 * maxf(0.0, mh.height(i) - 0.12))
		if wet and MiniHex.neighbours(mh.keys[i]).any(func(k): return mh.water[mh.index[k]] == 0 if mh.index.has(k) else true):
			cost = 3.0
		net.add_point(i, mh.centre[i], cost)
	for i in net.get_point_ids():
		for k in MiniHex.neighbours(mh.keys[i]):
			var j: int = mh.index.get(k, -1)
			if j > i and net.has_point(j):
				net.connect_points(i, j)
	return net


## Along the river from the corner nearest one town to the corner nearest the other, if they are near it.
func _by_river(from: String, to: String) -> PackedVector2Array:
	var pieces: Dictionary = map.flow.river_ways
	if _river == null:
		_river = AStar2D.new()
		for k: Vector2i in pieces:
			for end in [[k.x, pieces[k][0]], [k.y, pieces[k][-1]]]:
				if not _river_of.has(end[0]):
					_river_of[end[0]] = _river_of.size()
					_river.add_point(_river_of[end[0]], end[1])
			_river.connect_points(_river_of[k.x], _river_of[k.y])
	var a := _hub(from)
	var b := _hub(to)
	if a < 0 or b < 0 or _river.get_point_count() == 0:
		return PackedVector2Array()
	var i := _river.get_closest_point(map.mh.centre[a])
	var j := _river.get_closest_point(map.mh.centre[b])
	var reach: float = map.mh.r * 9.0
	if i == j or _river.get_point_position(i).distance_to(map.mh.centre[a]) > reach or _river.get_point_position(j).distance_to(map.mh.centre[b]) > reach:
		return PackedVector2Array()
	var corner := _river_of.keys()
	var ids := PackedInt64Array()
	for n in _river.get_id_path(i, j):
		ids.append(corner[n])
	return _pieces(ids, pieces)


func _eased(pts: PackedVector2Array, times: int) -> PackedVector2Array:
	for _n in times:
		var next := pts.duplicate()
		for k in range(1, pts.size() - 1):
			next[k] = pts[k - 1] * 0.25 + pts[k] * 0.5 + pts[k + 1] * 0.25
		pts = next
	return pts


## Points at even steps, lying on the ground or the water, their height eased so that nothing jolts.
func _drape(line: PackedVector2Array, way: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	if line.size() < 2:
		return out
	var left := 0.0
	for k in line.size() - 1:
		var a := line[k]
		var b := line[k + 1]
		var long := a.distance_to(b)
		while left < long:
			var p := a.lerp(b, left / long)
			out.append(Vector3(p.x, 0.0 if way == "sea" else map.height_at(p) + 0.008, p.y))
			left += STEP
		left -= long
	if way != "sea":
		for _n in 2:
			var was := out.duplicate()
			for k in range(1, out.size() - 1):
				out[k].y = maxf(was[k].y, (was[k - 1].y + was[k].y + was[k + 1].y) / 3.0)
	return out


func _ribbon(pts: PackedVector3Array, way: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in pts.size():
		var d := pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]
		var right := Vector3(-d.z, 0, d.x).normalized()
		var end := minf(k, pts.size() - 1 - k) * STEP
		st.set_color(Color(1, 1, 1, (1.0 if _seen(way, pts[k]) else 0.0) * smoothstep(0.0, 0.2, end)))
		for s in [-1.0, 1.0]:
			st.set_normal(right)
			st.set_uv(Vector2(k * STEP, s))
			st.add_vertex(pts[k])
	for k in pts.size() - 1:
		for i in [0, 1, 2, 1, 3, 2]:
			st.add_index(k * 2 + i)
	return st.commit()


# ------------------------------------------------------------------ the pointer
## The points of a link that carries something, on the map; [] when nothing runs on it.
func course(key: String) -> PackedVector3Array:
	for run in _runs:
		if run["key"] == key:
			return run["pts"]
	return PackedVector3Array()


func cool() -> void:
	_hot = ""


## The link whose line lies under a point of the screen, "" for none; it is lit up until asked again.
func under(at: Vector2) -> String:
	if not on or map == null or map.cam == null or not is_inside_tree():
		return ""
	var now: Transform3D = map.cam.global_transform
	if now != _flat_at or _flat.is_empty():
		_flat_at = now
		_flat.clear()
		for run in _runs:
			if run["key"] == "":
				continue
			var line := PackedVector2Array()
			for k in range(0, run["pts"].size(), 3):
				var p: Vector3 = run["pts"][k]
				if not map.cam.is_position_behind(p) and _seen(run["way"], p):
					line.append(map.cam.unproject_position(p))
			_flat.append([run["key"], line])
	var best := REACH
	_hot = ""
	for f in _flat:
		for k in f[1].size() - 1:
			var d := at.distance_to(Geometry2D.get_closest_point_to_segment(at, f[1][k], f[1][k + 1]))
			if d < best:
				best = d
				_hot = f[0]
	return _hot
