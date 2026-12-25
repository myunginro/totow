## Ship models for the map, one for each kind of ship. Load with preload (no class_name).
##   body_mesh(kind, color)   one surface, cached; the waterline is at y = 0, the bow points to +Z, no base. Use with InkLook.prop.
##   kind_of(unit)            the kind for a ship of UNITS4 in data/v4/war.json; "" for a land unit.
## Modelled in hundredths of a map unit: a hull 40 long is 0.40 on the map.
extends RefCounted

const WW1 := preload("ww1_infantry.gd")
const Parts := preload("body_parts.gd")

const SCALE := 0.01
const SMALLER := {"leviathan": 0.90, "line_ship": 0.92}      # so that no ship is longer than 0.45
const KINDS := ["sloop", "transport", "frigate", "corvette", "line_ship", "monitor", "ironclad", "torpedo_boat", "privateer", "merchantman", "leviathan"]

const DECK := Color("#c4a273")
const TAR := Color("#7d6650")
const PINE := Color("#a98558")
const GREY := Color("#8f9597")
const IRON := Color("#74787a")
const SAIL := Color("#eae0c6")
const BUFF := Color("#cdb27c")
const WHITE := Color("#e4ddca")
const RUST := Color("#97604a")
const BRASS := Color("#b8944d")
const PORT := Color("#57483d")

const SAIL_ROWS := [0.0, 0.2, 0.38, 0.38, 0.64, 0.64, 0.85, 1.0]      # doubled where a stripe begins and ends

static var _cache := {}
static var _units := {}


static func body_mesh(kind: String, color: Color) -> ArrayMesh:
	var key := "%s|%s" % [kind, color.to_html()]
	if not _cache.has(key):
		var m := Parts.mesh()
		var paint := color.lerp(Color("#8a8f86"), 0.12)
		match kind:
			"transport": _transport(m, paint)
			"frigate": _frigate(m, paint)
			"corvette": _corvette(m, paint)
			"line_ship": _line_ship(m, paint)
			"monitor": _monitor(m, paint)
			"ironclad": _ironclad(m, paint)
			"torpedo_boat": _torpedo_boat(m, paint)
			"privateer": _privateer(m, paint)
			"merchantman": _merchantman(m, paint)
			"leviathan": _leviathan(m, paint)
			_: _sloop(m, paint)
		Parts.shade(m)
		var out := Parts.mesh()
		out.append(m, Transform3D(Basis().scaled(Vector3.ONE * SCALE * SMALLER.get(kind, 1.0)), Vector3.ZERO), -1.0)
		_cache[key] = out.commit()
	return _cache[key]


## Ships whose looks their role does not tell.
const SPECIAL := {
	"Transport": "transport", "Horse Ship": "transport", "Commune Ark": "merchantman", "Grain Barge": "merchantman", "Merchant Warship": "merchantman",
	"Steam Corvette": "corvette", "House Corvette": "corvette", "Cinder Escort": "corvette", "Static Escort": "corvette", "Auxiliary Escort": "corvette", "Diver Tender": "corvette", "Relay Frigate": "corvette",
	"Torpedo Boat": "torpedo_boat", "Smuggler": "privateer", "Contract Cutter": "sloop", "Rescue Cutter": "sloop", "Pirate Brig": "privateer", "Bronze Leviathan": "leviathan",
}
const BY_ROLE := {"Scout": "sloop", "Transport": "transport", "Escort": "frigate", "Line ship": "line_ship", "Monitor": "monitor", "Ironclad": "ironclad", "Raider": "privateer"}


static func kind_of(unit: String) -> String:
	if SPECIAL.has(unit):
		return SPECIAL[unit]
	if _units.is_empty():
		_units = JSON.parse_string(FileAccess.get_file_as_string("res://data/v4/war.json"))["UNITS4"]
	var def: Dictionary = _units.get(unit, {})
	return BY_ROLE.get(def.get("role", ""), "frigate") if def.get("sea", false) else ""


