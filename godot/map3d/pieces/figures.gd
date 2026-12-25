## Men, horses and camels for the unit bodies. Load with preload. Everything is in metres: y up, facing +Z, right hand on -X,
## feet at y = 0. The caller scales and places them (see unit_bodies.gd).
extends RefCounted

const WW1 := preload("ww1_infantry.gd")
const Parts := preload("body_parts.gd")

const FELT := Color("#8b7550")
const FUR := Color("#75604f")

## Heights of a mounted man's hips above a horse's feet.
const SEAT := 1.60


# ------------------------------------------------------------------ poses
## Poses as in WW1._pose, plus "drop": how far the hips are moved from a standing man's.
static func pose(kind: String) -> Dictionary:
	match kind:
		"kneel":      # one knee on the ground, aiming
			var grip := Vector3(-0.115, 1.075, 0.30)
			return {"lean": 5.0, "yaw": -30.0, "head": Vector3(8.0, -6.0, 12.0), "drop": Vector3(0, -0.385, 0),
				"legs": [[Vector3(-0.095, 0.55, 0.0), Vector3(-0.16, 0.10, 0.03), Vector3(-0.15, 0.17, -0.38), -8.0, 62.0],
					[Vector3(0.095, 0.55, 0.0), Vector3(0.15, 0.53, 0.38), Vector3(0.14, 0.11, 0.37), 4.0, 0.0]],
				"rifle": [grip, Vector3(0, 0, 1), Vector3(0, 1, 0)], "right": grip, "left": grip + Vector3(0.0, -0.03, 0.31),
				"elbow_r": Vector3(-1.0, -0.4, 0.0), "elbow_l": Vector3(0.4, -1.0, 0.0)}
		"stalk":      # bent low, moving forward, rifle across the body
			var u := Vector3(0.62, 0.30, 0.50).normalized()
			var grip := Vector3(-0.17, 0.86, 0.36)
			return {"lean": 30.0, "yaw": -8.0, "head": Vector3(-4.0, 0.0, 0.0), "drop": Vector3(0, -0.20, -0.04),
				"legs": [[Vector3(-0.095, 0.74, -0.05), Vector3(-0.15, 0.44, -0.24), Vector3(-0.15, 0.18, -0.50), -14.0, 32.0],
					[Vector3(0.095, 0.74, -0.03), Vector3(0.14, 0.55, 0.30), Vector3(0.14, 0.11, 0.28), 6.0, 0.0]],
				"rifle": [grip, u, Vector3(-0.3, 1.0, 0.1)], "right": grip, "left": grip + u * 0.40,
				"elbow_r": Vector3(-1.0, -0.3, -0.5), "elbow_l": Vector3(0.9, -0.8, 0.0)}
		"slope":      # marching, the rifle on the right shoulder
			var u := Vector3(-0.02, 0.86, -0.52).normalized()
			var grip := Vector3(-0.25, 1.10, 0.235)
			return {"lean": 3.0, "yaw": 3.0, "head": Vector3(-1.0, 0.0, 0.0), "drop": Vector3.ZERO,
				"legs": [[Vector3(-0.095, 0.93, 0.0), Vector3(-0.11, 0.55, 0.17), Vector3(-0.12, 0.12, 0.25), -6.0, -6.0],
					[Vector3(0.095, 0.93, 0.0), Vector3(0.11, 0.51, -0.07), Vector3(0.12, 0.15, -0.30), 8.0, 22.0]],
				"rifle": [grip, u, Vector3(0, -0.52, -0.86)], "right": grip, "left": Vector3(0.30, 0.90, 0.20),
				"elbow_r": Vector3(-0.6, -0.8, -0.6), "elbow_l": Vector3(0.5, 0.0, -1.0), "left_free": true}
		"stand":      # at ease, hands free for the caller to place
			return {"lean": 0.0, "yaw": 0.0, "head": Vector3.ZERO, "drop": Vector3.ZERO,
				"legs": [[Vector3(-0.095, 0.93, 0), Vector3(-0.115, 0.51, 0.02), Vector3(-0.14, 0.1, 0.0), -18.0, 0.0],
					[Vector3(0.095, 0.93, 0), Vector3(0.115, 0.51, 0.03), Vector3(0.14, 0.1, 0.03), 18.0, 0.0]],
				"right": Vector3(-0.31, 0.86, 0.06), "left": Vector3(0.31, 0.86, 0.06),
				"elbow_r": Vector3(-0.5, 0.0, -1.0), "elbow_l": Vector3(0.5, 0.0, -1.0), "right_free": true, "left_free": true}
		"walk":
			var d := pose("slope")
			d.erase("rifle")
			d.merge({"right": Vector3(-0.31, 0.89, 0.18), "left": Vector3(0.31, 0.88, -0.06), "elbow_r": Vector3(-0.4, 0, -1),
				"elbow_l": Vector3(0.4, 0, -1), "right_free": true, "left_free": true}, true)
			return d
		"crew":       # kneeling at a gun, hands free
			var d := pose("kneel")
			d.erase("rifle")
			d.merge({"lean": 10.0, "yaw": 0.0, "head": Vector3(6, 0, 0), "right": Vector3(-0.16, 0.86, 0.42),
				"left": Vector3(0.16, 0.86, 0.42)}, true)
			return d
		"ride":       # astride; the feet hang at stirrup height
			var s := SEAT
			return {"lean": 4.0, "yaw": 0.0, "head": Vector3(0.0, 0.0, 0.0), "drop": Vector3(0, s - 0.93, 0),
				"legs": [[Vector3(-0.11, s, 0.02), Vector3(-0.335, s - 0.27, 0.25), Vector3(-0.345, s - 0.66, 0.07), -12.0, -10.0],
					[Vector3(0.11, s, 0.02), Vector3(0.335, s - 0.27, 0.25), Vector3(0.345, s - 0.66, 0.07), 12.0, -10.0]],
				"right": Vector3(-0.24, s + 0.13, 0.28), "left": Vector3(0.07, s + 0.16, 0.36),
				"elbow_r": Vector3(-0.7, -0.6, -0.6), "elbow_l": Vector3(0.7, -0.7, -0.3), "mounted": true}
	var p: Dictionary = WW1._pose(kind)
	p["drop"] = Vector3.ZERO
	if kind == "guard":
		p["left_free"] = true
	return p


