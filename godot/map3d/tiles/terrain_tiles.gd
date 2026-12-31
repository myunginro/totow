## Modular mini-hex terrain kit: a small set of parts, composed from data and drawn with MultiMesh.
## A terrain is a row in TERRAIN (colour + which props, how many). A hex is composed as: base + side pieces
## (cliffs, coast water-lines, beaches, rivers, road and rail arms, rotated per side) + scattered props.
## No class_name: load with preload("res://map3d/tiles/terrain_tiles.gd").
##
## Sides are MiniHex.neighbours order (bit d / index d): 0 E, 1 NE(-z), 2 NW, 3 W, 4 SW, 5 SE.
## A part's local origin is the hex centre on its top surface. Albedo is in vertex COLOR.
extends RefCounted

const MiniHexScript := preload("res://map3d/minihex.gd")
const Relief := preload("res://map3d/relief.gd")

const R := 0.19                        # MiniHex radius
const DRAW_R := R * 1.002              # closes seams
const A := DRAW_R * 0.8660254          # apothem: centre to side
const LEVEL_H := 0.075                 # MiniHex.LEVEL_H
const WATER_Y := -0.06                 # MiniHex.height() of water
const CLIFF_DROP := 0.03               # steps deeper than this get hachures and a rim line
const CORNER_SKEW := 0.57735           # tan 30

# overlay heights above the hex top (kept apart so they do not z-fight at map distances)
const Y_PATCH := 0.0012
const Y_MARK := 0.0024
const Y_COAST := 0.0030
const Y_RIVER := 0.0044
const Y_RIVER_IN := 0.0056
const Y_ROAD := 0.0070
const Y_ROAD_IN := 0.0084
const Y_BORDER := 0.0100

const INK := Color("#342a1d")
const INK_SOFT := Color("#6a5c45")
const PAPER := Color("#e6dcc0")
const EARTH := Color("#b09a74")
const WATER_INK := Color("#5f7478")

# ------------------------------------------------------------------ data
## scatter rows: [prop, min, max, min_scale, max_scale, spread]
## spread: "any" anywhere, "rim" away from the centre, "core" near the centre.
const TERRAIN := {
	"plains": {"ground": Color("#adb47b"), "scatter": [["field", 1, 2, 0.8, 1.15, "any"], ["tuft", 2, 5, 0.8, 1.1, "any"]]},
	"steppe": {"ground": Color("#c2a56d"), "scatter": [["dryline", 2, 3, 0.8, 1.2, "any"], ["speck", 2, 4, 0.8, 1.2, "any"], ["tuft", 0, 1, 0.7, 1.0, "any"]]},
	"forest": {"ground": Color("#738957"), "scatter": [["tree_pine", 3, 5, 0.75, 1.15, "any"], ["tree_round", 3, 5, 0.75, 1.1, "any"]]},
	"jungle": {"ground": Color("#4f6f5c"), "scatter": [["palm", 3, 5, 0.8, 1.15, "any"], ["tree_round", 4, 7, 0.8, 1.25, "any"], ["tuft", 1, 3, 1.0, 1.3, "any"]]},
	"hills": {"ground": Color("#a98c66"), "scatter": [["hill", 1, 1, 0.9, 1.25, "core"], ["hill", 0, 2, 0.55, 0.75, "rim"], ["rock", 0, 1, 0.6, 0.9, "rim"], ["tuft", 0, 2, 0.7, 1.0, "any"]]},
	"mountains": {"ground": Color("#99968d"), "scatter": [["peak", 1, 1, 0.85, 1.2, "core"], ["peak", 1, 2, 0.45, 0.65, "rim"], ["rock", 1, 3, 0.6, 1.1, "rim"]]},
	"marsh": {"ground": Color("#868c70"), "scatter": [["pool", 2, 4, 0.7, 1.15, "any"], ["reed", 4, 7, 0.8, 1.1, "any"]]},
	"urban": {"ground": Color("#b39986"), "scatter": [["plot", 4, 6, 0.8, 1.15, "any"]]},
	# water: no walls above it, sits at WATER_Y
	"sea": {"ground": Color("#aebfba"), "water": true, "scatter": [["wave", 0, 2, 0.8, 1.1, "any"]]},
	"deep": {"ground": Color("#a0b3b1"), "water": true, "scatter": [["wave", 0, 1, 0.8, 1.1, "any"]]},
	"ocean": {"ground": Color("#97aaab"), "water": true, "scatter": [["wave", 0, 1, 0.8, 1.2, "any"]]},
	"lake": {"ground": Color("#a9bfbf"), "water": true, "scatter": [["wave", 0, 1, 0.6, 0.9, "core"]]},
}

static var _cache := {}
static var _material: StandardMaterial3D


# ------------------------------------------------------------------ composing
static func is_water(terrain: String) -> bool:
	return TERRAIN.get(terrain, {}).get("water", false)


## A stable per-hex seed from its offset coordinates.
static func hex_seed(cell: Vector2i, salt: int = 0) -> int:
	return absi((cell.x * 73856093) ^ (cell.y * 19349663) ^ (salt * 83492791))


static func side_basis(d: int) -> Basis:
	return Basis(Vector3.UP, d * PI / 3.0)


