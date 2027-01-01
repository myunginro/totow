## Doodads and structures on the mini-hex map. parts.gd is the kit, recipes.gd says what each structure is made of,
## this file builds them and decides where they stand.
##
##   const Structures := preload("res://map3d/structures/structures.gd")
##   var items := Structures.layout(state, state.mhex, territory_id)   # what stands where in that territory
##   var root := Structures.build(mh, items_of_many_territories)       # batched: one MultiMesh per part+colour
##   var node := Structures.create("mine")                             # a single structure, front = +Z
##
## layout() is a pure function of the state and the mini-hex grid. Each thing that can ever stand in a territory
## has a fixed slot number, and each slot a fixed site that depends only on the grid, so pieces never move when
## others are added. In a small territory the later slots share hexes, two smaller pieces to a hex.
extends RefCounted

const Cards := preload("res://map3d/ink/cards.gd")
const Developments := preload("res://core/v4/developments.gd")
const Parts := preload("parts.gd")
const Recipes := preload("recipes.gd")
const InkLook := preload("res://map3d/ink/ink_look.gd")

## What a territory looks like (developments.look) -> structure.
const TYPE_KIND := {
	"Farmland": "farmland", "Pasture": "pasture", "Plantation": "plantation", "Forest": "forest_camp", "Mine": "mine",
	"Mill Town": "mill_town", "Foundry": "foundry", "Market Town": "market_town", "Harbour": "harbour",
	"Garrison Town": "garrison_town", "University Town": "university_town", "Cathedral Town": "cathedral_town", "Capital": "capital",
}

## People in a territory -> size of its settlement (the variant of its recipe).
const TOWN_SIZES := [1, 2, 4, 6, 9]
## These stand on the shore, front to the water, where the territory has one.
const COASTAL_KINDS := ["harbour", "drydock", "coastal_battery", "free_port", "pirate_haven"]

# Slot numbers = priority. Changing them moves pieces once.
const S_MAIN := 0          # the territory's type
const S_DEV := 1           # its first development, building site or ruin
const S_WONDER := 2
const S_CHARTER := 3       # the region's charter development
const S_TOWN := 4          # where its people live
const S_FORT := 5
const S_PREBUILT := 6
const S_EXTRA := 7         # a second Rider on the region's card
const S_RAIL := 8
const S_CIRCLE := 9
const S_RIFT := 10
const S_DEV_2 := 11        # further developments, in towns and capitals
const S_DEV_3 := 12
const SLOTS := 13
const SHORE_SITES := 3     # most shore hexes kept for coastal pieces

static var _fit_cache := {}
static var _parts_cache := {}
static var _mesh_cache := {}


static func kinds() -> Array:
	return Recipes.R.keys()


## The structure of a development, a wonder: their tables name it.
static func dev_kind(id: String) -> String:
	return _model("DEVELOPMENTS", id)


static func wonder_kind(name: String) -> String:
	return _model("WONDERS4", name)


static func _model(table: String, name: String) -> String:
	return Content.table(table).get(name, {}).get("model", "") if name != "" else ""


## The recipes are drawn freely; what comes out wider than this is shrunk to it, to stay within its hex.
const REACH := 0.158


static func _fit(kind: String) -> float:
	if not _fit_cache.has(kind):
		var wide := REACH
		for v in range(1, max_variant(kind) + 1):
			for p in _assemble(kind, v):
				for q in p["mesh"].get_faces():
					var at: Vector3 = p["transform"] * q
					wide = maxf(wide, Vector2(at.x, at.z).length())
		_fit_cache[kind] = REACH / wide
	return _fit_cache[kind]


static func max_variant(kind: String) -> int:
	var top := 1
	for e in Recipes.R.get(kind, []):
		if e.size() > 3:
			top = maxi(top, maxi(int(e[3].get("v", 1)), int(e[3].get("m", 0)) + (1 if e[3].has("m") else 0)))
	return top


## Parts that ride on the sea when their building stands on the shore.
const AFLOAT := ["boat", "sailboat", "steamer"]


## The parts a structure is made of: [{mesh, transform, wet}].
static func parts_of(kind: String, variant: int = 1) -> Array:
	var key := "%s:%d" % [kind, variant]
	if not _parts_cache.has(key):
		var shrink := Transform3D(Basis.from_scale(Vector3.ONE * _fit(kind)), Vector3.ZERO)
		var out := _assemble(kind, maxi(variant, 1))
		for p in out:
			p["transform"] = shrink * p["transform"]
		_parts_cache[key] = out
	return _parts_cache[key]