# ------------------------------------------------------------------ the man
## One man. Keys of `d` (all optional but "pose"): pose (a name or a dictionary from pose()), coat, trim, trousers, shin
## ("puttee", "boot", "gaiter", "loose"), hat, hat_color, dress ("tunic", "coat", "robe"), cuirass (a colour), pack ("pack", "roll"),
## belt (colour or null), weapon ("rifle", "bayonet", ""), variant (face and shade), beard.
static func man(d: Dictionary) -> WW1._Mesh:
	var m := Parts.mesh()
	var P: Dictionary = pose(d["pose"]) if d["pose"] is String else d["pose"]
	var variant: int = d.get("variant", 0)
	var coat: Color = d["coat"]
	var trim: Color = d.get("trim", coat)
	var skin := WW1._shade(WW1.SKIN, [0.0, -0.12, 0.06][variant % 3])
	var lean := deg_to_rad(P["lean"])
	var yaw := deg_to_rad(P["yaw"])
	var drop: Vector3 = P["drop"]
	var pivot := Vector3(0, 1.0, 0)
	var upper := func(w: float) -> Transform3D:
		var b := Basis(Vector3.UP, yaw * w) * Basis(Vector3.RIGHT, lean * w)
		return Transform3D(b, pivot - b * pivot + drop)
	var U: Transform3D = upper.call(1.0)
	var dress: String = d.get("dress", "tunic")
	if dress != "robe" or P.has("mounted"):
		_legs(m, P, d.get("trousers", coat.darkened(0.15)), d.get("shin", "puttee"))
	else:
		for L in P["legs"]:
			_foot(m, L[2], L[3], 0.0)
	if dress == "coat":
		P["stride"] = P.get("stride", 0.1)
		WW1._skirt(m, P, upper, coat, variant)
	else:
		_skirt(m, upper, coat, trim, dress, P, variant)
	if dress == "robe":
		_mantle(m, U, coat, trim)
	else:
		WW1._torso(m, U, coat, trim)
	if d.has("cuirass"):
		_cuirass(m, U, d["cuirass"])
	if d.get("belt", WW1.LEATHER) != null and not d.has("cuirass"):
		_belt(m, U, d.get("belt", WW1.LEATHER), dress != "robe")
	_pack(m, U, d.get("pack", ""), coat)
	var hb: Vector3 = P["head"]
	var X := Transform3D(Basis.from_euler(Vector3(deg_to_rad(hb.x), deg_to_rad(hb.y), deg_to_rad(hb.z))), U * Vector3(0, 1.465, 0.005))
	_head(m, X, skin, variant, d.get("beard", false))
	_hat(m, X, d.get("hat", ""), d.get("hat_color", coat), trim)
	if P.has("rifle") and d.get("weapon", "rifle") != "":
		var u: Vector3 = P["rifle"][1].normalized()
		var v: Vector3 = P["rifle"][2]
		rifle(m, P["rifle"][0], u, (v - u * v.dot(u)).normalized(), d.get("weapon", "rifle") == "bayonet")
	for side in [-1.0, 1.0]:
		var n := "right" if side < 0.0 else "left"
		var wide: float = 1.45 if dress == "robe" else 1.0
		_arm(m, U * Vector3(side * 0.212, 1.375, -0.005), P[n], P["elbow_r" if side < 0.0 else "elbow_l"], coat, trim, skin, P.has(n + "_free"), wide)
	return m


static func _legs(m: WW1._Mesh, P: Dictionary, trousers: Color, shin: String) -> void:
	for li in 2:
		var side := -1.0 if li == 0 else 1.0
		var L: Array = P["legs"][li]
		var hip: Vector3 = L[0]
		var knee: Vector3 = L[1]
		var ankle: Vector3 = L[2]
		m.leg = 0.0 if P.has("mounted") else side
		m.tube([hip + (hip - knee).normalized() * 0.03, hip.lerp(knee, 0.25), hip.lerp(knee, 0.65), knee, knee.lerp(ankle, 0.12)],
			[0.095, 0.102, 0.086, 0.076, 0.066], Vector3(0, 0, 1), 8, WW1._flat(trousers))
		match shin:
			"loose":
				m.tube([knee.lerp(ankle, 0.05), knee.lerp(ankle, 0.5), knee.lerp(ankle, 0.95), knee.lerp(ankle, 0.98)], [0.072, 0.075, 0.082, 0.05],
					Vector3(0, 0, 1), 8, WW1._flat(trousers))
			"boot":
				m.tube([knee.lerp(ankle, 0.10), knee.lerp(ankle, 0.11), knee.lerp(ankle, 0.35), knee.lerp(ankle, 0.8), ankle], [0.06, 0.087, 0.082, 0.062, 0.062],
					Vector3(0, 0, 1), 8, func(i: int, _a: float, _p: Vector3) -> Color: return WW1.BOOT.lightened(0.18 if i < 2 else 0.08))
			"gaiter":
				m.tube([knee.lerp(ankle, 0.08), knee.lerp(ankle, 0.1), knee.lerp(ankle, 0.35), knee.lerp(ankle, 0.85), ankle], [0.06, 0.078, 0.078, 0.06, 0.068],
					Vector3(0, 0, 1), 8, WW1._flat(Color("#d8cfb8")))
			_:
				var pts := []
				var rad := []
				for i in 7:
					pts.append(knee.lerp(ankle, 0.08 + i * 0.153))
					rad.append((0.076 if i % 2 == 1 else 0.063) - 0.001 * i)
				m.tube(pts, rad, Vector3(0, 0, 1), 8, func(i: int, _a: float, _p: Vector3) -> Color:
					return WW1._shade(WW1.PUTTEE, 0.1 if i % 2 == 1 else -0.25))
		_foot(m, ankle, L[3], L[4])
	m.leg = 0.0


## WW1's boot, but under the ankle wherever that is.
static func _foot(m: WW1._Mesh, ankle: Vector3, yaw: float, pitch: float) -> void:
	var b := Parts.mesh()
	var up := Vector3(0, ankle.y - 0.11, 0) if ankle.y > 0.5 else Vector3.ZERO
	WW1._boot(b, ankle - up, deg_to_rad(yaw), deg_to_rad(pitch))
	var from := m.verts.size()
	m.append(b, Transform3D(Basis(), up), 0.0)
	for i in range(from, m.verts.size()):
		m.uvs[i].y = clampf((0.93 - m.verts[i].y) / 0.85, 0.0, 1.0) if m.leg != 0.0 else 0.0
		m.uv2s[i].x = m.leg


## The jacket below the belt, or a mage's robe down to the ground.
static func _skirt(m: WW1._Mesh, upper: Callable, coat: Color, trim: Color, dress: String, P: Dictionary, variant: int) -> void:
	var robe := dress == "robe"
	var sides := 24 if robe else 16
	var rows: Array = [[0.10, 0.23, 0.22], [0.05, 0.36, 0.33], [0.10, 0.36, 0.33], [0.35, 0.31, 0.27], [0.65, 0.25, 0.20], [0.88, 0.20, 0.158], [1.02, 0.186, 0.142]] \
		if robe else [[0.86, 0.17, 0.13], [0.80, 0.232, 0.188], [0.83, 0.230, 0.185], [0.93, 0.205, 0.160], [1.02, 0.186, 0.142]]
	if P.has("mounted"):
		rows = [[0.90, 0.17, 0.13], [0.86, 0.235, 0.21], [0.93, 0.215, 0.18], [1.02, 0.186, 0.142]]
	var pts := []
	var cols := []
	for i in rows.size():
		var q: Array = rows[i]
		var xf: Transform3D = upper.call(smoothstep(0.2 if robe else 0.6, 1.0, q[0]))
		var ring := PackedVector3Array()
		var rc := PackedColorArray()
		var low := clampf((1.0 - q[0]) / (0.9 if robe else 0.25), 0.0, 1.0)
		for j in sides:
			var a := TAU * j / sides
			var f := cos((8.0 if robe else 4.0) * a + variant)
			var k := 1.0 + (0.10 if robe else 0.04) * f * low
			ring.append(xf * Vector3(sin(a) * q[1] * k, q[0], cos(a) * q[2] * k))
			var c := WW1._shade(coat, 0.10 * f * low)
			if i == 0:
				c = coat.darkened(0.35)
			elif robe and i <= 2:
				c = trim
			rc.append(c)
		pts.append(ring)
		cols.append(rc)
	m.grid(pts, cols)


