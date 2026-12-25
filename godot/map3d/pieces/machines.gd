## Guns, engines and stranger things for the unit bodies. Load with preload. In metres, facing +Z, standing at y = 0; the caller
## scales them (see unit_bodies.gd).
extends RefCounted

const WW1 := preload("ww1_infantry.gd")
const Parts := preload("body_parts.gd")
const Fig := preload("figures.gd")

const IRON := Color("#7f8486")
const IRON_DK := Color("#686a69")
const TIMBER := Color("#a07a4c")
const BRASS := Color("#b8944d")
const LAMP := Color("#f6e6a4")


static func _paint(color: Color) -> Color:
	return color.lerp(Color("#8a8f86"), 0.25)


static func shell(m: WW1._Mesh, at: Vector3, dir: Vector3, long: float) -> void:
	var r := long * 0.16
	m.metal = 0.7
	Parts.lathe(m, Parts.along(at, dir), [[0.0, r, BRASS], [long * 0.62, r, BRASS], [long * 0.63, r * 0.96, IRON], [long * 0.85, r * 0.7, IRON], [long, r * 0.08, IRON]], 8)
	m.metal = 0.0


## Bolt heads in a row.
static func _rivets(m: WW1._Mesh, a: Vector3, b: Vector3, n: int, out: Vector3, color: Color, r := 0.022) -> void:
	for i in n:
		Parts.block(m, Parts.along(a.lerp(b, (i + 0.5) / n) + out * r * 0.4, out), Vector3(r, r * 0.6, r), color, Vector2(0.6, 0.6))


# ------------------------------------------------------------------ guns
## A field gun; with a shield, or a light one without for the horse artillery.
static func gun(color: Color, shield: bool) -> WW1._Mesh:
	var m := Parts.mesh()
	var r := 0.58
	var paint := _paint(color)
	for sx in [-1.0, 1.0]:
		Parts.wheel(m, Vector3(sx * 0.50, r, 0), r, 0.09, TIMBER, IRON_DK, 10)
	Parts.rod(m, [Vector3(-0.58, r, 0), Vector3(0.58, r, 0)], 0.045, IRON_DK)
	# trail and spade
	var trail := [Vector2(0.18, r + 0.12), Vector2(-0.25, r + 0.12), Vector2(-1.42, 0.17), Vector2(-1.42, 0.02), Vector2(-1.25, 0.02), Vector2(0.05, r - 0.14), Vector2(0.18, r - 0.08)]
	Parts.prism(m, Transform3D(), trail, -0.12, 0.12, paint.lightened(0.08), paint)
	Parts.box(m, Vector3(0, 0.10, -1.44), Vector3(0.20, 0.12, 0.025), IRON_DK, Vector3(-0.3, 0, 0))
	Parts.rod(m, [Vector3(0, 0.24, -1.36), Vector3(0, 0.52, -1.58)], 0.022, TIMBER)
	# cradle and barrel
	var up := deg_to_rad(9.0)
	var d := Vector3(0, sin(up), cos(up))
	var xf := Parts.along(Vector3(0, r + 0.24, 0.0), d)
	Parts.block(m, Parts.along(Vector3(0, r + 0.13, 0.10), d), Vector3(0.085, 0.50, 0.055), IRON_DK)
	m.metal = 0.7
	Parts.lathe(m, xf, [[-0.52, 0.06, IRON], [-0.51, 0.115, IRON], [-0.22, 0.120, IRON], [-0.20, 0.098, IRON], [0.45, 0.082, IRON], [0.98, 0.066, IRON], [1.00, 0.085, IRON.lightened(0.1)], [1.09, 0.085, IRON.lightened(0.1)], [1.095, 0.045, IRON_DK], [1.02, 0.04, IRON_DK.darkened(0.3)]], 12)
	m.metal = 0.0
	Parts.block(m, Parts.along(xf * Vector3(0, -0.46, 0), d), Vector3(0.13, 0.07, 0.13), IRON_DK)
	if shield:
		for sx in [-1.0, 1.0]:
			Parts.box(m, Vector3(sx * 0.255, r + 0.20, 0.19), Vector3(0.150, 0.40, 0.016), paint, Vector3(-0.10, 0, 0))
			_rivets(m, Vector3(sx * 0.36, r - 0.12, 0.245), Vector3(sx * 0.36, r + 0.52, 0.18), 5, Vector3(0, 0.1, 1).normalized(), paint.darkened(0.2), 0.018)
		Parts.box(m, Vector3(0, r + 0.50, 0.162), Vector3(0.11, 0.10, 0.016), paint, Vector3(-0.10, 0, 0))
	else:
		Parts.box(m, Vector3(0, r + 0.10, -0.62), Vector3(0.16, 0.10, 0.14), TIMBER)
	return m


static func mortar(color: Color) -> WW1._Mesh:
	var m := Parts.mesh()
	var paint := _paint(color)
	# plank platform
	for i in 5:
		Parts.box(m, Vector3(-0.46 + i * 0.23, 0.05, -0.02), Vector3(0.108, 0.05, 0.74), WW1._shade(TIMBER, [0.12, -0.02, 0.18, 0.04, 0.10][i]))
	var cheek := [Vector2(-0.60, 0.10), Vector2(0.50, 0.10), Vector2(0.44, 0.42), Vector2(0.16, 0.82), Vector2(-0.10, 0.82), Vector2(-0.55, 0.36)]
	for sx in [-1.0, 1.0]:
		var a: float = sx * 0.30
		Parts.prism(m, Transform3D(), cheek, a, a + sx * 0.12, paint.lightened(0.08), paint)
		Parts.rod(m, [Vector3(sx * 0.40, 0.68, 0.03), Vector3(sx * 0.50, 0.68, 0.03)], 0.10, IRON_DK, 10)
	Parts.wheel(m, Vector3(0.53, 0.40, -0.28), 0.17, 0.03, BRASS, BRASS, 5)
	var up := deg_to_rad(58.0)
	var d := Vector3(0, sin(up), cos(up))
	m.metal = 0.6
	Parts.lathe(m, Parts.along(Vector3(0, 0.68, 0.03), d), [[-0.42, 0.08, IRON], [-0.38, 0.19, IRON], [-0.24, 0.26, IRON], [0.10, 0.27, IRON], [0.12, 0.235, IRON], [0.62, 0.235, IRON], [0.64, 0.275, IRON.lightened(0.1)], [0.80, 0.275, IRON.lightened(0.1)], [0.81, 0.17, IRON_DK], [0.66, 0.16, IRON_DK.darkened(0.35)]], 16)
	m.metal = 0.0
	for i in 3:
		shell(m, Vector3(-0.60 + (i % 2) * 0.03, 0.0, 0.40 - i * 0.24), Vector3.UP, 0.62)
	return m


