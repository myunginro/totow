## Sculpted hex terrain pieces: a modelled ground, cut-earth sides and 3D props, painted in vertex colour.
## No class_name: load with preload("res://map3d/tiles/hex_piece.gd").
##
## Same hex as terrain_tiles.gd: pointy-top, R = 0.19, side 0 faces +X, origin = hex centre on the top surface.
## Every rim point is at y = 0, so tiles join whatever their variant or rotation.
## compose() returns [part_key, Transform3D] pairs as terrain_tiles.compose does, so terrain_tiles.add_hex works.
##
## One terrain so far: temperate countryside ("plains"), described by the LAYOUTS and palette below.
## Variants: 0 meadow with a knoll and copse, 1 farmland, 2 rough pasture.
extends RefCounted

const Materials := preload("res://map3d/fx/materials.gd")
const SHADER := preload("res://map3d/fx/tile_sculpt.gdshader")

const R := 0.19
const DRAW_R := R * 1.002
const A := DRAW_R * 0.8660254
const DEPTH := 0.075
const GROUND_N := 9                       # subdivisions per side: 6 * n * n triangles
const LIGHT_DIR := Vector3(-0.62, 0.70, -0.35)     # the painted light: upper north-west
const VARIANTS := 3

# ------------------------------------------------------------------ palette (countryside)
const BASE := Color("#b2a96f")            # the one colour every rim shares
const MEADOW := Color("#979c62")
const MEADOW_DEEP := Color("#7f8956")
const STRAW := Color("#c9b77a")
const BARE := Color("#a98d62")
const SHADE := Color("#4f5538")
const SOIL := Color("#a88259")
const SOIL_DARK := Color("#80634a")
const SUBSOIL := Color("#c6a474")
const STONE := Color("#aa9d82")
const STONE_DARK := Color("#83765d")
const MOSS := Color("#979453")
const BARK := Color("#6b523a")
const LEAF_LIT := Color("#adb066")
const LEAF_MID := Color("#7a894c")
const LEAF_DEEP := Color("#4a5d42")
const WHEAT := Color("#d3b263")
const WHEAT_DARK := Color("#a08345")

# ------------------------------------------------------------------ data
## props: [kind, x, z, scale, contact radius, contact strength]; kinds "tree" and "tuft" are picked by seed.
## ground: parts laid on the ground, modelled for this variant.
## humps: [x, z, height, radius]
const LAYOUTS := [
	{
		"ground": ["track0"],
		"humps": [[-0.045, -0.040, 0.022, 0.075], [0.075, 0.055, 0.007, 0.055]],
		"props": [
			["tree_a", -0.062, -0.030, 1.05, 0.040, 0.75], ["tree_b", -0.020, -0.082, 1.0, 0.036, 0.7],
			["tree_c", -0.088, -0.078, 0.88, 0.032, 0.6], ["bush", -0.020, -0.042, 1.0, 0.026, 0.6],
			["poplar", 0.028, -0.085, 0.92, 0.022, 0.6], ["bush", -0.098, -0.008, 0.95, 0.024, 0.6],
			["bush", 0.012, -0.012, 0.7, 0.019, 0.5], ["tree_c", 0.100, -0.040, 0.72, 0.028, 0.6],
			["bush", 0.112, -0.012, 0.65, 0.018, 0.5], ["rock_small", 0.085, 0.045, 1.0, 0.016, 0.5],
			["rock_small", -0.085, 0.105, 0.7, 0.012, 0.4],
			["tuft", -0.11, 0.030, 1.0, 0, 0], ["tuft", -0.055, 0.010, 0.85, 0, 0], ["tuft", 0.050, -0.045, 1.0, 0, 0],
			["tuft", 0.125, 0.040, 0.9, 0, 0], ["tuft", -0.030, 0.105, 1.1, 0, 0], ["tuft", 0.035, 0.125, 0.9, 0, 0],
			["tuft", -0.110, 0.075, 0.9, 0, 0], ["tuft", 0.060, 0.005, 0.8, 0, 0], ["tuft", 0.065, -0.115, 0.9, 0, 0],
			["flowers", 0.045, 0.085, 1.0, 0, 0], ["flowers", -0.065, 0.075, 0.9, 0, 0], ["flowers", 0.075, -0.075, 0.8, 0, 0],
		],
	},
	{
		"ground": ["field1", "wheat1", "hedge1"],
		"humps": [[0.010, -0.030, 0.011, 0.11], [0.09, 0.02, 0.004, 0.05]],
		"props": [
			["tree_a", 0.092, -0.052, 0.84, 0.034, 0.7], ["poplar", 0.118, 0.002, 0.90, 0.020, 0.6],
			["poplar", 0.112, 0.036, 0.76, 0.018, 0.6], ["haystack", 0.092, 0.082, 1.0, 0.030, 0.6],
			["haystack", 0.062, 0.112, 0.72, 0.022, 0.55], ["tree_c", -0.118, -0.030, 0.74, 0.028, 0.6],
			["bush", -0.092, -0.110, 0.7, 0.018, 0.5],
			["tuft", -0.135, 0.050, 0.9, 0, 0], ["tuft", -0.060, 0.135, 0.9, 0, 0], ["tuft", 0.010, -0.140, 1.0, 0, 0],
			["tuft", 0.110, -0.095, 0.9, 0, 0], ["tuft", 0.135, 0.060, 0.8, 0, 0], ["tuft", 0.055, 0.060, 0.8, 0, 0],
			["flowers", 0.040, -0.120, 0.8, 0, 0],
		],
	},
	{
		"ground": ["wall2"],
		"humps": [[0.045, -0.040, 0.019, 0.07], [-0.060, 0.055, 0.011, 0.06]],
		"props": [
			["rock_big", 0.052, -0.048, 1.15, 0.036, 0.65], ["rock_big", 0.090, -0.020, 0.66, 0.022, 0.55],
			["rock_small", 0.030, -0.014, 1.0, 0.014, 0.5], ["rock_small", 0.085, -0.060, 1.1, 0.014, 0.4],
			["rock_big", 0.045, 0.095, 0.58, 0.020, 0.5], ["rock_small", -0.110, -0.010, 0.8, 0.013, 0.4],
			["tree_c", -0.072, -0.066, 1.0, 0.036, 0.7], ["tree_a", -0.018, -0.096, 0.74, 0.030, 0.65],
			["bush", -0.100, -0.040, 0.7, 0.018, 0.5], ["bush", 0.070, -0.075, 0.75, 0.020, 0.55],
			["tuft", -0.040, 0.000, 1.0, 0, 0], ["tuft", 0.010, 0.030, 0.8, 0, 0], ["tuft", 0.100, 0.030, 1.1, 0, 0],
			["tuft", 0.080, 0.075, 0.9, 0, 0], ["tuft", -0.010, 0.120, 1.0, 0, 0], ["tuft", -0.110, 0.070, 0.9, 0, 0],
			["tuft", 0.020, -0.050, 0.9, 0, 0], ["tuft", 0.115, -0.060, 0.8, 0, 0], ["tuft", -0.050, 0.110, 1.1, 0, 0],
			["tuft", 0.020, -0.120, 0.9, 0, 0], ["flowers", 0.050, 0.035, 0.9, 0, 0],
		],
	},
]