## A robe's upper half, with a short cape over the shoulders.
static func _mantle(m: WW1._Mesh, U: Transform3D, coat: Color, trim: Color) -> void:
	for part in [[[0.99, 0.0], [1.14, 0.01], [1.26, 0.01], [1.35, 0.0]], [[1.20, 0.02], [1.19, 0.060], [1.225, 0.056], [1.32, 0.045], [1.41, 0.030], [1.465, 0.018], [1.51, 0.012]]]:
		var cape: bool = part.size() > 4
		var rings := []
		for q in part:
			var r := WW1._interp(WW1.TORSO, q[0])
			rings.append([U * Vector3(0, q[0], 0), U.basis.x, U.basis.z, r.x + q[1], r.y + q[1]])
		m.loft(rings, 16, func(i: int, a: float, _p: Vector3) -> Color:
			return trim if cape and i <= 2 else WW1._shade(coat, (0.10 if cape else 0.0) + 0.05 * cos(6.0 * a)), Callable(), false, cape)


static func _cuirass(m: WW1._Mesh, U: Transform3D, steel: Color) -> void:
	m.metal = 0.9
	var rings := []
	for q in [[1.00, 0.0], [1.005, 0.030], [1.05, 0.022], [1.14, 0.024], [1.27, 0.036], [1.37, 0.026], [1.42, 0.012], [1.425, -0.02]]:
		var r := WW1._interp(WW1.TORSO, q[0])
		rings.append([U * Vector3(0, q[0], 0), U.basis.x, U.basis.z, r.x + q[1] * 0.7, r.y + q[1]])
	m.loft(rings, 16, func(i: int, a: float, _p: Vector3) -> Color:
		if i <= 1:
			return WW1.BRASS
		return WW1._shade(steel, 0.18 if absf(wrapf(a, -PI, PI)) < 0.25 else (-0.12 if absf(sin(a)) > 0.95 else 0.0)))
	m.metal = 0.0


static func _belt(m: WW1._Mesh, U: Transform3D, leather: Color, cross: bool) -> void:
	var rings := []
	for q in [[0.995, 0.0], [1.003, 0.017], [1.062, 0.017], [1.070, 0.0]]:
		var r := WW1._interp(WW1.TORSO, q[0])
		rings.append([U * Vector3(0, q[0], 0), U.basis.x, U.basis.z, r.x + q[1], r.y + q[1]])
	m.loft(rings, 16, WW1._flat(leather))
	m.metal = 0.8
	m.rbox(WW1._on_torso(U, 1.033, 0.0, 0.022), U.basis, Vector3(0.036, 0.030, 0.012), WW1.BRASS)
	m.metal = 0.0
	if not cross:
		return
	var path := []
	for q in [[1.06, 0.75], [1.18, 0.40], [1.29, -0.05], [1.39, -0.62], [1.466, -1.25], [1.44, -2.1], [1.30, -2.8], [1.14, -3.5], [1.04, -4.1]]:
		path.append(WW1._on_torso(U, q[0], q[1], 0.014))
	WW1._strap(m, path, 0.05, leather, U * Vector3(0, 1.2, 0))
	for sx in [-1.0, 1.0]:
		m.rbox(WW1._on_torso(U, 1.015, sx * 0.75, 0.045), U.basis * Basis(Vector3.UP, sx * 0.7), Vector3(0.060, 0.056, 0.036), leather.darkened(0.12))


static func _pack(m: WW1._Mesh, U: Transform3D, kind: String, coat: Color) -> void:
	if kind == "pack":
		m.rbox(U * Vector3(0, 1.25, -0.215), U.basis, Vector3(0.15, 0.17, 0.085), WW1.CANVAS.lerp(WW1.LEATHER, 0.35))
		m.tube([U * Vector3(-0.19, 1.46, -0.215), U * Vector3(0.19, 1.46, -0.215)], [0.058, 0.058], U.basis.y, 8, WW1._flat(WW1.BLANKET), true)
		for sx in [-0.08, 0.08]:
			m.rbox(U * Vector3(sx, 1.27, -0.305), U.basis, Vector3(0.017, 0.17, 0.012), WW1.LEATHER_DK)
	elif kind == "roll":      # a blanket over one shoulder
		var path := []
		for q in [[1.02, -1.3], [1.14, -0.9], [1.27, -0.30], [1.38, 0.35], [1.45, 0.95], [1.47, 1.7], [1.38, 2.5], [1.22, 3.2], [1.06, 4.1]]:
			path.append(WW1._on_torso(U, q[0], q[1], 0.045))
		m.tube(path, [0.035, 0.05, 0.052, 0.052, 0.052, 0.052, 0.052, 0.05, 0.035], U.basis.z, 7, WW1._flat(WW1.BLANKET.lerp(coat, 0.1)), true)


# ------------------------------------------------------------------ head and hats
static func _head(m: WW1._Mesh, X: Transform3D, skin: Color, variant: int, beard: bool) -> void:
	var b := X.basis
	m.tube([X * Vector3(0, -0.01, -0.005), X * Vector3(0, 0.11, 0.0)], [0.062, 0.060], b.z, 8, WW1._flat(skin.darkened(0.2)))
	var hair := [WW1.HAIR, Color("#6b5138"), Color("#8a6a44")][variant % 3] as Color
	var rings := []
	for q in [[0.045, 0.030, 0.028, 0.062], [0.060, 0.066, 0.060, 0.045], [0.090, 0.088, 0.088, 0.025], [0.130, 0.100, 0.108, 0.012],
			[0.172, 0.104, 0.108, 0.006], [0.215, 0.108, 0.118, 0.0], [0.255, 0.100, 0.110, -0.004], [0.29, 0.060, 0.065, -0.004]]:
		rings.append([X * Vector3(0, q[0], q[3]), b.x, b.z, q[1], q[2]])
	m.loft(rings, 12, func(i: int, a: float, _p: Vector3) -> Color:
		var fa := absf(wrapf(a, -PI, PI))
		if fa > 1.9 and i >= 3:
			return hair
		if i >= 5:
			return skin.darkened(0.22)      # the shadow of the hat
		if beard and i <= 2:
			return hair
		return skin.darkened(0.10) if i <= 1 else skin, Callable(), true, true)
	for sx in [-1.0, 1.0]:
		m.ball(X * Vector3(sx * 0.040, 0.165, 0.104), Vector3(0.015, 0.012, 0.010), b, 5, 3, Color("#4a342a"))
		m.ball(X * Vector3(sx * 0.105, 0.155, -0.008), Vector3(0.018, 0.036, 0.024), b, 5, 3, skin.darkened(0.08))
	m.tube([X * Vector3(0, 0.182, 0.106), X * Vector3(0, 0.130, 0.138), X * Vector3(0, 0.122, 0.112)], [0.012, 0.022, 0.012], b.z, 5,
		WW1._flat(skin.lerp(Color("#c4705a"), 0.15).lightened(0.05)), true)
	if variant != 2 or beard:
		m.tube([X * Vector3(-0.068, 0.092, 0.092), X * Vector3(0, 0.110, 0.124), X * Vector3(0.068, 0.092, 0.092)], [0.007, 0.019, 0.007], b.z, 5,
			WW1._flat(hair), true)