## A recipe turned into parts, at the size it was drawn.
static func _assemble(kind: String, v: int) -> Array:
	var out: Array = []
	if not Recipes.R.has(kind):
		push_warning("structures: no recipe for " + kind)
	for e in Recipes.R.get(kind, []):
		var o: Dictionary = e[3] if e.size() > 3 else {}
		if v < int(o.get("v", 1)) or v > int(o.get("m", 99)):
			continue
		var part: String = e[0]
		var c: String = o.get("c", "")
		var w: String = o.get("w", "")
		var sc = o.get("s", 1.0)
		var scale: Vector3 = sc if sc is Vector3 else Vector3.ONE * float(sc)
		if part == "pad":          # a flat ground patch: s is its diameter
			part = "drum"
			scale = Vector3(scale.x, 0.006, scale.x)
		var mesh := Parts.mesh(part, c, w)
		var y := float(o.get("y", 0.0))
		var yaw := float(o.get("a", 0.0))
		var tilt := float(o.get("tilt", 0.0))
		if o.has("to"):            # stretched from one point to another
			var from := Vector3(e[1], y, e[2])
			var run: Vector3 = o["to"] - from
			var side := run.cross(Vector3.BACK if absf(run.normalized().z) < 0.9 else Vector3.RIGHT).normalized()
			var girth: float = scale.x
			out.append({"mesh": mesh, "wet": false, "transform": Transform3D(Basis(side * girth, run, side.cross(run).normalized() * girth), from)})
			continue
		var spots: Array = [[Vector3(e[1], y, e[2]), yaw]]
		if o.has("row"):
			spots = []
			for i in int(o["row"][0]):
				spots.append([Vector3(e[1] + i * o["row"][1], y, e[2] + i * o["row"][2]), yaw])
		elif o.has("orbit"):
			spots = []
			var n := int(o["orbit"][0])
			var arc := float(o["orbit"][3])
			var step := arc / (n if arc >= TAU - 0.01 else maxi(1, n - 1))
			for i in n:
				var a := float(o["orbit"][2]) + i * step
				spots.append([Vector3(e[1] + sin(a) * o["orbit"][1], y, e[2] + cos(a) * o["orbit"][1]), a + yaw])
		for s in spots:
			var b := Basis(Vector3.UP, s[1]) * Basis(Vector3.RIGHT, tilt) * Basis.from_scale(scale)
			var origin: Vector3 = s[0]
			if tilt != 0.0 and part == "drum":
				origin -= b.y * 0.5          # a tilted disc turns about its middle
			out.append({"mesh": mesh, "wet": part in AFLOAT and COASTAL_KINDS.has(kind), "transform": Transform3D(b, origin)})
	return out


## The whole structure baked into one mesh.
static func mesh(kind: String, variant: int = 1) -> ArrayMesh:
	var key := "%s:%d" % [kind, variant]
	if not _mesh_cache.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in parts_of(kind, variant):
			st.append_from(p["mesh"], 0, p["transform"])
		var m := st.commit()
		if m.get_surface_count() > 0:
			m.surface_set_material(0, Parts.material())
		_mesh_cache[key] = m
	return _mesh_cache[key]


static func create(kind: String, variant: int = 1) -> Node3D:
	var n := MeshInstance3D.new()
	n.name = "%s_%d" % [kind, variant]
	n.mesh = mesh(kind, variant)
	return n


## Buildings that matter stand on a paved plot with a pen line round it, so that they stand out from the land.
const PLOTS := ["capital", "tenements", "market_town", "mill_town", "foundry", "garrison_town", "university_town", "cathedral_town",
	"harbour", "fort", "rail_station", "magic_circle", "coastal_battery", "drydock", "steam_mill", "counting_house", "blast_furnace",
	"botanical_garden", "exchange", "barracks", "customs_house", "steam_hammer", "public_school", "observatory", "governors_palace",
	"rail_junction", "grand_terminus", "assembly_hall", "free_port", "arsenal", "botanic_archive",
	"ancient_wall", "sealed_door", "hole_into_dark", "drowned_observatory", "imperial_mint", "bridge_of_olt", "refractions",
	"forgotten_city", "veil_gate", "aio_granaries"]