## Paths on the ground, in variant space.
const TRACK := [Vector2(-0.142, 0.046), Vector2(-0.085, 0.052), Vector2(-0.035, 0.040), Vector2(0.010, 0.038), Vector2(0.040, 0.062), Vector2(0.058, 0.100), Vector2(0.066, 0.138)]
const HEDGE_A := [Vector2(-0.128, -0.012), Vector2(-0.075, -0.026), Vector2(-0.020, -0.028), Vector2(0.030, -0.022)]
const HEDGE_B := [Vector2(0.052, -0.012), Vector2(0.060, 0.030), Vector2(0.050, 0.072), Vector2(0.030, 0.108)]
const WALL := [Vector2(-0.118, 0.026), Vector2(-0.080, 0.040), Vector2(-0.045, 0.063), Vector2(-0.012, 0.072), Vector2(0.018, 0.068)]
# ploughed field and wheat strip: centre, half size, turn
const FIELD := [Vector2(-0.040, 0.050), Vector2(0.075, 0.062), -0.10]
const WHEATF := [Vector2(-0.018, -0.083), Vector2(0.074, 0.040), 0.06]

static var _cache := {}
static var _noises := {}
static var _mat: ShaderMaterial


# ------------------------------------------------------------------ public
static func ground_mesh(variant: int) -> ArrayMesh:
	return part_mesh("hp:ground%d" % posmod(variant, VARIANTS))


## The wall of side 0 (+X); rotate by d * PI / 3 about Y for side d.
static func side_mesh() -> ArrayMesh:
	return part_mesh("hp:side")


static func prop_mesh(kind: String) -> ArrayMesh:
	return part_mesh("hp:" + kind)


## The parts of one hex. sides_mask: bit d = side d shows its cut-earth wall (world directions). For a drop of more than one level, add
## "hp:side_deep" with the same basis, DEPTH lower per further level.
## seed_ turns the whole layout by a multiple of 60 degrees and jitters the props.
## clear: an army base (radius 0.165) will stand here, so the middle is flat and empty.
static func compose(variant: int, seed_: int, sides_mask: int, clear := false) -> Array:
	var v := posmod(variant, VARIANTS)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 2654435761 + 131
	var turn := Basis(Vector3.UP, posmod(seed_, 6) * PI / 3.0)
	var out: Array = [["hp:ground%d%s" % [v, "c" if clear else ""], Transform3D(turn, Vector3.ZERO)]]
	for d in 6:
		if sides_mask & (1 << d):
			out.append(["hp:side", Transform3D(Basis(Vector3.UP, d * PI / 3.0), Vector3.ZERO)])
	if clear:
		for k in 6:
			var a := deg_to_rad(-30.0 + 60.0 * k + rng.randf_range(-3.0, 3.0))
			var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.172, 0.177)
			var kind := "pebbles" if rng.randf() < 0.3 else "tuft_low"
			var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.65, 0.85))
			out.append(["hp:" + kind, Transform3D(b, p)])
		return out
	var row: Dictionary = LAYOUTS[v]
	for g in row["ground"]:
		out.append(["hp:" + g, Transform3D(turn, Vector3.ZERO)])
	for q in row["props"]:
		var kind: String = q[0]
		var at := Vector2(q[1], q[2]) + Vector2(rng.randf_range(-0.003, 0.003), rng.randf_range(-0.003, 0.003))
		var y := height(v, at, false)
		var sc: float = q[3] * rng.randf_range(0.92, 1.08)
		var yaw := rng.randf() * TAU
		if kind.begins_with("tree") or kind == "poplar" or kind == "bush" or kind == "haystack":
			yaw = rng.randf_range(-0.45, 0.45)      # keeps the painted light on the north-west
		if kind == "tuft":
			kind = "tuft_a" if rng.randf() < 0.55 else "tuft_b"
		var pos := turn * Vector3(at.x, y - 0.0008, at.y)
		out.append(["hp:" + kind, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * sc), pos)])
	return out


## One stand-alone tile with all six sides.
static func build_piece(variant: int, seed_: int, clear := false) -> Node3D:
	var batch := {}
	for p in compose(variant, seed_, 63, clear):
		if not batch.has(p[0]):
			batch[p[0]] = {"xforms": [], "hexes": PackedInt32Array()}
		batch[p[0]]["xforms"].append(p[1])
		batch[p[0]]["hexes"].append(0)
	return build_batch(batch, material())


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = Materials._make(SHADER, {})
	return _mat