# ------------------------------------------------------------------ hulls
## The lines of a hull. long, beam, high (deck above water), sheer (how much the ends rise), rake (how far the stem leans
## forward; below 0: a ram), full (0 sharp .. 1 bluff bows), stern (width of the stern against the middle).
class Hull:
	var long: float
	var beam: float
	var high: float
	var sheer := 0.25
	var rake := 1.5
	var full := 0.4
	var stern := 0.62

	func _init(l: float, b: float, h: float) -> void:
		long = l
		beam = b
		high = h

	func deck(t: float) -> float:
		return high * (1.0 + sheer * (t * t if t > 0.0 else 0.75 * t * t))

	## t: -1 stern .. 1 bow; v: 0 waterline .. 1 deck; side: -1 or 1.
	func at(t: float, v: float, side: float) -> Vector3:
		var b := 1.0
		if t > 0.0:
			b = pow(maxf(0.0, 1.0 - pow(t, 2.0 + full * 2.5)), 0.85)
		else:
			b = 1.0 - (1.0 - stern) * pow(-t, 2.6)
		var ends := absf(t) * absf(t)
		var k := lerpf(0.90 - 0.45 * ends, 1.0, pow(clampf(v, 0.0, 1.0), 0.7))
		var z := t * long * 0.5 + rake * (v - 0.5) * smoothstep(0.55, 1.0, t) - rake * 0.35 * v * smoothstep(0.7, 1.0, -t)
		return Vector3(side * beam * 0.5 * b * k, v * deck(t), z)


## paint rows from below: [v, colour]; repeat a v for a hard line.
static func _hull(m: WW1._Mesh, h: Hull, rows: Array, deck: Color, rail: Color) -> void:
	var n := 17
	for side in [-1.0, 1.0]:
		var pts := []
		for q in rows:
			var row := []
			for j in n:
				row.append(h.at(-1.0 + 2.0 * j / (n - 1), q[0], side))
			pts.append(row)
		Parts.sheet(m, pts, func(i: int, _j: int) -> Color: return rows[i][1], Vector3(side, 0, 0))
	var stern := []
	for q in rows:
		stern.append([h.at(-1.0, q[0], -1.0), h.at(-1.0, q[0], 1.0)])
	Parts.sheet(m, stern, func(i: int, _j: int) -> Color: return rows[i][1], Vector3(0, 0, -1))
	var top := [[], [], []]
	for j in n:
		var a := h.at(-1.0 + 2.0 * j / (n - 1), 1.0, -1.0)
		var b := h.at(-1.0 + 2.0 * j / (n - 1), 1.0, 1.0)
		top[0].append(a)
		top[1].append((a + b) * 0.5 + Vector3(0, 0.06, 0))
		top[2].append(b)
	Parts.sheet(m, top, func(_i: int, _j: int) -> Color: return deck, Vector3.UP)
	for side in [-1.0, 1.0]:
		var line := []
		for j in 11:
			line.append(h.at(-1.0 + 2.0 * j / 10.0, 1.0, side) + Vector3(0, 0.12, 0))
		Parts.rod(m, line, 0.20, rail, 4)


## Wooden sides: tarred below, planks, a broad band in the nation's colour.
static func _wood(paint: Color, plank: Color) -> Array:
	return [[-0.35, RUST], [0.10, RUST], [0.10, plank], [0.50, plank.lightened(0.05)], [0.50, paint], [0.80, paint], [0.80, plank], [1.0, plank.lightened(0.1)]]


static func _steel(paint: Color, plate: Color) -> Array:
	return [[-0.35, RUST], [0.12, RUST], [0.12, plate], [0.56, plate.lightened(0.05)], [0.56, paint], [0.84, paint], [0.84, plate], [1.0, plate.lightened(0.08)]]


## Gun ports along both sides.
static func _ports(m: WW1._Mesh, h: Hull, v: float, from: float, to: float, n: int, size: float, guns := true) -> void:
	for side in [-1.0, 1.0]:
		for i in n:
			var t := lerpf(from, to, i / float(n - 1))
			var p := h.at(t, v, side)
			var ahead: Vector3 = (h.at(t + 0.02, v, side) - h.at(t - 0.02, v, side)).normalized()
			var out: Vector3 = (ahead.cross(Vector3.UP) * -side).normalized()
			if out.x * side < 0.0:
				out = -out
			Parts.block(m, Transform3D(Basis(ahead, Vector3.UP, ahead.cross(Vector3.UP)), p), Vector3(size, size * 0.9, 0.10), PORT)
			if guns:
				Parts.rod(m, [p, p + out * size * 1.7], size * 0.42, IRON, 6)


# ------------------------------------------------------------------ rigging
## A square sail bellying forward from its yard. stripe: a band of the nation's colour, or null.
static func _square(m: WW1._Mesh, mid: Vector3, half: float, drop: float, stripe, brace: float) -> void:
	var b := Basis(Vector3.UP, brace)
	Parts.rod(m, [mid - b.x * (half + 0.5), mid, mid + b.x * (half + 0.5)], [0.10, 0.17, 0.10], PINE, 5)
	var rows := []
	var from := m.verts.size()
	for v in SAIL_ROWS:
		var row := []
		for j in 7:
			var u := -1.0 + j / 3.0
			var belly := 1.05 * sin(PI * clampf(v * 0.85 + 0.08, 0.0, 1.0)) * (1.0 - 0.75 * u * u) * minf(1.0, half * 0.28)
			row.append(mid + b.x * (u * half * (1.0 + 0.10 * v)) + b.z * (0.18 + belly) - Vector3(0, drop * v - 0.35 * v * (1.0 - u * u) * 0.8, 0))
		rows.append(row)
	Parts.sheet(m, rows, func(i: int, j: int) -> Color:
		return stripe if stripe != null and (i == 3 or i == 4) else WW1._shade(SAIL, -0.05 if j % 2 == 1 else 0.02), b.z, true)
	_glow(m, from)