## The parts of one hex, as an Array of [part_key, Transform3D relative to the hex centre on its top].
## info keys (all optional except terrain):
##   terrain: String   a TERRAIN key (unknown ones draw as plains)
##   seed: int         variation (use hex_seed(cell))
##   clear: bool       keep the centre and road lines free of props (for doodads, structures, armies)
##   road, rail: int   6-bit masks of connected sides
##   river: int        6-bit mask of sides the river runs along
##   coast: int        water hex only: sides touching land
##   beach: int        land hex only: sides touching water
##   drops: Array      6 floats, how far the neighbour across side d lies below this hex (<= 0 = none)
##   wear: int         road/rail damage, 0..2
static func compose(info: Dictionary) -> Array:
	var terrain: String = info.get("terrain", "plains")
	if not TERRAIN.has(terrain):
		terrain = "plains"
	var row: Dictionary = TERRAIN[terrain]
	var water: bool = row.get("water", false)
	var road: int = info.get("road", 0)
	var rail: int = info.get("rail", 0)
	var river: int = info.get("river", 0)
	var coast: int = info.get("coast", 0)
	var beach: int = info.get("beach", 0)
	var drops: Array = info.get("drops", [])
	var clear: bool = info.get("clear", false) or road != 0 or rail != 0
	var out: Array = [["base:" + terrain, Transform3D.IDENTITY]]

	for d in 6:
		var turn := Transform3D(side_basis(d), Vector3.ZERO)
		var drop: float = drops[d] if d < drops.size() else 0.0
		if not water and drop > 0.0005:
			var tall := Transform3D(side_basis(d) * Basis.from_scale(Vector3(1, drop / LEVEL_H, 1)), Vector3.ZERO)
			out.append(["wall", tall])
			if drop > CLIFF_DROP:
				out.append(["cliff", tall])
		if water and coast & (1 << d):
			out.append(["coast", turn])
			# the water-lines run on to the next side unless that side is land too (then they mitre)
			if not coast & (1 << ((d + 1) % 6)):
				out.append(["coast_tail_a", turn])
			if not coast & (1 << ((d + 5) % 6)):
				out.append(["coast_tail_b", turn])
		if info.get("skirts", false) and not water:
			out.append(["skirt:" + terrain, turn])
		if not water and beach & (1 << d):
			out.append(["beach", turn])
		if river & (1 << d) and drop <= CLIFF_DROP:     # across a real step only the lower hex draws the water
			pass      # rivers are drawn across the whole map by road_ribbons.gd

	var wear: int = clampi(info.get("wear", 0), 0, 2)
	for net in [["road", road], ["rail", rail]]:
		var mask: int = net[1]
		if mask == 0:
			continue
		var suffix := "" if wear == 0 else "_worn"
		for d in 6:
			if not mask & (1 << d):
				continue
			out.append([net[0] + "_arm" + suffix, Transform3D(side_basis(d), Vector3.ZERO)])
			var drop: float = drops[d] if d < drops.size() else 0.0
			if drop > 0.004:
				out.append([net[0] + "_step", Transform3D(side_basis(d) * Basis.from_scale(Vector3(1, drop / LEVEL_H, 1)), Vector3.ZERO)])
			if river & (1 << d):
				out.append(["bridge", Transform3D(side_basis(d), Vector3.ZERO)])
		out.append([net[0] + "_hub", Transform3D.IDENTITY])

	_scatter(out, row, info.get("seed", 0), clear, road | rail, river | coast | beach)
	return out


static func _scatter(out: Array, row: Dictionary, seed_: int, clear: bool, lines: int, edges: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 2654435761 + 97
	var used: Array[Vector2] = []
	for s in row["scatter"]:
		var n := rng.randi_range(s[1], s[2])
		for _i in n:
			var sc := rng.randf_range(s[3], s[4])
			var best := Vector2.INF
			var best_gap := -1.0
			# best of a few tries: keeps props spread without rejecting any
			for _t in 7:
				var p := _spot(rng, s[5], clear)
				if p == Vector2.INF:
					continue
				var bad := false
				for d in 6:
					var nrm := Vector2(cos(-d * PI / 3.0), sin(-d * PI / 3.0))
					if edges & (1 << d) and p.dot(nrm) > A - 0.05:
						bad = true
					if lines & (1 << d) and p.dot(nrm) > 0.0 and absf(p.cross(nrm)) < 0.045:
						bad = true
				if bad:
					continue
				var gap := 1.0
				for q in used:
					gap = minf(gap, p.distance_to(q))
				if gap > best_gap:
					best_gap = gap
					best = p
			if best == Vector2.INF:
				continue
			used.append(best)
			var yaw := rng.randf_range(-0.25, 0.25)
			if s[0] in ["rock", "plot"]:
				yaw = rng.randi_range(0, 5) * PI / 3.0 + rng.randf_range(-0.1, 0.1)
			var basis := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * sc * (0.65 if clear else 1.0))
			out.append([s[0], Transform3D(basis, Vector3(best.x, 0.0, best.y))])


static func _spot(rng: RandomNumberGenerator, spread: String, clear: bool) -> Vector2:
	if clear:
		if spread == "core":
			return Vector2.INF
		# the six corners are never crossed by road arms and leave the middle open
		var a := deg_to_rad(30.0 + 60.0 * rng.randi_range(0, 5) + rng.randf_range(-7.0, 7.0))
		return Vector2(cos(a), sin(a)) * rng.randf_range(0.115, 0.145)
	var ang := rng.randf() * TAU
	var lo := 0.0
	var hi := 0.135
	if spread == "core":
		hi = 0.035
	elif spread == "rim":
		lo = 0.09
	return Vector2(cos(ang), sin(ang)) * sqrt(rng.randf_range(lo * lo, hi * hi))