## prof rows: [y, half x, half z, shade], from inside the hat round the rim and up to the crown.
static func _dome(m: WW1._Mesh, X: Transform3D, prof: Array, color: Color, warp := Callable(), band := {}) -> void:
	var sides := 14
	var pts := []
	var cols := []
	for i in prof.size():
		var q: Array = prof[i]
		var ring := PackedVector3Array()
		var rc := PackedColorArray()
		for j in sides:
			var a := TAU * j / sides
			var p := Vector3(sin(a) * q[1], q[0], cos(a) * q[2])
			if warp.is_valid():
				p = warp.call(i, a, p)
			ring.append(X * p)
			rc.append(WW1._shade(band.get(i, color), q[3]))
		pts.append(ring)
		cols.append(rc)
	m.grid(pts, cols)


static func _peak(m: WW1._Mesh, X: Transform3D, y: float, color: Color) -> void:
	var rows := [[], []]
	for i in 7:
		var a := -0.95 + i * 0.95 / 3.0
		rows[0].append(X * Vector3(sin(a) * 0.112, y, cos(a) * 0.118))
		rows[1].append(X * Vector3(sin(a) * 0.140, y - 0.03, 0.04 + cos(a) * 0.155))
	Parts.sheet(m, rows, func(_i: int, _j: int) -> Color: return color, X.basis.y, true)


static func _hat(m: WW1._Mesh, X: Transform3D, kind: String, color: Color, trim: Color) -> void:
	var o := X * Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, 0.0, -0.004))
	match kind:
		"adrian":
			WW1._adrian(m, o * Transform3D(Basis(), Vector3(0, 0.012, 0)), color)
		"brodie":
			WW1._brodie(m, o * Transform3D(Basis(), Vector3(0, 0.012, 0)), color)
		"cap":       # a soft workman's cap
			_dome(m, o, [[0.21, 0.05, 0.05, -0.4], [0.198, 0.112, 0.122, -0.2], [0.232, 0.116, 0.126, 0.0], [0.250, 0.140, 0.152, 0.06], [0.285, 0.128, 0.140, 0.1], [0.302, 0.01, 0.01, 0.12]],
				color, func(i: int, _a: float, p: Vector3) -> Vector3: return p + (Vector3(0, 0, 0.018) if i >= 3 else Vector3.ZERO))
			_peak(m, o, 0.205, color.darkened(0.2))
		"kepi":
			_dome(m, o, [[0.21, 0.05, 0.05, -0.4], [0.196, 0.112, 0.122, -0.1], [0.232, 0.113, 0.123, 0.0], [0.234, 0.114, 0.124, 0.0], [0.325, 0.100, 0.106, 0.05], [0.330, 0.01, 0.01, 0.15]],
				color, func(i: int, a: float, p: Vector3) -> Vector3: return p + Vector3(0, -0.028 * cos(a) if i >= 4 else 0.0, 0.0), {1: trim, 2: trim})
			_peak(m, o, 0.203, WW1.LEATHER_DK)
		"slouch":
			_dome(m, o, [[0.24, 0.05, 0.05, -0.4], [0.212, 0.110, 0.120, -0.35], [0.196, 0.215, 0.225, -0.2], [0.205, 0.218, 0.228, 0.12], [0.222, 0.120, 0.130, 0.0], [0.246, 0.116, 0.126, -0.1],
				[0.330, 0.092, 0.108, 0.06], [0.338, 0.050, 0.062, 0.1], [0.318, 0.01, 0.01, 0.0]], color,
				func(i: int, a: float, p: Vector3) -> Vector3:
					if i == 2 or i == 3:      # one side pinned up
						p.y += 0.10 * pow(maxf(0.0, sin(a)), 2.0) - 0.022 * absf(cos(a))
						p.x -= 0.075 * pow(maxf(0.0, sin(a)), 2.0)
					return p, {4: trim, 5: trim})
		"beret":
			_dome(m, o, [[0.22, 0.05, 0.05, -0.4], [0.205, 0.112, 0.120, -0.15], [0.228, 0.114, 0.122, 0.0], [0.246, 0.165, 0.165, 0.0], [0.268, 0.160, 0.158, 0.06], [0.290, 0.09, 0.09, 0.1], [0.295, 0.01, 0.01, 0.1]],
				color, func(i: int, _a: float, p: Vector3) -> Vector3: return p + (Vector3(-0.045, -0.35 * maxf(0.0, -p.x) * 0.5, 0) if i >= 3 else Vector3.ZERO))
		"sailor":
			_dome(m, o, [[0.21, 0.05, 0.05, -0.4], [0.200, 0.112, 0.122, 0.0], [0.236, 0.114, 0.124, 0.0], [0.240, 0.115, 0.125, 0.0], [0.262, 0.152, 0.160, 0.0], [0.282, 0.146, 0.154, 0.05], [0.288, 0.01, 0.01, 0.08]],
				color, Callable(), {1: trim, 2: trim})
			for sx in [-0.022, 0.022]:      # ribbon ends
				m.tube([o * Vector3(sx, 0.215, -0.122), o * Vector3(sx * 1.8, 0.13, -0.150), o * Vector3(sx * 2.4, 0.06, -0.150)], [0.012, 0.013, 0.012], o.basis.x, 4, WW1._flat(trim), true)
		"bearskin":
			_dome(m, o, [[0.21, 0.05, 0.05, -0.4], [0.186, 0.122, 0.132, -0.15], [0.25, 0.142, 0.148, -0.05], [0.36, 0.146, 0.150, 0.04], [0.45, 0.120, 0.124, 0.1], [0.49, 0.06, 0.06, 0.14], [0.495, 0.01, 0.01, 0.14]],
				color, func(i: int, a: float, p: Vector3) -> Vector3:
					return p * Vector3(1.0 + 0.04 * cos(7.0 * a + i * 2.0), 1.0, 1.0 + 0.04 * cos(7.0 * a + i * 2.0)))
			Parts.rod(m, [o * Vector3(0.135, 0.26, 0.02), o * Vector3(0.172, 0.36, 0.02), o * Vector3(0.150, 0.47, 0.02)], [0.018, 0.026, 0.012], trim.lightened(0.15), 6)
			m.metal = 0.7
			m.ball(o * Vector3(0, 0.27, 0.148), Vector3(0.034, 0.040, 0.012), o.basis, 7, 4, WW1.BRASS)
			m.metal = 0.0
		"czapka":    # the lancer's square-topped cap
			_dome(m, o, [[0.21, 0.05, 0.05, -0.4], [0.196, 0.112, 0.122, 0.0], [0.250, 0.110, 0.120, 0.0], [0.300, 0.086, 0.092, 0.0]], WW1.LEATHER, Callable(), {1: trim, 2: WW1.LEATHER})
			Parts.block(m, o * Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(0, 0.355, 0)), Vector3(0.062, 0.050, 0.062), color, Vector2(1.9, 1.9))
			_peak(m, o, 0.203, WW1.LEATHER_DK)
			Parts.rod(m, [o * Vector3(0.08, 0.40, 0.05), o * Vector3(0.10, 0.50, 0.03), o * Vector3(0.12, 0.54, -0.03)], [0.020, 0.028, 0.012], Color("#e6dcc4"), 6)
		"crest":     # the cuirassier's helmet with a horsehair tail
			m.metal = 0.8
			_dome(m, o, [[0.21, 0.05, 0.05, -0.4], [0.190, 0.118, 0.130, 0.0], [0.226, 0.121, 0.133, 0.0], [0.268, 0.119, 0.131, 0.0], [0.312, 0.095, 0.108, 0.08], [0.340, 0.05, 0.06, 0.12], [0.348, 0.01, 0.01, 0.12]],
				color, Callable(), {1: WW1.BRASS, 2: WW1.BRASS})
			_peak(m, o, 0.200, color.darkened(0.12))
			m.metal = 0.0
			var pts := []
			for q in [[0.300, 0.125], [0.385, 0.090], [0.420, 0.0], [0.385, -0.105], [0.290, -0.175], [0.150, -0.205], [0.00, -0.200]]:
				pts.append(o * Vector3(0, q[0], q[1]))
			m.tube(pts, [0.020, 0.030, 0.034, 0.036, 0.042, 0.044, 0.018], o.basis.x, 7, WW1._flat(trim), true)
		"hood":
			_dome(m, o, [[-0.03, 0.10, 0.09, -0.3], [-0.045, 0.185, 0.155, 0.0], [0.03, 0.150, 0.140, 0.0], [0.13, 0.132, 0.135, 0.0], [0.23, 0.135, 0.150, 0.04], [0.31, 0.100, 0.120, 0.08], [0.345, 0.03, 0.04, 0.1], [0.35, 0.005, 0.005, 0.1]],
				color, func(i: int, a: float, p: Vector3) -> Vector3:
					if i >= 2 and i <= 4 and cos(a) > 0.72:      # open in front, so the face shows
						p.z -= 0.10 if i < 4 else 0.0
						p.x *= 1.15
					if i >= 5:
						p.z -= 0.03 * (i - 4)
					return p)
		"tall":      # a mage's tall soft hat without a brim to speak of
			_dome(m, o, [[0.21, 0.05, 0.05, -0.4], [0.194, 0.116, 0.126, 0.0], [0.240, 0.124, 0.134, 0.0], [0.243, 0.118, 0.126, 0.0], [0.36, 0.110, 0.114, 0.03], [0.46, 0.116, 0.120, 0.08], [0.47, 0.01, 0.01, 0.12]],
				color, Callable(), {1: trim, 2: trim})