static func build_batch(batch: Dictionary, material_: Material = null) -> Node3D:
	var root := Node3D.new()
	var mat: Material = material_ if material_ != null else material()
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
		mi.material_override = mat
		if String(key).begins_with("hp:side"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		elif String(key).begins_with("hp:ground") or key in ["hp:track0", "hp:flowers", "hp:field1", "hp:wheat1"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("part", key)
		mi.set_meta("hexes", batch[key]["hexes"])
		root.add_child(mi)
	return root


static func triangles(key: String) -> int:
	var m := part_mesh(key)
	if m.get_surface_count() == 0:
		return 0
	return m.surface_get_array_len(0) / 3


static func part_mesh(key: String) -> ArrayMesh:
	if _cache.has(key):
		return _cache[key]
	var g := Geo.new()
	var kind := key.trim_prefix("hp:")
	if kind.begins_with("ground"):
		_ground(g, int(kind.substr(6, 1)), kind.ends_with("c"))
	else:
		match kind:
			"side": _side(g)
			"side_deep": _side(g, true)
			"tree_a": _broadleaf(g, 0)
			"tree_b": _broadleaf(g, 1)
			"tree_c": _broadleaf(g, 2)
			"poplar": _poplar(g)
			"bush": _bush(g)
			"rock_big": _rock(g, Vector3.ZERO, Vector3(0.026, 0.022, 0.022), 1, 41)
			"rock_small": _rock(g, Vector3.ZERO, Vector3(0.012, 0.010, 0.010), 0, 17)
			"pebbles": _pebbles(g)
			"tuft_a": _tuft(g, 3, 7, 0.020, STRAW.darkened(0.06))
			"tuft_b": _tuft(g, 8, 6, 0.016, MEADOW_DEEP)
			"tuft_low": _tuft(g, 5, 6, 0.012, MEADOW_DEEP.lerp(STRAW, 0.4))
			"flowers": _flowers(g)
			"haystack": _haystack(g)
			"track0": _track(g)
			"field1": _field(g)
			"wheat1": _wheat(g)
			"hedge1":
				_hedge(g, HEDGE_A, 5)
				_hedge(g, HEDGE_B, 9)
			"wall2": _stone_wall(g, 2, WALL)
			_: push_error("unknown hex part: " + key)
	var m := g.mesh()
	_cache[key] = m
	return m


# ------------------------------------------------------------------ shape of the ground
static func _noise(seed_: int, freq: float) -> FastNoiseLite:
	var key := "%d_%f" % [seed_, freq]
	if not _noises.has(key):
		var n := FastNoiseLite.new()
		n.seed = seed_
		n.frequency = freq
		n.fractal_octaves = 2
		_noises[key] = n
	return _noises[key]


## 0 at the centre, 1 on the rim.
static func hex_dist(p: Vector2) -> float:
	var m := 0.0
	for d in 6:
		m = maxf(m, p.dot(Vector2(cos(d * PI / 3.0), sin(d * PI / 3.0))))
	return m / A


static func height(variant: int, p: Vector2, clear: bool) -> float:
	var fade := smoothstep(0.0, 0.30, 1.0 - hex_dist(p))
	if fade <= 0.0:
		return 0.0
	var n := _noise(100 + variant, 14.0).get_noise_2d(p.x, p.y)
	if clear:
		return fade * n * 0.0025
	var h := n * 0.0055
	for u in LAYOUTS[variant]["humps"]:
		var q := (p - Vector2(u[0], u[1])) / float(u[3])
		h += float(u[2]) * exp(-q.length_squared())
	return fade * h


static func _normal(variant: int, p: Vector2, clear: bool) -> Vector3:
	var e := 0.006
	var dx := height(variant, p + Vector2(e, 0), clear) - height(variant, p - Vector2(e, 0), clear)
	var dz := height(variant, p + Vector2(0, e), clear) - height(variant, p - Vector2(0, e), clear)
	return Vector3(-dx / (2.0 * e), 1.0, -dz / (2.0 * e)).normalized()


static func _on(variant: int, p: Vector2, lift := 0.0) -> Vector3:
	return Vector3(p.x, height(variant, p, false) + lift, p.y)


static func _ground_colour(variant: int, p: Vector2, clear: bool) -> Color:
	var inner := smoothstep(0.02, 0.30, 1.0 - hex_dist(p))
	var n1 := _noise(7 + variant, 13.0).get_noise_2d(p.x, p.y)
	var n2 := _noise(31 + variant, 24.0).get_noise_2d(p.x, p.y)
	var n3 := _noise(57 + variant, 45.0).get_noise_2d(p.x, p.y)
	var col := BASE
	col = col.lerp(MEADOW, smoothstep(-0.15, 0.30, n1))
	col = col.lerp(MEADOW_DEEP, smoothstep(0.20, 0.55, n2) * 0.8)
	col = col.lerp(STRAW, smoothstep(0.05, 0.45, -n1) * 0.9)
	if variant == 2:
		col = col.lerp(STRAW, 0.25).lerp(BARE, smoothstep(0.15, 0.5, n2 - n1 * 0.4) * 0.75)
	var h := height(variant, p, clear)
	col = col.lerp(STRAW.lightened(0.05), clampf((h - 0.008) * 28.0, 0.0, 0.45))
	var steep := 1.0 - _normal(variant, p, clear).y
	col = col.lerp(BARE, smoothstep(0.035, 0.12, steep) * 0.6)
	col = col.lightened(maxf(n3, 0.0) * 0.14).darkened(maxf(-n3, 0.0) * 0.12)
	if not clear:
		if variant == 0:
			col = col.lerp(BARE.lightened(0.08), 0.55 * smoothstep(0.022, 0.006, _path_dist(p, TRACK)))
		if variant == 1:
			col = col.lerp(SOIL.lerp(STRAW, 0.2), 0.85 * _in_rect(p, FIELD, 0.020))
			col = col.lerp(WHEAT_DARK.lerp(STRAW, 0.45), 0.85 * _in_rect(p, WHEATF, 0.016))
			col = col.lerp(SHADE, 0.45 * smoothstep(0.028, 0.008, minf(_path_dist(p, HEDGE_A), _path_dist(p, HEDGE_B))))
		if variant == 2:
			col = col.lerp(SHADE, 0.40 * smoothstep(0.024, 0.006, _path_dist(p, WALL)))
		for q in LAYOUTS[variant]["props"]:
			if q[4] <= 0.0:
				continue
			var d := p.distance_to(Vector2(q[1], q[2])) / float(q[4])
			col = col.lerp(SHADE, float(q[5]) * exp(-d * d * 1.3))
	return BASE.lerp(col, inner)


static func _path_dist(p: Vector2, path: Array) -> float:
	var best := 10.0
	for i in path.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, path[i], path[i + 1]).distance_to(p))
	return best


## 1 inside the rectangle [centre, half, turn], fading to 0 over `soft` outside it.
static func _in_rect(p: Vector2, r: Array, soft: float) -> float:
	var q: Vector2 = (p - r[0]).rotated(-r[2])
	var half: Vector2 = r[1]
	var d := maxf(absf(q.x) - half.x, absf(q.y) - half.y)
	return 1.0 - smoothstep(-0.006, soft, d)


static func _corner(k: int) -> Vector2:
	var a := deg_to_rad(-30.0 + 60.0 * k)
	return Vector2(cos(a), sin(a)) * DRAW_R


static func _ground(g: Geo, variant: int, clear: bool) -> void:
	var n := GROUND_N
	for k in 6:
		var a := _corner(k) / n
		var b := _corner(k + 1) / n
		for i in n:
			for j in n - i:
				var p := a * i + b * j
				_ground_tri(g, variant, clear, [p, p + a, p + b])
				if i + j < n - 1:
					_ground_tri(g, variant, clear, [p + a, p + a + b, p + b])


