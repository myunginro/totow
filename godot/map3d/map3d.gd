## The 3D map: organic puzzle-piece regions over the hex rules, cel-shaded, with props, armies and fleets.
## Drop-in for MapView: same signals, plus setup(state) and highlight(...).
## Camera: wheel zooms, right or middle drag pans, Q/E (or drag with Alt) turns, WASD/arrows pan.
class_name Map3D
extends SubViewportContainer

signal region_clicked(name: String)
signal sea_clicked(name: String)

const HEIGHT_OF := {"Mountain Pass": 0.55, "Old Castle": 0.3, "Tea Hills": 0.28, "Vineyard Hills": 0.24, "Wild Moor": 0.2,
	"Forest March": 0.12, "Rubber Forest": 0.1}
const FOREST := {"Forest March": 0.42, "Rubber Forest": 0.5, "Wild Moor": 0.08, "Hunting Grounds": 0.3}
const TERRAIN_COL := {"forest": Color("#6f8f4e"), "hills": Color("#a39a64"), "farm": Color("#c3bd72"), "city": Color("#b8ab8c"),
	"coast": Color("#b9b48a"), "wild": Color("#9fae6c"), "moor": Color("#8f8a6a")}
const SEA_COL := Color("#3d6b85")
const FAR_SEA_COL := Color("#2f5670")
const OCEAN_COL := Color("#264a61")

var state: GameState
var om := OrganicMap.new()
var vp: SubViewport
var world: Node3D
var cam: Camera3D
var ground: MeshInstance3D
var mat: ShaderMaterial
var palette: Image
var palette_tex: ImageTexture
var heights := PackedFloat32Array()
var centroid := {}            # id -> Vector2 (xz)
var tcent := {}               # slot -> Vector2 (xz): territory centres
var sample_ter: PackedStringArray = PackedStringArray()   # sample -> terrain ("" off land or without terrain)
const T_HEIGHT := {"mountains": 0.62, "hills": 0.26, "forest": 0.08, "jungle": 0.08, "marsh": 0.0, "plains": 0.04, "steppe": 0.03, "urban": 0.04}
const T_COL := {"plains": Color("#b8b46a"), "steppe": Color("#cbb886"), "urban": Color("#b3a48a"), "forest": Color("#5f8a4c"),
	"hills": Color("#a39566"), "marsh": Color("#7d8f6f"), "jungle": Color("#3f7444"), "mountains": Color("#8c8782")}
const LAKE_COL := Color("#4f8db2")
var markers: Node3D
var houses: MultiMeshInstance3D
var settle_root: Node3D
var labels: Node3D
var target := Vector3.ZERO
var dist := 16.0
var yaw := 0.0
var pitch := 58.0
var _press := Vector2.ZERO
var _dragging := false
var _last_sig := ""
var _last_hit := Vector2.ZERO


## > 0 draws the map as small hexes of this radius (the default look): raised and lowered by height level,
## only territory and region outlines drawn. 0 = the old smooth organic map.
var minihex := 0.19
var mh: MiniHex = null
## Whose fog of war to show (-1 = none). Armies and fleets outside that player's sight are hidden.
var viewer := -1
var fog_img: Image
var fog_tex: ImageTexture
var fog_vals := PackedByteArray()
var _fog_mm: Array = []           # [MultiMesh, original transforms] for trees and peaks
var _fog_houses: Array = []


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func setup(s: GameState) -> void:
	state = s
	vp = SubViewport.new()
	vp.msaa_3d = Viewport.MSAA_4X
	vp.handle_input_locally = false
	add_child(vp)
	world = Node3D.new()
	vp.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = OCEAN_COL.darkened(0.25)
	env.environment.ambient_light_color = Color("#8890a0")
	env.environment.ambient_light_energy = 0.6
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 1.1
	world.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 40
	world.add_child(cam)
	om.minihex = minihex
	om.build(s, s.world_seed)
	if minihex > 0.0:
		mh = MiniHex.new()
		mh.build(om, s, minihex)
		print("minihex: ", mh.keys.size(), " hexes; per territory ", mh.territory_sizes())
	centroid = om.centroids()
	tcent = om.slot_centroids()
	sample_ter.resize(om.nx * om.nz)
	for j in om.nx * om.nz:
		var sl := om.slots[j]
		var tid: String = om.slot_tid[sl] if sl < om.slot_tid.size() else ""
		sample_ter[j] = ("lake" if _is_lake(tid) else state.TT.get(tid, "")) if tid != "" else ""
	_build_ground()
	_build_props()
	houses = MultiMeshInstance3D.new()
	world.add_child(houses)
	markers = Node3D.new()
	world.add_child(markers)
	labels = Node3D.new()
	world.add_child(labels)
	_build_labels()
	_build_type_icons()
	var cap: Dictionary = s.regions.get("P%d Capital" % 0, {})
	var mid := Vector2(om.nx, om.nz) * om.step * 0.5 + om.origin
	target = Vector3(mid.x, 0, mid.y)
	dist = clampf(om.nx * om.step * 0.75, 8.0, 40.0)
	_place_camera()
	highlight({}, {}, {}, "")


# ------------------------------------------------------------------ ground
func _is_lake(tid: String) -> bool:
	return tid != "" and not state.T.has(tid) and not state.T.is_empty()