static func has_plot(kind: String) -> bool:
	return PLOTS.has(kind)


## The plot of a structure: [ground mesh, outline mesh], just larger than what stands on it.
static func plot(kind: String, variant: int) -> Array:
	var key := "%s:%d" % [kind, variant]
	if _plot_cache.has(key):
		return _plot_cache[key]
	var feet := PackedVector2Array()
	for p in parts_of(kind, variant):
		if p["wet"]:
			continue
		for v in p["mesh"].get_faces():
			var at: Vector3 = p["transform"] * v
			if at.y < 0.05:
				feet.append(Vector2(at.x, at.z))
	var hull := Geometry2D.convex_hull(feet)
	hull.remove_at(hull.size() - 1)               # the hull repeats its first point
	var rim: PackedVector2Array = Geometry2D.offset_polygon(hull, 0.012, Geometry2D.JOIN_ROUND)[0]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Vector2.ZERO
	for q in rim:
		c += q / rim.size()
	var up := func(q: Vector2, y: float) -> Vector3: return Vector3(q.x, y, q.y)
	var turn := Geometry2D.is_polygon_clockwise(rim)
	var line := PackedVector3Array()
	for i in rim.size():
		var a := rim[i]
		var b := rim[(i + 1) % rim.size()]
		if turn:
			var x := a
			a = b
			b = x
		line.append(up.call(rim[i], PLOT_TOP))
		var out := (b - a).orthogonal().normalized()
		if out.dot(a - c) < 0.0:
			out = -out
		for tri in [[up.call(c, PLOT_TOP), up.call(a, PLOT_TOP), up.call(b, PLOT_TOP), Vector3.UP],
				[up.call(a, PLOT_TOP), up.call(a, PLOT_LOW), up.call(b, PLOT_TOP), up.call(out, 0.0)],
				[up.call(b, PLOT_TOP), up.call(a, PLOT_LOW), up.call(b, PLOT_LOW), up.call(out, 0.0)]]:
			for k in 3:
				st.set_color(PAVING if tri[3] == Vector3.UP else PAVING.darkened(0.25))
				st.set_normal(tri[3])
				st.add_vertex(tri[k])
	_plot_cache[key] = [st.commit(), InkLook.edge_mesh([line])]
	return _plot_cache[key]


const PLOT_TOP := 0.004
const PLOT_LOW := -0.07
const PAVING := Color("#d9ceb2")
static var _plot_cache := {}


## World transform of a layout item.
static func transform_of(mh, item: Dictionary) -> Transform3D:
	var i: int = item["hex_index"]
	var p: Vector2 = mh.centre[i] + item["offset"]
	var y: float = mh.ground(i, p) if mh.smooth else mh.height(i)
	if mh.flow != null and has_plot(item["kind"]):       # a plot is level: it rests on the highest ground under it
		var low: float = mh.height_at(p)
		y = low
		for k in 8:
			y = maxf(y, minf(mh.height_at(p + Vector2.from_angle(TAU * k / 8.0) * 0.12 * float(item["scale"])), low + 0.05))
		if item["afloat"]:         # a quay is low, but not dug into the ground behind it
			var back := Vector2(sin(item["yaw"]), cos(item["yaw"])) * -0.09
			y = clampf(y, mh.flow.SEA + 0.03, maxf(mh.flow.SEA + 0.04, mh.height_at(p + back) - 0.02))
	return Transform3D(Basis(Vector3.UP, item["yaw"]) * Basis.from_scale(Vector3.ONE * float(item["scale"])), Vector3(p.x, y, p.y))


