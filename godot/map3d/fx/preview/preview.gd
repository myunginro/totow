## A stand-in hex island to judge the look. No game state, nothing is simulated.
##   Godot --path . res://map3d/fx/preview/preview.tscn            (wheel zooms, Esc quits)
##   SHOT_DIR=/tmp/fx Godot --path . res://map3d/fx/preview/preview.tscn   (saves four shots and quits)
extends Node3D

const Lighting := preload("res://map3d/fx/lighting.gd")
const Materials := preload("res://map3d/fx/materials.gd")

const R := 0.5
const NX := 30
const NZ := 24
const SQ3 := 1.7320508
const COLS := [Color("#b8b46a"), Color("#cbb886"), Color("#6f9155"), Color("#a39566"), Color("#918c85")]
const OWNERS := [Color("#b0463a"), Color("#3f6fa8"), Color("#8a4f98")]

var cam: Camera3D
var zoom := 0.6
var target := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var land := {}            # Vector2i -> [height, kind, owner, fog]
var noise := FastNoiseLite.new()
var origin := Vector2(-R, -R)
var size := Vector2.ZERO


func _ready() -> void:
	rng.seed = 5
	noise.seed = 8
	noise.frequency = 0.16
	size = Vector2(NX * SQ3 * R + R * 2.0, NZ * 1.5 * R + R)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	add_child(env)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 40
	add_child(cam)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	Lighting.apply(self, env.environment, sun)
	_make_land()
	Materials.set_map_rect(origin, size)
	add_child(Materials.paper_sheet(-0.02))
	_build_tiles()
	_build_sea()
	_build_props()
	_place(zoom)
	if OS.get_environment("SHOT_DIR") != "":
		_shoot()


func centre(c: Vector2i) -> Vector2:
	return Vector2(SQ3 * R * (c.x + 0.5 * (c.y & 1)), 1.5 * R * c.y)


func cell_at(p: Vector2) -> Vector2i:
	var q := (SQ3 / 3.0 * p.x - p.y / 3.0) / R
	var r := 2.0 / 3.0 * p.y / R
	var s := -q - r
	var rq := roundf(q)
	var rr := roundf(r)
	var rs := roundf(s)
	if absf(rq - q) > absf(rr - r) and absf(rq - q) > absf(rs - s):
		rq = -rr - rs
	elif absf(rr - r) > absf(rs - s):
		rr = -rq - rs
	var row := int(rr)
	return Vector2i(int(rq) + (row - (row & 1)) / 2, row)


func _make_land() -> void:
	var mid := size * 0.5
	for y in NZ:
		for x in NX:
			var c := Vector2i(x, y)
			var p := centre(c)
			var d := ((p - mid) / (size * 0.5)).length()
			var n := noise.get_noise_2dv(p * 1.6)
			if d + n * 0.7 > 0.92:
				continue
			var e := noise.get_noise_2dv(p * 2.4 + Vector2(40, 9))
			var kind := 0 if e < -0.05 else (1 if e < 0.12 else (2 if e < 0.24 else (3 if e < 0.36 else 4)))
			var h: float = [0.12, 0.12, 0.16, 0.32, 0.5][kind]
			var owner_ := -1
			if p.x < mid.x - 2.0:
				owner_ = 0
			elif p.x > mid.x + 3.0:
				owner_ = 1
			elif p.y > mid.y + 2.0:
				owner_ = 2
			var fog := 1.0
			if p.x - p.y * 0.4 > mid.x + 3.5:
				fog = 0.0
			elif p.x - p.y * 0.4 > mid.x + 0.5:
				fog = 0.5
			land[c] = [h, kind, owner_, fog]


## A hex column with a bevelled top, one surface, vertex colours = albedo. Top at y = 0.
func _hex_mesh(col: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outer := []
	var inner := []
	for k in 6:
		var a := deg_to_rad(-30.0 + 60.0 * k)
		var d := Vector3(cos(a), 0, sin(a))
		outer.append(d * R + Vector3(0, -0.025, 0))
		inner.append(d * R * 0.93)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, col_: Color) -> void:
		var n := (c - a).cross(b - a).normalized()
		for v in [a, b, c]:
			st.set_normal(n)
			st.set_color(col_)
			st.add_vertex(v)
	var down := Vector3(0, -0.7, 0)
	for k in 6:
		var j := (k + 1) % 6
		tri.call(Vector3.ZERO, inner[k], inner[j], col)
		tri.call(inner[k], outer[k], outer[j], col.darkened(0.06))
		tri.call(inner[k], outer[j], inner[j], col.darkened(0.06))
		tri.call(outer[k], outer[k] + down, outer[j] + down, col)
		tri.call(outer[k], outer[j] + down, outer[j], col)
	return st.commit()


func _mm(mesh: Mesh, items: Array, mat: Material) -> void:
	if items.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size():
		mm.set_instance_transform(i, items[i][0])
		mm.set_instance_custom_data(i, items[i][1])
		mm.set_instance_color(i, Color.WHITE)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	add_child(n)


func _build_tiles() -> void:
	var mat := Materials.tile()
	for kind in 5:
		var items := []
		for c in land:
			var t: Array = land[c]
			if t[1] != kind:
				continue
			var p := centre(c)
			var o: Color = Color(0, 0, 0) if t[2] < 0 else OWNERS[t[2]]
			items.append([Transform3D(Basis(), Vector3(p.x, t[0], p.y)), Color(t[3], o.r, o.g, o.b)])
		_mm(_hex_mesh(COLS[kind]), items, mat)