func _h(id: int, b: float, c: float, p: Vector2, ter: String = "") -> float:
	if id < 0 or om.is_sea[id] or ter == "lake":
		return -0.05 - 0.12 * minf(c / 6.0, 1.0) if ter != "lake" else -0.06
	var r: Dictionary = state.regions[om.names[id]]
	var amp: float = HEIGHT_OF.get(r["rtype"], 0.05)
	if ter != "":
		amp = T_HEIGHT.get(ter, 0.05)
	var n := om.noise_x.get_noise_2d(p.x * 3.1, p.y * 3.1) * 0.5 + om.noise_y.get_noise_2d(p.x * 7.0, p.y * 7.0) * 0.25 + 0.4
	var inner := smoothstep(0.0, 5.0, b)
	return 0.06 + 0.08 * smoothstep(0.0, 3.0, c) + amp * maxf(n, 0.0) * inner * 1.6


func _build_ground() -> void:
	var nx := om.nx
	var nz := om.nz
	heights.resize(nx * nz)
	for k in nz:
		for i in nx:
			var j := k * nx + i
			heights[j] = _h(om.ids[j], om.border[j], om.coast[j], om.sample_pos(i, k), sample_ter[j]) if mh == null else mh.height_at(om.sample_pos(i, k))
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	verts.resize(nx * nz)
	normals.resize(nx * nz)
	uv.resize(nx * nz)
	uv2.resize(nx * nz)
	for k in nz:
		for i in nx:
			var j := k * nx + i
			var p := om.sample_pos(i, k)
			verts[j] = Vector3(p.x, heights[j], p.y)
			var hl := heights[k * nx + maxi(i - 1, 0)]
			var hr := heights[k * nx + mini(i + 1, nx - 1)]
			var hd := heights[maxi(k - 1, 0) * nx + i]
			var hu := heights[mini(k + 1, nz - 1) * nx + i]
			normals[j] = Vector3(hl - hr, 2.0 * om.step, hd - hu).normalized()
			uv[j] = Vector2(om.border[j], om.coast[j])
			var id := om.ids[j]
			uv2[j] = Vector2(id if id >= 0 else om.names.size(), 0)
	var idx := PackedInt32Array()
	idx.resize((nx - 1) * (nz - 1) * 6)
	var t := 0
	for k in nz - 1:
		for i in nx - 1:
			var a := k * nx + i
			var b := a + 1
			var c := a + nx
			var d := c + 1
			# flat ids take the last vertex: make it the corner that matches most of the quad
			idx[t] = a; idx[t + 1] = d; idx[t + 2] = c
			idx[t + 3] = d; idx[t + 4] = a; idx[t + 5] = b
			t += 6
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	if mh != null:
		mesh = _hex_mesh()
	else:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	ground = MeshInstance3D.new()
	ground.mesh = mesh
	mat = ShaderMaterial.new()
	mat.shader = load("res://map3d/terrain.gdshader")
	palette = Image.create(om.slot_tid.size() + 1, 4, false, Image.FORMAT_RGBA8)
	palette_tex = ImageTexture.create_from_image(palette)
	mat.set_shader_parameter("palette", palette_tex)
	mat.set_shader_parameter("cells", ImageTexture.create_from_image(om.cell_image(om.names.size())))
	mat.set_shader_parameter("cells2", ImageTexture.create_from_image(om.cell_image2(state)))
	mat.set_shader_parameter("warp", ImageTexture.create_from_image(om.warp_image()))
	mat.set_shader_parameter("origin", om.origin)
	mat.set_shader_parameter("step_", om.step)
	mat.set_shader_parameter("nsamp", Vector2(om.nx, om.nz))
	mat.set_shader_parameter("hexmode", 1 if minihex > 0.0 else 0)
	mat.set_shader_parameter("mh", maxf(minihex, 0.01))
	if mh != null:
		mat.set_shader_parameter("mhdata", ImageTexture.create_from_image(mh.data_image()))
		mat.set_shader_parameter("mhlo", mh.lo)
	var dn := FastNoiseLite.new()
	dn.frequency = 0.05
	dn.fractal_octaves = 3
	mat.set_shader_parameter("detail", ImageTexture.create_from_image(dn.get_seamless_image(128, 128)))
	ground.material_override = mat
	world.add_child(ground)


## The mini-hex ground: a flat hexagon top per mini-hex at its level, with walls down to lower neighbours.
func _hex_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var R := mh.r * 1.002
	var corner := []
	for k in 6:
		var a := deg_to_rad(-30.0 + 60.0 * k)
		corner.append(Vector2(cos(a), sin(a)) * R)
	var dir_ang := []
	for k in 6:
		dir_ang.append(deg_to_rad(-60.0 * k))
	for i in mh.keys.size():
		var c: Vector2 = mh.centre[i]
		var h := mh.height(i)
		var cv := Vector2(om.border[_sample(c)], om.coast[_sample(c)])
		for k in 6:
			var p1: Vector2 = c + corner[k]
			var p2: Vector2 = c + corner[(k + 1) % 6]
			st.set_normal(Vector3.UP)
			st.set_uv(cv)
			st.set_uv2(c)
			st.add_vertex(Vector3(c.x, h, c.y))
			st.set_uv(cv)
			st.set_uv2(c)
			st.add_vertex(Vector3(p1.x, h, p1.y))
			st.set_uv(cv)
			st.set_uv2(c)
			st.add_vertex(Vector3(p2.x, h, p2.y))
		var nb := MiniHex.neighbours(mh.keys[i])
		for k in 6:
			var j: int = mh.index.get(nb[k], -1)
			var h2 := mh.height(j) if j >= 0 else -0.06
			if h2 >= h - 0.001:
				continue
			var nc: Vector2 = mh.centre[j] if j >= 0 else c + (OrganicMap.hex_center(nb[k]) * mh.r - c)
			var a: float = (nc - c).angle()
			var nrm := Vector3(cos(a), 0, sin(a))
			var q1: Vector2 = c + Vector2(cos(a - deg_to_rad(30.0)), sin(a - deg_to_rad(30.0))) * R
			var q2: Vector2 = c + Vector2(cos(a + deg_to_rad(30.0)), sin(a + deg_to_rad(30.0))) * R
			for v in [Vector3(q1.x, h, q1.y), Vector3(q2.x, h2, q2.y), Vector3(q2.x, h, q2.y), Vector3(q1.x, h, q1.y), Vector3(q1.x, h2, q1.y), Vector3(q2.x, h2, q2.y)]:
				st.set_normal(nrm)
				st.set_uv(cv)
				st.set_uv2(c)
				st.add_vertex(v)
	return st.commit()