## A water-cooled machine gun on its tripod; the grips are at (0, 0.80, 0).
static func maxim(color: Color) -> WW1._Mesh:
	var m := Parts.mesh()
	var hub := Vector3(0, 0.60, 0.16)
	for q in [Vector3(-0.38, 0.02, 0.52), Vector3(0.38, 0.02, 0.52), Vector3(0.0, 0.02, -0.42)]:
		Parts.rod(m, [hub, q], [0.040, 0.028], IRON_DK)
		Parts.box(m, q, Vector3(0.05, 0.02, 0.05), IRON_DK)
	Parts.rod(m, [hub, hub + Vector3(0, 0.13, 0)], 0.05, BRASS, 8)
	m.metal = 0.6
	Parts.box(m, Vector3(0, 0.80, 0.16), Vector3(0.060, 0.095, 0.17), IRON)
	Parts.lathe(m, Parts.along(Vector3(0, 0.82, 0.32), Vector3(0, 0, 1)), [[0.0, 0.03, BRASS], [0.0, 0.088, BRASS], [0.04, 0.088, BRASS], [0.05, 0.076, IRON], [0.50, 0.076, IRON], [0.51, 0.088, BRASS], [0.55, 0.086, BRASS], [0.57, 0.03, IRON_DK], [0.66, 0.03, IRON_DK]], 10)
	m.metal = 0.0
	for sx in [-0.065, 0.065]:
		Parts.rod(m, [Vector3(sx, 0.74, -0.03), Vector3(sx, 0.87, -0.03)], 0.022, WW1.WOOD)
	for sx in [-1.0, 1.0]:
		Parts.box(m, Vector3(sx * 0.195, 0.86, 0.38), Vector3(0.105, 0.23, 0.012), _paint(color), Vector3(-0.08, sx * 0.12, 0))
	# belt down to its box
	var rows := [[], []]
	for i in 6:
		var t := i / 5.0
		var p := Vector3(0.06 + 0.36 * t, 0.80 - 0.50 * t * t, 0.17)
		rows[0].append(p + Vector3(0, 0, -0.05))
		rows[1].append(p + Vector3(0, 0, 0.05))
	Parts.sheet(m, rows, func(_i: int, j: int) -> Color: return BRASS if j % 2 == 0 else WW1.CANVAS, Vector3.UP, true)
	Parts.box(m, Vector3(0.44, 0.15, 0.17), Vector3(0.10, 0.15, 0.16), Color("#8a8a62"))
	return m


## An observation balloon on its cable, with the winch wagon under it.
static func balloon(color: Color) -> WW1._Mesh:
	var m := Parts.mesh()
	var canvas := Color("#dccfab")
	var at := Vector3(0, 2.42, 0.02)
	var axis := Vector3(0, 0.10, 1).normalized()
	var xf := Parts.along(at, axis)
	var prof := []
	for i in 11:
		var t := -1.0 + i * 0.2
		var r := 0.43 * pow(maxf(0.0, 1.0 - t * t), 0.55) * (1.0 + 0.10 * t)
		prof.append([t * 0.98, maxf(r, 0.02), color if i == 5 or i == 6 else WW1._shade(canvas, 0.06 if i % 2 == 0 else -0.05)])
	Parts.lathe(m, xf, prof, 16)
	# tail bags
	for a in [0.0, 2.2, -2.2]:
		var out := (Basis(axis, a) * Vector3(0, 1, 0))
		m.ball(at - axis * 0.80 + out * 0.27, Vector3(0.09, 0.17, 0.26), Basis(out.cross(axis).normalized(), out, axis), 8, 5, canvas.darkened(0.12))
	# basket and observer
	var b := Vector3(0, 1.38, 0.05)
	Parts.box(m, b, Vector3(0.17, 0.13, 0.17), Color("#b08a52"), Vector3.ZERO, Vector2(1.12, 1.12))
	Parts.box(m, b + Vector3(0, 0.13, 0), Vector3(0.20, 0.025, 0.20), Color("#8a6a3e"))
	Parts.rod(m, [b + Vector3(0, 0.10, 0), b + Vector3(0, 0.30, 0)], [0.10, 0.075], color.lerp(Color("#8a8f86"), 0.4), 7)
	m.ball(b + Vector3(0, 0.37, 0.01), Vector3(0.062, 0.075, 0.065), Basis(), 7, 5, WW1.SKIN)
	m.ball(b + Vector3(0, 0.42, 0.0), Vector3(0.080, 0.045, 0.085), Basis(), 7, 4, WW1.LEATHER)
	for q in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
		Parts.rod(m, [b + q * 0.18 + Vector3(0, 0.13, 0), at + Vector3(q.x * 0.20, -0.36, q.z * 0.42)], 0.012, WW1.LEATHER_DK, 4)
	Parts.rod(m, [b + Vector3(0, -0.12, 0), Vector3(0, 0.80, -0.05)], 0.013, IRON_DK, 4)
	# wagon with its drum
	for q in [[-0.36, 0.52], [0.36, 0.52], [-0.36, -0.52], [0.36, -0.52]]:
		Parts.wheel(m, Vector3(q[0], 0.27, q[1]), 0.27, 0.07, TIMBER, IRON_DK, 8)
	Parts.box(m, Vector3(0, 0.42, 0), Vector3(0.29, 0.06, 0.82), _paint(color))
	Parts.rod(m, [Vector3(-0.22, 0.66, -0.05), Vector3(0.22, 0.66, -0.05)], 0.15, TIMBER, 12)
	for sx in [-0.24, 0.24]:
		Parts.rod(m, [Vector3(sx - 0.02, 0.66, -0.05), Vector3(sx + 0.02, 0.66, -0.05)], 0.20, IRON, 12)
	Parts.box(m, Vector3(0, 0.66, -0.55), Vector3(0.20, 0.18, 0.18), IRON)
	Parts.rod(m, [Vector3(0.08, 0.80, -0.58), Vector3(0.08, 1.05, -0.58)], [0.045, 0.055], IRON_DK, 8)
	return m