## Light shines through canvas: turn its normals up, or a sail's shaded side goes a heavy grey.
static func _glow(m: WW1._Mesh, from: int) -> void:
	for i in range(from, m.verts.size()):
		m.norms[i] = (m.norms[i] * 0.6 + Vector3.UP).normalized()


## A fore-and-aft sail between four corners.
static func _gaff(m: WW1._Mesh, corners: Array, belly: Vector3, stripe = null) -> void:
	var rows := []
	var from := m.verts.size()
	for v in SAIL_ROWS:
		var row := []
		for j in 5:
			var u := j / 4.0
			var p: Vector3 = (corners[0] as Vector3).lerp(corners[1], u).lerp((corners[3] as Vector3).lerp(corners[2], u), v)
			row.append(p + belly * sin(PI * u) * sin(PI * v * 0.8 + 0.3))
		rows.append(row)
	Parts.sheet(m, rows, func(i: int, _j: int) -> Color: return stripe if stripe != null and (i == 3 or i == 4) else SAIL, belly, true)
	_glow(m, from)


## A mast stepped at (y, z), with its top at `top`. No shrouds: at this size they are only black lines.
static func _mast(m: WW1._Mesh, h: Hull, t: float, top: float, rake := 0.0) -> Vector3:
	var foot := Vector3(0, h.deck(t) - 0.2, t * h.long * 0.5)
	var tip := Vector3(0, top, foot.z - rake)
	Parts.rod(m, [foot, foot.lerp(tip, 0.6), tip], [0.42, 0.32, 0.14], PINE, 6)
	return tip


static func _flag(m: WW1._Mesh, at: Vector3, size: float, paint: Color) -> void:
	var rows := []
	for i in 3:
		var row := []
		for j in 6:
			var u := j / 5.0
			row.append(at + Vector3(sin(u * 5.5) * 0.22 * size * (0.3 + u), -i * 0.5 * size, -u * size * 1.65))
		rows.append(row)
	Parts.sheet(m, rows, func(_i: int, j: int) -> Color: return WW1._shade(paint, 0.10 if j == 1 or j == 4 else -0.04), Vector3.RIGHT, true)


static func _bowsprit(m: WW1._Mesh, h: Hull, long: float, rise: float) -> Vector3:
	var from := h.at(1.0, 1.0, 1.0)
	var tip := from + Vector3(0, rise, long)
	Parts.rod(m, [from - Vector3(0, rise, long) * 0.35, tip], [0.24, 0.10], PINE, 6)
	return tip


static func _jib(m: WW1._Mesh, mast: Vector3, foot: Vector3, tip: Vector3) -> void:
	_gaff(m, [mast, mast, tip, foot], Vector3(0.7, 0, 0))


# ------------------------------------------------------------------ steam and steel
static func _funnel(m: WW1._Mesh, at: Vector3, r: float, tall: float, paint: Color, base := BUFF, rake := 0.06) -> void:
	var xf := Parts.along(at, Vector3(0, 1, -rake))
	Parts.lathe(m, xf, [[0.0, r * 1.15, base], [tall * 0.06, r, base], [tall * 0.55, r, base], [tall * 0.55, r * 1.02, paint], [tall * 0.80, r * 1.02, paint], [tall * 0.80, r, IRON], [tall * 0.96, r, IRON],
		[tall * 0.97, r * 1.12, IRON], [tall, r * 1.12, IRON], [tall, r * 0.78, IRON.darkened(0.25)], [tall * 0.92, r * 0.7, IRON.darkened(0.35)]], 12)


static func _house(m: WW1._Mesh, at: Vector3, half: Vector3, color: Color, windows := true) -> void:
	Parts.box(m, at + Vector3(0, half.y, 0), half, color)
	Parts.box(m, at + Vector3(0, half.y * 2.0 + 0.10, 0), Vector3(half.x + 0.22, 0.12, half.z + 0.22), DECK.darkened(0.12))
	if windows:
		var n := maxi(2, roundi(half.z / 0.75))
		for sx in [-1.0, 1.0]:
			for i in n:
				Parts.box(m, at + Vector3(sx * half.x, half.y * 1.15, lerpf(-half.z, half.z, (i + 0.5) / n)), Vector3(0.05, half.y * 0.32, 0.22), PORT)
		for i in 3:
			Parts.box(m, at + Vector3((i - 1) * half.x * 0.62, half.y * 1.2, half.z), Vector3(half.x * 0.20, half.y * 0.30, 0.05), PORT)


