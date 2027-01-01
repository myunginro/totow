## What goods travel in, with the load open to view: horse wagon, motor lorry, goods train, freighter and river barge.
## Load with preload (no class_name).
##   body_mesh(kind, goods, color)   one surface, cached; front to +Z, wheels or waterline at y = 0. Use with InkLook.prop.
##     kind: "wagon", "lorry", "engine", "car", "freighter", "barge"; goods: what lies in its beds, one name each
## Modelled in metres (ships in the same small metres as ship_bodies.gd) and brought to map size here.
extends RefCounted

const WW1 := preload("ww1_infantry.gd")
const Parts := preload("body_parts.gd")
const Fig := preload("figures.gd")
const Ships := preload("ship_bodies.gd")

const LAND := 0.043               # map units a metre, not quite half a soldier's
const WATER := 0.0105
const LENGTH := {"wagon": 0.25, "lorry": 0.21, "engine": 0.27, "car": 0.185, "freighter": 0.38, "barge": 0.24}

const PLANK := Color("#a98558")
const PLANK_DK := Color("#856543")
const IRON := Color("#63686a")
const IRON_DK := Color("#4a4d4e")
const BRASS := Color("#b8944d")
const CLOTH := Color("#d9cba6")

## The colour a good is known by, on its heap and in the flow lines of traffic.gd.
const COLOR := {"Grain": Color("#dba62c"), "Materiel": Color("#96705c"), "Fuel": Color("#34302e"), "Luxuries": Color("#a83a63"),
	"Machines": Color("#4f7f93"), "Arms": Color("#64713d")}

static var _cache := {}


static func body_mesh(kind: String, goods: Array, color: Color) -> ArrayMesh:
	var key := "%s|%s|%s" % [kind, ",".join(goods), color.to_html()]
	if not _cache.has(key):
		var m := Parts.mesh()
		var paint := color.lerp(Color("#8a8f86"), 0.15)
		match kind:
			"lorry": _lorry(m, goods[0], paint)
			"engine": _engine(m, paint)
			"car": _car(m, goods[0], paint)
			"freighter": _freighter(m, goods, paint)
			"barge": _barge(m, goods, paint)
			_: _wagon(m, goods[0], paint)
		Parts.shade(m)
		var out := Parts.mesh()
		out.append(m, Transform3D(Basis().scaled(Vector3.ONE * (WATER if kind in ["freighter", "barge"] else LAND)), Vector3.ZERO), -1.0)
		_cache[key] = out.commit()
	return _cache[key]