# ------------------------------------------------------------------ batching to MultiMesh
## Add one composed hex to a batch. origin = hex centre on its top surface; hex = the MiniHex index.
static func add_hex(batch: Dictionary, parts: Array, origin: Vector3, hex: int) -> void:
	for p in parts:
		var key: String = p[0]
		if not batch.has(key):
			batch[key] = {"xforms": [], "hexes": PackedInt32Array()}
		var t: Transform3D = p[1]
		t.origin += origin
		batch[key]["xforms"].append(t)
		batch[key]["hexes"].append(hex)


## One MultiMeshInstance3D per part, each with meta "hexes" (instance -> MiniHex index).
## Custom data is (fog, owner r, g, b) as fx/tile.gdshader reads it, starting (1, 0, 0, 0): in sight, unowned.
## Instance colours are on and must stay white: Godot multiplies them into the vertex colour, and the Compatibility
## renderer draws vertex colours black on a MultiMesh that has custom data but no colours.
static func build_batch(batch: Dictionary, material: Material = null) -> Node3D:
	var root := Node3D.new()
	for key in batch:
		var xs: Array = batch[key]["xforms"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = part_mesh(key)
		mm.instance_count = xs.size()
		for i in xs.size():
			mm.set_instance_transform(i, xs[i])
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(1, 0, 0, 0))
		var mi := MultiMeshInstance3D.new()
		mi.name = String(key).replace(":", "_")
		mi.multimesh = mm
		if material != null:
			mi.material_override = material
		mi.set_meta("part", key)
		mi.set_meta("hexes", batch[key]["hexes"])
		root.add_child(mi)
	return root


## Per-hex fog and owner tint for a built batch. fog: MiniHex.fog() values 0/1/2 (empty = all in sight).
## owners: hex index -> Color (hexes left out, or black, are unowned).
static func update_instances(root: Node3D, fog := PackedByteArray(), owners: Dictionary = {}) -> void:
	for mi in root.get_children():
		var hexes: PackedInt32Array = mi.get_meta("hexes")
		var mm: MultiMesh = mi.multimesh
		for i in hexes.size():
			var h := hexes[i]
			var c: Color = owners.get(h, Color.BLACK)
			mm.set_instance_custom_data(i, Color(fog[h] / 2.0 if h < fog.size() else 1.0, c.r, c.g, c.b))


## The whole map from a MiniHex. road, rail: Dictionary mini-hex index (of this mh) -> wear.
## clear: Dictionary index -> true for hexes that will carry a structure or an army.
static func compose_map(mh, state, road: Dictionary = {}, rail: Dictionary = {}, clear: Dictionary = {}) -> Dictionary:
	var batch := {}
	for i in mh.keys.size():
		var cell: Vector2i = mh.keys[i]
		var wet: bool = mh.water[i] == 1
		var terrain := _terrain_of(mh, state, i)
		var h: float = mh.height(i)
		var nb: Array = MiniHexScript.neighbours(cell)
		var info := {"terrain": terrain, "seed": hex_seed(cell), "clear": clear.has(i)}
		var drops := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		var coast := 0
		var beach := 0
		var river := 0
		var rm := 0
		var lm := 0
		var wear := 0
		for d in 6:
			var j: int = mh.index.get(nb[d], -1)
			if j < 0:
				drops[d] = h - WATER_Y       # the edge of the grid
				continue
			var jwet: bool = mh.water[j] == 1
			drops[d] = h - mh.height(j)
			if wet and not jwet:
				coast |= 1 << d
			if not wet and jwet:
				beach |= 1 << d
			if not wet and not jwet and mh.tid[i] != mh.tid[j] and not state.rivers.is_empty() \
					and state.rivers.has(Terrain.ekey(mh.tid[i], mh.tid[j])):
				river |= 1 << d
			if road.has(i) and road.has(j) and not _short_cut(mh, road, i, j, d):
				rm |= 1 << d
				wear = maxi(wear, int(road[i]))
			if rail.has(i) and rail.has(j) and not _short_cut(mh, rail, i, j, d):
				lm |= 1 << d
				wear = maxi(wear, int(rail[i]))
		if mh.smooth:
			drops = []      # elevation mode: every side has a riser that the shader stretches down to the neighbour
		info.merge({"skirts": mh.smooth and not wet, "drops": drops, "coast": coast, "beach": beach, "river": river, "road": rm, "rail": lm, "wear": wear})
		var c: Vector2 = mh.centre[i]
		var parts := compose(info)
		if mh.smooth:       # the ridge geometry (map3d/ridges.gd) stands in for the cones
			parts = parts.filter(func(q): return q[0] != "peak")
		add_hex(batch, parts, Vector3(c.x, h, c.y), i)
	return batch


## Three road hexes in a triangle would draw a triangle: leave out its third-axis side (the other two still join them).
static func _short_cut(mh, net: Dictionary, i: int, j: int, d: int) -> bool:
	if d % 3 != 2:
		return false
	var nb: Array = MiniHexScript.neighbours(mh.keys[i])
	for e in [(d + 1) % 6, (d + 5) % 6]:
		var k: int = mh.index.get(nb[e], -1)
		if k >= 0 and k != j and net.has(k):
			return true
	return false