func _sample(p: Vector2) -> int:
	var i := clampi(int(round((p.x - om.origin.x) / om.step)), 0, om.nx - 1)
	var k := clampi(int(round((p.y - om.origin.y) / om.step)), 0, om.nz - 1)
	return k * om.nx + i


## Fog of war for `viewer`: a per-sample texture the shader reads at each mini-hex centre.
func update_fog() -> void:
	if mh == null or viewer < 0:
		mat.set_shader_parameter("fog_on", 0)
		return
	fog_vals = mh.fog(state, viewer)
	if fog_img == null:
		fog_img = Image.create(om.nx, om.nz, false, Image.FORMAT_L8)
	for k in om.nz:
		for i in om.nx:
			var hi := mh.index_at(om.sample_pos(i, k))
			var v := fog_vals[hi] if hi >= 0 else 0
			fog_img.set_pixel(i, k, Color(v / 2.0, v / 2.0, v / 2.0))
	if fog_tex == null:
		fog_tex = ImageTexture.create_from_image(fog_img)
	else:
		fog_tex.update(fog_img)
	mat.set_shader_parameter("fogtex", fog_tex)
	mat.set_shader_parameter("fog_on", 1)
	_apply_fog_props()


## Props, houses and labels in unexplored land are hidden (they would give the map away).
func _apply_fog_props() -> void:
	if mh == null or viewer < 0 or fog_vals.is_empty():
		return
	var lists := _fog_mm.duplicate()
	if not _fog_houses.is_empty():
		lists.append(_fog_houses)
	for pair in lists:
		var mm: MultiMesh = pair[0]
		var xs: Array = pair[1]
		for i in mini(xs.size(), mm.instance_count):
			var t: Transform3D = xs[i]
			mm.set_instance_transform(i, t if fog_at(Vector2(t.origin.x, t.origin.z)) > 0 else Transform3D(Basis().scaled(Vector3.ZERO), t.origin))
	for l in labels.get_children():
		l.visible = fog_at(Vector2(l.position.x, l.position.z - 0.28)) > 0
	if type_icons != null:
		for sp in type_icons.get_children():
			sp.visible = fog_at(Vector2(sp.position.x, sp.position.z)) > 0


func fog_at(p: Vector2) -> int:
	if mh == null or viewer < 0 or fog_vals.is_empty():
		return 2
	var i := mh.index_at(p)
	return fog_vals[i] if i >= 0 else 0


func height_at(p: Vector2) -> float:
	if mh != null:
		return mh.height_at(p)
	var i := clampi(int(round((p.x - om.origin.x) / om.step)), 0, om.nx - 1)
	var k := clampi(int(round((p.y - om.origin.y) / om.step)), 0, om.nz - 1)
	return heights[k * om.nx + i]


func _terrain_col(r: Dictionary) -> Color:
	var rt: String = r["rtype"]
	if FOREST.has(rt):
		return TERRAIN_COL["forest"]
	if HEIGHT_OF.has(rt):
		return TERRAIN_COL["hills"]
	if r["tag"] == "Rural":
		return TERRAIN_COL["farm"]
	if r["tag"] == "Maritime":
		return TERRAIN_COL["coast"]
	if r["kind"] in ["capital", "kingdom", "gp"] or r["tag"] in ["Mercantile", "Academic", "Pious", "Capital"]:
		return TERRAIN_COL["city"]
	return TERRAIN_COL["wild"]


# ------------------------------------------------------------------ props
## A sprite from the art sheets standing on the ground (billboarded around the vertical axis).
func _sprite(t: Texture2D, pos: Vector3, width: float) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.texture = t
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.shaded = false
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.pixel_size = width / float(t.get_width())
	sp.offset = Vector2(0, t.get_height() * 0.5)
	sp.position = pos
	return sp

func _toon(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.vertex_color_use_as_albedo = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m


func _multimesh(mesh: Mesh, xs: Array, mat_: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i][0])
		mm.set_instance_color(i, xs[i][1])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat_
	_fog_mm.append([mm, xs.map(func(x): return x[0])])
	return inst


