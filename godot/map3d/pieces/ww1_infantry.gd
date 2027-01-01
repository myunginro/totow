## Procedural WW1 infantry miniatures: three greatcoated riflemen. Load with preload
## (no class_name). Use with ww1_body.gdshader.
##   body_mesh(color, helmet)          a squad without a base, one surface, cached. Feet at BASE_H, facing +Z.
##   soldier_mesh(color, pose, helmet) one man, feet at y = 0, same scale. Poses: "advance", "guard", "aim".
## Helmets: "adrian" (French) or "brodie" (British).
## Men are modelled in metres (y up, facing +Z, right hand on -X) and scaled by SCALE.
extends RefCounted

const BASE_R := 0.165
const BASE_H := 0.024
const SCALE := 0.1056        # world units per metre: a 1.8 m man stands 0.19 tall

const LEATHER := Color("#835935")
const LEATHER_DK := Color("#5e3e25")
const PUTTEE := Color("#9a957a")
const BOOT := Color("#4c392b")
const WOOD := Color("#8a5533")
const STEEL := Color("#8d9196")
const BRASS := Color("#c29a44")
const SKIN := Color("#e8b48c")
const HAIR := Color("#4a3020")
const CANVAS := Color("#ae9b6c")
const BLANKET := Color("#aaa58a")
const MUD := Color("#6a5535")

static var _cache := {}


## layout 0-2: where the three men stand; 3: side by side; 4: close together.
static func body_mesh(color: Color, helmet := "adrian", layout := 0) -> ArrayMesh:
	var key := "squad|%s|%s|%d" % [color.to_html(), helmet, layout]
	if _cache.has(key):
		return _cache[key]
	var out := _Mesh.new()
	# [pose, position, yaw in degrees, bob phase, variant]. Layout 0 leaves x = z = 0 free for the banner pole.
	var squad: Array = [[
		["advance", Vector3(0.008, BASE_H, 0.072), -5.0, 0.0, 0],
		["aim", Vector3(-0.089, BASE_H, -0.022), -7.0, 0.37, 1],
		["guard", Vector3(0.093, BASE_H, -0.022), 13.0, 0.71, 2],
	], [
		["aim", Vector3(-0.082, BASE_H, 0.040), 6.0, 0.15, 2],
		["advance", Vector3(0.012, BASE_H, 0.004), 3.0, 0.52, 1],
		["advance", Vector3(0.092, BASE_H, 0.052), -8.0, 0.83, 0],
	], [
		["guard", Vector3(-0.075, BASE_H, -0.030), -14.0, 0.28, 0],
		["aim", Vector3(0.020, BASE_H, 0.066), 4.0, 0.61, 2],
		["advance", Vector3(0.080, BASE_H, -0.038), 9.0, 0.94, 1],
	], [        # 3: a rank
		["advance", Vector3(-0.1, BASE_H, 0.0), -3.0, 0.1, 0],
		["guard", Vector3(0.0, BASE_H, 0.0), 2.0, 0.45, 2],
		["advance", Vector3(0.1, BASE_H, 0.0), 4.0, 0.8, 1],
	], [        # 4: shoulder to shoulder, for army_mass.gd
		["advance", Vector3(0.006, BASE_H, 0.040), -3.0, 0.1, 0],
		["guard", Vector3(-0.044, BASE_H, -0.026), 5.0, 0.45, 2],
		["advance", Vector3(0.046, BASE_H, -0.022), -4.0, 0.8, 1],
	]][layout % 5]
	for s in squad:
		var man := _soldier(color, s[0], helmet, s[4])
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(s[2])).scaled(Vector3.ONE * SCALE), s[1])
		out.append(man, xf, s[3])
	_cache[key] = out.commit()
	return _cache[key]


static func soldier_mesh(color: Color, pose: String, helmet: String) -> ArrayMesh:
	var key := "man|%s|%s|%s" % [color.to_html(), pose, helmet]
	if _cache.has(key):
		return _cache[key]
	var out := _Mesh.new()
	var variant: int = {"advance": 0, "aim": 1, "guard": 2}.get(pose, 0)
	out.append(_soldier(color, pose, helmet, variant), Transform3D(Basis().scaled(Vector3.ONE * SCALE), Vector3.ZERO), 0.0)
	_cache[key] = out.commit()
	return _cache[key]


# ------------------------------------------------------------------ helpers
static func _shade(c: Color, f: float) -> Color:
	return c.lightened(f) if f > 0.0 else c.darkened(-f)


static func _flat(c: Color) -> Callable:
	return func(_i: int, _a: float, _p: Vector3) -> Color: return c


static func _interp(table: Array, x: float) -> Vector2:
	if x <= table[0][0]:
		return Vector2(table[0][1], table[0][2])
	for i in range(1, table.size()):
		if x <= table[i][0]:
			var t: float = (x - table[i - 1][0]) / (table[i][0] - table[i - 1][0])
			return Vector2(table[i - 1][1], table[i - 1][2]).lerp(Vector2(table[i][1], table[i][2]), t)
	return Vector2(table[-1][1], table[-1][2])