# ------------------------------------------------------------------ engines
## An armoured railway car on a length of track. The roof between the turrets carries the banner pole.
static func train(color: Color) -> WW1._Mesh:
	var m := Parts.mesh()
	var paint := _paint(color)
	var plate := Color("#8f938c")
	for i in 9:
		Parts.box(m, Vector3(0, 0.03, -1.80 + i * 0.45), Vector3(0.62, 0.03, 0.10), TIMBER)
	for sx in [-0.38, 0.38]:
		Parts.box(m, Vector3(sx, 0.10, 0), Vector3(0.030, 0.045, 1.98), IRON)
	for z in [-1.25, -0.75, 0.75, 1.25]:
		for sx in [-1.0, 1.0]:
			Parts.rod(m, [Vector3(sx * 0.34, 0.35, z), Vector3(sx * 0.44, 0.35, z)], 0.21, IRON_DK, 12)
	# hull: armour skirts, a band in the nation's colour, sloped upper plates
	var turn := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	Parts.prism(m, turn, [Vector2(-0.52, 0.34), Vector2(0.52, 0.34), Vector2(0.56, 0.78), Vector2(-0.56, 0.78)], -1.80, 1.80, plate, plate)
	Parts.prism(m, turn, [Vector2(-0.575, 0.78), Vector2(0.575, 0.78), Vector2(0.575, 0.98), Vector2(-0.575, 0.98)], -1.82, 1.82, paint, paint)
	Parts.prism(m, turn, [Vector2(-0.56, 0.98), Vector2(0.56, 0.98), Vector2(0.38, 1.46), Vector2(-0.38, 1.46)], -1.78, 1.78, plate.lightened(0.05), plate)
	for sx in [-1.0, 1.0]:
		for z in [-1.0, -0.35, 0.35, 1.0]:
			Parts.box(m, Vector3(sx * 0.485, 1.20, z), Vector3(0.02, 0.055, 0.13), IRON_DK.darkened(0.25), Vector3(0, 0, sx * 0.36))
		_rivets(m, Vector3(sx * 0.56, 0.68, -1.7), Vector3(sx * 0.56, 0.68, 1.7), 12, Vector3(sx, 0, 0), plate.darkened(0.2), 0.02)
	for q in [[1.02, 1.0], [-1.02, -1.0]]:
		var at := Vector3(0, 1.46, q[0])
		Parts.lathe(m, Transform3D(Basis(), at), [[0.0, 0.36, IRON_DK], [0.04, 0.42, paint], [0.12, 0.42, paint], [0.125, 0.40, plate], [0.36, 0.37, plate], [0.42, 0.32, plate.lightened(0.08)], [0.43, 0.02, plate.lightened(0.08)]], 14)
		Parts.box(m, at + Vector3(0.12, 0.45, -0.10 * q[1]), Vector3(0.09, 0.04, 0.09), IRON_DK)
		m.metal = 0.6
		var d := Vector3(0, 0.10, q[1]).normalized()
		Parts.lathe(m, Parts.along(at + Vector3(0, 0.22, q[1] * 0.32), d), [[0.0, 0.085, IRON], [0.18, 0.085, IRON], [0.19, 0.055, IRON], [0.50, 0.050, IRON], [0.51, 0.066, IRON], [0.58, 0.066, IRON], [0.585, 0.02, IRON_DK]], 10)
		m.metal = 0.0
	for sx in [-1.0, 1.0]:      # doors amidships
		Parts.box(m, Vector3(sx * 0.565, 0.60, 0.0), Vector3(0.012, 0.17, 0.16), plate.darkened(0.14))
	Parts.box(m, Vector3(0, 0.45, 1.88), Vector3(0.10, 0.06, 0.09), IRON_DK)
	Parts.box(m, Vector3(0, 0.45, -1.88), Vector3(0.10, 0.06, 0.09), IRON_DK)
	return m