## A round turret with its guns; `aim` turns it about the upright axis (0 = forward).
static func _turret(m: WW1._Mesh, at: Vector3, r: float, tall: float, guns: int, long: float, aim: float, color: Color, paint: Color) -> void:
	var b := Basis(Vector3.UP, aim)
	Parts.lathe(m, Transform3D(b, at), [[-0.3, r * 1.08, IRON], [tall * 0.18, r * 1.08, paint], [tall * 0.18, r, color], [tall * 0.86, r * 0.95, color], [tall, r * 0.78, color.lightened(0.1)], [tall + 0.02, 0.02, color.lightened(0.1)]], 14)
	for i in guns:
		var x := (i - (guns - 1) * 0.5) * r * 0.80
		var from := at + b * Vector3(x, tall * 0.55, r * 0.70)
		var d := b * Vector3(0, 0.08, 1).normalized()
		var g := r * 0.17
		Parts.lathe(m, Parts.along(from, d), [[0.0, g * 1.35, IRON], [long * 0.35, g * 1.3, IRON], [long * 0.36, g, IRON], [long * 0.9, g * 0.85, IRON], [long * 0.91, g * 1.15, IRON], [long, g * 1.15, IRON], [long + 0.02, g * 0.4, PORT]], 8)


static func _boat(m: WW1._Mesh, at: Vector3, long: float) -> void:
	m.ball(at, Vector3(long * 0.20, long * 0.17, long * 0.5), Basis(), 8, 5, WHITE)
	Parts.box(m, at + Vector3(0, long * 0.12, 0), Vector3(long * 0.15, 0.06, long * 0.36), PINE)


static func _pole(m: WW1._Mesh, at: Vector3, tall: float, paint: Color, size: float) -> void:
	Parts.rod(m, [at, at + Vector3(0, tall, 0)], [0.12, 0.07], PINE, 5)
	_flag(m, at + Vector3(0, tall - 0.1, 0), size, paint)


# ------------------------------------------------------------------ the ships
static func _sloop(m: WW1._Mesh, paint: Color) -> void:
	var h := Hull.new(20.0, 5.0, 2.3)
	h.rake = 2.2
	_hull(m, h, _wood(paint, PINE.darkened(0.05)), DECK, TAR)
	_house(m, Vector3(0, h.deck(-0.45), -4.8), Vector3(1.2, 0.65, 1.6), WHITE)
	var tip := _bowsprit(m, h, 4.6, 1.4)
	var top := _mast(m, h, 0.18, 19.0, 0.6)
	var z := 0.18 * 10.0
	Parts.rod(m, [Vector3(0, 4.6, z - 0.4), Vector3(0.7, 4.4, -9.8)], 0.15, PINE, 5)
	Parts.rod(m, [Vector3(0, 12.6, z - 0.6), Vector3(0.5, 15.8, -6.4)], 0.13, PINE, 5)
	_gaff(m, [Vector3(0, 12.4, z - 0.7), Vector3(0.5, 15.6, -6.2), Vector3(0.7, 4.7, -9.4), Vector3(0, 4.9, z - 0.7)], Vector3(1.1, 0, 0), paint)
	_jib(m, top - Vector3(0, 2.2, 0), h.at(0.86, 1.0, 1.0) * Vector3(0, 1, 1) + Vector3(0, 0.8, 0), tip)
	_square(m, Vector3(0, 17.2, z + 0.1), 3.0, 3.6, null, 0.45)
	_flag(m, top + Vector3(0, 0.1, 0), 1.7, paint)