## All layout items as MultiMeshes, one per part mesh. `keep` (optional) filters items, e.g. by fog:
## func(item) -> bool.
static func build(mh, items: Array, keep: Callable = Callable()) -> Node3D:
	var batches := {}
	var lines := {}                      # meshes that are pen lines
	for it in items:
		if keep.is_valid() and not keep.call(it):
			continue
		var at := transform_of(mh, it)
		for p in parts_of(it["kind"], it["variant"]):
			var to: Transform3D = at
			if p["wet"] and mh.flow != null:
				if not it["afloat"]:
					continue
				to = at.translated_local(Vector3(0, 0, 0.07))        # clear of the quay
				to.origin.y = mh.flow.SEA
			if not batches.has(p["mesh"]):
				batches[p["mesh"]] = []
			batches[p["mesh"]].append(to * p["transform"])
			var line: Mesh = _sketch(p) if mh.flow != null else null
			if line != null:
				if not batches.has(line):
					batches[line] = []
					lines[line] = true
				batches[line].append(to)
		if mh.flow != null and has_plot(it["kind"]):
			for m in plot(it["kind"], it["variant"]):
				if not batches.has(m):
					batches[m] = []
				batches[m].append(at)
				if m == plot(it["kind"], it["variant"])[1]:
					lines[m] = true
	var root := Node3D.new()
	root.name = "structures"
	_bake_lines(root, batches, lines)
	for m in batches:
		if lines.has(m):
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = batches[m].size()
		for i in batches[m].size():
			mm.set_instance_transform(i, batches[m][i])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		root.add_child(inst)
	return root


static var _line_cache := {}


## A line mesh as plain triangles: [points, ways the edge runs, sides]. Kept, since asking a mesh for them is slow.
static func _line_data(m: Mesh) -> Array:
	if not _line_cache.has(m):
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		if a[Mesh.ARRAY_INDEX] != null and not a[Mesh.ARRAY_INDEX].is_empty():
			var v2 := PackedVector3Array()
			var n2 := PackedVector3Array()
			var uv2 := PackedVector2Array()
			for i: int in a[Mesh.ARRAY_INDEX]:
				v2.append(v[i])
				n2.append(n[i])
				uv2.append(uv[i])
			v = v2
			n = n2
			uv = uv2
		_line_cache[m] = [v, n, uv]
	return _line_cache[m]


const LINE_BLOCK := 5.0              # map units; each block of pen lines is one mesh, so what is off the screen is skipped


## The pen lines of all buildings, put together: nearly every building has its own, and one draw for each was a
## quarter of what the whole map cost. (The bodies stay apart: their hatching hangs on where each one stands.)
static func _bake_lines(root: Node3D, batches: Dictionary, lines: Dictionary) -> void:
	var blocks := {}
	for m: Mesh in lines:
		var line := _line_data(m)
		for at: Transform3D in batches[m]:
			var key := Vector2i((Vector2(at.origin.x, at.origin.z) / LINE_BLOCK).floor())
			if not blocks.has(key):
				blocks[key] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array()]
			var b: Array = blocks[key]
			b[0].append_array(at * (line[0] as PackedVector3Array))
			b[1].append_array(Transform3D(at.basis.orthonormalized(), Vector3.ZERO) * (line[1] as PackedVector3Array))
			b[2].append_array(line[2])
	for key in blocks:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = blocks[key][0]
		arr[Mesh.ARRAY_NORMAL] = blocks[key][1]
		arr[Mesh.ARRAY_TEX_UV] = blocks[key][2]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var inst := MeshInstance3D.new()
		inst.mesh = mesh
		inst.material_override = InkLook.edge()
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(inst)


## The hex layout() keeps free for an army piece: the one nearest the territory's middle. -1 if it has no hexes.
static func army_hex(mh, territory_id: String) -> int:
	var hx: Array = mh.hexes_of.get(territory_id, [])
	if hx.is_empty():
		return -1
	# measured on the regular grid, not on the bent ground of the ink map: Terrain.army_hex must find the same hex
	var at: Array = hx.map(func(i):
		var k: Vector2i = mh.keys[i]
		return Vector2(1.7320508 * (k.x + 0.5 * (k.y & 1)), 1.5 * k.y))
	var c := Vector2.ZERO
	for p in at:
		c += p
	c /= float(at.size())
	var best := 0
	for n in at.size():
		if at[n].distance_squared_to(c) < at[best].distance_squared_to(c) - 1e-4:
			best = n
	return hx[best]