## A tracked landship: rhomboid tracks, side guns, the pole on its roof.
static func landship(color: Color) -> WW1._Mesh:
	var m := Parts.mesh()
	var paint := _paint(color)
	var steel := Color("#8b8f86")
	var side := [Vector2(-1.75, 0.42), Vector2(-1.45, 0.08), Vector2(0.85, 0.08), Vector2(1.60, 0.72), Vector2(1.62, 1.02), Vector2(1.25, 1.28), Vector2(-1.15, 1.10), Vector2(-1.72, 0.78)]
	for sx in [-1.0, 1.0]:
		var a: float = sx * 0.50
		Parts.prism(m, Transform3D(), side, a, a + sx * 0.32, IRON_DK, steel)
		# track plates
		for i in side.size():
			var p: Vector2 = side[i]
			var q: Vector2 = side[(i + 1) % side.size()]
			var n := maxi(1, roundi(p.distance_to(q) / 0.27))
			for k in n:
				var c := p.lerp(q, (k + 0.5) / n)
				var out := Vector2((q - p).y, -(q - p).x).normalized()
				Parts.block(m, Parts.along(Vector3(a + sx * 0.16, c.y + out.y * 0.012, c.x + out.x * 0.012), Vector3(0, out.y, out.x)), Vector3(0.175, 0.035, 0.092) if absf(out.x) < 0.9 else Vector3(0.175, 0.035, 0.092), IRON)
		_rivets(m, Vector3(a + sx * 0.32, 0.92, -1.35), Vector3(a + sx * 0.32, 1.06, 1.2), 9, Vector3(sx, 0, 0), steel.darkened(0.2), 0.024)
		# sponson and gun
		Parts.box(m, Vector3(sx * 0.90, 0.68, 0.22), Vector3(0.15, 0.24, 0.42), paint, Vector3.ZERO, Vector2(0.75, 0.9))
		m.metal = 0.6
		Parts.lathe(m, Parts.along(Vector3(sx * 0.92, 0.70, 0.58), Vector3(sx * 0.05, 0.02, 1)), [[0.0, 0.10, IRON], [0.14, 0.10, IRON], [0.15, 0.058, IRON], [0.50, 0.052, IRON], [0.51, 0.068, IRON], [0.58, 0.068, IRON], [0.585, 0.02, IRON_DK]], 10)
		m.metal = 0.0
	var hull := [Vector2(-1.40, 0.35), Vector2(1.15, 0.35), Vector2(1.38, 0.85), Vector2(1.10, 1.20), Vector2(-1.05, 1.20), Vector2(-1.45, 0.80)]
	Parts.prism(m, Transform3D(), hull, -0.50, 0.50, steel.lightened(0.06), steel)
	# driver's cab with its slits, and a band of colour across the roof
	Parts.box(m, Vector3(0, 1.36, 0.80), Vector3(0.40, 0.18, 0.30), paint, Vector3.ZERO, Vector2(0.88, 0.80))
	for sx in [-0.17, 0.17]:
		Parts.box(m, Vector3(sx, 1.38, 1.078), Vector3(0.10, 0.026, 0.012), IRON_DK.darkened(0.35))
	Parts.box(m, Vector3(0, 1.225, 0.0), Vector3(0.46, 0.03, 0.24), paint)
	# engine deck and funnel
	Parts.box(m, Vector3(0, 1.27, -0.68), Vector3(0.34, 0.09, 0.34), IRON)
	Parts.lathe(m, Transform3D(Basis(), Vector3(0.0, 1.30, -0.78)), [[0.0, 0.11, IRON_DK], [0.42, 0.10, IRON_DK], [0.43, 0.13, BRASS], [0.52, 0.13, BRASS], [0.53, 0.07, IRON_DK]], 10)
	return m


## A steam walker: a boiler on four jointed legs with a gun in its nose.
static func walker(color: Color) -> WW1._Mesh:
	var m := Parts.mesh()
	var paint := _paint(color)
	var plate := Color("#8f938c")
	var n := 0
	for q in [[-1, 1], [1, 1], [-1, -1], [1, -1]]:
		var step: float = 0.16 if n == 0 or n == 3 else -0.12      # opposite legs step together
		var hip := Vector3(q[0] * 0.44, 1.42, q[1] * 0.46)
		var knee := Vector3(q[0] * 0.92, 1.60, q[1] * 0.80 + step * 0.6)
		var foot := Vector3(q[0] * 1.00, 0.10, q[1] * 0.92 + step)
		m.leg = 1.0 if n == 0 or n == 3 else -1.0
		m.metal = 0.4
		Parts.rod(m, [hip, knee], [0.13, 0.10], IRON, 8)
		m.ball(knee, Vector3.ONE * 0.145, Basis(), 9, 6, BRASS)
		Parts.rod(m, [knee, knee.lerp(foot, 0.55), foot], [0.115, 0.095, 0.060], paint, 8)
		Parts.rod(m, [knee.lerp(foot, 0.10) + Vector3(-q[0] * 0.14, 0, 0), knee.lerp(foot, 0.72) + Vector3(-q[0] * 0.05, 0, 0)], 0.032, BRASS, 6)
		Parts.lathe(m, Transform3D(Basis(), Vector3(foot.x, 0.0, foot.z)), [[0.0, 0.17, IRON_DK], [0.05, 0.18, IRON_DK], [0.14, 0.09, IRON], [0.20, 0.07, IRON]], 9)
		m.metal = 0.0
		m.leg = 0.0
		n += 1
	# the body: a boiler lying fore and aft in an armoured saddle
	Parts.box(m, Vector3(0, 1.34, 0), Vector3(0.44, 0.13, 0.62), IRON_DK)
	m.metal = 0.35
	Parts.lathe(m, Parts.along(Vector3(0, 1.70, 0), Vector3(0, 0, 1)), [[-0.88, 0.10, BRASS], [-0.82, 0.33, plate], [-0.72, 0.42, plate], [-0.48, 0.43, plate], [-0.47, 0.455, BRASS], [-0.40, 0.455, BRASS], [-0.39, 0.43, plate], [0.10, 0.43, plate], [0.11, 0.455, BRASS], [0.18, 0.455, BRASS], [0.19, 0.42, plate], [0.40, 0.38, plate]], 16)
	m.metal = 0.0
	# the armoured head, with two lamps and the gun
	Parts.box(m, Vector3(0, 1.74, 0.62), Vector3(0.40, 0.34, 0.28), paint, Vector3.ZERO, Vector2(0.80, 0.75))
	Parts.box(m, Vector3(0, 1.90, 0.865), Vector3(0.20, 0.030, 0.02), IRON_DK.darkened(0.3))
	for sx in [-1.0, 1.0]:
		m.ball(Vector3(sx * 0.27, 1.66, 0.90), Vector3(0.065, 0.065, 0.05), Basis(), 8, 5, LAMP)
	m.metal = 0.6
	Parts.lathe(m, Parts.along(Vector3(0, 1.62, 0.86), Vector3(0, 0.02, 1)), [[0.0, 0.11, IRON], [0.12, 0.11, IRON], [0.13, 0.065, IRON], [0.44, 0.058, IRON], [0.45, 0.078, IRON], [0.53, 0.078, IRON], [0.535, 0.02, IRON_DK]], 10)
	m.metal = 0.0
	Parts.lathe(m, Transform3D(Basis(), Vector3(0, 2.02, -0.55)), [[0.0, 0.13, IRON_DK], [0.46, 0.11, IRON_DK], [0.47, 0.15, BRASS], [0.58, 0.16, BRASS], [0.59, 0.08, IRON_DK]], 10)
	return m