static func _transport(m: WW1._Mesh, paint: Color) -> void:
	var h := Hull.new(35.0, 8.0, 3.8)
	h.full = 0.8
	h.rake = 0.9
	h.sheer = 0.32
	_hull(m, h, _steel(paint, Color("#8a7a6a")), DECK, WHITE)
	var y := h.high
	_house(m, Vector3(0, y, -1.0), Vector3(2.7, 1.0, 6.0), WHITE)
	_house(m, Vector3(0, y + 2.2, 1.6), Vector3(2.1, 0.8, 2.0), WHITE)
	_funnel(m, Vector3(0, y + 2.1, -3.0), 1.25, 7.0, paint)
	for z in [9.8, -11.2]:
		Parts.rod(m, [Vector3(0, y, z), Vector3(0, y + 10.0, z - 0.4)], [0.28, 0.12], PINE, 6)
		for d in [-1.0, 1.0]:      # derricks
			Parts.rod(m, [Vector3(0, y + 1.2, z), Vector3(d * 1.6, y + 6.0, z + d * 3.0)], 0.13, PINE, 5)
			Parts.box(m, Vector3(0, y + 0.45, z + d * 2.5), Vector3(1.6, 0.42, 1.15), PINE.darkened(0.05))
	for sx in [-1.0, 1.0]:
		for z in [-5.6, -2.6]:
			_boat(m, Vector3(sx * 3.1, y + 2.6, z), 2.4)
	_pole(m, h.at(-0.97, 1.0, 0.0) + Vector3(0, 0, 0), 4.6, paint, 2.0)


## Three-masted rig. rows: [t, mast top, lowest yard half width]
static func _ship_rig(m: WW1._Mesh, h: Hull, masts: Array, paint: Color, levels := 3) -> void:
	var tip := _bowsprit(m, h, h.long * 0.19, h.long * 0.075)
	for i in masts.size():
		var q: Array = masts[i]
		var top := _mast(m, h, q[0], q[1], 0.4)
		var z: float = q[0] * h.long * 0.5
		var low := h.deck(q[0]) + 1.6
		var each: float = (q[1] - 0.9 - low) / (levels + 0.12)
		for k in levels:
			var half: float = q[2] * (1.0 - 0.24 * k)
			_square(m, Vector3(0, low + each * (k + 1.0), z + 0.35), half, each * 0.93, paint if i == 0 and k == mini(1, levels - 1) else null, 0.45)
		_flag(m, top + Vector3(0, 0.1, 0), 1.5 if i > 0 else 2.0, paint)
		if i == 1:
			_jib(m, top - Vector3(0, q[1] * 0.28, 0), h.at(0.88, 1.0, 0.0) + Vector3(0, 0.6, 0), tip)


static func _frigate(m: WW1._Mesh, paint: Color) -> void:
	var h := Hull.new(33.0, 7.0, 4.0)
	h.rake = 2.0
	_hull(m, h, _wood(paint, TAR.lightened(0.05)), DECK, TAR)
	_ports(m, h, 0.65, -0.72, 0.66, 9, 0.34)
	_ship_rig(m, h, [[0.02, 23.5, 5.4], [0.60, 21.0, 4.7], [-0.62, 18.5, 3.9]], paint)
	_funnel(m, Vector3(0, h.high, 4.7), 0.85, 5.6, paint)
	_boat(m, Vector3(0, h.high + 0.8, -4.8), 3.2)
	_pole(m, h.at(-0.98, 1.0, 0.0), 3.4, paint, 2.0)


static func _corvette(m: WW1._Mesh, paint: Color) -> void:
	var h := Hull.new(29.0, 6.0, 3.0)
	h.rake = 1.0
	_hull(m, h, _steel(paint, WHITE.darkened(0.08)), DECK, IRON)
	var y := h.high
	_house(m, Vector3(0, y, 4.0), Vector3(1.6, 1.0, 1.7), WHITE)
	Parts.box(m, Vector3(0, y + 2.5, 4.4), Vector3(2.1, 0.30, 0.9), WHITE)
	_funnel(m, Vector3(0, y, 0.2), 1.05, 6.6, paint)
	_funnel(m, Vector3(0, y, -3.6), 1.05, 6.6, paint)
	_turret(m, Vector3(0, h.deck(0.62), 9.0), 1.25, 1.5, 1, 2.8, 0.0, GREY, paint)
	_turret(m, Vector3(0, h.deck(-0.65), -9.4), 1.25, 1.5, 1, 2.8, PI, GREY, paint)
	for sx in [-1.0, 1.0]:
		_turret(m, Vector3(sx * 2.2, y, -0.8), 0.65, 1.1, 1, 1.9, sx * 1.0, GREY, paint)
		_boat(m, Vector3(sx * 2.0, y + 1.1, -5.6), 2.2)
	_mast(m, h, 0.14, 15.5, 0.6)
	_mast(m, h, -0.52, 13.5, 0.6)
	Parts.rod(m, [Vector3(-2.0, 12.2, 1.55), Vector3(2.0, 12.2, 1.55)], 0.10, PINE, 5)
	_flag(m, Vector3(0, 15.4, 1.4), 1.8, paint)
	_pole(m, h.at(-0.97, 1.0, 0.0), 3.6, paint, 1.9)