static func _ground_tri(g: Geo, variant: int, clear: bool, pts: Array) -> void:
	var v := []
	var nn := []
	var c := []
	for p in pts:
		var rim := hex_dist(p) > 0.999
		v.append(Vector3(p.x, 0.0 if rim else height(variant, p, clear), p.y))
		nn.append(Vector3.UP if rim else _normal(variant, p, clear))
		c.append(_ground_colour(variant, p, clear))
	g.smooth(v[0], v[1], v[2], nn[0], nn[1], nn[2], c[0], c[1], c[2])


# ------------------------------------------------------------------ cut-earth side
## Rows of the wall from top to bottom: [y, inset, y jitter, inset jitter, colour of the band below]
## deep: the wall of a further level down, plain soil with no turf lip.
static func _side(g: Geo, deep := false) -> void:
	var cols := 8
	var turf := BASE.lerp(MEADOW_DEEP, 0.35)
	var rows := [
		[0.0, 0.0, 0.0, 0.0, turf],
		[-0.0055, 0.0002, 0.0012, 0.0002, turf.darkened(0.28)],
		[-0.0125, 0.0010, 0.0050, 0.0008, SHADE.darkened(0.35)],     # ragged lower edge of the lip
		[-0.0140, 0.0066, 0.0030, 0.0012, SOIL_DARK],
		[-0.0290, 0.0048, 0.0036, 0.0028, SOIL],
		[-0.0440, 0.0056, 0.0050, 0.0028, SUBSOIL],
		[-0.0600, 0.0044, 0.0044, 0.0030, SUBSOIL.darkened(0.14)],
		[-DEPTH, 0.0, 0.0, 0.0, SOIL_DARK],
	]
	if deep:
		rows = [
			[-DEPTH * 0.0, 0.0, 0.0, 0.0, SOIL],
			[-0.0180, 0.0040, 0.0040, 0.0025, SUBSOIL.darkened(0.06)],
			[-0.0380, 0.0058, 0.0050, 0.0028, SUBSOIL.darkened(0.18)],
			[-0.0570, 0.0040, 0.0044, 0.0030, SOIL_DARK.lerp(SUBSOIL, 0.3)],
			[-DEPTH, 0.0, 0.0, 0.0, SOIL_DARK],
		]
	var rng := RandomNumberGenerator.new()
	rng.seed = 911 if not deep else 377
	var grid := []
	for j in rows.size():
		var row: Array = rows[j]
		var line := []
		var first_y := 0.0
		var first_in := 0.0
		for i in cols + 1:
			var y: float = row[0] + rng.randf_range(-row[2], row[2])
			var inset: float = maxf(row[1] + rng.randf_range(-row[3], row[3]), 0.0)
			if i == 0:
				y = row[0]            # no sag at the corners, or the dark under the lip shows as a notch
				first_y = y
				first_in = inset
			elif i == cols:       # both corners carry the same numbers, so adjacent walls meet
				y = first_y
				inset = first_in
			line.append(_side_point(float(i) / cols, y, inset))
		grid.append(line)
	for j in rows.size() - 1:
		for i in cols:
			var col: Color = rows[j][4]
			col = col.darkened(rng.randf_range(0.0, 0.12)).lightened(rng.randf_range(0.0, 0.07))
			var a: Vector3 = grid[j][i]
			var b: Vector3 = grid[j][i + 1]
			var c: Vector3 = grid[j + 1][i + 1]
			var d: Vector3 = grid[j + 1][i]
			if (i + j) % 2 == 0:
				g.tri(a, b, c, col, Vector3.RIGHT)
				g.tri(a, c, d, col.darkened(0.06), Vector3.RIGHT)
			else:
				g.tri(a, b, d, col, Vector3.RIGHT)
				g.tri(b, c, d, col.darkened(0.06), Vector3.RIGHT)
	# stones bedded in the soil: their faces stay inside the hex
	for i in 7:
		var u := (i + rng.randf_range(0.2, 0.8)) / 7.0
		var y := rng.randf_range(-0.066, -0.024)
		var w := rng.randf_range(0.0045, 0.0095)
		var h := w * rng.randf_range(0.5, 0.75)
		var x := A - 0.0042
		var z := lerpf(-DRAW_R * 0.5 + 0.012, DRAW_R * 0.5 - 0.012, u)
		var tip := Vector3(A - 0.0004, y + h * 0.1, z)
		var ring := []
		for k in 6:
			var a := TAU * k / 6.0
			ring.append(Vector3(x, y + sin(a) * h * rng.randf_range(0.8, 1.2), z + cos(a) * w * rng.randf_range(0.8, 1.2)))
		var col := STONE.lerp(SUBSOIL, rng.randf_range(0.3, 0.7))
		for k in 6:
			var lit := sin(TAU * (k + 0.5) / 6.0)
			var cc := col.lightened(maxf(lit, 0.0) * 0.2).darkened(maxf(-lit, 0.0) * 0.3)
			g.tri(ring[k], ring[(k + 1) % 6], tip, cc, Vector3(1, lit * 0.8, -cos(TAU * (k + 0.5) / 6.0) * 0.6))


static func _side_point(u: float, y: float, inset: float) -> Vector3:
	var c0 := _corner(0)
	var c1 := _corner(1)
	var p := c0.lerp(c1, u)
	if u > 0.001 and u < 0.999:
		p.x -= inset
	return Vector3(p.x, y, p.y)


# ------------------------------------------------------------------ plants
## A tapered tube along pts with radii rad.
static func _tube(g: Geo, pts: Array, rad: Array, seg: int, col: Color) -> void:
	for i in pts.size() - 1:
		var axis: Vector3 = (pts[i + 1] - pts[i]).normalized()
		var s := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.RIGHT).normalized()
		var t := axis.cross(s)
		for k in seg:
			var a := TAU * k / seg
			var b := TAU * (k + 1) / seg
			var na := s * cos(a) + t * sin(a)
			var nb := s * cos(b) + t * sin(b)
			var ca := _lit(col, na, 0.22, 0.30)
			var cb := _lit(col, nb, 0.22, 0.30)
			var p: Vector3 = pts[i] + na * rad[i]
			var q: Vector3 = pts[i] + nb * rad[i]
			var r: Vector3 = pts[i + 1] + nb * rad[i + 1]
			var w: Vector3 = pts[i + 1] + na * rad[i + 1]
			g.smooth(p, q, r, na, nb, nb, ca, cb, cb)
			g.smooth(p, r, w, na, nb, na, ca, cb, ca)