static func _terrain_of(mh, state, i: int) -> String:
	if mh.water[i] == 0:
		return state.TT.get(mh.tid[i], "plains")
	var om = mh.om
	if om == null:
		return "sea"
	var id: int = mh.rid[i]
	if id < 0:
		return "ocean"
	if om.is_sea[id]:
		return "deep" if state.seas[om.names[id]]["far"] else "sea"
	return "lake"


# ------------------------------------------------------------------ parts
## Plain vertex-colour material for previews; the game overrides it with its own tile shader.
static func placeholder_material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 1.0
		_material.metallic_specular = 0.0
		_material.cull_mode = BaseMaterial3D.CULL_BACK
	return _material


static func part_mesh(key: String) -> Mesh:
	if _cache.has(key):
		return _cache[key]
	var g := Geo.new()
	if key.begins_with("base:"):
		_base(g, TERRAIN[key.substr(5)])
	elif key.begins_with("skirt:"):
		_skirt(g, TERRAIN[key.substr(6)]["ground"])
	else:
		match key:
			"wall": _wall(g)
			"cliff": _cliff(g)
			"coast": _coast(g)
			"coast_tail_a": _coast_tail(g, 1)
			"coast_tail_b": _coast_tail(g, -1)
			"beach": _beach(g)
			"river": _river(g)
			"road_arm": _road_arm(g, false)
			"road_arm_worn": _road_arm(g, true)
			"road_hub": _road_hub(g)
			"road_step": _net_step(g, Color("#a4553a"), 0.016)
			"rail_arm": _rail_arm(g, false)
			"rail_arm_worn": _rail_arm(g, true)
			"rail_hub": g.disc(Vector2.ZERO, 0.014, 8, Y_ROAD_IN + 0.0006, INK)
			"rail_step": _net_step(g, INK, 0.012)
			"bridge": _bridge(g)
			"tree_round": _tree_round(g)
			"tree_pine": _tree_pine(g)
			"palm": _palm(g)
			"rock": _rock(g)
			"peak": _peak(g)
			"hill": _hill(g)
			"tuft": _tuft(g)
			"reed": _reed(g)
			"pool": _pool(g)
			"field": _field(g)
			"plot": _plot(g)
			"speck": _speck(g)
			"dryline": _dryline(g)
			"wave": _wave(g)
			_:
				push_error("unknown terrain part: " + key)
	var m := g.mesh()
	if m.get_surface_count() > 0:
		m.surface_set_material(0, placeholder_material())
	_cache[key] = m
	return m


## Collects flat-shaded, vertex-coloured triangles; winding is fixed up from the wanted normal.
class Geo:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()

	func tri(a: Vector3, b: Vector3, d: Vector3, col: Color, out: Vector3 = Vector3.UP) -> void:
		var x := (b - a).cross(d - a)
		if x.length_squared() < 1e-14:
			return
		if x.dot(out) > 0.0:         # Godot's front faces are clockwise
			var t := b
			b = d
			d = t
		else:
			x = -x
		var nn := -x.normalized()
		nn = -nn if nn.dot(out) < 0.0 else nn
		for p in [a, b, d]:
			v.append(p)
			n.append(nn)
			c.append(col)

	func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, out: Vector3 = Vector3.UP) -> void:
		tri(a, b, d, col, out)
		tri(a, d, e, col, out)

	func flat(a: Vector2, b: Vector2, d: Vector2, e: Vector2, y: float, col: Color) -> void:
		quad(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(d.x, y, d.y), Vector3(e.x, y, e.y), col)

	## A flat pen stroke; taper narrows the far end.
	func stroke(a: Vector2, b: Vector2, w: float, y: float, col: Color, taper: float = 1.0) -> void:
		var d := b - a
		if d.length() < 1e-5:
			return
		var p := Vector2(-d.y, d.x).normalized() * w * 0.5
		flat(a + p, b + p * taper, b - p * taper, a - p, y, col)

	func line(pts: Array, w: float, y: float, col: Color) -> void:
		for i in pts.size() - 1:
			stroke(pts[i], pts[i + 1], w, y, col)

	func disc(at: Vector2, rad: float, seg: int, y: float, col: Color, squash: float = 1.0) -> void:
		for i in seg:
			var a := TAU * i / seg
			var b := TAU * (i + 1) / seg
			tri(Vector3(at.x, y, at.y), Vector3(at.x + cos(a) * rad, y, at.y + sin(a) * rad * squash),
				Vector3(at.x + cos(b) * rad, y, at.y + sin(b) * rad * squash), col)

	## A cone or frustum with a lit side (north-west) and a shaded side.
	func cone(base: Vector3, r0: float, r1: float, h: float, seg: int, col: Color) -> void:
		var top := base + Vector3(0, h, 0)
		for i in seg:
			var a := TAU * i / seg
			var b := TAU * (i + 1) / seg
			var m := (a + b) * 0.5
			var out := Vector3(cos(m), r0 / maxf(h, 0.001) * 0.5, sin(m))
			var lit := clampf(0.5 - 0.5 * (cos(m) * 0.8 + sin(m) * 0.6), 0.0, 1.0)
			var cc := col.darkened(0.22).lerp(col.lightened(0.14), lit)
			var p := base + Vector3(cos(a), 0, sin(a)) * r0
			var q := base + Vector3(cos(b), 0, sin(b)) * r0
			if r1 <= 0.0:
				tri(p, q, top, cc, out)
			else:
				var s := top + Vector3(cos(b), 0, sin(b)) * r1
				var t := top + Vector3(cos(a), 0, sin(a)) * r1
				quad(p, q, s, t, cc, out)
				tri(top, t, s, col.lightened(0.1))

	func mesh() -> ArrayMesh:
		var m := ArrayMesh.new()
		if v.is_empty():
			return m
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