func _build_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var trees: Array = []
	var peaks: Array = []
	for k in range(0, om.nz, 2):
		for i in range(0, om.nx, 2):
			var j := k * om.nx + i
			var id := om.ids[j]
			if id < 0 or id >= om.R or om.border[j] < 1.6 or om.coast[j] < 1.5:
				continue
			var r: Dictionary = state.regions[om.names[id]]
			var p := om.sample_pos(i, k) + Vector2(rng.randf_range(-0.15, 0.15), rng.randf_range(-0.15, 0.15))
			var pc: Vector2 = centroid.get(id, p)
			if p.distance_to(pc) < 0.45:
				continue          # keep the middle free for towns and armies
			var ter: String = sample_ter[j]
			var f: float = FOREST.get(r["rtype"], 0.05)
			if ter != "":
				f = {"forest": 0.5, "jungle": 0.6, "hills": 0.06, "marsh": 0.05}.get(ter, 0.02)
			if rng.randf() < f:
				var s := rng.randf_range(0.7, 1.25)
				trees.append([Transform3D(Basis().scaled(Vector3(s, s * rng.randf_range(0.9, 1.4), s)), Vector3(p.x, heights[j], p.y)),
					Color("#3f6b3a").lerp(Color("#5b7d3c"), rng.randf())])
			if (ter == "mountains" and rng.randf() < 0.45) or (ter == "" and r["rtype"] == "Mountain Pass" and rng.randf() < 0.22):
				var s2 := rng.randf_range(0.8, 1.5)
				peaks.append([Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s2, s2 * 1.2, s2)), Vector3(p.x, heights[j] - 0.05, p.y)),
					Color("#8d8a86").lerp(Color("#a69f92"), rng.randf())])
	var tree := CylinderMesh.new()
	tree.top_radius = 0.0
	tree.bottom_radius = 0.09
	tree.height = 0.26
	tree.radial_segments = 6
	tree.rings = 1
	var peak := CylinderMesh.new()
	peak.top_radius = 0.0
	peak.bottom_radius = 0.32
	peak.height = 0.45
	peak.radial_segments = 5
	peak.rings = 1
	var tree_tex: Array = ["pine cluster", "oak cluster"].map(func(n): return Art.tex("prop", n)).filter(func(t): return t != null)
	var peak_tex := Art.tex("prop", "mountain peak")
	if not tree_tex.is_empty():
		var holder := Node3D.new()
		world.add_child(holder)
		for i in range(0, trees.size(), 3):
			var o: Vector3 = trees[i][0].origin
			holder.add_child(_sprite(tree_tex[i % tree_tex.size()], o, 0.42))
		trees.clear()
	if peak_tex != null:
		var holder2 := Node3D.new()
		world.add_child(holder2)
		for i in range(0, peaks.size(), 2):
			holder2.add_child(_sprite(peak_tex, peaks[i][0].origin, 0.7))
		peaks.clear()
	if not trees.is_empty():
		world.add_child(_multimesh(tree, trees.map(func(x): return [x[0].translated(Vector3(0, 0.13, 0)), x[1]]), _toon(Color.WHITE)))
	if not peaks.is_empty():
		world.add_child(_multimesh(peak, peaks.map(func(x): return [x[0].translated(Vector3(0, 0.2, 0)), x[1]]), _toon(Color.WHITE)))


## Towns grow with the region: a few roofs per tier, more for cities and capitals.
func _build_houses() -> void:
	var xs: Array = []
	if settle_root == null:
		settle_root = Node3D.new()
		world.add_child(settle_root)
	for c in settle_root.get_children():
		c.queue_free()
	for hname in state.region_names:
		var r: Dictionary = state.regions[hname]
		var geo: String = r.get("geo", hname)
		var id: int = om.names.find(geo)
		if id < 0:
			continue
		var c_town: Vector2 = centroid.get(id, Vector2.ZERO)
		if not state.T.is_empty():
			var ts: Array = r["terr"].keys()
			ts.sort()
			if not ts.is_empty() and tcent.has(_slot_of_tid(ts[0])):
				c_town = tcent[_slot_of_tid(ts[0])]
		if r["owner"] >= 0 or r["kind"] in ["capital", "kingdom", "militarist", "gp"]:
			var civ: String = state.players[r["owner"]].civ if r["owner"] >= 0 else ""
			var st := Art.settlement(r, civ, r["far"])
			if st != null:
				settle_root.add_child(_sprite(st, Vector3(c_town.x, height_at(c_town), c_town.y), 0.5 + 0.12 * int(r["level"]) + (0.2 if r["kind"] == "capital" else 0.0)))
				continue
		var n: int = 0
		if r["kind"] == "capital":
			n = 7
		elif r["owner"] >= 0 or r["kind"] in ["kingdom", "gp", "militarist"]:
			n = int(r["level"]) * 2 - 1 + (3 if r["imps"].has("City") else 0)
		if n <= 0:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = id * 31 + 7
		var c: Vector2 = c_town
		var roof := Color("#9c4b36") if r["owner"] < 0 else state.players[r["owner"]].color.darkened(0.15)
		for h in n:
			var a := rng.randf() * TAU
			var d := 0.12 + 0.22 * sqrt(rng.randf()) * (1.0 + n / 8.0)
			var p := c + Vector2(cos(a), sin(a)) * d
			if om.id_at(p) != id or (not state.T.is_empty() and _holding_of_slot(om.slot_at(p)) != hname):
				continue
			var s := rng.randf_range(0.8, 1.2) * (1.5 if h == 0 and r["kind"] == "capital" else 1.0)
			xs.append([Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.6), s)), Vector3(p.x, height_at(p) + 0.04 * s, p.y)), roof])
	var box := BoxMesh.new()
	box.size = Vector3(0.09, 0.08, 0.12)
	if houses.multimesh == null:
		houses.material_override = _toon(Color.WHITE)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = box
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i][0])
		mm.set_instance_color(i, xs[i][1])
	houses.multimesh = mm
	_fog_houses = [mm, xs.map(func(x): return x[0])]
	_apply_fog_props()


