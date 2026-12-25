## The one base an army stands on, however many hexes it covers: a disc for one hex, a single tray with a common rim
## for several, so that a wide army reads as one army. It follows its squads as they march. Load with preload:
##   const ArmyBase = preload("res://map3d/pieces/army_base.gd")
##   var b := ArmyBase.create(color); parent.add_child(b)
##   b.lay([p, q, r], func(at: Vector2) -> float: return ground_height)     # where the squads stand, in world space
extends Node3D

const InkLook := preload("res://map3d/ink/ink_look.gd")
const SHADER := preload("army_base.gdshader")

const R := 0.155            # one squad's share of the base
const BRIDGE := 0.112       # half the width of the ground between two squads
const HIGH := 0.024         # as the squads' feet expect (WW1.BASE_H)
const BAND := 0.021         # width of the rim in the nation's colour
const CLEAR := 0.014        # the base's top above the land, at least ...
const RISE := 0.055         # ... and at most, so that it bends over a slope instead of standing out from it
const GRID := 0.04
const NEAR := 0.42          # squads closer than this stand on neighbouring hexes

var _top := MeshInstance3D.new()
var _edge := MeshInstance3D.new()
var _mat: ShaderMaterial
var _laid := PackedVector3Array()
var _land := {}             # heights already asked for, on a grid: a marching base asks for the same ground again and again


static func create(color: Color) -> Node3D:
	var b: Node3D = load("res://map3d/pieces/army_base.gd").new()
	b.top_level = true
	b._mat = InkLook.make(SHADER, {"nation": Vector3(color.r, color.g, color.b)})
	b._top.material_override = b._mat
	b._edge.material_override = InkLook.edge()
	b._edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(b._top)
	b.add_child(b._edge)
	return b


## far 0..1: how much of the base is in the nation's colour.
func set_far(far: float) -> void:
	_mat.set_shader_parameter("far", far)


## Put the base under squads standing at these points (feet at y + HIGH). `ground` gives the height of the land.
## On the march it is cut anew every fourth frame and slides along in between: many armies walk at once.
func lay(points: PackedVector3Array, ground: Callable, marching := false) -> void:
	if points == _laid or points.is_empty():
		return
	if marching and points.size() == _laid.size() and (Engine.get_process_frames() + get_index() + int(get_instance_id() >> 24)) % 4 != 0:
		global_position = points[0]
		return
	if _land.size() > 3000:
		_land.clear()
	_laid = points.duplicate()
	var o := points[0]
	global_transform = Transform3D(Basis.IDENTITY, o)
	var rim := outline(points)
	if rim.size() < 3:
		return
	var inner: PackedVector2Array = _largest(Geometry2D.offset_polygon(rim, -BAND, Geometry2D.JOIN_ROUND))
	var flat := rim.duplicate()
	for q in _even(inner, 0.03):
		flat.append(q)
	var box := Rect2(rim[0], Vector2.ZERO)
	for q in rim:
		box = box.expand(q)
	var x := box.position.x
	while x < box.end.x:
		var y := box.position.y
		while y < box.end.y:
			var at := Vector2(x, y)
			if Geometry2D.is_point_in_polygon(at, inner):
				flat.append(at)
			y += 0.05
		x += 0.05
	# the base is level under each squad and slopes between them, but keeps to the land: never in it, never far above
	var tall := PackedFloat32Array()
	for q in flat:
		var land := _land_at(q, ground)
		tall.append(clampf(_level(points, q), land + CLEAR, land + RISE))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in flat.size():
		st.set_uv(Vector2(0.0 if i < rim.size() else 1.0, 0.0))
		st.add_vertex(Vector3(flat[i].x, tall[i], flat[i].y) - o)
	var tri := Geometry2D.triangulate_delaunay(flat)
	for i in range(0, tri.size(), 3):
		var a := flat[tri[i]]
		var b := flat[tri[i + 1]]
		var c := flat[tri[i + 2]]
		if not Geometry2D.is_point_in_polygon((a + b + c) / 3.0, rim):
			continue
		var turn := (b - a).cross(c - a) < 0.0
		st.add_index(tri[i])
		st.add_index(tri[i + 2] if turn else tri[i + 1])
		st.add_index(tri[i + 1] if turn else tri[i + 2])
	# the side, down into the land
	var from := flat.size()
	var n := rim.size()
	for i in n:
		var low := minf(tall[i] - HIGH, _land_at(rim[i], ground)) - 0.02
		for h in [tall[i], low]:
			st.set_uv(Vector2(0.0, tall[i] - h))        # y: how far below the rim
			st.add_vertex(Vector3(rim[i].x, h, rim[i].y) - o)
	var ccw := not Geometry2D.is_polygon_clockwise(rim)
	for i in n:
		var a := from + i * 2
		var b := from + ((i + 1) % n) * 2
		for k in ([a, a + 1, b, b, a + 1, b + 1] if ccw else [a, b, a + 1, b, b + 1, a + 1]):
			st.add_index(k)
	st.generate_normals()
	_top.mesh = st.commit()
	var line := PackedVector3Array()
	for i in n:
		line.append(Vector3(rim[i].x, tall[i], rim[i].y) - o)
	_edge.mesh = InkLook.edge_mesh([line])


