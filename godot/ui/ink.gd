## Pen and brush: wobbly ink lines, watercolour washes and the trim of an engraved plate (corner scrolls, finials,
## diamonds, ribbons, laurel), drawn straight onto a canvas item. Seeded from positions, so nothing shimmers.
extends RefCounted

const INK := Color("#1c1a19")


static func jit(a: int, b: int) -> float:
	return float(posmod(hash([a, b]), 1000)) / 1000.0 - 0.5


## Strokes gathered into one drawing call: a frame of a dozen lines costs as much as one of them. Made to look as
## Godot's own smoothed lines do: as much ink as their width asks for, with a soft rim.
class Strokes:
	const INKED := 1.1         # Godot's lines come out this much wider than asked
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()

	func add(way: PackedVector2Array, col: Color, w: float) -> void:
		var n := way.size()
		if n < 2:
			return
		var closed := n > 2 and way[0].is_equal_approx(way[n - 1])
		w *= INKED
		var rim := minf(w, 1.0)
		w -= rim                 # the full part; the two rims together weigh as much as one
		var clear := Color(col, 0.0)
		var from := pts.size()
		var rows := 0
		for i in n:
			var into: Vector2 = way[i] - way[i - 1] if i > 0 else (way[0] - way[n - 2] if closed else way[1] - way[0])
			var on: Vector2 = way[i + 1] - way[i] if i < n - 1 else (way[1] - way[0] if closed else into)
			var side := (into.normalized() + on.normalized()).normalized().orthogonal()
			side *= 1.0 / maxf(absf(side.dot(into.normalized().orthogonal())), 0.5)
			if i == 0 and not closed:
				_row(way[0] - on.normalized() * rim, side, w, rim, clear, clear)
				rows += 1
			_row(way[i], side, w, rim, col, clear)
			rows += 1
			if i == n - 1 and not closed:
				_row(way[i] + into.normalized() * rim, side, w, rim, clear, clear)
				rows += 1
		for r in rows - 1:
			var at := from + r * 4
			for k in 3:
				idx.append_array(PackedInt32Array([at + k, at + k + 1, at + k + 4, at + k + 1, at + k + 5, at + k + 4]))

	func _row(at: Vector2, side: Vector2, w: float, rim: float, col: Color, clear: Color) -> void:
		for o in [w * 0.5 + rim, w * 0.5, -w * 0.5, -w * 0.5 - rim]:
			pts.append(at + side * o)
		cols.append_array(PackedColorArray([clear, col, col, clear]))

	func draw(ci: RID) -> void:
		if not idx.is_empty():
			RenderingServer.canvas_item_add_triangle_array(ci, idx, pts, cols)


static func line(ci: RID, a: Vector2, b: Vector2, col: Color, w: float = 1.2, salt: int = 0, wob: float = 1.1, into: Strokes = null) -> void:
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	var length := a.distance_to(b)
	var steps := maxi(2, int(length / 26.0))
	var pts := PackedVector2Array([a])
	for k in range(1, steps):
		pts.append(a + d * (length * k / steps) + n * jit(k, salt) * wob)
	pts.append(b)
	if into != null:
		into.add(pts, col, w)
	else:
		RenderingServer.canvas_item_add_polyline(ci, pts, PackedColorArray([col]), w, true)


## A pen stroke that was gone over: the line, then heavier and doubled stretches here and there.
static func scratch(ci: RID, a: Vector2, b: Vector2, col: Color, w: float = 1.4, salt: int = 0, into: Strokes = null) -> void:
	line(ci, a, b, col, w, salt, 1.1, into)
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	var length := a.distance_to(b)
	var t := 6.0 + (jit(salt, 3) + 0.5) * 30.0
	var k := 0
	while t < length - 8.0:
		var run := minf(8.0 + (jit(k, salt + 11) + 0.5) * 34.0, length - t)
		var off := n * (jit(k, salt + 17) * 2.6)
		var from := a + d * t + off
		var to := a + d * (t + run) + off * 0.4
		var thick := 0.6 + (jit(k, salt + 5) + 0.5) * 0.9
		if into != null:
			into.add(PackedVector2Array([from, to]), Color(col, col.a * 0.75), thick)
		else:
			RenderingServer.canvas_item_add_line(ci, from, to, Color(col, col.a * 0.75), thick, true)
		t += run + 18.0 + (jit(k, salt + 23) + 0.5) * 70.0
		k += 1