## What each territory does, as a small inked emblem at its middle (Farmland = wheat, Mine = ingot, ...).
const TYPE_ICON := {"Farmland": "grain", "Pasture": "cavalry", "Mine": "steel", "Quarry": "works", "Mill Town": "works", "Market Town": "gold",
	"University Town": "renown", "Harbour": "ship", "Fishery": "ship", "Vineyard": "lux", "Plantation": "lux", "Garrison Town": "war",
	"Cathedral Town": "mages", "Prospect": "fuel", "Post Town": "move", "Capital": "vp"}
var type_icons: Node3D
## Armies stand on the map as painted tabletop miniatures (2D cut-outs facing the camera), fleets as ship paintings.
var minis := false


func _build_type_icons() -> void:
	type_icons = Node3D.new()
	world.add_child(type_icons)
	for sl in tcent:
		var tid: String = om.slot_tid[sl] if sl < om.slot_tid.size() else ""
		var ty: String = state.TTYPE.get(tid, "")
		if not TYPE_ICON.has(ty):
			continue
		var tex := FM.icon(TYPE_ICON[ty])
		if tex == null:
			continue
		var c: Vector2 = tcent[sl]
		var sp := _sprite(tex, Vector3(c.x, height_at(c) + 0.01, c.y), 0.3)
		sp.modulate = Color(1, 1, 1, 0.9)
		sp.set_meta("tid", tid)
		type_icons.add_child(sp)


func _build_labels() -> void:
	for id in om.R:
		var r: Dictionary = state.regions[om.names[id]]
		var l := Label3D.new()
		var nm: String = om.names[id]
		if nm.find("~") > 0:
			nm = nm.substr(0, nm.find("~"))
		l.text = nm if r["kind"] != "capital" else "★ " + nm
		l.font_size = 36
		l.pixel_size = 0.004
		l.outline_size = 10
		l.modulate = Color("#f4ead2")
		l.outline_modulate = Color("#2a1e14")
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		var c: Vector2 = centroid.get(id, Vector2.ZERO)
		l.position = Vector3(c.x, height_at(c) + 0.32, c.y + 0.28)
		labels.add_child(l)


# ------------------------------------------------------------------ state -> visuals
func _owner_col(r: Dictionary, ter: String = "") -> Color:
	var t: Color = _terrain_col(r) if ter == "" else T_COL.get(ter, Color.GRAY)
	if r["owner"] >= 0:
		return state.players[r["owner"]].color.lerp(t, 0.3)
	if r["kind"] in ["kingdom", "militarist"]:
		return t.lerp(Color("#8a8f99"), 0.45)
	if r["kind"] == "gp":
		return t.lerp(Color("#6d6460"), 0.55)
	return t


func _holding_of_slot(sl: int) -> String:
	var tid: String = om.slot_tid[sl]
	if tid != "" and state.T.has(tid):
		return state.T[tid]["h"]
	return ""


func highlight(targets: Dictionary, attacks: Dictionary, seas: Dictionary, selected: String) -> void:
	if state == null:
		return
	var N: int = om.slot_tid.size()
	for id in om.names.size():
		var n: String = om.names[id]
		var k: int = om.tsize[n]
		for j in k:
			var sl: int = om.tbase[n] + j
			var base: Color
			var hl := Color(0, 0, 0, 0)
			if om.is_sea[id]:
				base = FAR_SEA_COL if state.seas[n]["far"] else SEA_COL
				base.a = 1.0
				if seas.has(n):
					hl = Color("#ffe27a", 0.8)
				palette.set_pixel(sl, 0, base)
				palette.set_pixel(sl, 1, hl)
				palette.set_pixel(sl, 2, base)
				palette.set_pixel(sl, 3, Color(0, 0, 0, 0))
				continue
			var tid: String = om.slot_tid[sl]
			if _is_lake(tid):
				palette.set_pixel(sl, 0, Color(LAKE_COL, 1.0))
				palette.set_pixel(sl, 1, Color(0, 0, 0, 0))
				palette.set_pixel(sl, 2, LAKE_COL)
				palette.set_pixel(sl, 3, Color(0, 0, 0, 0))
				continue
			var hn: String = _holding_of_slot(sl) if tid != "" else n
			var r: Dictionary = state.regions[hn]
			base = _owner_col(r, state.TT.get(tid, ""))
			var tcol: Color = T_COL.get(state.TT.get(tid, ""), _terrain_col(r))
			palette.set_pixel(sl, 2, tcol)
			palette.set_pixel(sl, 3, Color(state.players[r["owner"]].color, 1.0) if r["owner"] >= 0 else (Color(0.55, 0.57, 0.62, 1.0) if r["kind"] in ["kingdom", "militarist", "gp"] else Color(0, 0, 0, 0)))
			base.a = 0.0
			if r["owner"] >= 0:
				hl = Color(state.players[r["owner"]].color.lightened(0.35), 0.55)
			if targets.has(hn):
				hl = Color("#ffe27a", 1.0)
			if attacks.has(hn):
				hl = Color("#e0412b", 1.0)
			if r["cut_off"]:
				hl = Color("#7a1f1f", 0.8)
			if hn == selected:
				hl = Color("#ffffff", 1.0)
			palette.set_pixel(sl, 0, base)
			palette.set_pixel(sl, 1, hl)
	palette.set_pixel(N, 0, Color(OCEAN_COL, 1.0))
	palette.set_pixel(N, 1, Color(0, 0, 0, 0))
	palette.set_pixel(N, 2, OCEAN_COL)
	palette.set_pixel(N, 3, Color(0, 0, 0, 0))
	palette_tex.update(palette)
	# rebuild towns and pieces only when the board itself changed
	var sig := str(state.turn) + "|" + str(state.log_lines.size()) + "|" + str(state.armies.size()) + "|" + str(state.fleets.size())
	if sig != _last_sig:
		_last_sig = sig
		_build_houses()
		_build_markers()