static func _corner(k: int, rad: float = DRAW_R) -> Vector2:
	var a := deg_to_rad(-30.0 + 60.0 * k)
	return Vector2(cos(a), sin(a)) * rad


static func _v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## Hex top with a faint printed grid line. Walls are separate side parts, so flat ground costs 18 triangles.
static func _base(g: Geo, row: Dictionary) -> void:
	var col: Color = row["ground"]
	var water: bool = row.get("water", false)
	var edge := col.lerp(INK_SOFT, 0.20 if water else 0.42)
	var rin := DRAW_R - (0.0035 if water else 0.0055)
	var flat := DRAW_R * Relief.PLATEAU        # where the elevation mode starts to bend the top
	for k in 6:
		g.tri(Vector3.ZERO, _v3(_corner(k, flat), 0), _v3(_corner(k + 1, flat), 0), col)
		g.flat(_corner(k, flat), _corner(k, rin), _corner(k + 1, rin), _corner(k + 1, flat), 0.0, col)
		g.flat(_corner(k, rin), _corner(k), _corner(k + 1), _corner(k + 1, rin), 0.0, edge)


## Side 0: the plain earth wall under the edge, one level deep; scale y for other drops.
static func _wall(g: Geo) -> void:
	var half := DRAW_R * 0.5
	g.quad(Vector3(A, 0, -half), Vector3(A, 0, half), Vector3(A, -LEVEL_H, half), Vector3(A, -LEVEL_H, -half), EARTH.darkened(0.08), Vector3.RIGHT)


## Side 0, elevation mode. Both heights are markers: the tile shader lifts the top (just under 0) to this hex's rim
## and moves the bottom (-1) to the neighbour's.
static func _skirt(g: Geo, ground: Color) -> void:
	var half := DRAW_R * 0.5
	g.quad(Vector3(A, -0.0008, -half), Vector3(A, -0.0008, half), Vector3(A, -1.0, half), Vector3(A, -1.0, -half), ground.lerp(EARTH, 0.3), Vector3.RIGHT)


## Side 0, for real height steps: hachures down the wall and a heavy rim line. One level deep like the wall.
static func _cliff(g: Geo) -> void:
	var x := A + 0.0012
	var half := DRAW_R * 0.5
	var n := 9
	var ink := INK.lerp(EARTH, 0.22)
	for i in n:
		var z := -half + DRAW_R * (i + 0.5) / n
		var len_: float = LEVEL_H * [0.80, 0.45, 0.62][i % 3]
		var w := DRAW_R / n * 0.24
		g.tri(Vector3(x, -0.004, z - w), Vector3(x, -0.004, z + w), Vector3(x, -len_, z), ink, Vector3.RIGHT)
	g.stroke(Vector2(A - 0.0045, -half), Vector2(A - 0.0045, half), 0.008, Y_MARK, INK)


## The two ends of a line parallel to side 0, inset t, mitred to the corner bisectors.
static func _inset_ends(t: float) -> Array:
	var x := A - t
	return [Vector2(x, -x * CORNER_SKEW), Vector2(x, x * CORNER_SKEW)]


const COAST_LINES := [[0.0045, 0.009, 0.0], [0.024, 0.0045, 0.18], [0.043, 0.003, 0.45]]     # inset, width, fade


## Water hex, side 0 is land: an inked shoreline and two fainter water-lines echoing it.
static func _coast(g: Geo) -> void:
	for l in COAST_LINES:
		var e := _inset_ends(l[0])
		var col: Color = INK if l[2] == 0.0 else WATER_INK.lerp(TERRAIN["sea"]["ground"], l[2])
		g.stroke(e[0], e[1], l[1], Y_COAST, col)


## Runs the water-lines on from the bisector to the next side (s = +1: the +z end, -1: the -z end).
static func _coast_tail(g: Geo, s: int) -> void:
	# side 0 is x = A; its neighbour across the +z end is side 5, whose outward normal is at +60 degrees
	for l in COAST_LINES:
		var t: float = l[0]
		var x := A - t
		var a := Vector2(x, s * x * CORNER_SKEW)
		var b := Vector2(x, s * (2.0 * A - x) * CORNER_SKEW)    # where x meets the neighbouring side
		var col: Color = INK if l[2] == 0.0 else WATER_INK.lerp(TERRAIN["sea"]["ground"], l[2])
		g.stroke(a, b, l[1], Y_COAST, col)


## Land hex, side 0 is water: a sand rim and ink edge.
static func _beach(g: Geo) -> void:
	var half := DRAW_R * 0.5
	g.flat(Vector2(A - 0.022, -half + 0.0127), Vector2(A, -half), Vector2(A, half), Vector2(A - 0.022, half - 0.0127), Y_PATCH + 0.0004, PAPER.lerp(EARTH, 0.25))
	g.stroke(Vector2(A - 0.0035, -half), Vector2(A - 0.0035, half), 0.007, Y_COAST, INK)


## This hex's half of a river running along side 0.
static func _river(g: Geo) -> void:
	var bank := _inset_ends(0.033)
	var water := _inset_ends(0.027)
	var edge := _inset_ends(0.0)
	g.flat(edge[0], edge[1], bank[1], bank[0], Y_RIVER, Color("#4b6470"))
	g.flat(edge[0], edge[1], water[1], water[0], Y_RIVER_IN, Color("#7fa9bd"))