## The height of the land between four points of a fine grid.
func _land_at(q: Vector2, ground: Callable) -> float:
	var at := q / GRID
	var c := Vector2i(at.floor())
	var h := PackedFloat32Array()
	for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var k: Vector2i = c + o
		if not _land.has(k):
			_land[k] = float(ground.call(Vector2(k) * GRID))
		h.append(_land[k])
	return lerpf(lerpf(h[0], h[1], at.x - c.x), lerpf(h[2], h[3], at.x - c.x), at.y - c.y)


## The outline seen from above: a disc for each squad, joined by the ground between neighbours, with soft corners.
static func outline(points: PackedVector3Array) -> PackedVector2Array:
	var at := PackedVector2Array()
	for p in points:
		at.append(Vector2(p.x, p.z))
	var shape := _disc(at[0])
	var done := [0]
	while done.size() < at.size():
		# the nearest squad still outside joins on, however far it straggles on the march
		var best := Vector2i(-1, -1)
		for i in done:
			for j in at.size():
				if not done.has(j) and (best.x < 0 or at[i].distance_to(at[j]) < at[best.x].distance_to(at[best.y])):
					best = Vector2i(i, j)
		shape = _join(shape, _strip(at[best.x], at[best.y]))       # first: the discs alone don't touch
		shape = _join(shape, _disc(at[best.y]))
		for i in done:
			if i != best.x and at[i].distance_to(at[best.y]) < NEAR:
				shape = _join(shape, _strip(at[i], at[best.y]))
		done.append(best.y)
	if at.size() > 1:
		shape = _largest(Geometry2D.offset_polygon(shape, 0.06, Geometry2D.JOIN_ROUND))
		shape = _largest(Geometry2D.offset_polygon(shape, -0.06, Geometry2D.JOIN_ROUND))
	return _even(shape, 0.028)


static func _level(points: PackedVector3Array, q: Vector2) -> float:
	var sum := 0.0
	var weight := 0.0
	for p in points:
		var d := maxf(0.0, Vector2(p.x, p.z).distance_to(q) - 0.10)
		var w := 1.0 / (d * d * d + 1e-6)
		sum += w * (p.y + HIGH)
		weight += w
	return sum / weight


static func _disc(c: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 28:
		out.append(c + Vector2.from_angle(TAU * i / 28.0) * R)
	return out


static func _strip(a: Vector2, b: Vector2) -> PackedVector2Array:
	var side := (b - a).orthogonal().normalized() * BRIDGE
	return PackedVector2Array([a + side, b + side, b - side, a - side])


## Two overlapping shapes as one (any hole between them is filled).
static func _join(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	return _largest(Geometry2D.merge_polygons(a, b))


static func _largest(shapes: Array) -> PackedVector2Array:
	var best := PackedVector2Array()
	var size := -1.0
	for s in shapes:
		var box := Rect2(s[0], Vector2.ZERO)
		for q in s:
			box = box.expand(q)
		if box.get_area() > size:
			size = box.get_area()
			best = s
	return best


## The same outline with points at an even spacing.
static func _even(shape: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var left := 0.0
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var d := a.distance_to(b)
		var t := left
		while t < d:
			out.append(a.lerp(b, t / d))
			t += step
		left = t - d
	if out.size() > 3 and out[-1].distance_to(out[0]) < step * 0.4:
		out.remove_at(out.size() - 1)
	return out