static func _pose(pose: String) -> Dictionary:
	# legs: [hip, knee, ankle, foot yaw deg, foot pitch deg], right leg first (-X)
	match pose:
		"advance":
			var u := Vector3(0.50, 0.66, 0.10).normalized()
			var grip := Vector3(-0.17, 1.03, 0.235)
			return {
				"lean": 9.0, "yaw": -6.0, "head": Vector3(3.0, 0.0, 0.0), "stride": 0.34,
				"legs": [[Vector3(-0.095, 0.93, -0.01), Vector3(-0.12, 0.53, -0.13), Vector3(-0.14, 0.15, -0.36), -18.0, 22.0],
					[Vector3(0.095, 0.93, 0.01), Vector3(0.12, 0.54, 0.21), Vector3(0.13, 0.11, 0.29), 6.0, -4.0]],
				"rifle": [grip, u, Vector3(-u.y, u.x, 0.25)],
				"right": grip, "left": grip + u * 0.40,
				"elbow_r": Vector3(-1.0, -0.5, -0.4), "elbow_l": Vector3(0.8, -1.0, -0.2),
			}
		"aim":
			var grip := Vector3(-0.115, 1.462, 0.29)
			return {
				"lean": 4.0, "yaw": -34.0, "head": Vector3(9.0, -6.0, 14.0), "stride": 0.16,
				"legs": [[Vector3(-0.09, 0.93, -0.03), Vector3(-0.145, 0.52, -0.09), Vector3(-0.19, 0.1, -0.17), -48.0, 0.0],
					[Vector3(0.09, 0.93, 0.03), Vector3(0.11, 0.52, 0.13), Vector3(0.12, 0.1, 0.19), -4.0, 0.0]],
				"rifle": [grip, Vector3(0, 0, 1), Vector3(0, 1, 0)],
				"right": grip + Vector3(0, -0.02, 0), "left": grip + Vector3(0.0, -0.035, 0.31),
				"elbow_r": Vector3(-1.0, -0.35, 0.0), "elbow_l": Vector3(0.45, -1.0, 0.0),
			}
	var up := Vector3(0.015, 1.0, -0.02).normalized()
	var butt := Vector3(-0.305, 0.0, 0.13)
	var o := butt + up * 0.36
	return {
		"lean": 0.0, "yaw": 4.0, "head": Vector3(-2.0, 12.0, 0.0), "stride": 0.04,
		"legs": [[Vector3(-0.095, 0.93, 0), Vector3(-0.11, 0.51, 0.01), Vector3(-0.135, 0.1, 0.0), -20.0, 0.0],
			[Vector3(0.095, 0.93, 0), Vector3(0.115, 0.51, 0.02), Vector3(0.145, 0.1, 0.02), 18.0, 0.0]],
		"rifle": [o, up, Vector3(0, 0, 1)],
		"right": o + up * 0.56, "left": Vector3(0.295, 0.85, 0.05),
		"elbow_r": Vector3(-0.5, 0.0, -1.0), "elbow_l": Vector3(0.4, 0.0, -1.0),
	}


# ------------------------------------------------------------------ the man
static func _soldier(nation: Color, pose: String, helmet: String, variant: int) -> _Mesh:
	var m := _Mesh.new()
	var P := _pose(pose)
	var coat := nation.lerp(Color("#8a8f86"), 0.5).lightened(0.04)
	var steel_helm := coat.lerp(Color("#737a80"), 0.5).darkened(0.08)
	if helmet == "brodie":
		steel_helm = coat.lerp(Color("#85825c"), 0.6).darkened(0.08)
	var skin := _shade(SKIN, [0.0, -0.09, 0.06][variant % 3])
	var breeches := coat.lerp(Color("#7d7966"), 0.4).darkened(0.08)

	var lean := deg_to_rad(P["lean"])
	var yaw := deg_to_rad(P["yaw"])
	var pivot := Vector3(0, 1.0, 0)
	# upper body transform at weight w (0 at the hem, 1 from the waist up)
	var upper := func(w: float) -> Transform3D:
		var b := Basis(Vector3.UP, yaw * w) * Basis(Vector3.RIGHT, lean * w)
		return Transform3D(b, pivot - b * pivot)
	var U: Transform3D = upper.call(1.0)

	_legs(m, P, breeches)
	_skirt(m, P, upper, coat, variant)
	_torso(m, U, coat, nation)
	_kit(m, U, coat, steel_helm, variant)

	var hb: Vector3 = P["head"]
	var head_b := Basis(Vector3.UP, deg_to_rad(hb.y)) * Basis(Vector3.RIGHT, deg_to_rad(hb.x)) \
		* Basis(Vector3(0, 0, 1), deg_to_rad(hb.z))
	_head(m, Transform3D(head_b, U * Vector3(0, 1.465, 0.005)), skin, steel_helm, helmet, variant)

	var rf: Array = P["rifle"]
	var u: Vector3 = rf[1].normalized()
	var v: Vector3 = rf[2]
	v = (v - u * v.dot(u)).normalized()
	_rifle(m, rf[0], u, v)

	for side in [-1.0, 1.0]:
		var right: bool = side < 0.0
		var sh: Vector3 = U * Vector3(side * 0.212, 1.375, -0.005)
		var wrist_at: Vector3 = P["right"] if right else P["left"]
		var grips: bool = not (pose == "guard" and not right)
		_arm(m, sh, wrist_at, P["elbow_r"] if right else P["elbow_l"], coat, skin, u if grips else Vector3.ZERO, side)
	m.paint_pass()
	return m


static func _legs(m: _Mesh, P: Dictionary, breeches: Color) -> void:
	var legs: Array = P["legs"]
	for li in 2:
		var side := -1.0 if li == 0 else 1.0
		var L: Array = legs[li]
		var hip: Vector3 = L[0]
		var knee: Vector3 = L[1]
		var ankle: Vector3 = L[2]
		m.leg = side
		# breeches: loose over the thigh, gathered under the knee
		var bpts := [hip + Vector3(0, 0.05, 0), hip.lerp(knee, 0.25), hip.lerp(knee, 0.65), knee, knee.lerp(ankle, 0.1)]
		m.tube(bpts, [0.092, 0.098, 0.082, 0.073, 0.062], Vector3(0, 0, 1), 8,
			func(i: int, a: float, _p: Vector3) -> Color:
				var f := -0.22 if i == 0 else (0.08 if i == 2 else 0.0)
				return _shade(breeches, f - 0.25 * maxf(0.0, -sin(a) * side)))
		# puttees: a bandage wound up the shin
		var pts := []
		var rad := []
		var n := 11
		for i in n:
			var t := float(i) / (n - 1)
			pts.append(knee.lerp(ankle, 0.06 + t * 0.94))
			var swell := 0.010 * sin(PI * clampf(t * 1.5, 0.0, 1.0))
			rad.append((0.071 if i % 2 == 1 else 0.059) + swell - 0.006 * t)
		m.tube(pts, rad, Vector3(0, 0, 1), 8,
			func(i: int, a: float, _p: Vector3) -> Color:
				var f := 0.12 if i % 2 == 1 else -0.3
				return _shade(PUTTEE, f - 0.18 * maxf(0.0, -sin(a) * side)))
		_boot(m, ankle, deg_to_rad(L[3]), deg_to_rad(L[4]))
	m.leg = 0.0