## A tunnelling engine: a great screw before a boiler on tracks.
static func burrower(color: Color) -> WW1._Mesh:
	var m := Parts.mesh()
	var paint := _paint(color)
	var plate := Color("#8f938c")
	var side := [Vector2(-1.35, 0.30), Vector2(-1.15, 0.06), Vector2(0.45, 0.06), Vector2(0.70, 0.32), Vector2(0.45, 0.58), Vector2(-1.15, 0.58)]
	for sx in [-1.0, 1.0]:
		var a: float = sx * 0.40
		Parts.prism(m, Transform3D(), side, a, a + sx * 0.28, IRON_DK, IRON)
		for z in [-1.05, -0.65, -0.25, 0.15, 0.42]:
			Parts.rod(m, [Vector3(a + sx * 0.26, 0.32, z), Vector3(a + sx * 0.32, 0.32, z)], 0.15, plate, 10)
	m.metal = 0.3
	Parts.lathe(m, Parts.along(Vector3(0, 0.92, 0), Vector3(0, 0, 1)), [[-1.32, 0.12, BRASS], [-1.26, 0.40, plate], [-1.10, 0.48, plate], [-0.30, 0.48, plate], [-0.29, 0.52, paint], [0.30, 0.52, paint], [0.31, 0.60, BRASS], [0.44, 0.60, BRASS], [0.45, 0.40, IRON_DK]], 16)
	# the screw: a cone with a winding step
	var axis := Parts.along(Vector3(0, 0.92, 0.44), Vector3(0, 0, 1))
	var rings := []
	var steps := 14
	for i in steps:
		rings.append([axis * Vector3(0, i * 0.076, 0), axis.basis.x, axis.basis.z, 1.0, 1.0])
	m.loft(rings, 14, func(i: int, a: float, _p: Vector3) -> Color:
		return WW1._shade(Color("#a9adab"), 0.16 if fposmod(a / TAU - i / 3.5, 1.0) < 0.4 else -0.14),
		func(i: int, a: float) -> float: return (0.55 * (1.0 - i / float(steps)) + 0.03) * (1.0 + (0.16 if fposmod(a / TAU - i / 3.5, 1.0) < 0.4 else -0.04)), true, true)
	m.metal = 0.0
	Parts.box(m, Vector3(0, 1.50, -0.90), Vector3(0.28, 0.26, 0.26), paint, Vector3.ZERO, Vector2(0.9, 0.9))
	Parts.box(m, Vector3(0, 1.78, -0.90), Vector3(0.33, 0.03, 0.31), IRON_DK)
	Parts.box(m, Vector3(0, 1.58, -0.635), Vector3(0.17, 0.08, 0.012), LAMP)
	Parts.lathe(m, Transform3D(Basis(), Vector3(0.0, 1.38, -0.42)), [[0.0, 0.12, IRON_DK], [0.55, 0.10, IRON_DK], [0.56, 0.14, BRASS], [0.66, 0.15, BRASS], [0.67, 0.07, IRON_DK]], 10)
	return m