# ------------------------------------------------------------------ arms and weapons
static func _arm(m: WW1._Mesh, sh: Vector3, grip: Vector3, pole: Vector3, coat: Color, trim: Color, skin: Color, free: bool, wide: float) -> void:
	var a := 0.31
	var b := 0.29
	var back := (sh - grip).normalized() if not free else Vector3.UP
	var wrist := grip + back * 0.058
	var dir := wrist - sh
	var d := clampf(dir.length(), 0.08, a + b - 0.004)
	dir = dir.normalized()
	wrist = sh + dir * d
	var el := elbow(sh, wrist, pole)
	var hub := Vector3(sh.x * 0.72, sh.y, sh.z)
	m.tube([hub, sh + Vector3(0, 0.010, 0), sh.lerp(el, 0.35), sh.lerp(el, 0.85), el.lerp(wrist, 0.08), el.lerp(wrist, 0.6), wrist],
		[0.052, 0.074, 0.070, 0.060, 0.062, 0.055 * wide, 0.047 * wide], Vector3(0, 0, 1), 8,
		func(i: int, _a: float, p: Vector3) -> Color: return WW1._shade(coat, (0.10 if i == 1 else (-0.18 if i == 4 else 0.0)) + 0.08 * clampf((p.y - sh.y) * 8.0, -1.0, 1.0)), true)
	var f := (wrist - el).normalized()
	m.tube([wrist - f * 0.080, wrist - f * 0.075, wrist, wrist + f * 0.004], [0.048 * wide, 0.062 * wide, 0.060 * wide, 0.034], Vector3(0, 0, 1), 8,
		WW1._flat(trim), true)
	var hb := Parts.along(Vector3.ZERO, f).basis
	m.ball(wrist + f * 0.050, Vector3(0.046, 0.060, 0.042), hb, 7, 5, skin)


## Where the elbow is, bent toward `pole`.
static func elbow(sh: Vector3, wrist: Vector3, pole: Vector3, a := 0.31, b := 0.29) -> Vector3:
	var d := sh.distance_to(wrist)
	var dir := (wrist - sh) / d
	var x := (a * a - b * b + d * d) / (2.0 * d)
	return sh + dir * x + (pole - dir * pole.dot(dir)).normalized() * sqrt(maxf(0.0, a * a - x * x))


## o: the grip; u: toward the muzzle; v: up.
static func rifle(m: WW1._Mesh, o: Vector3, u: Vector3, v: Vector3, bayonet := false) -> void:
	var w := u.cross(v)
	var at := func(uu: float, vv: float) -> Vector3: return o + u * uu + v * vv
	var rings := []
	for q in [[-0.36, -0.058, 0.074, 0.028], [-0.20, -0.038, 0.060, 0.032], [-0.08, -0.018, 0.034, 0.028], [0.06, -0.004, 0.042, 0.035], [0.42, 0.006, 0.033, 0.031], [0.66, 0.008, 0.022, 0.022]]:
		rings.append([at.call(q[0], q[1]), w, v, q[3], q[2]])
	m.loft(rings, 6, func(_i: int, a: float, _p: Vector3) -> Color: return WW1._shade(WW1.WOOD, 0.15 if cos(a) > 0.4 else -0.08), Callable(), true, true)
	m.metal = 0.75
	m.tube([at.call(-0.01, 0.036), at.call(0.14, 0.036), at.call(0.15, 0.036), at.call(0.90, 0.036)], [0.026, 0.026, 0.020, 0.017], v, 6, WW1._flat(WW1.STEEL.darkened(0.12)), true)
	if bayonet:
		m.tube([at.call(0.86, 0.056), at.call(1.16, 0.056), at.call(1.28, 0.052)], [0.016, 0.013, 0.002], v, 4, WW1._flat(WW1.STEEL.lightened(0.25)), true)
	m.metal = 0.0


## A lance through `at` along `u`, `back` metres behind the hand and `ahead` in front, with a two-tailed pennon.
static func lance(m: WW1._Mesh, at: Vector3, u: Vector3, back: float, ahead: float, trim: Color, stream: Vector3) -> void:
	u = u.normalized()
	Parts.rod(m, [at - u * back, at, at + u * ahead], [0.018, 0.024, 0.018], Color("#a87a48"), 6)
	m.metal = 0.9
	Parts.rod(m, [at + u * ahead, at + u * (ahead + 0.07), at + u * (ahead + 0.24)], [0.018, 0.034, 0.002], WW1.STEEL.lightened(0.15), 6)
	m.metal = 0.0
	var top := at + u * (ahead - 0.03)
	var side := u.cross(stream).normalized()
	for band in 2:
		var rows := []
		for i in 3:
			var row := []
			for j in 6:
				var t := j / 5.0
				var h := 0.34 * (band + i * 0.5) * 0.5
				# the notch between the tails
				var len := 0.58 - 0.20 * (1.0 - absf(h - 0.17) / 0.17)
				row.append(top - u * h + stream.normalized() * (0.015 + len * t) + side * sin(t * 6.0 + band * 0.3) * 0.035 * t)
			rows.append(row)
		var c: Color = trim if band == 0 else Color("#e9dfc6")
		Parts.sheet(m, rows, func(_i: int, j: int) -> Color: return WW1._shade(c, -0.08 if j % 3 == 1 else 0.04), side, true)