func _flag(col: Color, text: String, pos: Vector3, ship: bool, sprite: Texture2D = null) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	if sprite != null and minis:
		var sp := _sprite(sprite, Vector3.ZERO, 0.8 if not ship else 0.8)
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.no_depth_test = true
		sp.render_priority = 2
		sp.offset = Vector2(0, sprite.get_height() * 0.42)
		n.add_child(sp)
		# nation colour: a pennant on a pole beside the base, with the unit count
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.008
		pm.bottom_radius = 0.008
		pm.height = 0.5
		pole.mesh = pm
		pole.material_override = _toon(Color("#3b2c20"))
		pole.position = Vector3(0.38, 0.25, 0.0)
		n.add_child(pole)
		var pen := Sprite3D.new()
		pen.texture = _pennant_tex()
		pen.modulate = col
		pen.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		pen.pixel_size = 0.16 / 64.0
		pen.no_depth_test = true
		pen.render_priority = 3
		pen.position = Vector3(0.38 + 0.08, 0.44, 0.0)
		n.add_child(pen)
		var lb := Label3D.new()
		lb.text = text
		lb.font = FM.font("title")
		lb.font_size = 44
		lb.pixel_size = 0.004
		lb.outline_size = 14
		lb.modulate = Color("#f4ead2")
		lb.outline_modulate = Color("#2a1e14")
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.no_depth_test = true
		lb.render_priority = 4
		lb.position = Vector3(0.47, 0.44, 0.0)
		n.add_child(lb)
		return n
	if sprite != null:
		n.add_child(_sprite(sprite, Vector3.ZERO, 0.42 if not ship else 0.5))
		var tag := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.07
		tm.bottom_radius = 0.07
		tm.height = 0.02
		tag.mesh = tm
		var mt := _toon(col)
		mt.vertex_color_use_as_albedo = false
		tag.material_override = mt
		tag.position = Vector3(0.0, 0.01, 0.0)
		tag.scale = Vector3(2.2, 1, 2.2)
		n.add_child(tag)
		var lb := Label3D.new()
		lb.text = text
		lb.font_size = 40
		lb.pixel_size = 0.004
		lb.outline_size = 12
		lb.modulate = col.lightened(0.5)
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.no_depth_test = true
		lb.position = Vector3(0.2, 0.45, 0)
		n.add_child(lb)
		return n
	var m := _toon(col)
	m.vertex_color_use_as_albedo = false
	if ship:
		var hull := MeshInstance3D.new()
		var hb := BoxMesh.new()
		hb.size = Vector3(0.34, 0.07, 0.12)
		hull.mesh = hb
		hull.material_override = _toon(Color("#5b4030"))
		hull.position = Vector3(0, 0.04, 0)
		n.add_child(hull)
		var sail := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(0.16, 0.2, 0.015)
		sail.mesh = sb
		sail.material_override = m
		sail.position = Vector3(0, 0.2, 0)
		sail.rotation_degrees = Vector3(0, 90, 0)
		n.add_child(sail)
	else:
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.012
		pm.bottom_radius = 0.012
		pm.height = 0.42
		pole.mesh = pm
		pole.material_override = _toon(Color("#3b2c20"))
		pole.position = Vector3(0, 0.21, 0)
		n.add_child(pole)
		var flag := MeshInstance3D.new()
		var fb := BoxMesh.new()
		fb.size = Vector3(0.2, 0.13, 0.015)
		flag.mesh = fb
		flag.material_override = m
		flag.position = Vector3(0.1, 0.35, 0)
		n.add_child(flag)
		var base := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.08
		bm.bottom_radius = 0.1
		bm.height = 0.05
		base.mesh = bm
		base.material_override = m
		n.add_child(base)
	var l := Label3D.new()
	l.text = text
	l.font_size = 40
	l.pixel_size = 0.004
	l.outline_size = 12
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(0, 0.52, 0)
	n.add_child(l)
	return n


var _pennant: Texture2D
func _pennant_tex() -> Texture2D:
	if _pennant == null:
		var img := Image.create(64, 40, false, Image.FORMAT_RGBA8)
		for y in 40:
			for x in 64:
				var notch := x > 44 and absf(y - 20.0) < (x - 44) * 0.9
				var inside := y >= 2 and y <= 37 and x <= 62 and not notch
				var edge := inside and (y <= 4 or y >= 35 or x <= 2)
				img.set_pixel(x, y, Color(0.17, 0.14, 0.1) if edge else (Color.WHITE if inside else Color(0, 0, 0, 0)))
		_pennant = ImageTexture.create_from_image(img)
	return _pennant


func _slot_of_tid(tid: String) -> int:
	if tid == "" or not tid.contains("#"):
		return -1
	var parts := tid.split("#")
	if not om.tbase.has(parts[0]):
		return -1
	return int(om.tbase[parts[0]]) + int(parts[1])