static func _lit(col: Color, n: Vector3, up: float, down: float) -> Color:
	var l := n.dot(LIGHT_DIR.normalized())
	return col.lightened(maxf(l, 0.0) * up).darkened(maxf(-l, 0.0) * down)


## Unit icosphere triangles, subdivided `level` times.
static func _ico(level: int) -> Array:
	var t := 1.618034
	var p := [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t),
		Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	var f := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	var tris := []
	for i in range(0, f.size(), 3):
		tris.append([p[f[i]].normalized(), p[f[i + 1]].normalized(), p[f[i + 2]].normalized()])
	for _l in level:
		var next := []
		for tri in tris:
			var a: Vector3 = tri[0]
			var b: Vector3 = tri[1]
			var c: Vector3 = tri[2]
			var ab := (a + b).normalized()
			var bc := (b + c).normalized()
			var ca := (c + a).normalized()
			next.append_array([[a, ab, ca], [ab, b, bc], [ca, bc, c], [ab, bc, ca]])
		tris = next
	return tris


## A unit sphere of seg x rings, without the empty triangles at the poles.
static func _ball(seg: int, rings: int) -> Array:
	var tris := []
	for j in rings:
		for i in seg:
			var q := []
			for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var th: float = PI * c[1] / rings
				var ph: float = TAU * (c[0] + 0.5 * (c[1] % 2)) / seg
				q.append(Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph)))
			if j > 0:
				tris.append([q[0], q[1], q[2]])
			if j < rings - 1:
				tris.append([q[0], q[2], q[3]])
	return tris


## Overlapping lumpy balls merged into one canopy. blobs: [centre, radii]. Faces buried inside another ball are dropped.
static func _canopy(g: Geo, blobs: Array, level: int, seed_: int, hue: Color, flecks: int, round_ := 0.35, seg := Vector2i(8, 4)) -> void:
	var noise := _noise(seed_, 95.0)
	var lo := 10.0
	var hi := -10.0
	var mid := Vector3.ZERO
	for b in blobs:
		lo = minf(lo, b[0].y - b[1].y)
		hi = maxf(hi, b[0].y + b[1].y)
		mid += b[0]
	mid /= blobs.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var surface := []
	for bi in blobs.size():
		var tris := _ico(1) if bi == 0 and level > 0 else _ball(seg.x, seg.y)
		var centre: Vector3 = blobs[bi][0]
		var rad: Vector3 = blobs[bi][1]
		var tone := rng.randf_range(-0.10, 0.10)
		for tri in tris:
			var v := []
			var nn := []
			var cc := []
			var buried := 0
			for dir in tri:
				var probe: Vector3 = centre + dir * rad
				var bump := noise.get_noise_3dv(probe)
				var p: Vector3 = centre + dir * rad * (1.0 + bump * 0.34)
				var normal: Vector3 = ((dir / rad).normalized() * (1.0 - round_) + (p - mid).normalized() * round_).normalized()
				var shade := 1.0
				for bj in blobs.size():
					if bj == bi:
						continue
					var d: float = ((p - blobs[bj][0]) / blobs[bj][1]).length()
					if d < 0.82:
						buried += 1
					shade = minf(shade, smoothstep(0.55, 1.45, d))
				v.append(p)
				nn.append(normal)
				var light := clampf(normal.dot(LIGHT_DIR.normalized()) * 0.62 + (p.y - lo) / (hi - lo) * 0.75 + bump * 0.5 + tone + rng.randf_range(-0.13, 0.13), 0.0, 1.0)
				var col := LEAF_DEEP.lerp(LEAF_MID, smoothstep(0.05, 0.50, light))
				col = col.lerp(LEAF_LIT, smoothstep(0.55, 1.0, light))
				col = col.darkened((1.0 - shade) * 0.28)
				cc.append(Color(col.r * hue.r, col.g * hue.g, col.b * hue.b))
			if buried >= 3:
				continue
			g.smooth(v[0], v[1], v[2], nn[0], nn[1], nn[2], cc[0], cc[1], cc[2])
			if buried == 0:
				surface.append([v, nn, cc])
	# little leaf sprays standing off the surface break up the round outline
	for i in flecks:
		var s: Array = surface[rng.randi_range(0, surface.size() - 1)]
		var v: Array = s[0]
		var n: Vector3 = ((s[1][0] + s[1][1] + s[1][2]) as Vector3).normalized()
		var at: Vector3 = (v[0] + v[1] + v[2]) / 3.0
		var side := n.cross(Vector3.UP)
		side = Vector3.RIGHT if side.length() < 0.05 else side.normalized()
		var up := side.cross(n)
		var size := rng.randf_range(0.0038, 0.0060)
		var col: Color = (s[2][0] as Color).lightened(rng.randf_range(0.0, 0.16)) if n.dot(LIGHT_DIR) > 0.1 else (s[2][0] as Color)
		var tip := at + n * size * 0.55 + up * rng.randf_range(-0.6, 0.9) * size
		g.smooth(at - side * size * 0.8, at + side * size * 0.8, tip, n, n, n, col, col, col.lightened(0.06))
		g.smooth(at - up * size * 0.5, at + up * size * 0.5, at + n * size * 0.55 + side * size * (0.8 if i % 2 == 0 else -0.8), n, n, n, col, col, col)