## An early biplane on a wire stand. It hangs to the right of the pole, which passes behind its wings.
static func flyer(color: Color) -> WW1._Mesh:
	var m := Parts.mesh()
	var linen := Color("#e2d6b4")
	var paint := _paint(color)
	var T := Transform3D(Basis.from_euler(Vector3(-0.09, 0, -0.16)), Vector3(0, 2.55, 0.30))
	var rings := []
	for q in [[-1.75, 0.05, 0.05, 0.05], [-1.60, 0.07, 0.10, 0.05], [-0.60, 0.17, 0.19, 0.0], [0.10, 0.21, 0.23, 0.0], [0.60, 0.21, 0.21, 0.0], [0.78, 0.17, 0.17, 0.0]]:
		rings.append([T * Vector3(0, q[3], q[0]), -T.basis.x, T.basis.y, q[1], q[2]])
	m.loft(rings, 10, func(i: int, _a: float, _p: Vector3) -> Color: return linen if i < 3 else paint, Callable(), true, true)
	for w in [[-0.20, 0.30], [0.55, 0.42]]:      # lower and upper wing: height, middle
		var y: float = w[0]
		var z: float = w[1]
		Parts.block(m, T * Transform3D(Basis(), Vector3(0, y, z)), Vector3(1.02, 0.025, 0.27), linen, Vector2(1.0, 0.9))
		for sx in [-1.0, 1.0]:
			Parts.block(m, T * Transform3D(Basis(), Vector3(sx * 1.24, y, z)), Vector3(0.24, 0.028, 0.27), paint, Vector2(1.0, 0.9))
	for sx in [-1.0, 1.0]:
		for x in [0.30, 1.15]:
			for dz in [-0.17, 0.17]:
				Parts.rod(m, [T * Vector3(sx * x, -0.18, 0.30 + dz), T * Vector3(sx * x, 0.54, 0.42 + dz)], 0.022, TIMBER, 4)
		Parts.rod(m, [T * Vector3(sx * 0.10, -0.16, 0.45), T * Vector3(sx * 0.30, -0.52, 0.45)], 0.025, TIMBER, 4)
		var hub := T * Vector3(sx * 0.32, -0.54, 0.45)
		Parts.rod(m, [hub - T.basis.x * 0.03, hub + T.basis.x * 0.03], 0.15, IRON_DK, 12)
	Parts.rod(m, [T * Vector3(-0.32, -0.54, 0.45), T * Vector3(0.32, -0.54, 0.45)], 0.02, IRON_DK, 4)
	# tail
	Parts.block(m, T * Transform3D(Basis(), Vector3(0, 0.08, -1.62)), Vector3(0.50, 0.02, 0.17), linen, Vector2(0.85, 0.9))
	Parts.prism(m, T, [Vector2(-1.85, 0.08), Vector2(-1.45, 0.08), Vector2(-1.55, 0.44), Vector2(-1.82, 0.46)], -0.02, 0.02, paint, paint)
	# airscrew and engine
	m.metal = 0.6
	Parts.lathe(m, T * Parts.along(Vector3(0, 0, 0.76), Vector3(0, 0, 1)), [[0.0, 0.20, IRON], [0.10, 0.19, IRON], [0.11, 0.07, BRASS], [0.20, 0.03, BRASS]], 12)
	m.metal = 0.0
	Parts.block(m, T * Transform3D(Basis(Vector3(0, 0, 1), 0.5), Vector3(0, 0, 0.91)), Vector3(0.045, 0.50, 0.018), WW1.WOOD, Vector2(1.3, 1.0))
	# pilot
	m.ball(T * Vector3(0, 0.31, -0.12), Vector3(0.10, 0.12, 0.10), T.basis, 8, 5, WW1.LEATHER)
	m.ball(T * Vector3(0, 0.30, -0.06), Vector3(0.075, 0.07, 0.07), T.basis, 7, 4, WW1.SKIN)
	Parts.rod(m, [T * Vector3(0, 0.19, -0.18), T * Vector3(0.03, 0.22, -0.42), T * Vector3(0.0, 0.26, -0.66)], [0.05, 0.05, 0.02], color, 5)
	# the wire it stands on
	Parts.rod(m, [Vector3(0.1, 0.02, 0.0), Vector3(0.07, 1.2, 0.10), T * Vector3(0, -0.15, 0.0)], 0.026, IRON_DK, 5)
	Parts.lathe(m, Transform3D(Basis(), Vector3(0.1, 0.0, 0.0)), [[0.0, 0.34, BRASS], [0.05, 0.33, BRASS], [0.09, 0.10, BRASS.darkened(0.15)]], 14)
	return m


# ------------------------------------------------------------------ clockwork, lamps and horrors
## A clockwork legionary in one of the infantry's poses.
static func automaton(color: Color, pose: String) -> WW1._Mesh:
	var m := Parts.mesh()
	var P: Dictionary = Fig.pose(pose)
	var brass := BRASS.lerp(Color("#a8935f"), 0.4)
	var paint := _paint(color)
	var b := Basis(Vector3.UP, deg_to_rad(P["yaw"])) * Basis(Vector3.RIGHT, deg_to_rad(P["lean"]))
	var pivot := Vector3(0, 1.0, 0)
	var U := Transform3D(b, pivot - b * pivot + P["drop"])
	m.metal = 0.4
	for li in 2:
		var L: Array = P["legs"][li]
		m.leg = -1.0 if li == 0 else 1.0
		Parts.rod(m, [L[0], L[1]], [0.075, 0.060], brass, 8)
		m.ball(L[1], Vector3.ONE * 0.080, Basis(), 8, 5, IRON)
		Parts.rod(m, [L[1], L[1].lerp(L[2], 0.35), L[2]], [0.055, 0.082, 0.058], paint, 8)
		var yaw := Basis(Vector3.UP, deg_to_rad(L[3])) * Basis(Vector3.RIGHT, deg_to_rad(L[4]))
		var foot := Vector3(L[2].x, 0.055 if L[4] < 10.0 else 0.10, L[2].z) + yaw * Vector3(0, 0, 0.05)
		Parts.block(m, Transform3D(yaw, foot), Vector3(0.075, 0.052, 0.150), IRON, Vector2(0.8, 0.75))
	m.leg = 0.0
	# trunk: a keg-shaped case on a narrow waist
	Parts.lathe(m, U * Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.80)), Vector3.ZERO), [[0.88, 0.10, IRON], [0.90, 0.175, paint], [1.00, 0.165, paint], [1.02, 0.11, IRON], [1.08, 0.11, IRON], [1.10, 0.190, brass], [1.25, 0.232, brass],
		[1.36, 0.236, brass], [1.45, 0.180, brass], [1.49, 0.07, IRON]], 14)
	# a dial on the chest, a key in the back
	Parts.lathe(m, U * Parts.along(Vector3(0, 1.28, 0.175), Vector3(0, 0, 1)), [[0.0, 0.105, IRON], [0.025, 0.105, IRON], [0.026, 0.085, Color("#efe6cc")], [0.030, 0.01, Color("#efe6cc")]], 12)
	Parts.rod(m, [U * Vector3(0, 1.28, 0.21), U * Vector3(0.045, 1.33, 0.21)], 0.010, IRON_DK, 4)
	Parts.rod(m, [U * Vector3(0, 1.26, -0.16), U * Vector3(0, 1.26, -0.32)], 0.025, IRON_DK)
	for sx in [-1.0, 1.0]:
		Parts.lathe(m, U * Parts.along(Vector3(sx * 0.075, 1.26, -0.34), Vector3(0, 0, 1)), [[-0.015, 0.045, BRASS], [-0.015, 0.078, BRASS], [0.015, 0.078, BRASS], [0.015, 0.045, BRASS]], 10)
	# head: a helmet with a slit
	var X := U * Vector3(0, 1.47, 0.0)
	Parts.lathe(m, Transform3D(U.basis, X), [[0.0, 0.06, IRON], [0.05, 0.065, IRON], [0.06, 0.112, brass], [0.17, 0.118, brass], [0.175, 0.135, paint], [0.215, 0.138, paint], [0.30, 0.105, paint.lightened(0.08)], [0.35, 0.02, paint.lightened(0.08)]], 12)
	m.metal = 0.0
	Parts.block(m, Transform3D(U.basis, X + U.basis * Vector3(0, 0.125, 0.108)), Vector3(0.070, 0.016, 0.016), LAMP)
	m.metal = 0.4
	Parts.rod(m, [X + U.basis * Vector3(0, 0.33, 0), X + U.basis * Vector3(0, 0.44, 0)], [0.022, 0.010], BRASS)
	for side in [-1.0, 1.0]:
		var hand: Vector3 = P["right" if side < 0.0 else "left"]
		var sh := U * Vector3(side * 0.262, 1.375, 0)
		var pole: Vector3 = P["elbow_r" if side < 0.0 else "elbow_l"]
		var away := hand - sh
		hand = sh + away.normalized() * clampf(away.length(), 0.1, 0.63)
		var el: Vector3 = Fig.elbow(sh, hand, pole, 0.33, 0.31)
		m.ball(sh, Vector3.ONE * 0.098, U.basis, 9, 6, paint)
		Parts.rod(m, [sh, el], 0.048, IRON, 7)
		m.ball(el, Vector3.ONE * 0.062, Basis(), 7, 5, brass)
		Parts.rod(m, [el, el.lerp(hand, 0.25), hand], [0.045, 0.062, 0.044], brass, 7)
		m.ball(hand, Vector3.ONE * 0.058, Basis(), 7, 5, IRON)
	m.metal = 0.0
	var u: Vector3 = P["rifle"][1].normalized()
	var v: Vector3 = P["rifle"][2]
	Fig.rifle(m, P["rifle"][0], u, (v - u * v.dot(u)).normalized(), pose != "slope")
	return m