## [{kind, variant, hex_index, offset (xz from the hex centre), yaw (radians), scale, afloat}] for one territory.
static func layout(state, mh, territory_id: String) -> Array:
	var out: Array = []
	if not state.T.has(territory_id) or not mh.hexes_of.has(territory_id):
		return out          # lakes, and territories whose hexes the renderer merged into a neighbour
	var r: Dictionary = state.regions.get(state.T[territory_id]["h"], {})
	if r.is_empty():
		return out
	var inland := {}        # slot -> [kind, variant]
	var shore := {}
	_wanted(state, mh, territory_id, r, inland, shore)
	if inland.is_empty() and shore.is_empty():
		return out

	if not mh.sites.has(territory_id):          # the grid never changes, so neither do they
		mh.sites[territory_id] = _sites(mh, territory_id)
	var sites: Array = mh.sites[territory_id]
	var land: Array = sites[0]
	var coast: Array = sites[1]
	var used := {}
	var slots: Array = shore.keys()
	slots.sort()
	for s in slots:
		if coast.is_empty():          # no shore hex: stand it inland
			inland[s] = shore[s]
		else:
			_emit(out, used, territory_id, shore[s], _to_water(mh, coast[SHORE_ORDER.find(s) % coast.size()]), 100 + s)
	slots = inland.keys()
	slots.sort()
	for s in slots:
		if inland[s][0] == "capital" and not land.is_empty():      # swap places, so that nothing else is pushed out
			land = land.duplicate()
			var to := _palace_site(state, mh, territory_id, land)
			var was = land[s % land.size()]
			land[s % land.size()] = land[to]
			land[to] = was
	for s in slots:
		if not land.is_empty():
			_emit(out, used, territory_id, inland[s], land[s % land.size()], s)
	return out


## What development `id` would add to a territory if it stood there: layout() items, [] when there is no room for more.
static func preview(state, mh, tid: String, id: String) -> Array:
	var then := Planned.new()
	then.real = state
	then.devs = _marks(state, "devs").duplicate()
	var here: Array = then.devs.get(tid, []).duplicate()
	for job in state.projects:         # these keep their places, before the new one
		if job["tid"] == tid:
			here.append({"id": "", "ruin": false, "from": state.turn + 1})
	here.append({"id": id, "ruin": false, "from": state.turn})
	then.devs[tid] = here
	then.projects = state.projects.filter(func(job): return job["tid"] != tid)
	var now := layout(state, mh, tid)
	return layout(then, mh, tid).filter(func(it): return not now.has(it))


## The state as it stands, but for its developments and projects.
class Planned extends RefCounted:
	var real
	var devs := {}
	var projects: Array = []

	func _get(key: StringName) -> Variant:
		return real.get(key)


## The slots that can hold a coastal piece, in the order they take the shore sites.
const SHORE_ORDER := [S_MAIN, S_DEV, S_CHARTER, S_DEV_2, S_DEV_3]
const DEV_SLOTS := [S_DEV, S_DEV_2, S_DEV_3]


## On the ink map the waterline bends away from the hexes: move a shore site to the nearest drawn water its hex faces, so
## that its quay is at the edge. A site over steep ground, or too far off, stays, and its boats are left out.
static func _to_water(mh, site: Dictionary) -> Dictionary:
	if mh.flow == null:
		return site
	var key := [site["hex"], site["yaw"]]
	if not mh.quays.has(key):
		mh.quays[key] = _find_water(mh, site)
	return mh.quays[key]


static func _find_water(mh, site: Dictionary) -> Dictionary:
	var from: Vector2 = mh.centre[site["hex"]]
	var sea: float = mh.flow.SEA
	var best := 0.5
	var out := site
	for k in 9:
		var yaw: float = site["yaw"] + (k - 4) * 0.35
		var d := Vector2(sin(yaw), cos(yaw))
		var far := 0.0
		while far < 0.42 and mh.height_at(from + d * far) > sea + 0.004:
			far += 0.03
		var at := from + d * (far - 0.075)
		var steep := maxf(0.0, mh.height_at(at - d * 0.09) - sea - 0.09)
		var cost := far + steep * 3.0 + absf(k - 4) * 0.01
		if far < 0.42 and steep < 0.1 and cost < best and mh.index_at(at) >= 0:
			best = cost
			out = site.duplicate()
			out["yaw"] = yaw
			out["afloat"] = true
			var i: int = mh.index_at(at)
			out["at"] = i if mh.water[i] == 0 else int(site["hex"])
			out["offset"] = at - mh.centre[out["at"]]
	return out