static func _boot(m: _Mesh, ankle: Vector3, yaw: float, pitch: float) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var foot := Vector3(ankle.x, 0.0, ankle.z)
	# a raised heel pivots about the toe, so the toe stays on the ground
	var toe := Vector3(0, 0, 0.19)
	var at := foot + Basis(Vector3.UP, yaw) * toe - b * toe
	# [z, half width, height]
	var prof := [[-0.10, 0.030, 0.07], [-0.082, 0.062, 0.11], [-0.04, 0.070, 0.14], [0.02, 0.068, 0.135],
		[0.08, 0.072, 0.092], [0.14, 0.074, 0.086], [0.18, 0.058, 0.070], [0.198, 0.025, 0.045]]
	var rings := []
	for q in prof:
		rings.append([at + b * Vector3(0, q[2] * 0.5, q[0]), b * Vector3(-1, 0, 0), b * Vector3.UP, q[1], q[2] * 0.5])
	var sq := func(_i: int, a: float) -> float:
		return pow(pow(absf(sin(a)), 3.0) + pow(absf(cos(a)), 3.0), -1.0 / 3.0)
	m.loft(rings, 8, func(_i: int, a: float, _p: Vector3) -> Color:
		if cos(a) < -0.6:
			return BOOT.darkened(0.55)
		return _shade(BOOT, 0.14 if cos(a) > 0.7 else 0.0), sq, true, true)
	# ankle shaft
	m.tube([at + b * Vector3(0, 0.07, -0.02), ankle + Vector3(0, 0.035, 0)], [0.064, 0.064], Vector3(0, 0, 1), 8, _flat(BOOT))