static func _broadleaf(g: Geo, shape: int) -> void:
	var hue := [Color(1, 1, 1), Color(1.07, 1.0, 0.86), Color(0.90, 0.97, 1.03)][shape] as Color
	var bend := [Vector3(0.004, 0, 0.001), Vector3(-0.003, 0, 0.002), Vector3(0.002, 0, -0.004)][shape] as Vector3
	var fork := Vector3(bend.x * 0.7, 0.026, bend.z * 0.7)
	_tube(g, [Vector3(0, -0.002, 0), Vector3(bend.x, 0.014, bend.z), fork, Vector3(bend.x * 0.3, 0.046, bend.z * 0.3)], [0.0068, 0.0046, 0.0038, 0.0024], 5, BARK)
	var blobs: Array = [
		[[Vector3(0.000, 0.056, 0.000), Vector3(0.022, 0.021, 0.022)], [Vector3(-0.019, 0.047, 0.006), Vector3(0.017, 0.015, 0.017)],
			[Vector3(0.018, 0.049, -0.006), Vector3(0.018, 0.016, 0.017)], [Vector3(0.002, 0.048, 0.019), Vector3(0.016, 0.014, 0.015)],
			[Vector3(-0.006, 0.072, -0.008), Vector3(0.016, 0.015, 0.016)]],
		[[Vector3(0.000, 0.052, 0.000), Vector3(0.024, 0.019, 0.022)], [Vector3(-0.023, 0.046, -0.004), Vector3(0.016, 0.014, 0.016)],
			[Vector3(0.022, 0.050, 0.008), Vector3(0.017, 0.015, 0.017)], [Vector3(0.008, 0.066, -0.006), Vector3(0.018, 0.015, 0.017)]],
		[[Vector3(0.000, 0.050, 0.000), Vector3(0.018, 0.018, 0.018)], [Vector3(0.004, 0.070, 0.002), Vector3(0.018, 0.019, 0.018)],
			[Vector3(-0.014, 0.060, 0.008), Vector3(0.014, 0.014, 0.014)], [Vector3(0.015, 0.054, -0.008), Vector3(0.015, 0.014, 0.014)],
			[Vector3(-0.004, 0.085, -0.004), Vector3(0.012, 0.012, 0.012)]],
	][shape]
	_tube(g, [fork, blobs[1][0]], [0.0028, 0.0014], 3, BARK)
	_tube(g, [Vector3(bend.x, 0.020, bend.z), blobs[2][0]], [0.0028, 0.0014], 3, BARK)
	_canopy(g, blobs, 1, 211 + shape * 13, hue, 28)


static func _poplar(g: Geo) -> void:
	_tube(g, [Vector3(0, -0.002, 0), Vector3(0.001, 0.016, 0), Vector3(0, 0.03, 0)], [0.0045, 0.0032, 0.002], 4, BARK)
	var blobs := [[Vector3(0, 0.040, 0), Vector3(0.0145, 0.024, 0.0145)], [Vector3(0.002, 0.064, -0.001), Vector3(0.013, 0.028, 0.013)],
		[Vector3(0, 0.089, 0.001), Vector3(0.008, 0.022, 0.008)]]
	_canopy(g, blobs, 0, 307, Color(0.93, 0.98, 0.95), 24)


static func _bush(g: Geo) -> void:
	var blobs := [[Vector3(0, 0.011, 0), Vector3(0.017, 0.014, 0.016)], [Vector3(-0.014, 0.007, 0.006), Vector3(0.012, 0.010, 0.012)],
		[Vector3(0.013, 0.008, 0.004), Vector3(0.012, 0.011, 0.012)]]
	_canopy(g, blobs, 0, 401, Color(1.04, 1.0, 0.92), 8)


## A blade of grass or straw, visible from both sides.
static func _blade(g: Geo, root: Vector3, lean: Vector3, h: float, w: float, col: Color) -> void:
	var side := Vector3(-lean.z, 0, lean.x)
	side = (Vector3.RIGHT if side.length() < 1e-5 else side.normalized()) * w
	var mid := root + Vector3(lean.x * 0.4, h * 0.65, lean.z * 0.4)
	var tip := root + Vector3(lean.x, h, lean.z)
	var out := side.cross(Vector3.UP).normalized()
	var low := col.darkened(0.30)
	var high := col.lightened(0.18)
	for s in [1.0, -1.0]:
		var o: Vector3 = out * s
		var n := (o * 0.35 + Vector3.UP).normalized()
		g.smooth(root - side, root + side, mid + side * 0.6, n, n, n, low, low, col, o)
		g.smooth(root - side, mid + side * 0.6, mid - side * 0.6, n, n, n, low, col, col, o)
		g.smooth(mid - side * 0.6, mid + side * 0.6, tip, n, n, n, col, col, high, o)


static func _tuft(g: Geo, seed_: int, blades: int, h: float, col: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in blades:
		var a := TAU * i / blades + rng.randf_range(-0.4, 0.4)
		var dir := Vector3(cos(a), 0, sin(a))
		_blade(g, dir * rng.randf_range(0.0, 0.005), dir * rng.randf_range(0.003, 0.010), h * rng.randf_range(0.55, 1.1), 0.0019,
			col.lerp(STRAW, rng.randf_range(0.0, 0.3)))


static func _flowers(g: Geo) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 9:
		var p := Vector3(rng.randf_range(-0.020, 0.020), 0.0042, rng.randf_range(-0.016, 0.016))
		var s := rng.randf_range(0.0017, 0.0025)
		var col := Color("#e8dfc0") if i % 3 != 0 else Color("#c97a55")
		g.tri(p + Vector3(-s, 0, 0), p + Vector3(0, 0, -s), p + Vector3(s, 0, 0), col)
		g.tri(p + Vector3(-s, 0, 0), p + Vector3(s, 0, 0), p + Vector3(0, 0, s), col)
		if i % 2 == 0:
			_blade(g, Vector3(p.x, 0, p.z), Vector3(0.003, 0, 0.001), 0.007, 0.0012, MEADOW_DEEP)


static func _haystack(g: Geo) -> void:
	var rings := [[0.0, 0.020], [0.010, 0.023], [0.022, 0.019], [0.032, 0.011], [0.038, 0.003]]     # height, radius
	var seg := 10
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var pts := []
	for r in rings:
		var line := []
		for k in seg:
			var a := TAU * k / seg
			var rr: float = r[1] * rng.randf_range(0.88, 1.12)
			line.append(Vector3(cos(a) * rr, r[0], sin(a) * rr))
		pts.append(line)
	for i in rings.size() - 1:
		for k in seg:
			var m := (k + 0.5) * TAU / seg
			var out := Vector3(cos(m), 0.5 + i * 0.3, sin(m)).normalized()
			var col := _lit(WHEAT.darkened(0.08).lerp(WHEAT_DARK, 0.0 if k % 2 == 0 else 0.35), out, 0.20, 0.08).darkened(0.20 if i == 0 else 0.0)
			g.quad(pts[i][k], pts[i][(k + 1) % seg], pts[i + 1][(k + 1) % seg], pts[i + 1][k], col, out)
	for k in seg:
		g.tri(pts[-1][k], pts[-1][(k + 1) % seg], Vector3(0, 0.045, 0), WHEAT.lightened(0.1))
	for i in 14:
		var a := TAU * i / 14.0 + rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(a), 0, sin(a))
		var high := i % 2 == 0
		_blade(g, dir * (0.018 if high else 0.022) + Vector3(0, 0.017 if high else 0.0, 0), dir * 0.006, rng.randf_range(0.005, 0.011), 0.0018, WHEAT.lerp(WHEAT_DARK, rng.randf_range(0.0, 0.6)))