## The palace is tall: it stands beside the army's hex, so that neither hides the other, and not behind a mountain.
static func _palace_site(state, mh, tid: String, land: Array) -> int:
	var spot := func(i: int) -> Vector2:      # on the regular grid, like army_hex
		var k: Vector2i = mh.keys[i]
		return Vector2(1.7320508 * (k.x + 0.5 * (k.y & 1)), 1.5 * k.y)
	var army: Vector2 = spot.call(army_hex(mh, tid))
	var best := 0
	var least := INF
	for n in land.size():
		var d: Vector2 = spot.call(land[n]["hex"]) - army
		var bad := absf(d.length() - 3.4) + (6.0 if absf(d.x) < 2.4 else 0.0) + (4.0 if d.length() < 1.8 else 0.0)
		for nb in mh.neighbours(mh.keys[land[n]["hex"]]):
			var j: int = mh.index.get(nb, -1)
			if j >= 0 and nb.y >= mh.keys[land[n]["hex"]].y and state.TT.get(mh.tid[j], "") == "mountains":
				bad += 3.0
		if bad < least - 1e-4:
			least = bad
			best = n
	return best


static func _emit(out: Array, used: Dictionary, tid: String, what: Array, site: Dictionary, slot: int) -> void:
	var key := "%d:%d" % [site["hex"], site["sub"]]
	if used.has(key):
		return
	used[key] = true
	var yaw: float = site["yaw"]
	if not site["shore"]:
		yaw = (float(absi(hash("%s/%d" % [tid, slot])) % 1000) / 1000.0 - 0.5) * 1.1     # roughly facing the camera
	out.append({"kind": what[0], "variant": what[1], "hex_index": site.get("at", site["hex"]), "afloat": site.get("afloat", false), "offset": site["offset"], "yaw": yaw, "scale": site["scale"] * (1.45 if what[0] == "capital" else 1.0)})


## Which things stand in this territory, by slot.
static func _wanted(state, mh, tid: String, r: Dictionary, inland: Dictionary, shore: Dictionary) -> void:
	var ty: String = Developments.look(state, tid)
	if TYPE_KIND.has(ty):
		_put(inland, shore, S_MAIN, TYPE_KIND[ty])
	var devs: Array = []
	for dev in _marks(state, "devs").get(tid, []):
		var kind := dev_kind(dev["id"])
		if dev["ruin"]:
			kind = "dev_ruin"
		elif int(dev["from"]) > state.turn:
			kind = "dev_site"
		devs.append(kind)
	for job in state.projects:         # scaffolding, until the Works are paid
		if job["tid"] == tid:
			devs.append("dev_site")
	for n in mini(devs.size(), DEV_SLOTS.size()):
		_put(inland, shore, DEV_SLOTS[n], devs[n])
	var people := int(_marks(state, "people").get(tid, 0))
	if people >= TOWN_SIZES[0]:
		_put(inland, shore, S_TOWN, "settlement", TOWN_SIZES.filter(func(n): return people >= n).size())
	_put(inland, shore, S_PREBUILT, dev_kind(_marks(state, "prebuilt").get(tid, "")))
	if _marks(state, "cities").has(tid):        # a free city's seat is walled
		_put(inland, shore, S_FORT, "fort")
	var wonder: Dictionary = _marks(state, "wonders").get(tid, {})
	if wonder.get("found", false):
		_put(inland, shore, S_WONDER, wonder_kind(wonder.get("name", "")), 2 if wonder.get("restored", false) else 1)
	var land: Dictionary = state.T[tid]
	if land.get("circle", {}).get("found", false):
		_put(inland, shore, S_CIRCLE, "magic_circle")
	if land.has("rift"):
		_put(inland, shore, S_RIFT, "rift")

	# what belongs to the whole holding stands in one territory: the region's heart if held, else the lowest numbered
	var mine := _drawable(state, mh, r)
	if mine.is_empty():
		return
	var imps: Array = r.get("imps", [])
	if imps.has("Fort") and tid == (r["fort"] if mine.has(r.get("fort", "")) else mine[0]):
		_put(inland, shore, S_FORT, "fort")
	if mine[0] != tid:
		return
	if r.get("rail", false):
		_put(inland, shore, S_RAIL, "rail_station")
	_put(inland, shore, S_CHARTER, dev_kind(r.get("charter", "")))