## A staff with a caged lamp, standing at `foot`.
static func lamp_staff(m: WW1._Mesh, foot: Vector3, tall: float) -> void:
	var top := foot + Vector3(0, tall, 0)
	Parts.rod(m, [foot, top], [0.022, 0.020], WW1.WOOD, 6)
	m.metal = 0.6
	Parts.lathe(m, Transform3D(Basis(), top), [[-0.02, 0.03, BRASS], [0.02, 0.085, BRASS], [0.045, 0.085, BRASS], [0.05, 0.055, BRASS]], 8)
	Parts.lathe(m, Transform3D(Basis(), top + Vector3(0, 0.23, 0)), [[-0.01, 0.055, BRASS], [0.0, 0.092, BRASS], [0.03, 0.088, BRASS], [0.10, 0.02, BRASS]], 8)
	for i in 4:
		var o := Vector3(sin(i * TAU / 4.0 + 0.78), 0, cos(i * TAU / 4.0 + 0.78)) * 0.076
		Parts.rod(m, [top + o + Vector3(0, 0.03, 0), top + o + Vector3(0, 0.24, 0)], 0.009, BRASS, 4)
	m.metal = 0.0
	m.ball(top + Vector3(0, 0.135, 0), Vector3(0.056, 0.082, 0.056), Basis(), 8, 6, LAMP)


## Goods on a pack camel's sides.
static func bales(m: WW1._Mesh, color: Color, n: int) -> void:
	var cloth := [WW1.CANVAS.lightened(0.15), Color("#b98d5e")]
	for sx in [-1.0, 1.0]:
		m.rbox(Vector3(sx * 0.42, 1.52, 0.02), Basis(Vector3(0, 0, 1), sx * 0.12), Vector3(0.16, 0.25, 0.34), cloth[n % 2])
		for z in [-0.14, 0.18]:
			m.rbox(Vector3(sx * 0.42, 1.52, z), Basis(Vector3(0, 0, 1), sx * 0.12), Vector3(0.172, 0.262, 0.022), WW1.LEATHER)
	if n == 0:
		m.rbox(Vector3(0, 2.00, -0.02), Basis(), Vector3(0.30, 0.14, 0.30), color.lerp(Color("#b8a583"), 0.35))
		m.tube([Vector3(-0.36, 2.20, -0.04), Vector3(0.36, 2.20, -0.04)], [0.10, 0.10], Vector3(0, 0, 1), 8, WW1._flat(Color("#c9b07c")), true)