# ------------------------------------------------------------------ stone
static func _rock(g: Geo, at: Vector3, rad: Vector3, level: int, seed_: int) -> void:
	var noise := _noise(seed_, 70.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var mid := at + Vector3(0, rad.y * 0.45, 0)
	for tri in _ico(level):
		var v := []
		for dir in tri:
			var k := 1.0 + noise.get_noise_3dv((dir as Vector3) * 0.02) * 0.75 + noise.get_noise_3dv((dir as Vector3) * 0.05) * 0.25
			var p: Vector3 = mid + dir * rad * k
			p.y = maxf(p.y, at.y - 0.003)
			v.append(p)
		var n: Vector3 = ((v[1] - v[0]) as Vector3).cross(v[2] - v[0]).normalized()
		var out: Vector3 = (v[0] + v[1] + v[2]) / 3.0 - mid
		if n.dot(out) < 0.0:
			n = -n
		var col := STONE.lerp(STONE_DARK, rng.randf_range(0.0, 0.45))
		col = _lit(col, n, 0.22, 0.10)
		if n.y > 0.55:
			col = col.lerp(MOSS, rng.randf_range(0.6, 0.95))
		if out.y < -rad.y * 0.15:
			col = col.darkened(0.14)
		g.tri(v[0], v[1], v[2], col, out)


static func _pebbles(g: Geo) -> void:
	_rock(g, Vector3(0, 0, 0), Vector3(0.008, 0.006, 0.007), 0, 3)
	_rock(g, Vector3(0.012, 0, 0.004), Vector3(0.005, 0.004, 0.005), 0, 4)


## A box with jittered corners, painted by face direction.
static func _block(g: Geo, at: Vector3, half: Vector3, yaw: float, col: Color, rng: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, yaw)
	var c := []
	for i in 8:
		var s := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		var j := Vector3(rng.randf_range(0.65, 1.2), rng.randf_range(0.65, 1.2), rng.randf_range(0.65, 1.2))
		c.append(at + b * (s * half * j))
	for f in [[2, 3, 7, 6, Vector3.UP], [1, 5, 7, 3, Vector3.RIGHT], [0, 2, 6, 4, Vector3.LEFT], [4, 6, 7, 5, Vector3.BACK], [0, 1, 3, 2, Vector3.FORWARD]]:
		var out: Vector3 = b * f[4]
		var cc := _lit(col, out, 0.20, 0.14)
		if f[4] == Vector3.UP:
			cc = cc.lightened(0.08)
		g.quad(c[f[0]], c[f[1]], c[f[2]], c[f[3]], cc, out)


static func _along(path: Array, d: float) -> Array:
	for i in path.size() - 1:
		var seg: Vector2 = path[i + 1] - path[i]
		if d <= seg.length() or i == path.size() - 2:
			return [path[i] + seg.normalized() * d, seg.normalized()]
		d -= seg.length()
	return [path[0], Vector2.RIGHT]


static func _length(path: Array) -> float:
	var l := 0.0
	for i in path.size() - 1:
		l += (path[i + 1] as Vector2).distance_to(path[i])
	return l


## A dry-stone wall: two courses of odd stones, broken down towards one end.
static func _stone_wall(g: Geo, variant: int, path: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var total := _length(path)
	for course in 2:
		var d := 0.004 + course * 0.008
		while d < total - course * 0.014:
			var w := rng.randf_range(0.010, 0.017)
			var at := _along(path, d + w * 0.5)
			var p: Vector2 = at[0]
			var t: Vector2 = at[1]
			var broken: bool = course == 1 and d > total * 0.62 and d < total * 0.76
			if not broken:
				var hh := 0.0062 if course == 0 else 0.0048
				var y := height(variant, p, false) + (0.0050 if course == 0 else 0.0150)
				var col := STONE.lerp(STONE_DARK, rng.randf_range(0.0, 0.5)).lerp(BARE, rng.randf_range(0.0, 0.3)).lightened(rng.randf_range(0.0, 0.12))
				_block(g, Vector3(p.x, y, p.y), Vector3(w * 0.5, hh, 0.0072 if course == 0 else 0.0058), -t.angle() + rng.randf_range(-0.12, 0.12), col, rng)
			d += w + 0.001
	for i in 4:
		var p: Vector2 = _along(path, total * rng.randf_range(0.55, 0.95))[0] + Vector2(rng.randf_range(-0.008, 0.008), rng.randf_range(0.012, 0.020))
		_block(g, _on(variant, p, 0.002), Vector3(0.006, 0.004, 0.005), rng.randf() * TAU, STONE_DARK.lerp(STONE, rng.randf()), rng)


# ------------------------------------------------------------------ things laid on the ground
static func _track(g: Geo) -> void:
	var total := _length(TRACK)
	var steps := 16
	var offs := [-0.011, -0.0065, -0.002, 0.002, 0.0065, 0.011]
	var soil := BARE.lightened(0.14)
	var cols := [null, soil.darkened(0.16), soil.lerp(MEADOW, 0.35), soil.darkened(0.16), null]
	var prev := []
	for i in steps + 1:
		var f := float(i) / steps
		var at := _along(TRACK, total * f)
		var t: Vector2 = at[1]
		var side := Vector2(-t.y, t.x)
		var fade := smoothstep(0.0, 0.16, f) * smoothstep(1.0, 0.84, f)
		var line := []
		var wob := _noise(61, 40.0).get_noise_1d(f * 0.6) * 0.0035
		for k in offs.size():
			var p: Vector2 = at[0] + side * (offs[k] * (0.35 + 0.65 * fade) + wob)
			var v := _on(0, p, 0.0009 if k > 0 and k < offs.size() - 1 else -0.0002)
			line.append([v, p])
		if not prev.is_empty():
			for k in offs.size() - 1:
				var a: Vector2 = prev[k][1]
				var ca := _ground_colour(0, a, false)
				var strip: Color = cols[k] if cols[k] != null else soil
				var m := ca.lerp(strip, fade * (0.55 if cols[k] == null else 0.92))
				var col0 := m
				var col1 := m
				if k == 0:
					col0 = _ground_colour(0, prev[0][1], false)
				if k == offs.size() - 2:
					col1 = _ground_colour(0, prev[k + 1][1], false)
				var n := _normal(0, a, false)
				g.smooth(prev[k][0], prev[k + 1][0], line[k + 1][0], n, n, n, col0, col1, col1)
				g.smooth(prev[k][0], line[k + 1][0], line[k][0], n, n, n, col0, col1, col0)
		prev = line


## Point of a field rectangle: u, w in [-1, 1].
static func _field_point(r: Array, u: float, w: float) -> Vector2:
	var half: Vector2 = r[1]
	var q := Vector2(u * half.x, w * half.y + sin(u * 2.3 + 0.4) * 0.011)
	var p: Vector2 = r[0] + q.rotated(r[2])
	var d := hex_dist(p)
	return p * (0.86 / d) if d > 0.86 else p


## Raised ridges and troughs that follow the ground.
static func _field(g: Geo) -> void:
	var furrows := 8
	var segs := 6
	var lifts := [0.0012, 0.0072, 0.0012]
	for f in furrows:
		var prev := []
		for i in segs + 1:
			var u := -1.0 + 2.0 * i / segs
			var taper := 1.0 if i > 0 and i < segs else 0.15
			var line := []
			for k in 4:
				# across one furrow: trough, shoulder, crest, trough
				var frac: float = [0.0, 0.36, 0.62, 1.0][k]
				var w := -1.0 + 2.0 * (f + frac) / furrows
				var lift: float = [0.0010, 0.0066 * taper, 0.0072 * taper, 0.0010][k]
				line.append(_on(1, _field_point(FIELD, u, w), lift))
			if not prev.is_empty():
				var shade := _noise(71, 30.0).get_noise_2d(f * 0.05, u * 0.05) * 0.25
				var cols := [SOIL, SOIL.lightened(0.14), SOIL.darkened(0.30)]
				for k in 3:
					var col: Color = cols[k]
					col = col.lightened(maxf(shade, 0.0)).darkened(maxf(-shade, 0.0))
					g.quad(prev[k], prev[k + 1], line[k + 1], line[k], col)
			prev = line


## Standing crop: tent-shaped rows with a ragged crest and ears along the top.
static func _wheat(g: Geo) -> void:
	var rows := 4
	var segs := 8
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	for r in rows:
		var w := -0.75 + 1.5 * r / (rows - 1)
		var prev := []
		for i in segs + 1:
			var u := -1.0 + 2.0 * i / segs
			var p := _field_point(WHEATF, u, w)
			var p0 := _field_point(WHEATF, u, w - 0.26)
			var p1 := _field_point(WHEATF, u, w + 0.26)
			var h := rng.randf_range(0.009, 0.015) * (0.55 if i == 0 or i == segs else 1.0)
			var line := [_on(1, p0, 0.0), _on(1, p, h), _on(1, p1, 0.0)]
			if not prev.is_empty():
				var tone := rng.randf_range(-0.08, 0.10)
				var lit := WHEAT.lightened(maxf(tone, 0.0)).darkened(maxf(-tone, 0.0))
				g.quad(prev[0], prev[1], line[1], line[0], lit.darkened(0.04), Vector3(0, 0.6, -1))
				g.quad(prev[1], prev[2], line[2], line[1], lit.lerp(WHEAT_DARK, 0.35), Vector3(0, 0.6, 1))
				for e in (2 if i % 2 == 0 else 1):
					var top: Vector3 = (prev[1] as Vector3).lerp(line[1], 0.25 + 0.5 * e)
					var ear := WHEAT.lightened(rng.randf_range(0.05, 0.3)) if rng.randf() < 0.7 else WHEAT_DARK
					_blade(g, top - Vector3(0, 0.004, rng.randf_range(-0.003, 0.003)), Vector3(rng.randf_range(-0.003, 0.005), 0, rng.randf_range(-0.003, 0.003)), rng.randf_range(0.008, 0.012), 0.0019, ear)
			if i == 0 or i == segs:
				g.tri(line[0], line[1], line[2], WHEAT_DARK, Vector3(u, 0.2, 0))
			prev = line


## A hedgerow: small crowns of uneven size run together along a path.
static func _hedge(g: Geo, path: Array, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var total := _length(path)
	var blobs := []
	var d := 0.004
	while d < total:
		var p: Vector2 = _along(path, d)[0] + Vector2(rng.randf_range(-0.003, 0.003), rng.randf_range(-0.003, 0.003))
		var rad := rng.randf_range(0.0072, 0.0135)
		var tall := rad * rng.randf_range(0.75, 1.35)
		blobs.append([Vector3(p.x, height(1, p, false) + tall * 0.55, p.y), Vector3(rad * 1.15, tall, rad)])
		d += rad * 1.05
	_canopy(g, blobs, 0, seed_, Color(0.92, 0.95, 0.90), int(total * 230.0), 0.0, Vector2i(5, 3))


## Vertex-coloured triangles; winding is fixed up from the wanted outward direction.
class Geo:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()

	func _push(a: Vector3, b: Vector3, d: Vector3, na: Vector3, nb: Vector3, nd: Vector3, ca: Color, cb: Color, cd: Color) -> void:
		v.append(a)
		v.append(b)
		v.append(d)
		n.append(na)
		n.append(nb)
		n.append(nd)
		c.append(ca)
		c.append(cb)
		c.append(cd)

	## Flat shaded, `out` is roughly the way the face should look.
	func tri(a: Vector3, b: Vector3, d: Vector3, col: Color, out: Vector3 = Vector3.UP) -> void:
		var x := (b - a).cross(d - a)
		if x.length_squared() < 1e-16:
			return
		if x.dot(out) > 0.0:         # Godot's front faces are clockwise
			var t := b
			b = d
			d = t
		else:
			x = -x
		var nn := x.normalized()     # x now points the way the face looks
		_push(a, b, d, nn, nn, nn, col, col, col)

	func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, out: Vector3 = Vector3.UP) -> void:
		tri(a, b, d, col, out)
		tri(a, d, e, col, out)

	## Smooth shaded with a colour per corner; `out` (default: the normals) decides the winding.
	func smooth(a: Vector3, b: Vector3, d: Vector3, na: Vector3, nb: Vector3, nd: Vector3, ca: Color, cb: Color, cd: Color, out := Vector3.ZERO) -> void:
		var x := (b - a).cross(d - a)
		if x.length_squared() < 1e-16:
			return
		if x.dot(na + nb + nd if out == Vector3.ZERO else out) > 0.0:
			_push(a, d, b, na, nd, nb, ca, cd, cb)
		else:
			_push(a, b, d, na, nb, nd, ca, cb, cd)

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