func _build_markers() -> void:
	for c in markers.get_children():
		c.queue_free()
	for a in state.armies:
		if a["units"].is_empty():
			continue
		var c: Vector2
		var tsl := _slot_of_tid(a.get("ter", ""))
		if tsl >= 0 and tcent.has(tsl):
			c = tcent[tsl]
		else:
			var id: int = om.names.find(state.regions[a["reg"]].get("geo", a["reg"]) if state.regions.has(a["reg"]) else a["reg"])
			if id < 0:
				continue
			c = centroid[id] + Vector2(-0.3, 0.05)
		var ut: Texture2D = ArtMap.mini_for(a["units"]) if minis else (Art.tex("unit_token", a["units"][0]["t"]) if not a["units"].is_empty() else null)
		if a["owner"] != viewer and fog_at(c) < 2:
			continue
		markers.add_child(_flag(state.players[a["owner"]].color, str(a["units"].size()), Vector3(c.x, height_at(c), c.y), false, ut))
	var stack := {}
	for f in state.fleets:
		var id: int = om.names.find(f["sea"])
		if id < 0:
			continue
		var k: int = stack.get(id, 0)
		stack[id] = k + 1
		var c: Vector2 = centroid[id] + Vector2(0.45 * k, 0.0)
		var col: Color = Color("#202020") if f["owner"] < 0 else state.players[f["owner"]].color
		var stx: Texture2D = (ArtMap.ship(f["ships"][0]["t"]) if minis else Art.tex("ship_token", f["ships"][0]["t"])) if not f["ships"].is_empty() else null
		if f["owner"] != viewer and fog_at(c) < 2:
			continue
		markers.add_child(_flag(col, str(f["ships"].size()), Vector3(c.x, 0.0, c.y), true, stx))


# ------------------------------------------------------------------ camera and input
func _place_camera() -> void:
	var pr := deg_to_rad(pitch)
	var yr := deg_to_rad(yaw)
	var off := Vector3(sin(yr) * cos(pr), sin(pr), cos(yr) * cos(pr)) * dist
	cam.position = target + off
	cam.look_at(target, Vector3.UP)
	if labels:
		labels.visible = dist < 18.0


func _process(delta: float) -> void:
	if cam == null or not is_visible_in_tree():
		return
	var mv := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): mv.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): mv.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): mv.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): mv.y += 1
	var turn := 0.0
	if Input.is_key_pressed(KEY_Q): turn -= 1
	if Input.is_key_pressed(KEY_E): turn += 1
	if mv != Vector2.ZERO or turn != 0.0:
		_pan(mv * delta * dist * 0.8)
		yaw += turn * delta * 70.0
		_place_camera()


func _pan(d: Vector2) -> void:
	var yr := deg_to_rad(yaw)
	var right := Vector3(cos(yr), 0, -sin(yr))
	var fwd := Vector3(sin(yr), 0, cos(yr))
	target += right * d.x + fwd * d.y
	var lo := om.origin
	var hi := om.origin + Vector2(om.nx, om.nz) * om.step
	target.x = clampf(target.x, lo.x, hi.x)
	target.z = clampf(target.z, lo.y, hi.y)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			dist = maxf(dist * 0.9, 3.0)
			_place_camera()
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			dist = minf(dist * 1.1, 60.0)
			_place_camera()
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_press = ev.position
			elif ev.position.distance_to(_press) < 6.0:
				_click(ev.position)
	elif ev is InputEventMouseMotion:
		if ev.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			if ev.alt_pressed:
				yaw -= ev.relative.x * 0.3
				pitch = clampf(pitch + ev.relative.y * 0.2, 30.0, 85.0)
			else:
				_pan(-ev.relative * dist * 0.0016)
			_place_camera()


func pick(screen: Vector2) -> int:
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	if absf(d.y) < 1e-4:
		return -1
	# march along the ray so hills are picked where they are drawn
	var t := (0.1 - o.y) / d.y
	for _i in 6:
		var p := o + d * t
		var h := height_at(Vector2(p.x, p.z))
		t = (h - o.y) / d.y
	var hit := o + d * t
	_last_hit = Vector2(hit.x, hit.z)
	if mh != null:
		var i := mh.index_at(_last_hit)
		return mh.rid[i] if i >= 0 else -1
	return om.id_at(_last_hit)


func _click(screen: Vector2) -> void:
	var id := pick(screen)
	if id < 0:
		return
	if om.is_sea[id]:
		sea_clicked.emit(om.names[id])
	elif not state.T.is_empty():
		var h := _holding_of_slot(mh.slot[mh.index_at(_last_hit)] if mh != null and mh.index_at(_last_hit) >= 0 else om.slot_at(_last_hit))
		if h != "":
			region_clicked.emit(h)
	else:
		region_clicked.emit(om.names[id])


## Map look: 0 cel-shaded, 1 antique atlas, 2 watercolour, 3 flat board game, 4 relief + border ribbons, 5 night.
func set_style(i: int) -> void:
	mat.set_shader_parameter("style", i)
	if i == 6:
		_woodify(self)
	if i == 7:
		_inkify(self)
		for l in labels.get_children():
			l.font = FM.font("italic")
			l.font_size = 44
			l.modulate = Color("#2b2418")
			l.outline_modulate = Color("#efe6d2")
		var env: WorldEnvironment = world.get_child(0)
		env.environment.background_color = Color("#d9d3c4")