static func _road_arm(g: Geo, worn: bool) -> void:
	var fill := Color("#a4553a")
	if not worn:
		g.stroke(Vector2.ZERO, Vector2(A, 0), 0.030, Y_ROAD, INK)
		g.stroke(Vector2.ZERO, Vector2(A, 0), 0.016, Y_ROAD_IN, fill)
		return
	for i in 3:
		var x0 := A * (i + 0.12) / 3.0
		var x1 := A * (i + 0.7) / 3.0
		g.stroke(Vector2(x0, 0.004 * (i - 1)), Vector2(x1, 0.004 * (i - 1)), 0.020, Y_ROAD, INK_SOFT)


static func _road_hub(g: Geo) -> void:
	g.disc(Vector2.ZERO, 0.015, 8, Y_ROAD, INK)
	g.disc(Vector2.ZERO, 0.008, 8, Y_ROAD_IN + 0.0003, Color("#a4553a"))


static func _rail_arm(g: Geo, worn: bool) -> void:
	var y := Y_ROAD_IN + 0.0006
	g.stroke(Vector2.ZERO, Vector2(A * (0.35 if worn else 1.0), 0), 0.012, y, INK)
	if worn:
		g.stroke(Vector2(A * 0.65, 0.008), Vector2(A, 0), 0.012, y, INK)
	for i in 4:
		var x := A * (i + 0.5) / 4.0
		g.stroke(Vector2(x, -0.022), Vector2(x, 0.022), 0.007, y, INK)


## The line running down the wall of side 0, one level deep; scale y for other drops.
static func _net_step(g: Geo, col: Color, w: float) -> void:
	var x := A + 0.0026
	g.quad(Vector3(x, 0.006, -w / 2), Vector3(x, 0.006, w / 2), Vector3(x, -LEVEL_H, w / 2), Vector3(x, -LEVEL_H, -w / 2), col, Vector3.RIGHT)


## Deck across the river at side 0 (this hex's half).
static func _bridge(g: Geo) -> void:
	var y := Y_ROAD_IN + 0.0016
	g.flat(Vector2(A - 0.036, -0.022), Vector2(A, -0.022), Vector2(A, 0.022), Vector2(A - 0.036, 0.022), y, PAPER)
	for s in [-1.0, 1.0]:
		g.stroke(Vector2(A - 0.042, s * 0.028), Vector2(A - 0.034, s * 0.022), 0.006, y + 0.001, INK)
		g.stroke(Vector2(A - 0.036, s * 0.022), Vector2(A, s * 0.022), 0.008, y + 0.001, INK)


static func _shadow(g: Geo, rad: float) -> void:
	g.disc(Vector2(rad * 0.45, rad * 0.3), rad, 6, Y_MARK, Color("#5d6044"), 0.8)


static func _tree_pine(g: Geo) -> void:
	_shadow(g, 0.026)
	g.cone(Vector3(0, 0.004, 0), 0.027, 0.0, 0.050, 6, Color("#3f5736"))
	g.cone(Vector3(0, 0.028, 0), 0.019, 0.0, 0.040, 6, Color("#4c663c"))


static func _tree_round(g: Geo) -> void:
	_shadow(g, 0.028)
	var col := Color("#57703e")
	g.cone(Vector3(0, 0.006, 0), 0.017, 0.029, 0.018, 7, col.darkened(0.12))
	g.cone(Vector3(0, 0.024, 0), 0.029, 0.0, 0.019, 7, col)


static func _palm(g: Geo) -> void:
	_shadow(g, 0.022)
	g.cone(Vector3(0, 0, 0), 0.006, 0.004, 0.050, 4, Color("#7d6645"))
	var top := Vector3(0.004, 0.052, 0)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-dir.z, 0, dir.x) * 0.012
		var mid := top + dir * 0.022 + Vector3(0, 0.008, 0)
		var tip := top + dir * 0.044 - Vector3(0, 0.010, 0)
		var col := Color("#4a7047") if i % 2 == 0 else Color("#38593c")
		for p in [[top, mid + side, mid - side], [mid + side, tip, mid - side]]:
			g.tri(p[0], p[1], p[2], col, Vector3.UP)
			g.tri(p[0], p[1], p[2], col.darkened(0.25), Vector3.DOWN)


static func _rock(g: Geo) -> void:
	g.cone(Vector3.ZERO, 0.022, 0.009, 0.018, 5, Color("#837c6e"))
	g.stroke(Vector2(0.006, 0.020), Vector2(0.028, 0.010), 0.004, Y_MARK, INK_SOFT)