static func poly(ci: RID, pts: PackedVector2Array, col: Color, w: float = 1.1) -> void:
	RenderingServer.canvas_item_add_polyline(ci, pts, PackedColorArray([col]), w, true)


static func fill(ci: RID, pts: PackedVector2Array, col: Color) -> void:
	RenderingServer.canvas_item_add_polygon(ci, pts, PackedColorArray([col]))


static func diamond(ci: RID, at: Vector2, r: float, col: Color = INK) -> void:
	fill(ci, PackedVector2Array([at + Vector2(-r, 0), at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r)]), col)


static func _bez(a: Vector2, b: Vector2, c: Vector2, d: Vector2, n: int = 10) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		pts.append(a.bezier_interpolate(b, c, d, float(i) / n))
	return pts


## A patch of watercolour: a few uneven, overlapping, translucent blots with soft ends.
static func wash(ci: RID, r: Rect2, col: Color, salt: int = 0) -> void:
	if r.size.x < 4.0 or r.size.y < 4.0 or col.a <= 0.0:
		return
	var n := clampi(int(r.size.x / 30.0), 5, 24)
	for layer in 3:
		var inset := layer * minf(r.size.y * 0.09, 4.0)
		var pts := PackedVector2Array()
		for side in [-1.0, 1.0]:
			for j in n + 1:
				var k: int = j if side < 0 else n - j
				var x := r.position.x + inset * 2.0 + (r.size.x - inset * 4.0) * k / n
				var lean := 1.0 if k > 0 and k < n else 0.35
				pts.append(Vector2(x, r.get_center().y + side * lean * (r.size.y * 0.5 - inset) * (0.9 + jit(k, salt + layer + int(side) * 5) * 0.45)))
		fill(ci, pts, Color(col, col.a * (0.55 if layer == 0 else 0.3)))


## The knotted corner of a plate frame: a loop on the corner itself, a long scroll running down each side and a
## small leaf pointing inwards. `s` is its size; `r` is the frame's outer rectangle.
static func corner(ci: RID, o: Vector2, sx: float, sy: float, s: float, col: Color = INK) -> void:
	var at := func(x: float, y: float) -> Vector2: return o + Vector2(x * sx, y * sy) * s
	# the knot
	var loop := PackedVector2Array()
	for i in 21:
		loop.append(at.call(0.12, 0.12) + Vector2.from_angle(TAU * i / 20.0) * s * 0.2)
	poly(ci, loop, col, 1.3)
	diamond(ci, at.call(0.12, 0.12), s * 0.08, col)
	for swap in [false, true]:
		var p := func(x: float, y: float) -> Vector2: return at.call(y, x) if swap else at.call(x, y)
		# main scroll: out along the side, curling back in on itself
		var c := _bez(p.call(0.28, 0.02), p.call(0.9, -0.14), p.call(1.25, 0.5), p.call(0.82, 0.52))
		c.append_array(_bez(p.call(0.82, 0.52), p.call(0.55, 0.53), p.call(0.6, 0.18), p.call(0.83, 0.25)))
		poly(ci, c, col, 1.5)
		poly(ci, _bez(p.call(1.02, 0.14), p.call(1.35, 0.02), p.call(1.6, 0.3), p.call(2.15, 0.22)), col, 1.1)
		poly(ci, _bez(p.call(0.3, 0.3), p.call(0.5, 0.36), p.call(0.42, 0.62), p.call(0.3, 0.72)), col, 1.0)
		diamond(ci, p.call(2.32, 0.22), s * 0.07, col)
	# leaf into the plate
	var leaf := _bez(at.call(0.34, 0.34), at.call(0.72, 0.42), at.call(0.8, 0.66), at.call(0.86, 0.86), 8)
	leaf.append_array(_bez(at.call(0.86, 0.86), at.call(0.66, 0.8), at.call(0.42, 0.72), at.call(0.34, 0.34), 8))
	fill(ci, leaf.slice(0, leaf.size() - 1), Color(col, col.a * 0.85))