static func _line_ship(m: WW1._Mesh, paint: Color) -> void:
	var h := Hull.new(37.0, 9.4, 6.2)
	h.full = 0.75
	h.rake = 1.8
	h.stern = 0.72
	var cream := Color("#d9c79c")
	_hull(m, h, [[-0.25, RUST], [0.08, RUST], [0.08, TAR], [0.28, TAR], [0.28, cream], [0.44, cream], [0.44, TAR], [0.62, TAR], [0.62, paint], [0.80, paint], [0.80, TAR], [1.0, TAR.lightened(0.1)]], DECK, TAR)
	_ports(m, h, 0.36, -0.78, 0.68, 11, 0.36)
	_ports(m, h, 0.71, -0.78, 0.68, 11, 0.34)
	# stern gallery and poop
	var y := h.deck(-0.8)
	_house(m, Vector3(0, y - 0.2, -14.6), Vector3(3.0, 0.75, 2.6), cream)
	for i in 5:
		Parts.box(m, h.at(-1.0, 0.66, 0.0) + Vector3((i - 2) * 1.15, 0, -0.05), Vector3(0.36, 0.62, 0.08), Color("#f0e2ae"))
	_ship_rig(m, h, [[0.02, 27.0, 6.6], [0.58, 24.5, 5.7], [-0.58, 21.5, 4.6]], paint)
	_pole(m, Vector3(0, y + 1.4, -16.8), 4.2, paint, 2.8)
	_boat(m, Vector3(0, h.high + 0.8, 5.0), 3.6)


static func _monitor(m: WW1._Mesh, paint: Color) -> void:
	var h := Hull.new(28.0, 8.6, 1.5)
	h.full = 1.0
	h.rake = 0.3
	h.stern = 0.45
	h.sheer = 0.05
	_hull(m, h, [[-0.6, RUST], [0.15, RUST], [0.15, paint], [0.75, paint], [0.75, GREY], [1.0, GREY]], GREY.lightened(0.12), IRON)
	_turret(m, Vector3(0, 1.6, 4.8), 3.0, 2.7, 2, 5.4, 0.0, GREY, paint)
	Parts.lathe(m, Transform3D(Basis(), Vector3(0, 4.2, 4.0)), [[0.0, 1.0, IRON], [1.1, 1.0, IRON], [1.35, 0.8, IRON], [1.36, 0.02, IRON]], 10)
	_house(m, Vector3(0, 1.6, -2.0), Vector3(1.8, 0.95, 2.4), GREY.lightened(0.15))
	_funnel(m, Vector3(0, 3.6, -2.8), 1.15, 5.4, paint, GREY)
	Parts.rod(m, [Vector3(0, 3.6, -0.6), Vector3(0, 11.0, -0.8)], [0.26, 0.10], PINE, 6)
	_flag(m, Vector3(0, 10.9, -0.8), 1.8, paint)
	_boat(m, Vector3(0, 2.4, -8.2), 3.4)
	for sx in [-1.0, 1.0]:
		for z in [-3.2, -1.0]:
			Parts.lathe(m, Transform3D(Basis(), Vector3(sx * 2.7, 1.6, z)), [[0.0, 0.32, WHITE], [1.0, 0.32, WHITE], [1.05, 0.50, WHITE], [1.6, 0.45, WHITE], [1.62, 0.02, PORT]], 8)
	_pole(m, Vector3(0, 1.5, -13.2), 3.4, paint, 1.8)


static func _ironclad(m: WW1._Mesh, paint: Color) -> void:
	var h := Hull.new(38.0, 9.0, 3.9)
	h.full = 0.7
	h.rake = -2.4
	h.sheer = 0.12
	_hull(m, h, _steel(paint, GREY), DECK.darkened(0.04), IRON)
	var y := h.high
	_turret(m, Vector3(0, h.deck(0.5), 9.6), 2.3, 2.2, 2, 5.0, 0.0, GREY.lightened(0.06), paint)
	_turret(m, Vector3(0, h.deck(-0.55), -10.6), 2.3, 2.2, 2, 5.0, PI, GREY.lightened(0.06), paint)
	_house(m, Vector3(0, y, 0.0), Vector3(2.7, 1.1, 6.0), GREY.lightened(0.14))
	_house(m, Vector3(0, y + 2.4, 4.4), Vector3(1.7, 0.9, 1.3), WHITE)
	Parts.box(m, Vector3(0, y + 4.6, 4.6), Vector3(2.9, 0.32, 0.8), WHITE)
	_funnel(m, Vector3(0, y + 2.3, 1.0), 1.25, 6.4, paint)
	_funnel(m, Vector3(0, y + 2.3, -2.8), 1.25, 6.4, paint)
	for sx in [-1.0, 1.0]:
		for z in [-3.6, 0.0, 3.6]:      # casemate guns
			_turret(m, Vector3(sx * 3.4, y - 0.3, z), 0.80, 1.3, 1, 2.2, sx * 1.25, GREY.lightened(0.06), paint)
		_boat(m, Vector3(sx * 2.2, y + 3.0, -5.0), 2.4)
	for q in [[5.6, 18.5], [-5.8, 16.5]]:
		Parts.rod(m, [Vector3(0, y + 2.0, q[0]), Vector3(0, q[1], q[0] - 0.3)], [0.42, 0.16], BUFF, 7)
		Parts.lathe(m, Transform3D(Basis(), Vector3(0, q[1] * 0.70, q[0] - 0.2)), [[0.0, 0.5, BUFF], [0.35, 1.05, GREY], [0.95, 1.05, GREY], [0.96, 0.4, PORT]], 10)
	_flag(m, Vector3(0, 18.4, 5.3), 2.2, paint)
	_pole(m, h.at(-0.97, 1.0, 0.0), 4.0, paint, 2.4)


