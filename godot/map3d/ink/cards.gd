## What the pen adds by hand: scribbled trees on cards that turn to the eye, and the sketched edges of buildings.
extends RefCounted

const SHADER := preload("res://map3d/ink/card.gdshader")
const Materials := preload("res://map3d/fx/materials.gd")


## art: a sheet of 2 x 2 scribbles in map3d/ink ("clump": leaves, "trees": three crowns and a fir).
static func mat(art: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("grain_tex", Materials.grain())
	m.set_shader_parameter("art", load("res://map3d/ink/%s.png" % art))
	return m


## One of the four scribbles of a sheet.
static func cell(i: int) -> Rect2:
	return Rect2((i % 2) * 0.5 + 0.004, (i / 2) * 0.5 + 0.004, 0.492, 0.492)


## cards: [middle of the foot, half width, height, uv rect, shade 0..1, lift of the lower edge]
static func mesh(cards: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in cards:
		var r: Rect2 = c[3]
		for k in [0, 1, 2, 0, 2, 3]:
			var q: Vector2 = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)][k]
			st.set_uv(r.position + r.size * q)
			st.set_uv2(Vector2((q.x * 2.0 - 1.0) * c[1], (1.0 - q.y) * c[2] + c[5]))
			st.set_color(Color(1, 1, 1, c[4]))
			st.set_normal(Vector3.UP)
			st.add_vertex(c[0])
	return st.commit()


## The straight edges of a mesh drawn as an architect would: past the corners, and twice.
static func edges(m: Mesh, xf: Transform3D) -> ArrayMesh:
	var f := m.get_faces()
	if f.size() > 1500 or f.size() < 3:
		return null
	var seen := {}
	for i in range(0, f.size(), 3):
		var p := [xf * f[i], xf * f[i + 1], xf * f[i + 2]]
		var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
		for k in 3:
			var a: Vector3 = p[k].snapped(Vector3.ONE * 0.0002)
			var b: Vector3 = p[(k + 1) % 3].snapped(Vector3.ONE * 0.0002)
			var key := [a, b] if str(a) < str(b) else [b, a]
			if not seen.has(key):
				seen[key] = []
			seen[key].append(n)
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = f.size()
	for key in seen:
		var ns: Array = seen[key]
		if ns.size() == 2 and ns[0].dot(ns[1]) > 0.80:
			continue
		var a: Vector3 = key[0]
		var b: Vector3 = key[1]
		var long := a.distance_to(b)
		if long < 0.006:
			continue
		for pass_ in (2 if long > 0.03 else 1):
			var d := (b - a) / long
			var j := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.0011
			var j2 := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.0011
			var over := minf(long * 0.14, 0.008) * rng.randf_range(0.2, 1.3)
			var s := a - d * over + j
			var e := b + d * over + j2
			for q in [[s, -1.0], [s, 1.0], [e, -1.0], [e, -1.0], [s, 1.0], [e, 1.0]]:
				v.append(q[0]); nn.append(d); uv.append(Vector2(q[1], 0))
	if v.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TEX_UV] = uv
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out