static func corners(ci: RID, r: Rect2, s: float, col: Color = INK) -> void:
	corner(ci, r.position, 1, 1, s, col)
	corner(ci, Vector2(r.end.x, r.position.y), -1, 1, s, col)
	corner(ci, r.end, -1, -1, s, col)
	corner(ci, Vector2(r.position.x, r.end.y), 1, -1, s, col)


## The spear-head ornament that ends a divider. `dir` is the way it points.
static func finial(ci: RID, at: Vector2, dir: Vector2, s: float, col: Color = INK) -> void:
	var n := Vector2(-dir.y, dir.x)
	var p := func(along: float, across: float) -> Vector2: return at + dir * along * s + n * across * s
	fill(ci, PackedVector2Array([p.call(1.0, 0.0), p.call(0.45, 0.2), p.call(0.2, 0.0), p.call(0.45, -0.2)]), col)
	for side in [1.0, -1.0]:
		var c := _bez(p.call(0.25, 0.0), p.call(0.1, 0.75 * side), p.call(-0.55, 0.6 * side), p.call(-0.3, 0.28 * side))
		poly(ci, c, col, 1.2)
		poly(ci, _bez(p.call(-0.1, 0.12 * side), p.call(-0.35, 0.22 * side), p.call(-0.6, 0.1 * side), p.call(-1.0, 0.14 * side)), col, 1.0)
	diamond(ci, p.call(-0.12, 0.0), s * 0.12, col)


## A swallow-tailed ribbon across `r`, washed in the given colour.
static func ribbon(ci: RID, r: Rect2, col: Color) -> void:
	var t := r.size.y * 0.9
	for side in [[r.position.x, 1.0], [r.end.x, -1.0]]:
		var x: float = side[0]
		var d: float = side[1]
		var y := r.position.y + r.size.y * 0.3
		var tail := PackedVector2Array([Vector2(x + d * t, y), Vector2(x - d * t * 0.3, y), Vector2(x + d * t * 0.15, y + r.size.y * 0.5),
			Vector2(x - d * t * 0.3, y + r.size.y), Vector2(x + d * t, y + r.size.y)])
		fill(ci, tail, col.darkened(0.25))
		tail.append(tail[0])
		poly(ci, tail, INK, 1.1)
	var band := _bez(r.position + Vector2(t * 0.6, 0), r.position + Vector2(r.size.x * 0.3, -4), r.position + Vector2(r.size.x * 0.7, 4), Vector2(r.end.x - t * 0.6, r.position.y), 16)
	var under := _bez(Vector2(r.end.x - t * 0.6, r.end.y), Vector2(r.position.x + r.size.x * 0.7, r.end.y + 4), Vector2(r.position.x + r.size.x * 0.3, r.end.y - 4), Vector2(r.position.x + t * 0.6, r.end.y), 16)
	band.append_array(under)
	fill(ci, band, col)
	band.append(band[0])
	poly(ci, band, INK, 1.3)


## Two sprigs of laurel meeting under a centre: the wreath behind a crest.
static func laurel(ci: RID, c: Vector2, radius: float, col: Color = Color("#6e7d45")) -> void:
	for side in [-1.0, 1.0]:
		var stem := PackedVector2Array()
		for i in 15:
			var a: float = PI * 0.5 + side * (0.12 + 0.17 * i)
			var at := c + Vector2.from_angle(a) * radius
			stem.append(at)
			if i == 0 or i % 2 == 1:
				continue
			var along: Vector2 = Vector2.from_angle(a + side * PI * 0.5)
			for out in [-1.0, 1.0]:
				var tip: Vector2 = at + along.rotated(out * side * 0.65) * radius * 0.3
				var n := (tip - at).orthogonal() * 0.28
				var leaf := PackedVector2Array([at, at.lerp(tip, 0.5) + n, tip, at.lerp(tip, 0.5) - n])
				fill(ci, leaf, Color(col, 0.6))
				leaf.append(at)
				poly(ci, leaf, Color(INK, 0.8), 0.9)
		poly(ci, stem, INK, 1.2)