## A sabre from the hand along `u`, curving toward `v`.
static func sabre(m: WW1._Mesh, at: Vector3, u: Vector3, v: Vector3, long := 0.86) -> void:
	u = u.normalized()
	v = (v - u * v.dot(u)).normalized()
	m.metal = 0.9
	var rings := []
	for i in 6:
		var t := i / 5.0
		rings.append([at + u * (0.06 + long * t) - v * (0.13 * t * t), u.cross(v), v, 0.008, 0.026 * (1.0 - 0.9 * pow(t, 4.0))])
	m.loft(rings, 4, WW1._flat(WW1.STEEL.lightened(0.28)), Callable(), true, true)
	Parts.rod(m, [at + u * 0.07 + v * 0.03, at + v * 0.075, at - u * 0.07 + v * 0.02], 0.012, WW1.BRASS, 5)
	m.metal = 0.0
	Parts.rod(m, [at - u * 0.08, at + u * 0.06], 0.022, WW1.LEATHER_DK, 6)


# ------------------------------------------------------------------ horses
## Back to front: [z, height of the middle, half width, half height].
const HORSE := [[-0.83, 1.27, 0.05, 0.07], [-0.79, 1.25, 0.155, 0.185], [-0.68, 1.235, 0.245, 0.275], [-0.50, 1.23, 0.285, 0.315], [-0.28, 1.20, 0.270, 0.305],
	[-0.05, 1.17, 0.275, 0.310], [0.18, 1.16, 0.285, 0.325], [0.38, 1.18, 0.265, 0.335], [0.54, 1.18, 0.235, 0.310], [0.67, 1.17, 0.175, 0.235], [0.75, 1.17, 0.07, 0.11]]
const CAMEL := [[-0.72, 1.42, 0.05, 0.07], [-0.67, 1.40, 0.14, 0.18], [-0.52, 1.40, 0.215, 0.26], [-0.28, 1.45, 0.255, 0.31], [-0.02, 1.50, 0.275, 0.36],
	[0.22, 1.46, 0.275, 0.36], [0.42, 1.43, 0.245, 0.33], [0.58, 1.44, 0.180, 0.25], [0.68, 1.46, 0.07, 0.11]]

## Leg angles from straight down, forward positive: fore = upper, cannon, pastern; hind = thigh, gaskin, cannon, pastern.
## Order: fore right, fore left, hind right, hind left. `up` marks a foot off the ground.
const GAITS := {
	"stand": {"pitch": 0.0, "lift": 0.0, "legs": [[2, -2, 22], [-3, -4, 20], [26, -40, 2, 26], [20, -44, -6, 24]], "up": []},
	"walk": {"pitch": 0.0, "lift": 0.0, "legs": [[16, 8, 26], [22, -48, -62], [8, -48, -20, 6], [34, -30, 8, 26]], "up": [1]},
	"trot": {"pitch": -1.0, "lift": 0.03, "legs": [[50, -42, -60], [-12, -15, 8], [6, -52, -26, -8], [48, -42, -6, 0]], "up": [0, 3]},
	"canter": {"pitch": -9.0, "lift": 0.04, "legs": [[62, -20, -34], [48, -62, -88], [2, -52, -28, 0], [30, -40, -6, 14]], "up": [0, 1]},
}


## d: hide (colour), mane, gait, cloth and trim (saddle cloth colours, or none), camel, load (a caravan's bales), socks, reins (a point).
static func horse(d: Dictionary) -> WW1._Mesh:
	var m := Parts.mesh()
	var camel: bool = d.get("camel", false)
	var hide: Color = d.get("hide", Color("#8d5c38"))
	var mane: Color = d.get("mane", hide.darkened(0.45).lerp(Color("#5a4436"), 0.5))
	var gait: Dictionary = GAITS[d.get("gait", "stand")]
	var table: Array = CAMEL if camel else HORSE
	var B := horse_tilt(d.get("gait", "stand"))
	var rings := []
	for q in table:
		rings.append([B * Vector3(0, q[1], q[0]), -B.basis.x, B.basis.y, q[2], q[3]])
	# the belly a little paler and flatter than the back
	m.loft(rings, 16, func(_i: int, a: float, _p: Vector3) -> Color: return WW1._shade(hide, 0.05 + 0.07 * cos(a)),
		func(i: int, a: float) -> float: return 1.0 - 0.07 * maxf(0.0, -cos(a)) + (0.03 * cos(2.0 * a) if i < 5 else 0.0))
	if camel:
		_camel_top(m, B, hide, d)
	else:
		_horse_neck(m, B, hide, mane, d)
	for li in 4:
		var side := -1.0 if li % 2 == 0 else 1.0
		var hind := li >= 2
		m.leg = side if hind else -side        # diagonal pairs swing together on the march
		_horse_leg(m, B, side, hind, gait["legs"][li], not gait["up"].has(li), hide, d, camel)
	m.leg = 0.0
	if d.has("cloth"):
		_saddle(m, B, table, d["cloth"], d.get("trim", Color("#e0c878")), camel)
	return m


## How a gait tilts and lifts the trunk; the rider goes with it.
static func horse_tilt(gait: String) -> Transform3D:
	var g: Dictionary = GAITS[gait]
	var b := Basis(Vector3.RIGHT, deg_to_rad(g["pitch"]))
	var p := Vector3(0, 1.0, -0.45)
	return Transform3D(b, p - b * p + Vector3(0, g["lift"], 0))