## The greatcoat below the waist: flared, folded, turned back at the front so the legs show.
static func _skirt(m: _Mesh, P: Dictionary, upper: Callable, coat: Color, variant: int) -> void:
	var sides := 32
	var stride: float = P["stride"]
	var seed_a := 0.9 + variant * 1.9
	var table := [[0.0, 0.272, 0.218], [0.3, 0.238, 0.190], [0.6, 0.208, 0.164], [0.85, 0.190, 0.146], [1.0, 0.184, 0.140]]
	var vs := [0.55, 0.0, 0.0, 0.06, 0.18, 0.34, 0.5, 0.66, 0.82, 1.0]     # the first two are the inside
	var inset := [0.45, 0.90, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
	var fold := func(a: float) -> float:
		var f := cos(8.0 * a + 1.25 * sin(3.0 * a + seed_a) + seed_a)
		return signf(f) * pow(absf(f), 0.8)
	var pts := []
	var cols := []
	for i in vs.size():
		var v: float = vs[i]
		var ring := PackedVector3Array()
		var rc := PackedColorArray()
		for j in sides:
			var a := TAU * j / sides
			var fa := wrapf(a, -PI, PI)
			var lift := 0.34 * exp(-pow(fa / 0.42, 2.0))
			var hem := 0.50 + lift + 0.012 * sin(5.0 * a + seed_a)
			var y := lerpf(hem, 1.02, v)
			var r := _interp(table, v)
			var depth := 0.145 * pow(1.0 - v, 1.1)
			var f: float = fold.call(a)
			var k: float = (1.0 + depth * f) * inset[i]
			var z := cos(a) * r.y * k * (1.0 + stride * (1.0 - v))
			var p := Vector3(sin(a) * r.x * k, y, z)
			var w := smoothstep(0.0, 1.0, v)
			var xf: Transform3D = upper.call(w)
			ring.append(xf * p)
			var c: Color
			if i < 2:
				c = coat.darkened(0.6)
			else:
				var amt := clampf(1.0 - v * 0.8, 0.0, 1.0)
				c = _shade(coat, (0.20 * f if f > 0.0 else 0.40 * f) * amt)
				c = c.darkened(0.10 * (1.0 - v))
				if v > 0.95:
					c = coat.darkened(0.38)
				if i == 2:
					c = _shade(c, 0.12)     # the hem edge catches the light
				# the turned-back fronts and the overlap seam
				if absf(fa) > 0.28 and absf(fa) < 0.62 and i >= 2 and i <= 5:
					c = _shade(coat, 0.16 - 0.03 * i)
				if absf(fa - 0.07) < 0.07 and v > 0.3:
					c = c.darkened(0.3)
			rc.append(c)
		pts.append(ring)
		cols.append(rc)
	m.grid(pts, cols)


const TORSO := [[1.0, 0.184, 0.140], [1.14, 0.196, 0.148], [1.26, 0.218, 0.156], [1.35, 0.230, 0.140],
	[1.42, 0.212, 0.118], [1.465, 0.150, 0.100], [1.50, 0.070, 0.068]]


## A point on the chest, `off` metres proud of the cloth; a = 0 is the front.
static func _on_torso(U: Transform3D, y: float, a: float, off := 0.0) -> Vector3:
	var r := _interp(TORSO, y)
	return U * Vector3(sin(a) * (r.x + off), y, cos(a) * (r.y + off))


static func _torso(m: _Mesh, U: Transform3D, coat: Color, nation: Color) -> void:
	var rings := []
	var ys := [0.99, 1.07, 1.14, 1.23, 1.31, 1.37, 1.43, 1.47, 1.505]
	for y in ys:
		var r := _interp(TORSO, y)
		rings.append([U * Vector3(0, y, 0), U.basis.x, U.basis.z, r.x, r.y])
	m.loft(rings, 20, func(i: int, a: float, _p: Vector3) -> Color:
		var y: float = ys[i]
		var f := 0.0
		if y < 1.08:
			f = -0.35                        # lining under the belt
		elif y > 1.37:
			f = 0.14                         # light on the shoulders
		if y > 1.14 and y < 1.34:
			f -= 0.34 * pow(absf(sin(a)), 6.0)    # armpits
		if absf(wrapf(a, -PI, PI) - 0.07) < 0.1:
			f -= 0.28
		if y < 1.2:
			f += 0.09 * cos(a * 9.0) * (1.2 - y) * 5.0     # cloth gathered at the belt
		return _shade(coat, f), Callable(), false, true)
	# turned-down collar
	var col_rings := []
	for q in [[1.535, 0.078, 0.076], [1.532, 0.094, 0.092], [1.478, 0.135, 0.120], [1.462, 0.140, 0.122], [1.455, 0.120, 0.100]]:
		col_rings.append([U * Vector3(0, q[0], 0.008), U.basis.x, U.basis.z, q[1], q[2]])
	m.loft(col_rings, 16, func(i: int, a: float, _p: Vector3) -> Color:
		var f: float = [-0.3, 0.2, 0.06, 0.22, -0.55][i]
		return _shade(coat, f),
		func(i: int, a: float) -> float:
			var fa := absf(wrapf(a, -PI, PI))
			return 0.86 if fa < 0.14 and i > 0 else 1.0, false, false)
	for sx in [-1.0, 1.0]:
		var tb := U.basis * Basis(Vector3.UP, sx * 0.55) * Basis(Vector3.RIGHT, -0.75)
		m.rbox(U * Vector3(sx * 0.064, 1.497, 0.112), tb, Vector3(0.028, 0.022, 0.008), nation.lightened(0.12))
	# two rows of brass buttons
	for i in 4:
		var y := 1.105 + i * 0.085
		for sx in [-1.0, 1.0]:
			m.metal = 0.8
			var a: float = sx * (0.27 + i * 0.035)
			m.ball(_on_torso(U, y, a, 0.010), Vector3.ONE * 0.021, U.basis, 4, 3, BRASS)
			m.metal = 0.0


static func _strap(m: _Mesh, pts: Array, width: float, color: Color, normal_from: Vector3) -> void:
	var rings := []
	for i in pts.size():
		var p: Vector3 = pts[i]
		var t: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var n := p - Vector3(normal_from.x, p.y, normal_from.z)
		if p.y > 1.42:
			n += Vector3(0, (p.y - 1.42) * 8.0, 0)
		n = (n - t * n.dot(t)).normalized()
		rings.append([p, t.cross(n), n, width * 0.5, 0.013])
	m.loft(rings, 4, _flat(color), Callable(), true, true)


static func _kit(m: _Mesh, U: Transform3D, coat: Color, steel: Color, variant: int) -> void:
	var mid: Vector3 = U * Vector3(0, 1.2, 0)
	# belt
	var rings := []
	for q in [[1.000, 0.000], [1.008, 0.016], [1.062, 0.016], [1.070, 0.000]]:
		var r := _interp(TORSO, q[0])
		rings.append([U * Vector3(0, q[0], 0), U.basis.x, U.basis.z, r.x + q[1], r.y + q[1]])
	m.loft(rings, 24, func(i: int, _a: float, _p: Vector3) -> Color:
		return _shade(LEATHER, [-0.45, -0.15, 0.18, -0.2][i]), Callable(), false, false)
	m.metal = 1.0
	m.rbox(_on_torso(U, 1.036, 0.04, 0.022), U.basis, Vector3(0.04, 0.032, 0.012), BRASS)
	m.metal = 0.0
	# braces over the shoulders
	for sx in [-1.0, 1.0]:
		var path := []
		for q in [[1.05, 0.62], [1.18, 0.66], [1.30, 0.70], [1.40, 0.82], [1.468, 1.30], [1.468, 1.85], [1.41, 2.35], [1.28, 2.55], [1.06, 2.62]]:
			path.append(_on_torso(U, q[0], sx * q[1], 0.012))
		_strap(m, path, 0.052, LEATHER, mid)
	# cartridge pouches
	for sx in [-1.0, 1.0]:
		var a: float = sx * 0.62
		var b: Basis = U.basis * Basis(Vector3.UP, a * 0.85)
		var at := _on_torso(U, 1.012, a, 0.045)
		m.rbox(at, b, Vector3(0.062, 0.060, 0.036), LEATHER_DK)
		m.rbox(at + b * Vector3(0, 0.026, 0.008), b, Vector3(0.067, 0.033, 0.038), LEATHER)
		m.metal = 0.8
		m.ball(at + b * Vector3(0, 0.0, 0.048), Vector3.ONE * 0.013, b, 5, 3, BRASS)
		m.metal = 0.0
	# haversack on the left hip, canteen on the right
	var hb: Basis = U.basis * Basis(Vector3.UP, 1.75)
	var hp: Vector3 = U * Vector3(0.228, 0.90, -0.04)
	m.rbox(hp, hb, Vector3(0.098, 0.092, 0.042), CANVAS.darkened(0.1))
	m.rbox(hp + hb * Vector3(0, 0.048, 0.008), hb, Vector3(0.104, 0.048, 0.048), CANVAS)
	var cp: Vector3 = U * Vector3(-0.245, 0.90, -0.07)
	var cb: Basis = U.basis * Basis(Vector3.UP, -1.85)
	m.ball(cp, Vector3(0.078, 0.092, 0.050), cb, 10, 6, coat.lerp(Color("#77715a"), 0.6))
	m.metal = 0.5
	m.tube([cp + cb.y * 0.08, cp + cb.y * 0.125], [0.02, 0.018], cb.z, 8, _flat(STEEL.darkened(0.2)))
	m.metal = 0.0
	for sx in [1.0]:
		var path := []
		for q in [[1.43, -sx * 1.3], [1.33, -sx * 0.55], [1.22, sx * 0.02], [1.12, sx * 0.6], [1.02, sx * 1.35]]:
			path.append(_on_torso(U, q[0], q[1], 0.022))
		path.append((hp if sx > 0.0 else cp) + Vector3(0, 0.07, 0))
		_strap(m, path, 0.030, LEATHER_DK, mid)
	# knapsack, rolled blanket over it, mess tin
	var pack := CANVAS.lerp(LEATHER, 0.45).darkened(0.05)
	m.rbox(U * Vector3(0, 1.245, -0.215), U.basis, Vector3(0.145, 0.145, 0.082), pack)
	m.rbox(U * Vector3(0, 1.315, -0.235), U.basis, Vector3(0.152, 0.078, 0.082), pack.lightened(0.1))
	for sx in [-1.0, 1.0]:
		m.rbox(U * Vector3(sx * 0.075, 1.24, -0.303), U.basis, Vector3(0.019, 0.15, 0.012), LEATHER_DK)
	var roll := []
	var radii := []
	for q in [[-0.188, 1.10], [-0.193, 1.22], [-0.187, 1.34], [-0.155, 1.415], [-0.08, 1.45], [0.0, 1.458],
			[0.08, 1.45], [0.155, 1.415], [0.187, 1.34], [0.193, 1.22], [0.188, 1.10]]:
		roll.append(U * Vector3(q[0], q[1], -0.225))
		radii.append(0.052)
	radii[0] = 0.038
	radii[-1] = 0.038
	var bl := BLANKET.lerp(coat, 0.15) if variant != 2 else LEATHER.lerp(BLANKET, 0.45)
	m.tube(roll, radii, U.basis.z, 8, func(_i: int, a: float, _p: Vector3) -> Color:
		return _shade(bl, 0.1 * cos(a * 2.0) - 0.08), true)
	# the thongs that hold the roll on
	for i in [2, 5, 8]:
		var along: Vector3 = (roll[i + 1] - roll[i - 1]).normalized() * 0.014
		m.tube([roll[i] - along, roll[i] + along], [0.058, 0.058], U.basis.z, 8, _flat(LEATHER_DK))
	m.metal = 0.45
	m.rbox(U * Vector3(0, 1.375, -0.318), U.basis, Vector3(0.082, 0.047, 0.036), steel.lerp(STEEL, 0.45))
	m.rbox(U * Vector3(0, 1.425, -0.318), U.basis, Vector3(0.087, 0.012, 0.040), steel.lerp(STEEL, 0.6))
	m.metal = 0.0


# ------------------------------------------------------------------ head and helmet
static func _head(m: _Mesh, X: Transform3D, skin: Color, steel: Color, helmet: String, variant: int) -> void:
	var b := X.basis
	var at := func(p: Vector3) -> Vector3: return X * p
	# neck
	m.tube([at.call(Vector3(0, -0.01, -0.005)), at.call(Vector3(0, 0.11, 0.0))], [0.062, 0.060], b.z, 8,
		_flat(skin.darkened(0.22)))
	# skull and jaw: [y, half width, half depth, z centre]. The face looks +Z.
	var prof := [[0.045, 0.030, 0.028, 0.062], [0.058, 0.064, 0.058, 0.045], [0.085, 0.086, 0.086, 0.026],
		[0.115, 0.096, 0.104, 0.014], [0.148, 0.104, 0.112, 0.010], [0.172, 0.104, 0.108, 0.006],
		[0.185, 0.103, 0.104, 0.004], [0.215, 0.108, 0.118, 0.000], [0.255, 0.100, 0.110, -0.004],
		[0.29, 0.060, 0.065, -0.004]]
	var rings := []
	for q in prof:
		rings.append([at.call(Vector3(0, q[0], q[3])), b.x, b.z, q[1], q[2]])
	m.loft(rings, 16, func(i: int, a: float, _p: Vector3) -> Color:
		var fa := absf(wrapf(a, -PI, PI))
		var c := skin
		if i <= 3 and fa < 1.6:
			c = skin.lerp(Color("#8a6a58"), 0.28 if variant != 2 else 0.1)    # stubble
		if i == 4 and fa > 0.35 and fa < 1.0:
			c = skin.lerp(Color("#c4705a"), 0.3)    # cheeks
		if i == 5 and fa > 0.12 and fa < 0.75:
			c = skin.darkened(0.28)                 # eye sockets
		if i >= 6:
			c = skin.darkened(0.3)                  # shadow of the brim
		if fa > 2.0 and i >= 3:
			c = HAIR.darkened(0.15 if variant == 1 else 0.0)
		if i <= 1:
			c = c.darkened(0.12)
		return c, Callable(), true, true)
	# brow, nose, eyes, mouth
	for sx in [-1.0, 1.0]:
		m.tube([at.call(Vector3(sx * 0.008, 0.188, 0.108)), at.call(Vector3(sx * 0.045, 0.192, 0.105)),
			at.call(Vector3(sx * 0.077, 0.183, 0.082))], [0.012, 0.014, 0.008], b.z, 4, _flat(skin.darkened(0.05)), true)
		m.ball(at.call(Vector3(sx * 0.038, 0.167, 0.106)), Vector3(0.015, 0.0105, 0.009), b, 5, 3, Color("#33211a"))
		m.ball(at.call(Vector3(sx * 0.105, 0.155, -0.008)), Vector3(0.018, 0.036, 0.024), b, 6, 4, skin.darkened(0.08))
	m.tube([at.call(Vector3(0, 0.182, 0.108)), at.call(Vector3(0, 0.148, 0.132)), at.call(Vector3(0, 0.128, 0.138)),
		at.call(Vector3(0, 0.122, 0.112))], [0.012, 0.017, 0.022, 0.012], b.z, 6,
		_flat(skin.lerp(Color("#c4705a"), 0.18).lightened(0.06)), true)
	if variant != 2:
		var hair := HAIR if variant == 0 else Color("#2c2019")
		for sx in [-1.0, 1.0]:
			m.tube([at.call(Vector3(0, 0.111, 0.124)), at.call(Vector3(sx * 0.038, 0.103, 0.118)),
				at.call(Vector3(sx * 0.07, 0.086, 0.096))], [0.015, 0.017, 0.006], b.z, 5, _flat(hair), true)
	m.tube([at.call(Vector3(-0.032, 0.090, 0.110)), at.call(Vector3(0, 0.090, 0.117)), at.call(Vector3(0.032, 0.090, 0.110))],
		[0.005, 0.007, 0.005], b.z, 4, _flat(Color("#80493c")), true)
	# chin strap
	var strap := []
	for q in [[-0.108, 0.20, 0.022], [-0.101, 0.13, 0.038], [-0.076, 0.075, 0.066], [-0.035, 0.048, 0.090], [0.0, 0.041, 0.094],
			[0.035, 0.048, 0.090], [0.076, 0.075, 0.066], [0.101, 0.13, 0.038], [0.108, 0.20, 0.022]]:
		strap.append(at.call(Vector3(q[0], q[1], q[2])))
	m.tube(strap, [0.009, 0.009, 0.009, 0.009, 0.009, 0.009, 0.009, 0.009, 0.009], b.z, 4, _flat(LEATHER_DK))

	m.metal = 0.22
	X = X * Transform3D(Basis(Vector3.RIGHT, -0.07), Vector3(0, 0.012, -0.006))
	if helmet == "brodie":
		_brodie(m, X, steel)
	else:
		_adrian(m, X, steel)
	m.metal = 0.0


## A dome on an elliptical brim. prof rows: [y, half x, half z, shade]; runs from inside the hat, out round the
## rim and up to the crown, so there are no holes from below.
static func _dome(m: _Mesh, X: Transform3D, prof: Array, steel: Color, warp: Callable) -> void:
	var sides := 20
	var pts := []
	var cols := []
	for i in prof.size():
		var q: Array = prof[i]
		var ring := PackedVector3Array()
		var rc := PackedColorArray()
		for j in sides:
			var a := TAU * j / sides
			var p := Vector3(sin(a) * q[1], q[0], cos(a) * q[2])
			p = warp.call(i, a, p)
			ring.append(X * p)
			rc.append(_shade(steel, q[3] + 0.07 * maxf(0.0, -sin(a - 0.6))))
		pts.append(ring)
		cols.append(rc)
	m.grid(pts, cols)


static func _adrian(m: _Mesh, X: Transform3D, steel: Color) -> void:
	var prof := [[0.235, 0.05, 0.05, -0.7], [0.205, 0.108, 0.120, -0.65], [0.190, 0.142, 0.180, -0.45],
		[0.200, 0.146, 0.186, 0.28], [0.214, 0.130, 0.156, -0.1], [0.218, 0.124, 0.140, -0.42],
		[0.232, 0.128, 0.143, 0.02], [0.268, 0.123, 0.138, 0.0], [0.305, 0.101, 0.116, 0.08],
		[0.330, 0.062, 0.076, 0.16], [0.340, 0.002, 0.002, 0.2]]
	# the visor peaks fore and aft dip, the sides stay short
	_dome(m, X, prof, steel, func(i: int, a: float, p: Vector3) -> Vector3:
		if i >= 2 and i <= 4:
			var side := pow(absf(sin(a)), 2.0)
			p.y -= 0.022 * pow(absf(cos(a)), 3.0) - 0.006 * side
			if i < 4:
				p.x *= 1.0 - 0.03 * side
		return p)
	# comb
	var pts := []
	var radii := []
	for i in 9:
		var t := -1.0 + i * 0.25
		var z := t * 0.118
		var y := 0.262 + 0.084 * sqrt(maxf(0.0, 1.0 - t * t * 0.82))
		pts.append(X * Vector3(0, y, z))
		radii.append(0.019 if i > 0 and i < 8 else 0.008)
	m.tube(pts, radii, X.basis.y, 6, func(_i: int, a: float, _p: Vector3) -> Color:
		return _shade(steel, 0.22 if cos(a) > 0.5 else -0.15), true)
	# badge
	m.metal = 0.7
	m.ball(X * Vector3(0, 0.268, 0.137), Vector3(0.022, 0.027, 0.010), X.basis, 6, 4, BRASS)
	m.ball(X * Vector3(0, 0.296, 0.128), Vector3(0.010, 0.012, 0.008), X.basis, 5, 3, BRASS.lightened(0.15))


static func _brodie(m: _Mesh, X: Transform3D, steel: Color) -> void:
	var prof := [[0.245, 0.05, 0.05, -0.7], [0.215, 0.115, 0.125, -0.65], [0.200, 0.205, 0.215, -0.42],
		[0.210, 0.210, 0.220, 0.30], [0.219, 0.192, 0.201, 0.05], [0.230, 0.140, 0.149, -0.1],
		[0.238, 0.130, 0.139, -0.45], [0.258, 0.128, 0.137, 0.0], [0.295, 0.108, 0.117, 0.06],
		[0.320, 0.068, 0.074, 0.16], [0.330, 0.002, 0.002, 0.2]]
	_dome(m, X, prof, steel, func(_i: int, _a: float, p: Vector3) -> Vector3: return p)


# ------------------------------------------------------------------ rifle, arms, hands
static func _rifle(m: _Mesh, o: Vector3, u: Vector3, v: Vector3) -> void:
	var w := u.cross(v)
	var at := func(uu: float, vv: float, ww := 0.0) -> Vector3: return o + u * uu + v * vv + w * ww
	# wooden stock: [along, centre height, half height, half width]
	var prof := [[-0.36, -0.058, 0.070, 0.022], [-0.34, -0.058, 0.082, 0.033], [-0.20, -0.038, 0.062, 0.033],
		[-0.08, -0.018, 0.032, 0.027], [0.02, -0.006, 0.040, 0.033], [0.16, 0.000, 0.043, 0.035],
		[0.42, 0.006, 0.032, 0.031], [0.62, 0.008, 0.027, 0.027], [0.66, 0.008, 0.018, 0.018]]
	var rings := []
	for q in prof:
		rings.append([at.call(q[0], q[1]), w, v, q[3], q[2]])
	m.loft(rings, 8, func(i: int, a: float, _p: Vector3) -> Color:
		return _shade(WOOD, 0.22 if cos(a) > 0.6 else (-0.3 if cos(a) < -0.6 else 0.04 * ((i % 2) * 2 - 1))),
		Callable(), true, true)
	m.metal = 0.75
	m.tube([at.call(0.10, 0.036), at.call(0.66, 0.036), at.call(0.87, 0.036)], [0.022, 0.018, 0.017], v, 6,
		_flat(STEEL.darkened(0.22)), true)
	m.tube([at.call(-0.01, 0.038), at.call(0.15, 0.040)], [0.027, 0.027], v, 6, _flat(STEEL.darkened(0.08)), true)
	# bolt handle on the right-hand side
	m.tube([at.call(0.06, 0.04), at.call(0.055, 0.035, 0.06)], [0.011, 0.010], v, 6, _flat(STEEL), true)
	m.ball(at.call(0.054, 0.033, 0.07), Vector3.ONE * 0.019, Basis(), 6, 4, STEEL.lightened(0.1))
	for bu in [0.40, 0.63]:
		m.tube([at.call(bu, 0.012), at.call(bu + 0.028, 0.012)], [0.040, 0.040], v, 8, _flat(STEEL.darkened(0.3)), true)
	m.tube([at.call(-0.005, -0.032), at.call(0.03, -0.072), at.call(0.09, -0.070), at.call(0.12, -0.035)],
		[0.008, 0.008, 0.008, 0.008], w, 5, _flat(STEEL.darkened(0.35)))
	# sight and the long thin bayonet
	m.rbox(at.call(0.845, 0.060), Basis(w, v, u), Vector3(0.006, 0.014, 0.014), STEEL.darkened(0.3))
	m.metal = 1.0
	m.tube([at.call(0.84, 0.036), at.call(0.90, 0.036)], [0.024, 0.022], v, 8, _flat(STEEL.darkened(0.1)), true)
	m.loft([[at.call(0.885, 0.058), w, v, 0.010, 0.020], [at.call(1.18, 0.056), w, v, 0.008, 0.016],
		[at.call(1.30, 0.052), w, v, 0.001, 0.002]], 4,
		func(_i: int, a: float, _p: Vector3) -> Color: return STEEL.lightened(0.3 if cos(a) > 0.5 else 0.05),
		Callable(), true, false, true)
	m.metal = 0.0


static func _arm(m: _Mesh, sh: Vector3, grip: Vector3, pole: Vector3, coat: Color, skin: Color, along: Vector3, side: float) -> void:
	var gripping := along != Vector3.ZERO
	# the wrist sits just behind the hand, on the side the arm comes from
	var from := (sh - grip)
	if gripping:
		from = from - along * from.dot(along)
		from = (from.normalized() + pole.normalized() * 0.5).normalized()
	else:
		from = Vector3(0, 1, 0)
	var wrist := grip + from * 0.062
	var a := 0.31
	var b := 0.29
	var dir := wrist - sh
	var d := clampf(dir.length(), 0.08, a + b - 0.004)
	dir = dir.normalized()
	var x := (a * a - b * b + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, a * a - x * x))
	var perp := (pole - dir * pole.dot(dir)).normalized()
	var el := sh + dir * x + perp * h
	var inner := sh + Vector3(-side * 0.07, 0.0, 0.0)
	var pts := [inner.lerp(sh, 0.3), sh + Vector3(0, 0.012, 0), sh.lerp(el, 0.3), sh.lerp(el, 0.82), el.lerp(sh, 0.04).lerp(wrist, 0.04),
		el.lerp(wrist, 0.2), el.lerp(wrist, 0.7), wrist]
	var rad := [0.050, 0.073, 0.072, 0.059, 0.064, 0.060, 0.049, 0.044]
	m.tube(pts, rad, Vector3(0, 0, 1), 9, func(i: int, ang: float, p: Vector3) -> Color:
		var f := 0.0
		if i == 1:
			f = 0.16
		elif i == 3 or i == 5:
			f = 0.10
		elif i == 4:
			f = -0.32          # crease at the elbow
		f += 0.12 * clampf((p.y - sh.y) * 8.0 + 0.3, -1.0, 1.0)
		return _shade(coat, f), true)
	# turned-back cuff
	var fd := (wrist - el).normalized()
	m.tube([wrist - fd * 0.085, wrist - fd * 0.078, wrist - fd * 0.008, wrist + fd * 0.004], [0.049, 0.060, 0.056, 0.036],
		Vector3(0, 0, 1), 9, func(i: int, _a: float, _p: Vector3) -> Color:
			return _shade(coat, [-0.5, 0.12, -0.05, -0.55][i]), true)
	# hand
	if gripping:
		var out := (from - along * from.dot(along)).normalized()
		var across := along.cross(out).normalized()
		var hb := Basis(across, along, out)
		if hb.determinant() < 0.0:
			hb = Basis(-across, along, out)
		# palm, then four fingers curling round the rifle, and a thumb
		m.ball(grip + out * 0.040, Vector3(0.048, 0.060, 0.034), hb, 7, 5, skin)
		for k in 4:
			var c := grip + along * (-0.039 + k * 0.026)
			var path := []
			for q in [0.4, 1.5, 2.6]:
				path.append(c + (out * cos(q) + across * sin(q)) * 0.050)
			m.tube(path, [0.015, 0.0145, 0.0135, 0.012], along, 5, _flat(_shade(skin, 0.07 if k % 2 == 0 else -0.08)), true)
		var th := []
		for q in [[0.4, 0.02], [1.2, 0.045], [1.9, 0.07]]:
			th.append(grip + along * q[1] + (out * cos(q[0]) - across * sin(q[0])) * 0.048)
		m.tube(th, [0.020, 0.017, 0.013], along, 6, _flat(skin.darkened(0.06)), true)
		m.tube([wrist, grip + out * 0.045], [0.033, 0.036], along, 6, _flat(skin.darkened(0.15)))
	else:
		var hb := Basis(Vector3.UP, side * 0.2)
		m.ball(grip + Vector3(0, -0.012, 0.006), Vector3(0.034, 0.062, 0.050), hb, 10, 7, skin)
		m.tube([grip + Vector3(-side * 0.012, 0.015, 0.03), grip + Vector3(-side * 0.028, -0.04, 0.045)], [0.018, 0.013],
			Vector3(0, 0, 1), 6, _flat(skin.darkened(0.08)), true)