# ------------------------------------------------------------------ loads
## A load on a bed: `at` is the middle of the bed's floor, `half` its half width and length, `k` the size of things on it.
static func _load(m: WW1._Mesh, good: String, at: Vector3, half: Vector2, k := 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(good)
	match good:
		"Grain":
			m.ball(at + Vector3(0, 0.05 * k, 0), Vector3(half.x * 0.98, 0.62 * k, half.y * 0.98), Basis(), 12, 7, COLOR["Grain"])
			for z in [-0.55, 0.55]:
				m.ball(at + Vector3(half.x * 0.45 * signf(z), 0.60 * k, half.y * z), Vector3(0.24, 0.17, 0.34) * k, Basis(Vector3.UP, z), 8, 5, CLOTH)
		"Materiel", "Fuel":
			var c: Color = COLOR[good]
			m.ball(at, Vector3(half.x * 0.95, 0.46 * k, half.y * 0.95), Basis(), 10, 6, c.darkened(0.12))
			for i in 22:
				var x := rng.randf_range(-0.8, 0.8)
				var z := rng.randf_range(-0.85, 0.85)
				var up := 0.46 * sqrt(maxf(0.05, 1.0 - x * x * 0.8 - z * z * 0.8))
				var s := rng.randf_range(0.11, 0.21) * k
				Parts.box(m, at + Vector3(x * half.x, up * k, z * half.y), Vector3(s, s * 0.8, s), c.lightened(rng.randf_range(0.0, 0.28)),
					Vector3(rng.randf() * 3.0, rng.randf() * 3.0, rng.randf() * 3.0), Vector2(0.7, 0.7))
		"Luxuries":
			for i in 3:
				var z := (i - 1) * half.y * 0.62
				m.rbox(at + Vector3(-half.x * 0.42, 0.34 * k, z), Basis(), Vector3(half.x * 0.44, 0.34 * k, half.y * 0.26), [COLOR["Luxuries"], Color("#3f7d78"), Color("#d8a13a")][i])
				Parts.lathe(m, Transform3D(Basis(), at + Vector3(half.x * 0.46, 0, z)), [[0.0, 0.20 * k, PLANK_DK], [0.28 * k, 0.27 * k, PLANK], [0.58 * k, 0.20 * k, PLANK_DK]], 9)
			m.rbox(at + Vector3(-half.x * 0.3, 0.84 * k, 0), Basis(Vector3.UP, 0.3), Vector3(half.x * 0.36, 0.17 * k, half.y * 0.24), CLOTH)
		"Machines":
			# a boiler on its cradle and a great cog leaning on it
			m.metal = 0.5
			Parts.lathe(m, Parts.along(at + Vector3(-half.x * 0.25, 0.42 * k, -half.y * 0.75), Vector3(0, 0, 1)), [[0.0, 0.20 * k, BRASS], [0.03, 0.38 * k, BRASS],
				[half.y * 0.45, 0.38 * k, COLOR["Machines"]], [half.y * 1.05, 0.38 * k, COLOR["Machines"]], [half.y * 1.05, 0.40 * k, BRASS], [half.y * 1.12, 0.40 * k, BRASS], [half.y * 1.16, 0.1 * k, BRASS]], 12)
			m.metal = 0.0
			Parts.wheel(m, at + Vector3(half.x * 0.55, 0.56 * k, half.y * 0.25), 0.56 * k, 0.16 * k, BRASS, IRON, 6)
			Parts.box(m, at + Vector3(0, 0.05 * k, 0), Vector3(half.x * 0.8, 0.05 * k, half.y * 0.8), PLANK_DK)
			m.rbox(at + Vector3(-half.x * 0.2, 0.25 * k, half.y * 0.68), Basis(), Vector3(half.x * 0.5, 0.25 * k, half.y * 0.24), PLANK)
		"Arms":
			for i in 3:
				Parts.box(m, at + Vector3((i - 1) * half.x * 0.6, 0.20 * k, -half.y * 0.25), Vector3(half.x * 0.26, 0.20 * k, half.y * 0.62), COLOR["Arms"])
			for i in 2:
				Parts.box(m, at + Vector3((i - 0.5) * half.x * 0.7, 0.58 * k, -half.y * 0.25), Vector3(half.x * 0.28, 0.17 * k, half.y * 0.55), COLOR["Arms"].lightened(0.12))
			m.metal = 0.6
			for i in 5:
				Parts.lathe(m, Transform3D(Basis(), at + Vector3((i - 2) * half.x * 0.36, 0, half.y * 0.66)), [[0.0, 0.13 * k, BRASS], [0.42 * k, 0.13 * k, BRASS], [0.43 * k, 0.12 * k, IRON], [0.72 * k, 0.02 * k, IRON]], 7)
			m.metal = 0.0
		_:
			m.rbox(at + Vector3(0, 0.3 * k, 0), Basis(), Vector3(half.x * 0.8, 0.3 * k, half.y * 0.8), PLANK)


## An open bed of planks with low sides.
static func _bed(m: WW1._Mesh, at: Vector3, half: Vector2, side: float, wood: Color, trim: Color) -> void:
	Parts.box(m, at, Vector3(half.x, 0.07, half.y), wood.darkened(0.15))
	for sx in [-1.0, 1.0]:
		Parts.box(m, at + Vector3(sx * half.x, side * 0.5, 0), Vector3(0.05, side * 0.5, half.y), wood)
		Parts.box(m, at + Vector3(sx * half.x, side, 0), Vector3(0.07, 0.05, half.y + 0.03), trim)
	for sz in [-1.0, 1.0]:
		Parts.box(m, at + Vector3(0, side * 0.5, sz * half.y), Vector3(half.x, side * 0.5, 0.05), wood.lightened(0.06))


# ------------------------------------------------------------------ on the road
static func _wagon(m: WW1._Mesh, good: String, paint: Color) -> void:
	_bed(m, Vector3(0, 0.95, -1.15), Vector2(0.72, 1.45), 0.42, PLANK, paint)
	_load(m, good, Vector3(0, 1.02, -1.15), Vector2(0.68, 1.35))
	for z in [[-1.95, 0.66], [-0.15, 0.52]]:
		for sx in [-1.0, 1.0]:
			Parts.wheel(m, Vector3(sx * 0.90, z[1], z[0]), z[1], 0.13, PLANK_DK, IRON_DK, 8)
		Parts.rod(m, [Vector3(-0.9, z[1], z[0]), Vector3(0.9, z[1], z[0])], 0.06, IRON_DK)
	for sx in [-1.0, 1.0]:
		Parts.rod(m, [Vector3(sx * 0.42, 0.75, 0.1), Vector3(sx * 0.42, 1.05, 2.55)], 0.05, PLANK_DK)
	m.append(Fig.horse({"hide": Color("#8d5c38"), "gait": "walk", "cloth": paint, "trim": CLOTH}), Transform3D(Basis(), Vector3(0, 0, 1.75)), 0.0)


static func _lorry(m: WW1._Mesh, good: String, paint: Color) -> void:
	Parts.box(m, Vector3(0, 0.72, 0), Vector3(0.48, 0.09, 2.25), IRON_DK)
	_bed(m, Vector3(0, 0.95, -0.85), Vector2(0.86, 1.42), 0.45, PLANK, paint)
	_load(m, good, Vector3(0, 1.02, -0.85), Vector2(0.80, 1.32), 1.08)
	Parts.box(m, Vector3(0, 1.12, 0.95), Vector3(0.80, 0.38, 0.32), paint)                      # seat and scuttle
	Parts.box(m, Vector3(0, 1.92, 0.88), Vector3(0.86, 0.05, 0.52), CLOTH)                      # canvas roof
	for sx in [-1.0, 1.0]:
		for z in [0.48, 1.28]:
			Parts.rod(m, [Vector3(sx * 0.78, 1.4, z), Vector3(sx * 0.78, 1.90, z)], 0.035, IRON_DK, 4)
	Parts.box(m, Vector3(0, 1.10, 1.78), Vector3(0.44, 0.32, 0.50), paint.lightened(0.08), Vector3.ZERO, Vector2(0.75, 1.0))
	Parts.box(m, Vector3(0, 1.10, 2.30), Vector3(0.42, 0.34, 0.05), BRASS)
	for sx in [-1.0, 1.0]:
		m.ball(Vector3(sx * 0.52, 1.18, 2.34), Vector3.ONE * 0.13, Basis(), 7, 5, BRASS.lightened(0.3))
		for z in [-1.35, 1.72]:
			Parts.wheel(m, Vector3(sx * 0.82, 0.50, z), 0.50, 0.22, paint.darkened(0.2), IRON_DK, 6)
		Parts.box(m, Vector3(sx * 0.82, 1.05, 1.72), Vector3(0.17, 0.04, 0.52), paint.darkened(0.12))


# ------------------------------------------------------------------ on rails
static func _rail_wheels(m: WW1._Mesh, zs: Array, r: float) -> void:
	for z in zs:
		for sx in [-1.0, 1.0]:
			Parts.rod(m, [Vector3(sx * 0.58, r, z), Vector3(sx * 0.72, r, z)], r, IRON_DK, 12)


static func _engine(m: WW1._Mesh, paint: Color) -> void:
	_rail_wheels(m, [-0.95, 0.0, 0.95], 0.56)
	_rail_wheels(m, [1.95, 2.50], 0.34)
	Parts.box(m, Vector3(0, 0.92, 0.35), Vector3(0.70, 0.10, 2.45), IRON_DK)
	for sx in [-1.0, 1.0]:
		Parts.rod(m, [Vector3(sx * 0.78, 0.46, -0.95), Vector3(sx * 0.78, 0.46, 0.95)], 0.07, BRASS, 5)
		Parts.box(m, Vector3(sx * 0.72, 0.62, 2.15), Vector3(0.14, 0.18, 0.34), paint)
	m.metal = 0.4
	Parts.lathe(m, Parts.along(Vector3(0, 1.62, -0.55), Vector3(0, 0, 1)), [[0.0, 0.60, paint], [1.0, 0.60, paint], [1.0, 0.63, BRASS], [1.08, 0.63, BRASS], [1.08, 0.58, paint],
		[2.2, 0.58, paint], [2.2, 0.62, IRON_DK], [3.15, 0.62, IRON_DK], [3.20, 0.52, IRON], [3.24, 0.05, IRON]], 14)
	Parts.lathe(m, Transform3D(Basis(), Vector3(0, 2.15, 2.15)), [[0.0, 0.22, IRON_DK], [0.55, 0.20, IRON_DK], [0.62, 0.34, IRON_DK], [0.80, 0.36, IRON_DK], [0.82, 0.20, IRON_DK]], 10)
	for z in [0.25, 1.15]:
		Parts.lathe(m, Transform3D(Basis(), Vector3(0, 2.12, z)), [[0.0, 0.24, BRASS], [0.24, 0.23, BRASS], [0.36, 0.10, BRASS], [0.38, 0.02, BRASS]], 9)
	m.metal = 0.0
	Parts.box(m, Vector3(0, 1.65, -1.20), Vector3(0.78, 0.72, 0.62), paint)
	Parts.box(m, Vector3(0, 2.44, -1.20), Vector3(0.90, 0.07, 0.80), IRON_DK)
	for sx in [-1.0, 1.0]:
		Parts.box(m, Vector3(sx * 0.785, 1.92, -1.20), Vector3(0.012, 0.25, 0.34), IRON_DK)
	# a short tender behind, with its own coal
	_rail_wheels(m, [-2.25, -2.95], 0.36)
	_bed(m, Vector3(0, 0.95, -2.60), Vector2(0.70, 0.66), 0.62, paint, IRON_DK)
	_load(m, "Fuel", Vector3(0, 1.25, -2.60), Vector2(0.64, 0.60), 0.9)
	Parts.prism(m, Transform3D(), [Vector2(2.75, 0.80), Vector2(3.15, 0.14), Vector2(2.75, 0.14)], -0.55, 0.55, IRON, IRON_DK)


static func _car(m: WW1._Mesh, good: String, paint: Color) -> void:
	_rail_wheels(m, [-1.25, 1.25], 0.38)
	Parts.box(m, Vector3(0, 0.80, 0), Vector3(0.66, 0.09, 1.95), IRON_DK)
	for sz in [-1.0, 1.0]:
		Parts.box(m, Vector3(0, 0.80, sz * 2.05), Vector3(0.10, 0.07, 0.14), IRON_DK)
	if good == "Fuel":      # oil goes in a tank
		m.metal = 0.5
		var c: Color = COLOR["Fuel"].lightened(0.14)
		Parts.lathe(m, Parts.along(Vector3(0, 1.52, -1.82), Vector3(0, 0, 1)), [[0.0, 0.05, c], [0.04, 0.50, c], [0.14, 0.66, c], [1.2, 0.66, c], [1.2, 0.69, paint], [1.42, 0.69, paint], [1.42, 0.66, c],
			[2.2, 0.66, c], [2.2, 0.69, paint], [2.42, 0.69, paint], [2.42, 0.66, c], [3.50, 0.66, c], [3.60, 0.50, c], [3.64, 0.05, c]], 14)
		Parts.lathe(m, Transform3D(Basis(), Vector3(0, 2.10, 0)), [[0.0, 0.30, c], [0.26, 0.29, c], [0.32, 0.20, BRASS], [0.34, 0.02, BRASS]], 10)
		m.metal = 0.0
		return
	_bed(m, Vector3(0, 0.96, 0), Vector2(0.80, 1.85), 0.62 if good in ["Grain", "Materiel"] else 0.26, PLANK_DK.lerp(paint, 0.35), IRON_DK)
	_load(m, good, Vector3(0, 1.32 if good in ["Grain", "Materiel"] else 1.03, 0), Vector2(0.75, 1.75), 1.12)


# ------------------------------------------------------------------ on the water
## A tramp steamer of the 1900s: bridge and funnel aft of the middle, open holds before and behind, a derrick at each.
static func _freighter(m: WW1._Mesh, goods: Array, paint: Color) -> void:
	var h := Ships.Hull.new(36.0, 8.6, 3.9)
	h.full = 0.9
	h.rake = 0.5
	h.sheer = 0.30
	Ships._hull(m, h, Ships._steel(paint, Color("#57504c")), Ships.DECK, Ships.WHITE)
	var y := h.high
	var holds := [[10.2, 2.9], [3.8, 2.9], [-11.0, 3.0]]
	for i in holds.size():
		var z: float = holds[i][0]
		var half := Vector2(2.7 if i != 0 else 2.3, holds[i][1])
		for sx in [-1.0, 1.0]:
			Parts.box(m, Vector3(sx * half.x, y + 0.35, z), Vector3(0.18, 0.5, half.y), Ships.IRON)
			Parts.box(m, Vector3(0, y + 0.35, z + sx * half.y), Vector3(half.x, 0.5, 0.18), Ships.IRON)
		_load(m, goods[i % goods.size()], Vector3(0, y + 0.45, z), half * 0.97, 3.6)
	Ships._house(m, Vector3(0, y, -4.0), Vector3(3.0, 1.1, 3.4), Ships.WHITE)
	Ships._house(m, Vector3(0, y + 2.4, -2.9), Vector3(2.5, 0.9, 1.5), Ships.WHITE)
	Ships._funnel(m, Vector3(0, y + 2.3, -5.6), 1.25, 7.2, paint)
	for z in [7.0, -7.9]:
		Parts.rod(m, [Vector3(0, y, z), Vector3(0, y + 9.5, z)], [0.30, 0.16], Ships.PINE, 6)
		for sz in [-1.0, 1.0]:
			Parts.rod(m, [Vector3(0, y + 1.6, z), Vector3(0, y + 7.0, z + sz * 4.6)], 0.14, Ships.PINE, 5)
	Ships._pole(m, Vector3(0, y + 0.4, -17.0), 4.0, paint, 2.0)


static func _barge(m: WW1._Mesh, goods: Array, paint: Color) -> void:
	var h := Ships.Hull.new(22.0, 6.4, 2.2)
	h.full = 1.0
	h.rake = 0.2
	h.sheer = 0.18
	Ships._hull(m, h, Ships._wood(paint, Ships.PINE), Ships.DECK, Ships.TAR)
	for i in 2:
		_load(m, goods[i % goods.size()], Vector3(0, h.high + 0.1, 5.2 - i * 6.6), Vector2(2.3, 3.0), 3.0)
	Ships._house(m, Vector3(0, h.high, -7.9), Vector3(1.7, 1.0, 1.4), Ships.WHITE, false)
	Parts.rod(m, [Vector3(0.9, h.high + 2.0, -8.0), Vector3(0.9, h.high + 4.2, -8.0)], 0.28, Ships.IRON, 6)