static func _torpedo_boat(m: WW1._Mesh, paint: Color) -> void:
	var h := Hull.new(23.0, 3.7, 1.7)
	h.rake = -0.5
	h.full = 0.1
	h.sheer = 0.30
	_hull(m, h, _steel(paint, GREY), GREY.lightened(0.14), IRON)
	# a rounded turtleback forward
	m.ball(Vector3(0, 1.75, 6.2), Vector3(1.35, 0.85, 3.6), Basis(), 10, 6, GREY.lightened(0.05))
	Parts.lathe(m, Transform3D(Basis(), Vector3(0, 1.7, 3.0)), [[0.0, 1.05, GREY], [1.9, 1.0, GREY], [2.1, 0.7, GREY], [2.11, 0.02, GREY]], 10)
	Parts.box(m, Vector3(0, 3.35, 3.95), Vector3(0.55, 0.16, 0.10), PORT)
	_funnel(m, Vector3(0, 1.7, 0.4), 0.72, 4.2, paint, GREY)
	_funnel(m, Vector3(0, 1.7, -2.0), 0.72, 4.2, paint, GREY)
	for q in [[-5.0, 0.55], [-8.0, -0.45]]:      # torpedo tubes on the deck
		var d := Vector3(sin(q[1]), 0, cos(q[1]))
		var at := Vector3(0, 2.6, q[0])
		Parts.lathe(m, Transform3D(Basis(), Vector3(0, 1.6, q[0])), [[0.0, 0.6, IRON], [0.7, 0.45, IRON]], 8)
		Parts.rod(m, [at - d * 1.5, at + d * 1.5], 0.40, BRASS, 9)
	Parts.rod(m, [Vector3(0, 3.6, 2.4), Vector3(0, 9.6, 2.0)], [0.16, 0.08], PINE, 5)
	_flag(m, Vector3(0, 9.5, 2.0), 1.4, paint)
	_pole(m, h.at(-0.96, 1.0, 0.0), 2.6, paint, 1.4)


static func _privateer(m: WW1._Mesh, paint: Color) -> void:
	var h := Hull.new(27.0, 6.2, 3.1)
	h.rake = 3.0
	h.sheer = 0.38
	h.full = 0.2
	_hull(m, h, _wood(paint, TAR), DECK, TAR)
	_ports(m, h, 0.65, -0.55, 0.50, 6, 0.32)
	var tip := _bowsprit(m, h, 6.0, 2.4)
	# a topsail schooner: square sails forward, big fore-and-aft sails behind
	var fore := _mast(m, h, 0.36, 19.5, 1.2)
	var main := _mast(m, h, -0.22, 21.0, 1.6)
	for q in [[fore, 0.36, -2.4], [main, -0.22, -13.2]]:
		var z: float = q[1] * h.long * 0.5
		var top: float = q[0].y
		var aft: float = q[2]
		Parts.rod(m, [Vector3(0, 5.2, z - 0.4), Vector3(0.9, 5.0, aft)], 0.15, PINE, 5)
		Parts.rod(m, [Vector3(0, top * 0.66, z - 0.8), Vector3(0.6, top * 0.80, lerpf(z, aft, 0.72))], 0.13, PINE, 5)
		_gaff(m, [Vector3(0, top * 0.65, z - 0.9), Vector3(0.6, top * 0.79, lerpf(z, aft, 0.70)), Vector3(0.9, 5.3, aft + 0.3), Vector3(0, 5.5, z - 0.6)], Vector3(1.2, 0, 0), paint if q[1] < 0.0 else null)
	_square(m, Vector3(0, 18.0, 4.0), 3.0, 3.0, null, 0.45)
	_square(m, Vector3(0, 14.8, 4.3), 4.0, 3.4, null, 0.45)
	_jib(m, fore - Vector3(0, 3.0, 0), h.at(0.80, 1.0, 0.0) + Vector3(0, 0.7, 0), tip)
	_flag(m, main + Vector3(0, 0.1, 0), 2.2, paint)


