## Shared shapes for the unit and ship models, on top of the mesh builder in ww1_infantry.gd. Load with preload.
## All take the mesh being built first; `xf` places the part.
extends RefCounted

const WW1 := preload("ww1_infantry.gd")


static func mesh() -> WW1._Mesh:
	return WW1._Mesh.new()


## A flat face with a hard edge, turned to look along `out`.
static func face(m: WW1._Mesh, pts: Array, out: Vector3, color: Color) -> void:
	var from := m.verts.size()
	for p in pts:
		m._vert(p, color)
	for i in range(1, pts.size() - 1):
		_turned(m, from, from + i, from + i + 1, out)
	m._finish(from)


static func _turned(m: WW1._Mesh, a: int, b: int, c: int, out: Vector3) -> void:
	var n := (m.verts[c] - m.verts[a]).cross(m.verts[b] - m.verts[a])
	if n.dot(out) >= 0.0:
		m._tri(a, b, c)
	else:
		m._tri(a, c, b)


## A hard-edged block; `top` narrows its upper face (x, z).
static func block(m: WW1._Mesh, xf: Transform3D, half: Vector3, color: Color, top := Vector2.ONE) -> void:
	var c := []
	for y in [-1.0, 1.0]:
		var k := top if y > 0.0 else Vector2.ONE
		for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			c.append(xf * Vector3(q[0] * half.x * k.x, y * half.y, q[1] * half.z * k.y))
	var mid := xf.origin
	for f in [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		var pts := [c[f[0]], c[f[1]], c[f[2]], c[f[3]]]
		face(m, pts, (pts[0] + pts[1] + pts[2] + pts[3]) * 0.25 - mid, color)


static func box(m: WW1._Mesh, at: Vector3, half: Vector3, color: Color, turn := Vector3.ZERO, top := Vector2.ONE) -> void:
	block(m, Transform3D(Basis.from_euler(turn), at), half, color, top)


## A side outline (z, y) given thickness across x, from x0 to x1.
static func prism(m: WW1._Mesh, xf: Transform3D, outline: Array, x0: float, x1: float, color: Color, side_color: Color) -> void:
	var poly := PackedVector2Array(outline)
	var turn := -1.0 if Geometry2D.is_polygon_clockwise(poly) else 1.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var out := Vector3(0, -(b - a).x, (b - a).y) * turn
		face(m, [xf * Vector3(x0, a.y, a.x), xf * Vector3(x1, a.y, a.x), xf * Vector3(x1, b.y, b.x), xf * Vector3(x0, b.y, b.x)],
			xf.basis * out, color)
	var tris := Geometry2D.triangulate_polygon(poly)
	for x in [x0, x1]:
		var from := m.verts.size()
		for p in poly:
			m._vert(xf * Vector3(x, p.y, p.x), side_color)
		for i in range(0, tris.size(), 3):
			_turned(m, from + tris[i], from + tris[i + 1], from + tris[i + 2], xf.basis * Vector3(x - (x0 + x1) * 0.5, 0, 0))
		m._finish(from)


## A round rod through points. radii: one number or one per point.
static func rod(m: WW1._Mesh, pts: Array, radii, color: Color, sides := 6, caps := true) -> void:
	var r := []
	for i in pts.size():
		r.append(radii[i] if radii is Array else radii)
	m.tube(pts, r, Vector3(0.05, 0.1, 1).normalized(), sides, WW1._flat(color), caps)


## Turned on a lathe round xf's y axis. prof rows: [y, radius, colour]. Go up the outside.
static func lathe(m: WW1._Mesh, xf: Transform3D, prof: Array, sides := 14, cap := true) -> void:
	var rings := []
	for q in prof:
		rings.append([xf * Vector3(0, q[0], 0), xf.basis.x, xf.basis.z, q[1], q[1]])
	m.loft(rings, sides, func(i: int, _a: float, _p: Vector3) -> Color: return prof[i][2], Callable(), cap, cap)


## An axis frame whose y points along `dir`.
static func along(at: Vector3, dir: Vector3) -> Transform3D:
	var y := dir.normalized()
	var x := y.cross(Vector3(0, 0, 1) if absf(y.z) < 0.9 else Vector3.UP).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), at)


## A spoked wheel standing in the y-z plane, its hub at `at`.
static func wheel(m: WW1._Mesh, at: Vector3, r: float, wide: float, wood: Color, tyre: Color, spokes := 10) -> void:
	var xf := along(at, Vector3.RIGHT)
	var h := wide * 0.5
	var t := r * 0.13
	lathe(m, xf, [[-h, r - t, wood], [-h, r - t * 0.35, wood], [-h, r, tyre], [h, r, tyre], [h, r - t * 0.35, wood], [h, r - t, wood], [-h, r - t, wood.darkened(0.25)]], 20, false)
	lathe(m, xf, [[-wide * 1.1, r * 0.09, tyre], [-wide * 0.8, r * 0.16, wood], [wide * 0.8, r * 0.16, wood], [wide * 1.1, r * 0.09, tyre]], 8)
	for i in spokes:
		var a := TAU * i / spokes
		var d := Vector3(0, cos(a), sin(a))
		rod(m, [at + d * r * 0.12, at + d * (r - t * 0.8)], [r * 0.055, r * 0.045], wood, 4, false)


## An open sheet of points, rows of equal length, seen from the side `out` faces (both sides if two_sided).
static func sheet(m: WW1._Mesh, rows: Array, colors: Callable, out: Vector3, two_sided := false) -> void:
	for flip in ([false, true] if two_sided else [false]):
		var from := m.verts.size()
		var n: int = rows[0].size()
		for i in rows.size():
			for j in n:
				m._vert(rows[i][j], colors.call(i, j))
		var mid := Vector3.ZERO
		for i in rows.size() - 1:
			for j in n - 1:
				var a := from + i * n + j
				mid += (m.verts[a + n] - m.verts[a]).cross(m.verts[a + 1] - m.verts[a])
		var turned: bool = (mid.dot(out) < 0.0) != flip
		for i in rows.size() - 1:
			for j in n - 1:
				var a := from + i * n + j
				if turned:
					m._tri(a, a + n, a + 1)
					m._tri(a + 1, a + n, a + n + 1)
				else:
					m._tri(a, a + 1, a + n)
					m._tri(a + 1, a + n + 1, a + n)
		m._finish(from)


## Light from above and a little darker below, for models not in metres (ships).
static func shade(m: WW1._Mesh, amount := 1.0) -> void:
	for i in m.verts.size():
		var ny := m.norms[i].y
		m.cols[i] = WW1._shade(m.cols[i], (0.14 * maxf(ny, 0.0) - 0.20 * maxf(-ny, 0.0)) * amount)