static func _horse_leg(m: WW1._Mesh, B: Transform3D, side: float, hind: bool, ang: Array, planted: bool, hide: Color, d: Dictionary, camel: bool) -> void:
	var long := 1.17 if camel else 1.0
	var lens: Array = [0.34, 0.44, 0.40, 0.13] if hind else [0.47, 0.38, 0.13]
	var root: Vector3 = B * (Vector3(side * 0.165, 1.24 * long, -0.52) if hind else Vector3(side * 0.150, 1.06 * long, 0.50))
	if camel and not hind:
		root.z -= 0.10
	var pts := [root]
	for i in ang.size():
		var a := deg_to_rad(ang[i])
		pts.append(pts[-1] + Vector3(0, -cos(a), sin(a)) * lens[i] * long)
	const SOLE := 0.075
	if planted:      # stretch the leg to the ground
		var k: float = (root.y - SOLE) / (root.y - pts[-1].y)
		for i in range(1, pts.size()):
			pts[i].y = root.y + (pts[i].y - root.y) * k
	# [half width, half depth] at points along the leg, muscle first
	var path := []
	var fat := []
	if hind:
		path = [pts[0] + Vector3(0, 0.10, -0.02), pts[0], pts[1], pts[1].lerp(pts[2], 0.5), pts[2] + Vector3(0, 0.04, 0), pts[2], pts[2].lerp(pts[3], 0.3), pts[2].lerp(pts[3], 0.85), pts[3], pts[4]]
		fat = [[0.07, 0.10], [0.125, 0.205], [0.115, 0.165], [0.075, 0.095], [0.050, 0.068], [0.050, 0.066], [0.036, 0.043], [0.036, 0.042], [0.046, 0.050], [0.042, 0.044]]
	else:
		path = [pts[0] + Vector3(0, 0.16, -0.02), pts[0] + Vector3(0, 0.02, 0), pts[0].lerp(pts[1], 0.45), pts[0].lerp(pts[1], 0.88), pts[1], pts[1].lerp(pts[2], 0.25), pts[1].lerp(pts[2], 0.85), pts[2], pts[3]]
		fat = [[0.06, 0.09], [0.095, 0.135], [0.070, 0.084], [0.050, 0.055], [0.054, 0.058], [0.036, 0.040], [0.036, 0.040], [0.046, 0.050], [0.042, 0.044]]
	var socks: float = d.get("socks", 0.0)
	var rings := []
	var prev := Vector3(0, 0, 1)
	for i in path.size():
		var t: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var z := (prev - t * prev.dot(t)).normalized()
		prev = z
		var k := 0.82 if camel and i < 4 else 1.0
		rings.append([path[i], t.cross(z), z, fat[i][0] * k, fat[i][1] * k])
	var n := path.size()
	m.loft(rings, 8, func(i: int, _a: float, _p: Vector3) -> Color:
		if i >= n - 3 and socks > 0.0:
			return Color("#e4dac6")
		return WW1._shade(hide, -0.05 - 0.18 * smoothstep(n * 0.35, n * 0.8, float(i)) if not camel else 0.0))
	# hoof, flat on the ground if planted, else turned with the pastern
	var foot: Vector3 = pts[-1]
	var down: Vector3 = Vector3.DOWN if planted else (pts[-1] - pts[-2]).normalized()
	var fore: Vector3 = (Vector3(0, 0, 1) - down * down.z).normalized()
	var across: Vector3 = down.cross(fore)
	var hoof := Color("#6d5a47")
	var hr := []
	for q in ([[-0.02, 0.046, 0.050, 0.0], [0.03, 0.075, 0.080, 0.02], [SOLE, 0.080, 0.090, 0.03]] if camel else [[-0.015, 0.045, 0.047, 0.0], [0.0, 0.054, 0.058, 0.005], [SOLE, 0.068, 0.078, 0.022]]):
		hr.append([foot + down * q[0] + fore * q[3], across, fore, q[1], q[2]])
	m.loft(hr, 8, WW1._flat(hide.darkened(0.1) if camel else hoof), Callable(), false, true)


static func _horse_neck(m: WW1._Mesh, B: Transform3D, hide: Color, mane: Color, d: Dictionary) -> void:
	# the neck, deeper than it is wide, from the shoulders to the poll: [y, z, half width, half depth]
	var N := [[1.20, 0.42, 0.170, 0.285], [1.36, 0.585, 0.150, 0.265], [1.54, 0.735, 0.118, 0.205], [1.73, 0.850, 0.094, 0.160], [1.89, 0.925, 0.082, 0.130], [1.98, 0.965, 0.070, 0.095]]
	var rings := []
	var crest := []
	for i in N.size():
		var a: Array = N[maxi(i - 1, 0)]
		var b: Array = N[mini(i + 1, N.size() - 1)]
		var t := Vector3(0, b[0] - a[0], b[1] - a[1]).normalized()
		var z := Vector3(1, 0, 0).cross(t).normalized()      # forward and down: the throat
		var c := Vector3(0, N[i][0], N[i][1])
		rings.append([B * c, B.basis * t.cross(z), B.basis * z, N[i][2], N[i][3]])
		crest.append([c - z * N[i][3], t, z])
	m.loft(rings, 12, func(_i: int, a: float, _p: Vector3) -> Color: return WW1._shade(hide, 0.04 - 0.08 * cos(a)), Callable(), false, true)
	# mane: a hogged ridge with a fall on the right side
	var ridge := []
	for i in range(1, crest.size()):
		ridge.append(B * (crest[i][0] - crest[i][2] * 0.004))
	ridge.append(B * Vector3(0, 2.045, 1.01))
	m.tube(ridge, [0.020, 0.040, 0.043, 0.042, 0.040, 0.018], B.basis.x, 6, WW1._flat(mane), true)
	for i in range(1, crest.size()):
		var c: Vector3 = crest[i][0]
		var fall: float = [0.0, 0.10, 0.20, 0.22, 0.20, 0.15][i]
		var out: float = N[i][2] + 0.012
		m.tube([B * (c + Vector3(-0.02, 0.0, 0.0)), B * (c + Vector3(-out * 0.75, -fall * 0.4, 0.03)), B * (c + Vector3(-out - 0.005, -fall, 0.02))], [0.030, 0.050, 0.012], B.basis.z, 5,
			WW1._flat(WW1._shade(mane, 0.07 if i % 2 == 0 else 0.0)), true)
	# head: along `h` from the poll to the muzzle; the forehead line is straight, the jaw bulges below
	var poll := Vector3(0, 1.985, 0.945)
	var h := Vector3(0, -0.72, 0.69).normalized()
	var brow := Vector3(0, h.z, -h.y)
	var H := [[-0.05, 0.060, 0.060], [0.03, 0.082, 0.108], [0.13, 0.094, 0.142], [0.24, 0.090, 0.140], [0.34, 0.070, 0.105], [0.45, 0.058, 0.080], [0.54, 0.060, 0.076], [0.60, 0.054, 0.064], [0.63, 0.030, 0.036]]
	rings = []
	for q in H:
		var c: Vector3 = poll + h * q[0] - brow * (q[2] - 0.085)
		rings.append([B * c, B.basis * h.cross(brow), B.basis * brow, q[1], q[2]])
	var blaze: bool = d.get("socks", 0.0) > 0.0
	m.loft(rings, 10, func(i: int, a: float, _p: Vector3) -> Color:
		if i >= 6:
			return hide.lerp(Color("#6f5a4c"), 0.6)
		if blaze and cos(a) > 0.9 and i >= 2:
			return Color("#e9dfcc")
		return WW1._shade(hide, 0.06 if cos(a) > 0.0 else -0.04), Callable(), true, true)
	for sx in [-1.0, 1.0]:
		var ear := poll + Vector3(sx * 0.045, 0.055, -0.005)
		m.tube([B * ear, B * (ear + Vector3(sx * 0.012, 0.065, 0.012)), B * (ear + Vector3(sx * 0.004, 0.145, 0.026))], [0.026, 0.030, 0.004], B.basis.z, 5, WW1._flat(hide), true)
		m.ball(B * (poll + h * 0.155 + brow * 0.018 + Vector3(sx * 0.083, 0, 0)), Vector3(0.016, 0.022, 0.024), B.basis, 6, 4, Color("#3d2c22"))
		m.ball(B * (poll + h * 0.575 + brow * 0.018 + Vector3(sx * 0.050, 0, 0)), Vector3(0.012, 0.016, 0.018), B.basis, 5, 3, Color("#4f3c32"))
	m.tube([B * (poll + Vector3(0, 0.07, 0.01)), B * (poll + h * 0.10 + brow * 0.095), B * (poll + h * 0.20 + brow * 0.093)], [0.030, 0.034, 0.006], B.basis.x, 5, WW1._flat(mane), true)
	# bridle
	var tack := WW1.LEATHER_DK
	for q in [[0.37, 0.069, 0.099], [0.055, 0.092, 0.124]]:
		var c: Vector3 = poll + h * q[0] - brow * (q[2] - 0.085)
		var rr := []
		for s in [[-0.012, 0.0], [-0.010, 0.010], [0.010, 0.010], [0.012, 0.0]]:
			rr.append([B * (c + h * s[0]), B.basis * h.cross(brow), B.basis * brow, q[1] + s[1], q[2] + s[1]])
		m.loft(rr, 10, WW1._flat(tack))
	for sx in [-1.0, 1.0]:
		m.tube([B * (poll + h * 0.06 + Vector3(sx * 0.098, 0, 0) - brow * 0.04), B * (poll + h * 0.37 + Vector3(sx * 0.080, 0, 0) - brow * 0.03), B * (poll + h * 0.52 + Vector3(sx * 0.066, 0, 0) - brow * 0.02)], [0.010, 0.010, 0.012], B.basis.z, 4, WW1._flat(tack), true)
		if d.has("reins"):
			var hand: Vector3 = d["reins"]
			var bit := B * (poll + h * 0.52 + Vector3(sx * 0.066, 0, 0) - brow * 0.02)
			var mid := bit.lerp(hand, 0.5) + Vector3(sx * 0.07, -0.05, 0)
			m.tube([bit, mid, hand + Vector3(sx * 0.02, 0, 0)], [0.011, 0.011, 0.011], Vector3.UP, 4, WW1._flat(tack))
	# tail, carried a little away from the body
	m.tube([B * Vector3(0, 1.42, -0.77), B * Vector3(0, 1.44, -0.86), B * Vector3(0, 1.30, -0.95), B * Vector3(0.01, 1.02, -0.98), B * Vector3(0.02, 0.76, -0.965), B * Vector3(0.03, 0.60, -0.98)],
		[0.030, 0.045, 0.068, 0.076, 0.058, 0.010], B.basis.x, 7, func(i: int, a: float, _p: Vector3) -> Color: return WW1._shade(mane, 0.08 * cos(a * 3.0) + (0.0 if i < 4 else 0.05)), true)