## An irregular peak with inked ridges, hachures on the shaded flank and a paper-white cap.
static func _peak(g: Geo) -> void:
	var apex := Vector3(-0.006, 0.135, -0.004)
	var rim: Array = []
	var radii := [0.098, 0.072, 0.092, 0.080, 0.100, 0.070, 0.088]
	for i in 7:
		var a := TAU * i / 7.0 + 0.25
		rim.append(Vector3(cos(a) * radii[i], 0.0, sin(a) * radii[i]))
	var rock := Color("#8e8a80")
	for i in 7:
		var p: Vector3 = rim[i]
		var q: Vector3 = rim[(i + 1) % 7]
		var m := (p + q) * 0.5
		var out := Vector3(m.x, 0.06, m.z).normalized()
		var lit := clampf(0.5 - 0.5 * (out.x * 0.85 + out.z * 0.5), 0.0, 1.0)
		var cc := rock.darkened(0.28).lerp(rock.lightened(0.28), lit)
		var pm := p.lerp(apex, 0.62)
		var qm := q.lerp(apex, 0.68)
		g.quad(p, q, qm, pm, cc, out)
		g.tri(pm, qm, apex, PAPER.lerp(cc, 0.3), out)
		# ridge line: a thin ink sliver along the edge from foot to apex
		var side := Vector3(-p.z, 0, p.x).normalized() * 0.0028
		var lift := Vector3(p.x, 0.02, p.z).normalized() * 0.0012
		g.tri(p + side + lift, p - side + lift, apex + lift, INK, Vector3(p.x, 0.05, p.z))
		if lit < 0.45:
			for k in 3:
				var u := 0.25 + 0.25 * k
				var a0 := pm.lerp(qm, u)
				var a1 := p.lerp(q, u)
				var w := (q - p).normalized() * 0.0030
				var off := out * 0.0012
				g.tri(a0 - w + off, a0 + w + off, a0.lerp(a1, 0.75) + off, INK_SOFT, out)
	for i in 7:
		var p: Vector3 = rim[i]
		var q: Vector3 = rim[(i + 1) % 7]
		g.stroke(Vector2(p.x, p.z), Vector2(q.x, q.z), 0.004, Y_MARK, INK_SOFT)


## A low swell drawn like a survey hill: stacked contour rings.
static func _hill(g: Geo) -> void:
	var seg := 10
	var rings := [[0.092, 0.0], [0.070, 0.017], [0.045, 0.031], [0.018, 0.041]]
	var col := Color("#a18460")
	var at := func(r: int, i: int) -> Vector3:
		var a := TAU * i / seg
		var rad: float = rings[r][0] * (1.0 + 0.10 * sin(a * 3.0 + r))
		return Vector3(cos(a) * rad, rings[r][1], sin(a) * rad * 0.82)
	for r in 3:
		for i in seg:
			var p: Vector3 = at.call(r, i)
			var q: Vector3 = at.call(r, i + 1)
			var s: Vector3 = at.call(r + 1, i + 1)
			var t: Vector3 = at.call(r + 1, i)
			var out := Vector3(p.x + q.x, 0.1, p.z + q.z).normalized()
			var lit := clampf(0.5 - 0.5 * (out.x * 0.8 + out.z * 0.6), 0.0, 1.0)
			var cc := col.darkened(0.22).lerp(col.lightened(0.10), lit)
			# the lower fifth of each slope is the contour line
			var p1 := p.lerp(t, 0.16)
			var q1 := q.lerp(s, 0.16)
			g.quad(p, q, q1, p1, INK_SOFT.lerp(cc, 0.15), out)
			g.quad(p1, q1, s, t, cc, out)
	for i in seg:
		g.tri(Vector3(0, 0.044, 0), at.call(3, i), at.call(3, i + 1), col.lightened(0.06))


static func _tuft(g: Geo) -> void:
	for i in 3:
		var x := (i - 1) * 0.010
		var h := 0.022 if i == 1 else 0.016
		g.stroke(Vector2(x, 0.008), Vector2(x * 1.7, 0.008 - h), 0.0042, Y_MARK, Color("#706b45"), 0.3)


static func _reed(g: Geo) -> void:
	g.stroke(Vector2(-0.022, 0.006), Vector2(0.022, 0.006), 0.0042, Y_MARK, INK_SOFT)
	for i in 3:
		var x := (i - 1) * 0.011
		g.cone(Vector3(x, 0, 0), 0.0034, 0.0, 0.030 if i == 1 else 0.022, 3, Color("#5f6440"))


static func _pool(g: Geo) -> void:
	g.disc(Vector2.ZERO, 0.036, 9, Y_PATCH, Color("#5f7c7b"), 0.55)
	g.disc(Vector2(-0.001, 0.001), 0.030, 9, Y_PATCH + 0.0008, Color("#89a6a3"), 0.5)
	g.stroke(Vector2(-0.016, 0.002), Vector2(0.008, 0.002), 0.003, Y_MARK, WATER_INK)


## A ploughed field: an off-square parcel with furrows.
static func _field(g: Geo) -> void:
	var a := Vector2(-0.047, -0.030)
	var b := Vector2(0.044, -0.036)
	var c := Vector2(0.050, 0.028)
	var d := Vector2(-0.040, 0.034)
	g.flat(a, b, c, d, Y_PATCH, Color("#c2b67e"))
	for p in [[a, b], [b, c], [c, d], [d, a]]:
		g.stroke(p[0], p[1], 0.003, Y_MARK, INK_SOFT)
	for i in 4:
		var t := (i + 1) / 5.0
		g.stroke(a.lerp(d, t).lerp(b.lerp(c, t), 0.06), a.lerp(d, t).lerp(b.lerp(c, t), 0.94), 0.0022, Y_MARK, Color("#948858"))