## Field-manual look: pieces turn into muted, paper-toned painted miniatures.
func _inkify(n: Node) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D and c.material_override is StandardMaterial3D and c != self:
			var m: StandardMaterial3D = c.material_override.duplicate()
			var a := m.albedo_color
			var g := (a.r + a.g + a.b) / 3.0
			m.albedo_color = Color(a.r, a.g, a.b).lerp(Color(g, g, g), 0.25).lerp(Color("#efe6d2"), 0.3)
			m.roughness = 1.0
			c.material_override = m
		_inkify(c)


## Euro look: every piece turned wooden (grain texture, soft satin light) — cubes, discs, cones.
func _woodify(n: Node) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D and c.material_override is StandardMaterial3D and c != self:
			var m: StandardMaterial3D = c.material_override.duplicate()
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
			m.roughness = 0.55
			m.albedo_texture = _wood_tex()
			m.uv1_triplanar = true
			m.uv1_scale = Vector3(6, 6, 6)
			c.material_override = m
		_woodify(c)


var _wood: Texture2D
func _wood_tex() -> Texture2D:
	if _wood == null:
		var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
		var nz := FastNoiseLite.new()
		nz.frequency = 0.05
		for y in 128:
			for x in 128:
				var g := 0.5 + 0.5 * sin(x * 0.35 + 6.0 * nz.get_noise_2d(x * 0.3, y * 2.0))
				var v := 0.62 + 0.38 * g
				img.set_pixel(x, y, Color(v, v * 0.97, v * 0.93))
		_wood = ImageTexture.create_from_image(img)
	return _wood


## Show another state of the same map (the sim viewer swaps snapshots in and out).
func show_state(s: GameState, selected: String = "") -> void:
	state = s
	update_fog()
	build_roads()
	_last_sig = ""
	highlight({}, {}, {}, selected)


# ------------------------------------------------------------------ roads and rails
var roads_mi: MeshInstance3D
const ROAD_COL := Color("#6b4a2a")
const RAIL_COL := Color("#2b2418")


## Inked roads (dashed brown) and rails (black with ties) between neighbouring road mini-hexes. Hidden in fog.
func build_roads() -> void:
	if roads_mi == null:
		roads_mi = MeshInstance3D.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		roads_mi.material_override = m
		world.add_child(roads_mi)
	if mh == null or state == null or state.mhex == null or (state.road.is_empty() and state.rail.is_empty()):
		roads_mi.mesh = null
		return
	var smh: MiniHex = state.mhex
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for pass_rail in [false, true]:
		var net: Dictionary = state.rail if pass_rail else state.road
		var done := {}
		for si in net:
			var i: int = mh.index.get(smh.keys[si], -1)
			if i < 0 or (viewer >= 0 and fog_vals.size() > i and fog_vals[i] == 0):
				continue
			for nb in MiniHex.neighbours(smh.keys[si]):
				var sj: int = smh.index.get(nb, -1)
				if sj < 0 or not net.has(sj):
					continue
				var key := Vector2i(mini(si, sj), maxi(si, sj))
				if done.has(key):
					continue
				done[key] = true
				var j: int = mh.index.get(nb, -1)
				if j < 0:
					continue
				var a: Vector2 = mh.centre[i]
				var b: Vector2 = mh.centre[j]
				var ha := mh.height(i) + 0.006
				var hb := mh.height(j) + 0.006
				var worn := int(net[si]) + int(net[sj])
				var col: Color = RAIL_COL if pass_rail else ROAD_COL
				col.a = 0.9 - 0.18 * worn
				if pass_rail:
					_seg(st, a, b, ha, hb, 0.018, col)
					var dirv := (b - a).normalized()
					var perp := Vector2(-dirv.y, dirv.x)
					for k in 3:
						var t := (k + 0.5) / 3.0
						var p := a.lerp(b, t)
						var hp := lerpf(ha, hb, t) + 0.001
						_seg(st, p - perp * 0.035, p + perp * 0.035, hp, hp, 0.012, col)
				else:
					# dashed: two dashes per step
					for k in 2:
						var t0 := k * 0.5 + 0.06
						var t1 := k * 0.5 + 0.38
						_seg(st, a.lerp(b, t0), a.lerp(b, t1), lerpf(ha, hb, t0), lerpf(ha, hb, t1), 0.03, col)
				n += 1
	roads_mi.mesh = st.commit() if n > 0 else null


func _seg(st: SurfaceTool, a: Vector2, b: Vector2, ha: float, hb: float, w: float, col: Color) -> void:
	var d := b - a
	if d.length() < 0.0001:
		return
	var p := Vector2(-d.y, d.x).normalized() * (w * 0.5)
	var v := [Vector3(a.x + p.x, ha, a.y + p.y), Vector3(a.x - p.x, ha, a.y - p.y), Vector3(b.x - p.x, hb, b.y - p.y),
		Vector3(a.x + p.x, ha, a.y + p.y), Vector3(b.x - p.x, hb, b.y - p.y), Vector3(b.x + p.x, hb, b.y + p.y)]
	for x in v:
		st.set_color(col)
		st.add_vertex(x)


## Frame a region (used by the UI's "find" buttons).
func focus(name: String) -> void:
	if state.regions.has(name):
		name = state.regions[name].get("geo", name)
	var id: int = om.names.find(name)
	if id >= 0:
		var c: Vector2 = centroid[id]
		target = Vector3(c.x, 0, c.y)
		_place_camera()