# ------------------------------------------------------------------ geometry
## Indexed vertex-coloured triangles. Normals are smooth within one part and hard between parts.
class _Mesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var idx := PackedInt32Array()
	var metal := 0.0
	var leg := 0.0        # -1 / +1 while adding a swinging leg

	func _vert(p: Vector3, c: Color) -> int:
		verts.append(p)
		norms.append(Vector3.ZERO)
		cols.append(c)
		var w := clampf((0.93 - p.y) / 0.85, 0.0, 1.0) if leg != 0.0 else 0.0
		uvs.append(Vector2(0.0, w))
		uv2s.append(Vector2(leg, metal))
		return verts.size() - 1

	## Clockwise as seen from outside (Godot's front face).
	func _tri(a: int, b: int, c: int) -> void:
		var n := (verts[c] - verts[a]).cross(verts[b] - verts[a])
		norms[a] += n
		norms[b] += n
		norms[c] += n
		idx.append(a)
		idx.append(b)
		idx.append(c)

	func _finish(from: int) -> void:
		for i in range(from, norms.size()):
			norms[i] = norms[i].normalized() if norms[i].length_squared() > 1e-20 else Vector3.UP

	## Closed rings stitched in order. Seen looking against the direction the rings advance, the points of a
	## ring must run counter-clockwise for the surface to face outwards.
	func grid(rings: Array, colors: Array) -> void:
		var from := verts.size()
		var n: int = rings[0].size()
		for i in rings.size():
			for j in n:
				_vert(rings[i][j], colors[i][j])
		for i in rings.size() - 1:
			for j in n:
				var a := from + i * n + j
				var b := from + i * n + (j + 1) % n
				_tri(a, a + n, b)
				_tri(b, a + n, b + n)
		_finish(from)

	## rings: [centre, x axis, z axis, rx, rz] with z cross x pointing along the loft. Angle 0 is +z axis.
	func loft(rings: Array, sides: int, color: Callable, radius := Callable(), cap0 := false, cap1 := false, hard := false) -> void:
		var pts := []
		var cs := []
		for i in rings.size():
			var r: Array = rings[i]
			var ring := PackedVector3Array()
			var rc := PackedColorArray()
			for j in sides:
				var a := TAU * j / sides
				var k: float = radius.call(i, a) if radius.is_valid() else 1.0
				var p: Vector3 = r[0] + r[1] * (sin(a) * r[3] * k) + r[2] * (cos(a) * r[4] * k)
				ring.append(p)
				rc.append(color.call(i, a, p))
			pts.append(ring)
			cs.append(rc)
		if hard:
			for j in sides:
				var from := verts.size()
				for i in rings.size():
					_vert(pts[i][j], cs[i][j])
					_vert(pts[i][(j + 1) % sides], cs[i][(j + 1) % sides])
				for i in rings.size() - 1:
					var a := from + i * 2
					_tri(a, a + 2, a + 1)
					_tri(a + 1, a + 2, a + 3)
				_finish(from)
		else:
			grid(pts, cs)
		for cap in [[cap0, 0, false], [cap1, rings.size() - 1, true]]:
			if not cap[0]:
				continue
			var i: int = cap[1]
			var from := verts.size()
			var mean := Color(0, 0, 0, 0)
			for c in cs[i]:
				mean += c / float(sides)
			mean.a = 1.0
			var mid := _vert(rings[i][0], mean)
			for j in sides:
				_vert(pts[i][j], cs[i][j])
			for j in sides:
				var a := from + 1 + j
				var b := from + 1 + (j + 1) % sides
				if cap[2]:
					_tri(mid, b, a)
				else:
					_tri(mid, a, b)
			_finish(from)

	## A tube along a path; `ref` fixes where angle 0 points.
	func tube(path: Array, radii: Array, ref: Vector3, sides: int, color: Callable, caps := false) -> void:
		var rings := []
		var prev := Vector3.ZERO
		for i in path.size():
			var t: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
			var z := ref - t * ref.dot(t) if prev == Vector3.ZERO else prev - t * prev.dot(t)
			if z.length_squared() < 0.0025:
				z = Vector3.UP - t * t.y
				if z.length_squared() < 0.0025:
					z = Vector3.RIGHT - t * t.x
			z = z.normalized()
			prev = z
			rings.append([path[i], t.cross(z), z, radii[i], radii[i]])
		loft(rings, sides, color, Callable(), caps, caps)

	## Ellipsoid; `bumpy` jitters it into a stone.
	func ball(at: Vector3, r: Vector3, basis: Basis, sides: int, rows: int, color: Color, bumpy := 0.0, rng: RandomNumberGenerator = null) -> void:
		var pts := []
		var cs := []
		for i in rows:
			var t := PI * i / (rows - 1)
			var ring := PackedVector3Array()
			var rc := PackedColorArray()
			var k := 1.0
			for j in sides:
				var a := TAU * j / sides
				if bumpy > 0.0:
					k = 1.0 + rng.randf_range(-bumpy, bumpy)
				var s := maxf(sin(t), 0.02)
				ring.append(at + basis * Vector3(sin(a) * s * r.x * k, -cos(t) * r.y * k, cos(a) * s * r.z * k))
				rc.append(color)
			pts.append(ring)
			cs.append(rc)
		grid(pts, cs)

	## A box with rounded edges; half = half extents.
	func rbox(at: Vector3, basis: Basis, half: Vector3, color: Color) -> void:
		var rings := []
		for q in [[-1.0, 0.84], [-0.72, 1.0], [0.72, 1.0], [1.0, 0.84]]:
			rings.append([at + basis.y * (half.y * q[0]), basis.x, basis.z, half.x * q[1], half.z * q[1]])
		var shades := [-0.3, -0.12, 0.08, 0.2]
		var pts := []
		var cs := []
		for i in rings.size():
			var r: Array = rings[i]
			var ring := PackedVector3Array()
			var rc := PackedColorArray()
			for deg in [20.0, 70.0, 110.0, 160.0, 200.0, 250.0, 290.0, 340.0]:
				var a := deg_to_rad(deg)
				var k := pow(pow(absf(sin(a)), 6.0) + pow(absf(cos(a)), 6.0), -1.0 / 6.0)
				ring.append(r[0] + r[1] * (sin(a) * r[3] * k) + r[2] * (cos(a) * r[4] * k))
				rc.append(color.lightened(shades[i]) if shades[i] > 0.0 else color.darkened(-shades[i]))
			pts.append(ring)
			cs.append(rc)
		grid(pts, cs)
		for cap in [[0, false], [rings.size() - 1, true]]:
			var from := verts.size()
			var i: int = cap[0]
			var mid := _vert(rings[i][0], cs[i][0])
			for j in 8:
				_vert(pts[i][j], cs[i][j])
			for j in 8:
				var a := from + 1 + j
				var b := from + 1 + (j + 1) % 8
				if cap[1]:
					_tri(mid, b, a)
				else:
					_tri(mid, a, b)
			_finish(from)

	## A two-sided triangle of grass.
	func blade(a: Vector3, b: Vector3, tip: Vector3, low: Color, high: Color) -> void:
		for flip in [false, true]:
			var from := verts.size()
			var i := _vert(a, low)
			var j := _vert(b, low)
			var k := _vert(tip, high)
			if flip:
				_tri(i, j, k)
			else:
				_tri(i, k, j)
			# light both sides like the ground
			for v in range(from, from + 3):
				norms[v] = Vector3.UP

	## The painter's wash: light from above, grime toward the ground.
	func paint_pass() -> void:
		var noise := FastNoiseLite.new()
		noise.seed = 3
		noise.frequency = 7.0
		for i in verts.size():
			var p := verts[i]
			var c := cols[i]
			var ny := norms[i].y
			var f := 0.18 * maxf(ny, 0.0) - 0.24 * maxf(-ny, 0.0)
			f -= 0.09 * (1.0 - smoothstep(0.2, 1.25, p.y))
			f += 0.04 * noise.get_noise_3dv(p * 2.0)
			c = c.lightened(f) if f > 0.0 else c.darkened(-f)
			var mud := (1.0 - smoothstep(0.02, 0.62, p.y)) * clampf(0.45 + noise.get_noise_3dv(p), 0.0, 1.0)
			if uv2s[i].y < 0.5:
				c = c.lerp(Color("#6a5535"), mud * 0.55)
			c.a = 1.0
			cols[i] = c

	func append(other: _Mesh, xf: Transform3D, phase: float) -> void:
		var from := verts.size()
		var nb := xf.basis.orthonormalized()
		for i in other.verts.size():
			verts.append(xf * other.verts[i])
			norms.append(nb * other.norms[i])
			cols.append(other.cols[i])
			uvs.append(Vector2(phase, other.uvs[i].y))
			uv2s.append(other.uv2s[i])
		for i in other.idx:
			idx.append(from + i)

	func commit() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_TEX_UV2] = uv2s
		arr[Mesh.ARRAY_INDEX] = idx
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return am