## A built-up lot as survey maps print them (ground only: buildings belong to the structures kit).
static func _plot(g: Geo) -> void:
	var a := Vector2(-0.030, -0.021)
	var b := Vector2(0.030, -0.021)
	var c := Vector2(0.030, 0.021)
	var d := Vector2(-0.030, 0.021)
	g.flat(a, b, c, d, Y_PATCH + 0.0005, Color("#b47e66"))
	for p in [[a, b], [b, c], [c, d], [d, a]]:
		g.stroke(p[0], p[1], 0.0035, Y_MARK, INK_SOFT)
	for i in 4:
		var x := -0.022 + i * 0.014
		g.stroke(Vector2(x, 0.016), Vector2(x + 0.012, -0.016), 0.0022, Y_MARK, Color("#7d503f"))


static func _speck(g: Geo) -> void:
	for p in [Vector2(-0.018, 0.004), Vector2(0.002, -0.012), Vector2(0.017, 0.008), Vector2(-0.002, 0.014)]:
		g.disc(p, 0.0034, 5, Y_MARK, Color("#856839"))


static func _dryline(g: Geo) -> void:
	g.line([Vector2(-0.040, 0.004), Vector2(-0.014, -0.004), Vector2(0.012, 0.0), Vector2(0.040, -0.006)], 0.0036, Y_MARK, Color("#93753f"))


static func _wave(g: Geo) -> void:
	var col := WATER_INK.lerp(Color("#aebfba"), 0.25)
	g.line([Vector2(-0.034, 0.004), Vector2(-0.017, -0.005), Vector2(0.0, 0.004), Vector2(0.017, -0.005), Vector2(0.034, 0.004)], 0.0036, Y_COAST - 0.001, col)


# ------------------------------------------------------------------ borders
## Territory and region outlines and owner edging for the whole map, as one mesh (rebuild when owners change).
## Pass the fog values (MiniHex.fog) to leave out unexplored land. The surface has its own unshaded material.
static func border_mesh(mh, state, fog := PackedByteArray()) -> ArrayMesh:
	var g := Geo.new()
	for i in mh.keys.size():
		if mh.water[i] == 1 or (fog.size() > i and fog[i] == 0):
			continue
		var nb: Array = MiniHexScript.neighbours(mh.keys[i])
		var mine := _holding(mh, state, i)
		var own := _owner(state, mine)
		var front := 0      # owner frontier (another owner, or the coast)
		var region := 0     # region outline
		var terr := 0       # territory outline inside a region
		var river := 0      # sides where the river is the line
		for d in 6:
			var j: int = mh.index.get(nb[d], -1)
			if j < 0 or mh.water[j] == 1:
				front |= 1 << d
				continue
			if mh.tid[j] != mh.tid[i] and not state.rivers.is_empty() and state.rivers.has(Terrain.ekey(mh.tid[i], mh.tid[j])):
				river |= 1 << d
			var other := _holding(mh, state, j)
			if other != mine:
				region |= 1 << d
				if _owner(state, other) != own:
					front |= 1 << d
			elif mh.tid[j] != mh.tid[i]:
				terr |= 1 << d
		var c: Vector2 = mh.centre[i]
		var at := Vector3(c.x, mh.height(i), c.y)
		var first := g.v.size()
		for d in 6:
			if own >= 0 and front & (1 << d):
				var col: Color = state.players[own].color
				var t0 := 0.034 if river & (1 << d) else 0.008      # edging runs beside a river, not over it
				_band(g, at, d, front, t0, t0 + 0.024, Y_BORDER, Color(col.darkened(0.08), 0.82))
				_band(g, at, d, front, t0 + 0.024, t0 + 0.038, Y_BORDER, Color(col, 0.35))
			if region & (1 << d) and not river & (1 << d):
				_band(g, at, d, region, 0.0, 0.008, Y_BORDER + 0.0012, INK)
			if terr & (1 << d) and not river & (1 << d):
				_band(g, at, d, terr, 0.0, 0.0065, Y_BORDER + 0.0012, Color(INK, 0.75))
		if mh.smooth:       # the outlines lie on this hex's own ground, not on whatever is across the line
			for k in range(first, g.v.size()):
				var q: Vector3 = g.v[k]
				q.y += mh.ground(i, Vector2(q.x, q.z)) - at.y + 0.002
				g.v[k] = q
	var m := g.mesh()
	if m.get_surface_count() > 0:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.surface_set_material(0, mat)
	return m


## A strip of side d from inset t0 to t1, mitred with the other sides in the mask and run on where alone.
static func _band(g: Geo, at: Vector3, d: int, mask: int, t0: float, t1: float, y: float, col: Color) -> void:
	var pts: Array = []
	for t in [t0, t1]:
		var x: float = A - t
		var za := -x * CORNER_SKEW if mask & (1 << ((d + 1) % 6)) else -(2.0 * A - x) * CORNER_SKEW
		var zb := x * CORNER_SKEW if mask & (1 << ((d + 5) % 6)) else (2.0 * A - x) * CORNER_SKEW
		pts.append([Vector2(x, za), Vector2(x, zb)])
	var turn := -d * PI / 3.0
	var o := Vector2(at.x, at.z)
	g.flat(pts[0][0].rotated(turn) + o, pts[0][1].rotated(turn) + o, pts[1][1].rotated(turn) + o, pts[1][0].rotated(turn) + o, at.y + y, col)


static func _holding(mh, state, i: int) -> String:
	var t: String = mh.tid[i]
	if not state.T.is_empty() and state.T.has(t):
		return state.T[t]["h"]
	return str(mh.rid[i])


static func _owner(state, holding: String) -> int:
	var r: Dictionary = state.regions.get(holding, {})
	return int(r["owner"]) if not r.is_empty() and r.get("owner") != null else -1