## The bound horror: a tall pale thing on too many limbs, its face a blank mask, held by a chain.
static func horror(color: Color) -> WW1._Mesh:
	var m := Parts.mesh()
	var pale := Color("#a9a3a8")
	var dim := Color("#85808b")
	# the trunk rises from the ground haze and stoops forward
	var spine := [Vector3(0, 0.62, -0.18), Vector3(0, 0.95, -0.22), Vector3(0, 1.32, -0.16), Vector3(0, 1.68, -0.02), Vector3(0, 1.96, 0.16), Vector3(0, 2.08, 0.36)]
	m.tube(spine, [0.05, 0.13, 0.20, 0.27, 0.17, 0.085], Vector3(0, 0, 1), 12, func(i: int, a: float, _p: Vector3) -> Color: return WW1._shade(pale, 0.10 * cos(a * 4.0) - 0.03 * (5 - i)), true)
	for i in 6:      # ribs standing out under the skin
		var y := 1.18 + i * 0.10
		var r := 0.17 + 0.022 * i
		var z := -0.19 + 0.035 * i
		var arc := []
		for k in 7:
			var a := -1.5 + k * 0.5
			arc.append(Vector3(sin(a) * r * 1.08, y - 0.05 * cos(a), z + cos(a) * r * 1.05))
		m.tube(arc, [0.012, 0.022, 0.025, 0.012, 0.025, 0.022, 0.012], Vector3.UP, 5, WW1._flat(pale.lightened(0.18)), true)
	# limbs: [shoulder, elbow, wrist-ground]
	var limbs := [
		[Vector3(0.22, 1.72, 0.0), Vector3(0.78, 2.02, 0.30), Vector3(0.80, 0.98, 0.66), Vector3(0.70, 0.03, 0.62)],
		[Vector3(-0.22, 1.72, 0.0), Vector3(-0.86, 1.88, 0.10), Vector3(-0.92, 0.92, 0.42), Vector3(-0.86, 0.03, 0.30)],
		[Vector3(0.18, 1.45, -0.10), Vector3(0.80, 1.62, -0.42), Vector3(0.96, 0.80, -0.62), Vector3(0.88, 0.03, -0.70)],
		[Vector3(-0.18, 1.45, -0.10), Vector3(-0.66, 1.56, -0.60), Vector3(-0.74, 0.78, -0.92), Vector3(-0.62, 0.03, -0.98)],
		[Vector3(0.10, 1.02, -0.15), Vector3(0.40, 1.20, -0.72), Vector3(0.34, 0.60, -1.06), Vector3(0.24, 0.03, -1.10)],
	]
	for i in limbs.size():
		var L: Array = limbs[i]
		m.leg = 1.0 if i % 2 == 0 else -1.0
		m.tube([L[0], L[0].lerp(L[1], 0.5), L[1], L[1].lerp(L[2], 0.5), L[2], L[3]], [0.075, 0.050, 0.062, 0.038, 0.048, 0.016], Vector3(0, 0, 1), 7, WW1._flat(WW1._shade(dim, 0.05 * (i % 3))), true)
		for k in 3:      # long fingers for feet
			var a := -0.7 + k * 0.7
			var out: Vector3 = Vector3(L[3].x, 0, L[3].z).normalized().rotated(Vector3.UP, a)
			Parts.rod(m, [L[3] + Vector3(0, 0.06, 0), L[3] + out * 0.10 + Vector3(0, 0.05, 0), L[3] + out * 0.20], [0.018, 0.016, 0.004], pale, 4)
	m.leg = 0.0
	# one arm reaching out
	m.tube([Vector3(-0.12, 1.86, 0.10), Vector3(-0.42, 1.72, 0.52), Vector3(-0.22, 1.40, 0.88)], [0.060, 0.048, 0.030], Vector3.UP, 7, WW1._flat(pale), true)
	for k in 4:
		var f := Vector3(-0.22, 1.40, 0.88)
		var o := Vector3(-0.09 + k * 0.06, 0, 0)
		Parts.rod(m, [f, f + o + Vector3(0.02, -0.02, 0.14), f + o * 1.5 + Vector3(0.03, -0.20, 0.20)], [0.018, 0.015, 0.004], pale, 4)
	# a long blank mask with one seam, under branching horns
	var face := Transform3D(Basis(Vector3.RIGHT, 0.30), Vector3(0, 2.06, 0.46))
	var rings := []
	for q in [[-0.36, 0.030, 0.035], [-0.26, 0.075, 0.075], [-0.08, 0.115, 0.105], [0.10, 0.135, 0.120], [0.22, 0.105, 0.100], [0.29, 0.03, 0.03]]:
		rings.append([face * Vector3(0, q[0], 0), face.basis.x, face.basis.z, q[1], q[2]])
	m.loft(rings, 12, WW1._flat(Color("#e8e0cf")), Callable(), true, true)
	Parts.box(m, face * Vector3(0, -0.02, 0.112), Vector3(0.010, 0.15, 0.012), Color("#5b4b50"), Vector3(0.30, 0, 0))
	for sx in [-1.0, 1.0]:
		Parts.rod(m, [face * Vector3(sx * 0.06, 0.24, -0.02), face * Vector3(sx * 0.20, 0.42, -0.10), face * Vector3(sx * 0.24, 0.62, -0.06)], [0.026, 0.020, 0.005], dim, 5)
		Parts.rod(m, [face * Vector3(sx * 0.19, 0.40, -0.09), face * Vector3(sx * 0.34, 0.48, -0.04)], [0.016, 0.004], dim, 4)
	# a collar chain down to an iron stake
	var stake := Vector3(0.42, 0.0, 0.76)
	Parts.rod(m, [stake, stake + Vector3(0.03, 0.34, 0.03)], 0.035, IRON, 6)
	var from := Vector3(0.12, 1.92, 0.22)
	var links := []
	var fat := []
	for k in 13:
		var t := k / 12.0
		links.append(from.lerp(stake + Vector3(0.03, 0.30, 0.03), t) - Vector3(0, 0.22 * sin(PI * t), 0))
		fat.append(0.034 if k % 2 == 0 else 0.018)
	Parts.rod(m, links, fat, IRON, 5)
	m.metal = 0.5
	m.tube([Vector3(0.17, 1.95, 0.13), Vector3(0.0, 1.88, 0.33), Vector3(-0.17, 1.95, 0.13), Vector3(0.0, 2.05, -0.02), Vector3(0.17, 1.95, 0.13)], [0.035, 0.035, 0.035, 0.035, 0.035], Vector3.UP, 6, WW1._flat(BRASS))
	m.metal = 0.0
	# a rag of the nation's colour tied round it
	var rows := [[], [], []]
	for j in 9:
		var a := -1.25 + j * 2.5 / 8.0
		for i in 3:
			rows[i].append(Vector3(sin(a) * (0.18 + i * 0.012), 1.05 - i * (0.10 + 0.04 * sin(j * 2.3)), -0.20 + cos(a) * (0.18 + i * 0.012)))
	Parts.sheet(m, rows, func(_i: int, j: int) -> Color: return WW1._shade(color, 0.08 if j % 2 == 0 else -0.06), Vector3(0, 0, 1), true)
	return m