static func _merchantman(m: WW1._Mesh, paint: Color) -> void:
	var h := Hull.new(31.0, 9.0, 3.9)
	h.full = 1.0
	h.rake = 1.4
	h.sheer = 0.42
	h.stern = 0.74
	_hull(m, h, _wood(paint, PINE.darkened(0.08)), DECK, TAR)
	_house(m, Vector3(0, h.deck(-0.72), -11.4), Vector3(2.9, 1.0, 2.6), Color("#c8ad7c"))
	_ship_rig(m, h, [[0.05, 21.0, 6.0], [0.62, 18.5, 5.0], [-0.52, 17.0, 4.2]], paint, 2)
	# deck cargo
	var goods := [Color("#b98d5e"), Color("#d6c69c"), Color("#9c7a50")]
	for q in [[-1.6, 4.6, 0], [1.5, 4.9, 1], [-1.3, -2.6, 1], [1.6, -2.9, 2], [0.0, 6.4, 2]]:
		Parts.box(m, Vector3(q[0], h.high + 0.75, q[1]), Vector3(0.95, 0.70, 0.85), goods[q[2]])
	_pole(m, Vector3(0, h.deck(-0.9) + 1.6, -13.8), 4.0, paint, 2.3)


## The refugee flagship: a bronze-plated giant, half fortress and half town.
static func _leviathan(m: WW1._Mesh, paint: Color) -> void:
	var h := Hull.new(45.0, 11.6, 4.8)
	h.full = 0.9
	h.rake = -2.6
	h.sheer = 0.18
	h.stern = 0.7
	var bronze := Color("#a98654")
	var patina := Color("#7fa08f")
	_hull(m, h, [[-0.3, RUST], [0.10, RUST], [0.10, patina], [0.34, bronze.darkened(0.08)], [0.56, bronze], [0.56, paint], [0.82, paint], [0.82, bronze], [1.0, bronze.lightened(0.12)]], DECK, bronze.darkened(0.2))
	_ports(m, h, 0.36, -0.7, 0.62, 10, 0.42)
	var y := h.high
	_turret(m, Vector3(0, h.deck(0.56), 12.6), 2.8, 2.5, 2, 6.0, 0.0, bronze, paint)
	_turret(m, Vector3(0, h.deck(-0.66), -15.0), 2.8, 2.5, 2, 5.0, PI, bronze, paint)
	# stepped decks with lit windows
	_house(m, Vector3(0, y, -1.0), Vector3(4.0, 1.3, 9.0), Color("#cdb88c"))
	_house(m, Vector3(0, y + 2.8, -1.0), Vector3(3.1, 1.1, 6.6), Color("#d9c79f"))
	_house(m, Vector3(0, y + 5.2, 3.4), Vector3(2.0, 1.1, 1.9), WHITE)
	Parts.lathe(m, Transform3D(Basis(), Vector3(0, y + 7.6, 3.4)), [[0.0, 1.5, bronze], [0.5, 1.5, bronze], [1.3, 1.15, patina], [1.9, 0.5, patina], [2.0, 0.12, BRASS], [3.0, 0.05, BRASS]], 12)
	for z in [0.2, -2.8, -5.8]:
		_funnel(m, Vector3(0, y + 5.0, z), 1.25, 6.8, paint, bronze.lightened(0.1))
	for sx in [-1.0, 1.0]:
		for z in [-7.0, -2.4, 2.2, 6.6]:
			_turret(m, Vector3(sx * 4.6, y - 0.2, z), 0.95, 1.5, 1, 2.6, sx * 1.2, bronze, paint)
		for z in [-5.0, -1.8]:
			_boat(m, Vector3(sx * 3.7, y + 3.6, z), 2.6)
	Parts.rod(m, [Vector3(0, y + 4.8, -8.0), Vector3(0, 20.0, -8.4)], [0.40, 0.14], PINE, 7)
	Parts.rod(m, [Vector3(-2.6, 16.6, -8.3), Vector3(2.6, 16.6, -8.3)], 0.13, PINE, 5)
	_flag(m, Vector3(0, 19.9, -8.4), 2.8, paint)
	_pole(m, h.at(-0.97, 1.0, 0.0), 4.4, paint, 2.6)