## A table of the state by territory; empty in a state that doesn't have it.
static func _marks(state, key: String) -> Dictionary:
	var t = state.get(key)
	return t if t is Dictionary else {}


static func _put(inland: Dictionary, shore: Dictionary, slot: int, kind: String, variant: int = 1) -> void:
	if kind != "":
		(shore if kind in COASTAL_KINDS and slot in SHORE_ORDER else inland)[slot] = [kind, variant]


## The holding's territories that have hexes on the map: heart first, then by number.
static func _drawable(state, mh, r: Dictionary) -> Array:
	var ts: Array = r.get("terr", {}).keys().filter(func(t): return mh.hexes_of.has(t) and state.T.has(t))
	ts.sort_custom(func(a, b): return state.T[a]["k"] < state.T[b]["k"] if state.T[a]["k"] != state.T[b]["k"] else a < b)
	return ts


## Fixed building sites of a territory, from the grid alone: [inland sites, shore sites].
## A site is {hex, sub, offset, scale, shore, yaw}. The army hex is never used.
static func _sites(mh, tid: String) -> Array:
	var centre := army_hex(mh, tid)
	if centre < 0:
		return [[], []]
	var c: Vector2 = mh.centre[centre]
	var free: Array = mh.hexes_of[tid].filter(func(i): return i != centre and mh.water[i] == 0)
	var water_dir := {}
	for i in free:
		var d := Vector2.ZERO
		for n in mh.neighbours(mh.keys[i]):
			var j: int = mh.index.get(n, -1)
			if j >= 0 and mh.water[j] == 1:
				d += mh.centre[j] - mh.centre[i]
		if d.length() > 0.01:
			water_dir[i] = d.normalized()
	var near: Array = free.duplicate()
	near.sort_custom(func(a, b):
		var da: float = snappedf(mh.centre[a].distance_to(c), 0.01)
		var db: float = snappedf(mh.centre[b].distance_to(c), 0.01)
		if da != db:
			return da < db
		return hash("%s:%d" % [tid, a]) < hash("%s:%d" % [tid, b]))
	var shore_hx: Array = near.filter(func(i): return water_dir.has(i))
	shore_hx = shore_hx.slice(0, clampi(free.size() / 3, 1, SHORE_SITES))
	# leave a gap between early picks so the first few pieces don't make a solid block
	var spaced: Array = []
	var rest: Array = []
	for i in near:
		if shore_hx.has(i):
			continue
		if spaced.all(func(j): return mh.centre[i].distance_to(mh.centre[j]) > mh.r * 2.0):
			spaced.append(i)
		else:
			rest.append(i)
	var hexes := spaced + rest
	# a wonder is wide and tall: the third site is never next to the army's hex, where there is a choice
	if hexes.size() > S_WONDER:
		for n in range(S_WONDER, hexes.size()):
			if mh.centre[hexes[n]].distance_to(c) > mh.r * 2.4:
				var was = hexes[S_WONDER]
				hexes[S_WONDER] = hexes[n]
				hexes[n] = was
				break
	# the first slots get a hex each; when there are too few hexes for all, the last hexes take two smaller pieces
	var whole := clampi(2 * hexes.size() - SLOTS, 0, hexes.size())
	var land: Array = []
	for n in whole:
		land.append({"hex": hexes[n], "sub": 0, "offset": Vector2.ZERO, "scale": 1.0, "shore": false, "yaw": 0.0})
	for sub in 2:
		for n in range(whole, hexes.size()):
			var off := Vector2(-0.075, -0.035) if sub == 0 else Vector2(0.075, 0.035)
			land.append({"hex": hexes[n], "sub": sub, "offset": off * (mh.r / 0.19), "scale": 0.62, "shore": false, "yaw": 0.0})
	var coast: Array = []
	for i in shore_hx:
		var d: Vector2 = water_dir[i]
		coast.append({"hex": i, "sub": 0, "offset": d * mh.r * 0.1, "scale": 0.9, "shore": true, "yaw": atan2(d.x, d.y)})
	return [land, coast]


## The pen lines along the edges of a part, or null for round and very fine ones.
static var _sketches := {}


static func _sketch(p: Dictionary) -> Mesh:
	var key := [p["mesh"], p["transform"]]
	if not _sketches.has(key):
		_sketches[key] = Cards.edges(p["mesh"], p["transform"])
	return _sketches[key]