func _build_sea() -> void:
	var img := Image.create(128, 128, false, Image.FORMAT_L8)
	for y in 128:
		for x in 128:
			var c := cell_at(origin + size * Vector2(x + 0.5, y + 0.5) / 128.0)
			var f := 1.0
			var p := centre(c)
			if p.x - p.y * 0.4 > size.x * 0.5 + 3.5:
				f = 0.0
			elif p.x - p.y * 0.4 > size.x * 0.5 + 0.5:
				f = 0.5
			img.set_pixel(x, y, Color(f, f, f))
	var params := {"fog_mode": 2, "fog_tex": ImageTexture.create_from_image(img), "fog_origin": origin, "fog_size": size}
	params.merge(Materials.shore_texture(func(p): return land.has(cell_at(p)), origin, size))
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	var sea := MeshInstance3D.new()
	sea.mesh = plane
	sea.material_override = Materials.water(params)
	sea.position = Vector3(size.x * 0.5 + origin.x, 0.0, size.y * 0.5 + origin.y)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)


func _build_props() -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.11
	cone.height = 0.3
	cone.radial_segments = 7
	cone.rings = 1
	var trees := []
	var rocks := []
	var walls := []
	var roofs := []
	var roof := PrismMesh.new()
	roof.size = Vector3(0.2, 0.09, 0.16)
	var box := BoxMesh.new()
	box.size = Vector3(0.18, 0.1, 0.14)
	for c in land:
		var t: Array = land[c]
		var p := centre(c)
		var fog := Color(t[3], 0, 0)
		var at := func(off: Vector2, y: float, s: float) -> Transform3D:
			return Transform3D(Basis().rotated(Vector3.UP, off.x * 9.0).scaled(Vector3.ONE * s), Vector3(p.x + off.x, t[0] + y * s, p.y + off.y))
		var jitter := func() -> Vector2:
			return Vector2(rng.randf_range(-0.28, 0.28), rng.randf_range(-0.28, 0.28))
		if t[1] == 2:
			for i in 6:
				trees.append([at.call(jitter.call(), 0.14, rng.randf_range(0.7, 1.15)), fog])
		elif t[1] == 4:
			rocks.append([at.call(jitter.call() * 0.3, 0.14, rng.randf_range(1.8, 2.8)), fog])
		elif rng.randf() < 0.1:
			for i in 4:
				var off: Vector2 = jitter.call()
				var s := rng.randf_range(0.8, 1.2)
				walls.append([at.call(off, 0.05, s), fog])
				roofs.append([at.call(off, 0.145, s), fog])
	var inst := {"fog_mode": 1}
	_mm(cone, trees, Materials.prop(Color("#47693c"), inst))
	_mm(cone, rocks, Materials.prop(Color("#a49c8e"), inst))
	_mm(box, walls, Materials.prop(Color("#e0d3b4"), inst))
	_mm(roof, roofs, Materials.prop(Color("#9c4b36"), inst))
	# a few army banners on plain nodes, converted from StandardMaterial3D
	var n := 0
	for c in land:
		var t: Array = land[c]
		if t[2] < 0 or t[3] < 0.9 or rng.randf() > 0.05 or n >= 8:
			continue
		n += 1
		var p := centre(c)
		var army := Node3D.new()
		army.position = Vector3(p.x, t[0], p.y)
		for part in [[Vector3(0.22, 0.04, 0.22), Vector3(0, 0.02, 0), Color("#6b5137")], [Vector3(0.025, 0.55, 0.025), Vector3(0, 0.29, 0), Color("#4a3a28")],
				[Vector3(0.26, 0.17, 0.015), Vector3(0.14, 0.46, 0), OWNERS[t[2]]]]:
			var m := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = part[0]
			var sm := StandardMaterial3D.new()
			sm.albedo_color = part[2]
			b.material = sm
			m.mesh = b
			m.position = part[1]
			army.add_child(m)
		add_child(army)
		Materials.convert_props(army)


func _place(z: float, pitch := -1.0, dist := -1.0) -> void:
	zoom = z
	if dist < 0.0:
		dist = 2.2 * pow(45.0 / 2.2, z)
	if pitch < 0.0:
		pitch = lerpf(24.0, 78.0, z)
	var t := target if target != Vector3.ZERO else Vector3(size.x * 0.5, 0.1, size.y * 0.5)
	var p := deg_to_rad(pitch)
	cam.position = t + Vector3(0, sin(p), cos(p)) * dist
	cam.look_at(t)
	Lighting.update(log(dist / 2.2) / log(45.0 / 2.2))


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_place(clampf(zoom - 0.05, 0.0, 1.0))
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_place(clampf(zoom + 0.05, 0.0, 1.0))
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		get_tree().quit()


func _shoot() -> void:
	var dir := OS.get_environment("SHOT_DIR")
	var mid := Vector3(size.x * 0.5, 0.1, size.y * 0.5)
	# name, target, pitch, distance
	for s in [["high", mid, 75.0, 30.0], ["mid", mid, 50.0, 13.0], ["low", mid + Vector3(-2.5, 0, 1.5), 24.0, 4.0], ["low_far", mid, 24.0, 34.0], ["top_out", mid, 78.0, 45.0], ["edge_low", Vector3(2.5, 0.1, size.y * 0.5), 24.0, 7.0]]:
		target = s[1]
		_place(0.5, s[2], s[3])
		for i in 8:
			await get_tree().process_frame
		RenderingServer.force_draw()    # frame_post_draw never fires while the window is hidden
		get_viewport().get_texture().get_image().save_png(dir.path_join("fx_%s.png" % s[0]))
		print("saved fx_", s[0])
	get_tree().quit()