static func _saddle(m: WW1._Mesh, B: Transform3D, table: Array, cloth: Color, trim: Color, camel: bool) -> void:
	var rows: Array = [-0.40, -0.385, -0.34, -0.1, 0.12, 0.29, 0.335, 0.35]
	var rings := []
	for i in rows.size():
		var z: float = rows[i]
		var k := 1
		while table[k][0] < z:
			k += 1
		var t: float = (z - table[k - 1][0]) / (table[k][0] - table[k - 1][0])
		var fat := 0.022 if i > 0 and i < rows.size() - 1 else -0.03
		rings.append([B * Vector3(0, lerpf(table[k - 1][1], table[k][1], t), z), -B.basis.x, B.basis.y, lerpf(table[k - 1][2], table[k][2], t) + fat, lerpf(table[k - 1][3], table[k][3], t) + fat])
	m.loft(rings, 20, func(i: int, a: float, _p: Vector3) -> Color:
		return trim if i <= 1 or i >= rows.size() - 2 or absf(wrapf(a, -PI, PI)) > 1.7 else cloth,
		func(_i: int, a: float) -> float: return 1.0 if absf(wrapf(a, -PI, PI)) < 2.1 else 0.8)
	if camel:
		return
	# girth, saddle and rolled cloak
	m.tube([B * Vector3(-0.17, 1.55, 0.05), B * Vector3(0, 1.545, 0.02), B * Vector3(0.17, 1.55, 0.05)], [0.05, 0.06, 0.05], B.basis.z, 7, WW1._flat(WW1.LEATHER), true)
	m.ball(B * Vector3(0, 1.56, 0.20), Vector3(0.11, 0.075, 0.05), B.basis, 8, 5, WW1.LEATHER)
	m.ball(B * Vector3(0, 1.55, -0.21), Vector3(0.15, 0.080, 0.05), B.basis, 8, 5, WW1.LEATHER)
	m.tube([B * Vector3(-0.27, 1.50, -0.34), B * Vector3(-0.12, 1.585, -0.34), B * Vector3(0.12, 1.585, -0.34), B * Vector3(0.27, 1.50, -0.34)], [0.055, 0.062, 0.062, 0.055], B.basis.z, 8, WW1._flat(cloth.lerp(WW1.BLANKET, 0.7)), true)


static func _camel_top(m: WW1._Mesh, B: Transform3D, hide: Color, d: Dictionary) -> void:
	# hump
	if not d.has("rider"):
		m.ball(B * Vector3(0, 1.80, -0.05), Vector3(0.17, 0.25, 0.27), B.basis, 10, 7, hide.darkened(0.06))
	else:
		m.ball(B * Vector3(0, 1.72, -0.40), Vector3(0.15, 0.20, 0.20), B.basis, 9, 6, hide.darkened(0.06))
	# the neck dips, then rises
	var path := [Vector3(0, 1.46, 0.45), Vector3(0, 1.42, 0.68), Vector3(0, 1.50, 0.86), Vector3(0, 1.74, 0.99), Vector3(0, 1.98, 1.04), Vector3(0, 2.10, 1.06)]
	var pts := []
	for p in path:
		pts.append(B * p)
	m.tube(pts, [0.17, 0.145, 0.115, 0.090, 0.078, 0.070], Vector3(1, 0, 0), 10, WW1._flat(hide), true)
	m.tube([pts[1] + Vector3(0, -0.11, 0.04), pts[2] + Vector3(0, -0.07, 0.09), pts[3] + Vector3(0, -0.02, 0.08)], [0.04, 0.055, 0.02], Vector3(1, 0, 0), 6, WW1._flat(hide.darkened(0.2)), true)
	var rings := []
	for q in [[1.00, 2.09, 0.055, 0.060], [1.06, 2.115, 0.080, 0.088], [1.16, 2.105, 0.076, 0.082], [1.28, 2.07, 0.055, 0.058], [1.37, 2.045, 0.056, 0.058], [1.42, 2.03, 0.030, 0.034]]:
		rings.append([B * Vector3(0, q[1], q[0]), -B.basis.x, B.basis.y, q[2], q[3]])
	m.loft(rings, 9, func(i: int, _a: float, _p: Vector3) -> Color: return hide.lightened(0.05) if i < 4 else hide.darkened(0.15), Callable(), true, true)
	for sx in [-1.0, 1.0]:
		m.tube([B * Vector3(sx * 0.055, 2.16, 1.04), B * Vector3(sx * 0.085, 2.225, 1.02)], [0.020, 0.006], Vector3(0, 0, 1), 5, WW1._flat(hide.darkened(0.1)), true)
		m.ball(B * Vector3(sx * 0.072, 2.13, 1.14), Vector3(0.012, 0.018, 0.020), B.basis, 5, 3, Color("#3d2c22"))
		if d.has("reins"):
			m.tube([B * Vector3(sx * 0.055, 2.05, 1.32), d["reins"] + Vector3(sx * 0.02, 0, 0)], [0.011, 0.011], Vector3.UP, 4, WW1._flat(WW1.LEATHER_DK))
	m.tube([B * Vector3(0, 2.12, 1.255), B * Vector3(0, 2.07, 1.262), B * Vector3(0, 2.00, 1.265)], [0.066, 0.070, 0.062], Vector3(0, 0, 1), 8, WW1._flat(WW1.LEATHER))
	m.tube([B * Vector3(0, 1.52, -0.68), B * Vector3(0, 1.36, -0.77), B * Vector3(0, 1.08, -0.76), B * Vector3(0, 0.98, -0.77)], [0.03, 0.03, 0.045, 0.01], Vector3(1, 0, 0), 5, WW1._flat(hide.darkened(0.15)), true)
