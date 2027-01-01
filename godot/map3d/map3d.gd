## The 3D map: organic puzzle-piece regions over the hex rules, cel-shaded, with props, armies and fleets.
## Drop-in for MapView: same signals, plus setup(state) and highlight(...).
## Camera: wheel zooms, right or middle drag pans, Q/E (or drag with Alt) turns, WASD/arrows pan. `bird` looks straight down.
## From afar (plan01) the ink map turns into a plain political map, and plan_marks.gd draws crests and flags over it.
class_name Map3D
extends Control

signal region_clicked(name: String)
signal sea_clicked(name: String)

const Shapes := preload("res://ui/region_map.gd")
const Tiles := preload("res://map3d/tiles/terrain_tiles.gd")
const UnitBodies := preload("res://map3d/pieces/unit_bodies.gd")
const ShipBodies := preload("res://map3d/pieces/ship_bodies.gd")
const Structures := preload("res://map3d/structures/structures.gd")
const ArmyModel := preload("res://map3d/pieces/army_model.gd")
const Lighting := preload("res://map3d/fx/lighting.gd")
const Materials := preload("res://map3d/fx/materials.gd")
const Relief := preload("res://map3d/relief.gd")
const Ridges := preload("res://map3d/ridges.gd")
const Ribbons := preload("res://map3d/tiles/road_ribbons.gd")
const InkLook := preload("res://map3d/ink/ink_look.gd")
const FlowTerrain := preload("res://map3d/ink/flow_terrain.gd")
const Names := preload("res://ui/names.gd")
const Developments := preload("res://core/v4/developments.gd")
const Icons := preload("res://ui/icons.gd")
const PlanMarks := preload("res://map3d/plan_marks.gd")
## the land of a free city: a neutral of its own, apart from the old kingdoms' grey
const CITY_COL := Color("#6f3f66")
const YieldMarks := preload("res://map3d/yield_marks.gd")
const RealmMarks := preload("res://map3d/realm_marks.gd")
const Traffic := preload("res://map3d/traffic.gd")
const Feedback := preload("res://map3d/fx/feedback.gd")
const RoundPlay := preload("res://map3d/round_play.gd")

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
var pitch := 58.0                 # follows the zoom arc while auto_pitch is on
var auto_pitch := true
var pitch_bias := 0.0             # Alt-drag tilt, added to the arc
var bird := false                 # straight down at any zoom, instead of the slanting view
var _bird01 := 0.0                # how far the camera has swung over
var marks: PlanMarks
var yields: YieldMarks           # what each territory and region gives, when switched on
var _plan := -1.0                 # plan01() as last given to the materials
var zoom_goal := 0.0              # wheel target distance; 0 when not zooming
var _zoom_anchor := Vector3.ZERO  # ground point the zoom closes in on
var _press := Vector2.ZERO
var _dragging := false
## Emitted while `hover_hexes` is on, when the pointer reaches another mini-hex (grid key, or NO_HEX).
signal hex_hovered(key: Vector2i)
signal hex_clicked(key: Vector2i)      # just before region_clicked / sea_clicked
const NO_HEX := Vector2i(-9999, -9999)
var hover_hexes := false
var keys_on := true               # WASD and QE move the camera; off while a menu covers the map
var _hover_hex := NO_HEX
var _range := {}
var _path_mi: MeshInstance3D
var _range_mi: MeshInstance3D
var _cover_mi: MeshInstance3D
var _route: Array[Vector2] = []      # the last way drawn: an army that goes there follows it
var _held := false                # the left button went down on the map itself, not on a card or a panel

const DIST_MIN := 2.2
const DIST_MAX := 45.0
const ZOOM_STEP := 1.07           # distance ratio per wheel notch
const PITCH_LOW := 24.0           # closest zoom: looking across the ground
const PITCH_HIGH := 78.0          # farthest zoom: near bird's eye
const PLAN_FROM := 17.0           # camera distance where the map begins to turn into a plan ...
const TOWNS_GONE := 0.12          # share of the way at which the last roofs are under
const PLAN_FULL := 25.0           # ... and where it is one
var _last_sig := ""
var _last_hit := Vector2.ZERO


## > 0 draws the map as small hexes of this radius (the default look): raised and lowered by height level,
## only territory and region outlines drawn. 0 = the old smooth organic map.
var minihex := 0.19
## The ink-and-watercolour map (map3d/ink): ground that flows across the hexes. false = the stepped hex tiles.
## Set before setup().
var ink := true
var flow = null
var _sun: DirectionalLight3D
var _road_sig := 0
var mh: MiniHex = null
## Whose fog of war to show (-1 = none). Armies and fleets outside that player's sight are hidden.
var viewer := -1
var fog_img: Image
var fog_tex: ImageTexture
var fog_vals := PackedByteArray()
var _fog_mm: Array = []           # [MultiMesh, original transforms] for trees and peaks
var _fog_houses: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and flow != null:
		flow.close()
		flow.mh = null         # the two hold each other, and would stay behind with all their meshes
		if mh != null:
			mh.flow = null
	if what == NOTIFICATION_RESIZED:
		_fit_picture()
		wake()


## The 3D picture is drawn in real screen pixels. (A SubViewportContainer would use the interface's 1600x900 units and
## blow the picture up to the window, which makes every line jagged.)
func _fit_picture() -> void:
	if vp == null or not is_inside_tree():
		return
	var k := clampf(get_viewport().get_screen_transform().get_scale().x, 1.0, 2.0)
	vp.size = Vector2i((size * k).round()).max(Vector2i.ONE * 2)
	vp.size_2d_override = Vector2i(size.round()).max(Vector2i.ONE * 2)      # the camera's screen points stay in interface units
	queue_redraw()


func _draw() -> void:
	if vp != null:
		draw_texture_rect(vp.get_texture(), Rect2(Vector2.ZERO, size), false)


## The player's graphics settings (the App autoload, where there is one).
func _msaa() -> Viewport.MSAA:
	var app: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("App")
	var aa: int = 4 if app == null else int(app.settings.get("aa", 4))
	return Viewport.MSAA_DISABLED if aa == 0 else (Viewport.MSAA_2X if aa == 2 else Viewport.MSAA_4X)


## Take up changed graphics settings on a map that is already drawn.
func apply_graphics() -> void:
	vp.msaa_3d = _msaa()
	if ink:
		InkLook.update(_sun, dist)
		InkLook.set_grain(world)
	else:
		_sun.shadow_enabled = InkLook.shadows


## The slow part of setup(): the land worked out and its meshes made. Touches no scene tree, so App can run it on a
## thread of its own while a loading screen shows; setup() does it if nobody has.
var _prepared: GameState = null
func prepare(s: GameState) -> void:
	state = s
	ink = ink and minihex > 0.0
	ArmyModel.figures = "ww1" if ink else "line"
	om.minihex = minihex
	om.build(s, s.world_seed)
	if minihex > 0.0:
		mh = MiniHex.new()
		mh.build(om, s, minihex)
		if ink:
			_build_flow()
		print("minihex: ", mh.keys.size(), " hexes; per territory ", mh.territory_sizes())
	centroid = om.centroids()
	tcent = om.slot_centroids()
	sample_ter.resize(om.nx * om.nz)
	for j in om.nx * om.nz:
		var sl := om.slots[j]
		var tid: String = om.slot_tid[sl] if sl < om.slot_tid.size() else ""
		sample_ter[j] = ("lake" if _is_lake(tid) else state.TT.get(tid, "")) if tid != "" else ""
	_prepared = s


func setup(s: GameState) -> void:
	if _prepared != s:
		prepare(s)
	state = s
	Names.civs = s.players.map(func(q): return q.civ)
	vp = SubViewport.new()
	vp.msaa_3d = _msaa()
	vp.handle_input_locally = false
	vp.size_2d_override_stretch = true
	add_child(vp)
	_fit_picture()
	get_window().size_changed.connect(_fit_picture)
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
	_sun = sun
	if ink:
		InkLook.apply(world, env.environment, sun)
	else:
		Lighting.apply(world, env.environment, sun)
	cam = Camera3D.new()
	cam.fov = 40
	cam.near = 0.1
	world.add_child(cam)
	if flow != null:
		world.add_child(flow.root)
	if mh == null:
		_build_ground()
		_build_props()
	elif ink:
		_add_overlay()
		marks = PlanMarks.new()
		marks.map = self
		add_child(marks)
		yields = YieldMarks.new()
		yields.map = self
		add_child(yields)
	else:
		_build_sheet()
	houses = MultiMeshInstance3D.new()
	world.add_child(houses)
	markers = Node3D.new()
	world.add_child(markers)
	_replay.map = self
	add_child(_replay)
	labels = Node3D.new()
	world.add_child(labels)
	_build_labels()
	if mh == null:
		_build_type_icons()
	var cap: Dictionary = s.regions.get("P%d Capital" % 0, {})
	var mid := Vector2(om.nx, om.nz) * om.step * 0.5 + om.origin
	Feedback.warm(cam, Vector3(0, 0, -1))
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
	if mh == null:
		mat.set_shader_parameter("fog_on", 0)
		return
	fog_vals = mh.fog(state, viewer) if viewer >= 0 else PackedByteArray()
	_fog_next = PackedByteArray()
	_seen_from = _places()
	_apply_fog_props()


# ------------------------------------------------------------------ fog that lifts as armies and ships move
const FOG_STEP := 0.05                   # seconds a ring of hexes takes to clear
var _fog_next := PackedByteArray()       # what fog_vals is on its way to; empty when it is there
var _fog_wait := 0.0
var _seen_from := 0


## Changes when any army or fleet stands somewhere else, or covers other hexes.
func _places() -> int:
	return hash([state.armies.map(func(a): return [a["id"], a["ter"] if a.has("ter") else "", a.get("hex"), a.get("cover"), a["units"].size(), a.get("order")]),
		state.fleets.map(func(f): return [f["id"], f["sea"], f["ships"].size()])])


## Something moved: work out the new sight, and let _lift_fog show it.
func _follow_fog() -> void:
	var now := _places()
	if now == _seen_from:
		return
	_seen_from = now
	if viewer < 0:
		return
	if not ink:
		update_fog()
		return
	_fog_next = mh.fog(state, viewer)
	_fog_wait = 0.0


## Each frame: the fog draws back round the pieces on the march, then ring by ring for what is left.
func _lift_fog(delta: float) -> void:
	if _fog_next.is_empty():
		return
	_fog_wait -= delta
	if _fog_wait > 0.0:
		return
	_fog_wait = FOG_STEP
	var left: Array = []
	for i in _fog_next.size():
		if _fog_next[i] > fog_vals[i]:
			left.append(i)
	var walkers: Array = []
	for id in _army_nodes:
		if _army_nodes[id].visible and _army_nodes[id].is_marching():
			walkers.append(mh.keys[maxi(0, mh.index_at(Vector2(_army_nodes[id].position.x, _army_nodes[id].position.z)))])
	var clear := {}
	for i in left:
		if walkers.is_empty():
			for nb in MiniHex.neighbours(mh.keys[i]):
				var j: int = mh.index.get(nb, -1)
				if j >= 0 and fog_vals[j] == 2:
					clear[i] = _fog_next[i]
					break
		else:
			for k in walkers:
				if _grid_spot(k).distance_to(_grid_spot(mh.keys[i])) < mh.r * 1.7320508 * 2.6:
					clear[i] = _fog_next[i]
					break
	if clear.is_empty() and not walkers.is_empty():
		return
	for i in clear:
		fog_vals[i] = clear[i]
	if not clear.is_empty() and clear.size() < left.size():
		flow.lift_fog(clear)
		return
	# all is told: the land left behind falls out of sight, and what stands on the new land appears
	fog_vals = _fog_next
	_fog_next = PackedByteArray()
	var all := {}
	for i in fog_vals.size():
		all[i] = fog_vals[i]
	flow.lift_fog(all)
	_apply_fog_props()
	_build_structures()
	_build_markers()


## Props, houses and labels in unexplored land are hidden (they would give the map away).
func _apply_fog_props() -> void:
	if mh == null:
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
	_fade_grid()
	for l in labels.get_children():
		l.set_meta("known", fog_at(Vector2(l.position.x, l.position.z - 0.28)) > 0)
	_name_visibility()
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
		var hi := mh.index_at(p)
		return maxf(mh.height_at(p), 0.0) if hi >= 0 else 0.0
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
	if r["kind"] in ["capital", "kingdom", "city", "gp"] or r["tag"] in ["Mercantile", "Academic", "Pious", "Capital"]:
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
		if r["owner"] >= 0 or r["kind"] in ["capital", "kingdom", "city", "militarist", "gp"]:
			var civ: String = state.players[r["owner"]].civ if r["owner"] >= 0 else ""
			var st := Art.settlement(r, civ, r["far"])
			if st != null:
				settle_root.add_child(_sprite(st, Vector3(c_town.x, height_at(c_town), c_town.y), 0.5 + 0.12 * int(r["level"]) + (0.2 if r["kind"] == "capital" else 0.0)))
				continue
		var n: int = 0
		if r["kind"] == "capital":
			n = 7
		elif r["owner"] >= 0 or r["kind"] in ["kingdom", "city", "gp", "militarist"]:
			n = int(r["level"]) * 2 - 1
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
	"University Town": "reputation", "Harbour": "ship", "Fishery": "ship", "Vineyard": "lux", "Plantation": "lux", "Garrison Town": "war",
	"Cathedral Town": "mages", "Prospect": "fuel", "Post Town": "move", "Capital": "vp", "Foundry": "steel", "Forest": "fuel"}
var type_icons: Node3D
## Armies stand on the map as painted tabletop miniatures (2D cut-outs facing the camera), fleets as ship paintings.
var minis := false


func _build_type_icons() -> void:
	type_icons = Node3D.new()
	world.add_child(type_icons)
	for sl in tcent:
		var tid: String = om.slot_tid[sl] if sl < om.slot_tid.size() else ""
		var ty: String = Developments.look(state, tid)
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
	var cities := {}          # region -> its free city's seat
	for seat in state.cities:
		cities[state.T[seat]["geo"]] = seat
	for id in om.R:
		var r: Dictionary = state.regions[om.names[id]]
		var l := Label3D.new()
		var nm: String = Names.place(om.names[id])
		l.text = nm if r["kind"] != "capital" else "★ " + nm
		l.font_size = 36
		l.pixel_size = 0.004
		# names lie over everything on the ground: the trees are see-through pictures drawn in the same pass
		l.outline_size = 22
		l.outline_render_priority = 1
		l.render_priority = 2
		l.modulate = Color("#f4ead2")
		l.outline_modulate = Color("#2a1e14")
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		var c: Vector2 = centroid.get(id, Vector2.ZERO)
		# a free city is named over its own walls, and as a capital is, from any distance
		var seat: String = cities.get(om.names[id], "")
		if seat != "":
			l.text = "◆ " + Names.kingdom(state.cities[seat]).trim_prefix("the ")
			c = tcent.get(_slot_of_tid(seat), c)
		l.position = Vector3(c.x, height_at(c) + 0.32, c.y + 0.28)
		labels.add_child(l)


# ------------------------------------------------------------------ state -> visuals
func _owner_col(r: Dictionary, ter: String = "") -> Color:
	var t: Color = _terrain_col(r) if ter == "" else T_COL.get(ter, Color.GRAY)
	if r["owner"] >= 0:
		return state.players[r["owner"]].color.lerp(t, 0.3)
	if r["kind"] in ["kingdom", "militarist"]:
		return t.lerp(Color("#8a8f99"), 0.45)
	if r["kind"] == "city":
		return t.lerp(CITY_COL, 0.55)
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
	if mh != null:
		_follow_fog()
	if ink:
		_show_ink(targets, attacks, seas, selected)
		return
	if mh != null:
		_show_board(targets, attacks, selected)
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
			palette.set_pixel(sl, 3, Color(state.players[r["owner"]].color, 1.0) if r["owner"] >= 0 else (Color(0.55, 0.57, 0.62, 1.0) if r["kind"] in ["kingdom", "militarist", "gp"] else (CITY_COL if r["kind"] == "city" else Color(0, 0, 0, 0))))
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


# ------------------------------------------------------------------ mini-hex board: tiles, structures, armies
var tile_root: Node3D
var structure_root: Node3D
var border_mi: MeshInstance3D
var road_ribbons: MeshInstance3D
var _names_near := true
var overlay2d: Control
var river_ribbons: MeshInstance3D
var _shade := {}              # territory -> brightness, so that neighbours differ
var _tile_params := {}
var _tile_sig := 0
var ridge_mi: MeshInstance3D    # elevation mode: the mountain ranges
var _ridge_sig := 0
var _clear := {}               # hexes with a road, rail, structure or army
var _tile_mat: ShaderMaterial
var _terrain_sig := 0          # hash of state.TT and TTYPE: a drain or a development changes them
var _paint_sig := 0
var _items: Array = []
var _army_nodes := {}             # army id -> piece
var chosen_army = -1              # the id of the army in hand: it alone has a flag and a line round its men
var _fleet_nodes := {}             # fleet id -> piece


func _add_overlay() -> void:
	overlay2d = Control.new()
	overlay2d.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay2d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay2d)


# ------------------------------------------------------------------ the ink map
## Per-hex heights from geography (relief.gd), then the flowing ground. From here on mh.centre holds where each hex's
## middle is drawn, and mh.index_at / height_at follow the drawn ground.
func _build_flow() -> void:
	flow = FlowTerrain.new(mh.r, state.world_seed)
	var heights: PackedFloat32Array = Relief.build(mh, state)["hex"]
	var level_hexes: Array = []
	for t in mh.hexes_of:
		var i := Structures.army_hex(mh, t)
		if i >= 0:
			level_hexes.append(i)
		for it in Structures.layout(state, mh, t):
			if not level_hexes.has(it["hex_index"]):
				level_hexes.append(it["hex_index"])
	flow.setup(mh, state, heights, Rect2(om.origin, Vector2(om.nx, om.nz) * om.step), level_hexes)
	print("flow terrain: ", flow.tallies)
	_raw_centre = mh.centre.duplicate()
	for i in mh.keys.size():
		mh.centre[i] = flow.unwarp(mh.centre[i])
	mh.sites.clear()                      # worked out from the centres
	mh.quays.clear()
	mh.flow = flow


var _raw_centre := PackedVector2Array()
var _structure_mat: ShaderMaterial = InkLook.prop({"body": 0.6, "mute": 0.1, "by_ruler": 1.0})


func _refresh_flow() -> void:
	var drawn := mh.centre
	mh.flow = null
	mh.centre = _raw_centre
	mh.refresh_terrain(state)
	var heights: PackedFloat32Array = Relief.build(mh, state)["hex"]
	mh.centre = drawn
	mh.flow = flow
	flow.refresh(state, heights)


## Strengths: a wash of the owner's colour, or a stronger one for what the player is choosing.
func _show_ink(targets: Dictionary, attacks: Dictionary, seas: Dictionary, selected: String) -> void:
	var tsig := hash(state.TT)            # the ground's shape goes by the terrain alone, not by what stands on it
	if tsig != _terrain_sig:
		if _terrain_sig != 0:
			_refresh_flow()
			_reseat()
		_terrain_sig = tsig
		_last_sig = ""
	var sig := str(state.turn) + "|" + str(state.log_lines.size()) + "|" + str(state.armies.size()) + "|" + str(state.fleets.size()) + "|" + str(viewer) + "|" + str(_places()) + "|" + str(hash([state.TTYPE, state.occ, state.restless, state.trade, state.people, state.projects]))
	var rebuilt := sig != _last_sig
	if rebuilt:
		_last_sig = sig
		_clear = _layout_items()
		var rsig := hash([state.road, state.rail, state.road_links, state.rail_links])
		if rsig != _road_sig:
			_road_sig = rsig
			flow.draw_lines_later(state)
		_build_structures()
		_build_markers()
	var tint := {}
	for hn in state.region_names:
		var r: Dictionary = state.regions[hn]
		if r["owner"] >= 0:
			tint[hn] = [state.players[r["owner"]].color, 0.75]
		elif r["kind"] in ["kingdom", "militarist", "gp"]:
			tint[hn] = [Color("#8c8f96"), 0.35]
		elif r["kind"] == "city":
			tint[hn] = [CITY_COL, 0.8]
		if r["cut_off"]:
			tint[hn] = [Color("#7a1f1f"), 0.9]
		if targets.has(hn):
			tint[hn] = [Color("#f2c63c"), 1.0]
		if attacks.has(hn):
			tint[hn] = [Color("#d0402c"), 1.0]
	var sea_tint := {}
	for n in seas:
		var id: int = om.names.find(n)
		if id >= 0:
			sea_tint[id] = [Color("#f2c63c"), 1.0]
	var realm_said: Dictionary = realm_paint.call() if realm_paint.is_valid() else {}
	var paint := hash([tint, sea_tint, fog_vals, realm_said])
	if paint == _paint_sig and not rebuilt:
		return
	_paint_sig = paint
	var by_terr := {}
	var holding := {}
	for t in state.T:
		var h: String = state.T[t]["h"]
		holding[t] = h
		if tint.has(h):
			by_terr[t] = tint[h]
	if realm_paint.is_valid():
		by_terr = realm_said["wash"]
		for t in state.T:
			var h: String = state.T[t]["h"]
			if targets.has(h) or attacks.has(h):
				by_terr[t] = tint[h]
	flow.paint(by_terr, fog_vals, _clear, holding, sea_tint)
	if realm_paint.is_valid():
		flow.pattern(realm_said["over"], realm_said["lens"])
	_light()        # the numbers of the regions may have changed


func _build_sheet() -> void:
	var size_ := Vector2(om.nx, om.nz) * om.step
	Materials.set_map_rect(om.origin, size_)
	world.add_child(Materials.paper_sheet())
	_tile_params = Materials.shore_texture(func(p): var i := mh.index_at(p); return i >= 0 and mh.water[i] == 0, om.origin, size_)
	border_mi = MeshInstance3D.new()
	border_mi.material_override = Materials.ink()
	border_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(border_mi)
	_add_overlay()
	road_ribbons = MeshInstance3D.new()
	road_ribbons.material_override = Materials.ink()
	road_ribbons.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(road_ribbons)
	river_ribbons = MeshInstance3D.new()
	river_ribbons.material_override = Materials.ink()
	river_ribbons.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(river_ribbons)


func _show_board(targets: Dictionary, attacks: Dictionary, selected: String) -> void:
	var sig := str(state.turn) + "|" + str(state.log_lines.size()) + "|" + str(state.armies.size()) + "|" + str(state.fleets.size()) + "|" + str(viewer) + "|" + str(_places())
	# drained marshes and developed wilds change terrain without a turn or log change: rebuild the board then
	var tsig := hash([state.TT, state.TTYPE])
	if tsig != _terrain_sig:
		_terrain_sig = tsig
		if mh != null:
			mh.refresh_terrain(state)
			mh.surface = Relief.build(mh, state) if mh.smooth else {}
			_reseat()
		_ridge_sig = 0
		_last_sig = ""
	var rebuilt := sig != _last_sig
	if rebuilt:
		_last_sig = sig
		_rebuild_board()
		_build_markers()
	elif mh != null:
		_draw_signs()            # a claim's flag comes with the order

	# owner tint, with the UI's highlights painted over it
	var tint := {}                # holding -> colour
	for hn in state.region_names:
		var r: Dictionary = state.regions[hn]
		var col := Color.BLACK
		if r["owner"] >= 0:
			col = state.players[r["owner"]].color
		elif r["kind"] in ["kingdom", "militarist", "gp"]:
			col = Color("#8c8f96")
		elif r["kind"] == "city":
			col = CITY_COL
		if r["cut_off"]:
			col = Color("#7a1f1f")
		if targets.has(hn):
			col = Color("#ffe27a")
		if attacks.has(hn):
			col = Color("#e0412b")
		if hn == selected:
			col = Color("#ffc21a")
		tint[hn] = col
	var paint := hash([tint, fog_vals])
	if paint == _paint_sig and not rebuilt:
		return
	_paint_sig = paint
	var owners := {}
	for i in mh.keys.size():
		var t: String = mh.tid[i]
		if t != "" and state.T.has(t):
			owners[i] = tint.get(state.T[t]["h"], Color.BLACK)
	Tiles.update_instances(tile_root, fog_vals, owners)
	_shade_territories()
	_build_ridges(owners)
	border_mi.mesh = Tiles.border_mesh(mh, state, fog_vals)


const SHADES := [1.0, 0.86, 1.12, 0.93, 1.06, 0.8]

## Each territory gets a shade of its own (of the owner's colour, or of the bare ground) unlike its neighbours'.
func _shade_territories() -> void:
	if _shade.is_empty():
		var next := {}
		for i in mh.keys.size():
			var t: String = mh.tid[i]
			if t == "":
				continue
			if not next.has(t):
				next[t] = {}
			for nb in MiniHex.neighbours(mh.keys[i]):
				var j: int = mh.index.get(nb, -1)
				if j >= 0 and mh.tid[j] != "" and mh.tid[j] != t:
					next[t][mh.tid[j]] = true
		var names: Array = next.keys()
		names.sort()
		var pick := {}
		for t in names:
			var used := {}
			for u in next[t]:
				if pick.has(u):
					used[pick[u]] = true
			var k := 0
			while used.has(k) and k < SHADES.size() - 1:
				k += 1
			pick[t] = k
			_shade[t] = SHADES[k]
	for mi in tile_root.get_children():
		var hexes: PackedInt32Array = mi.get_meta("hexes")
		for n in hexes.size():
			var v: float = _shade.get(mh.tid[hexes[n]], 1.0)
			mi.multimesh.set_instance_color(n, Color(v, v, v))


## Switch between stepped territories and the smooth elevation prototype.
func set_smooth_terrain(on: bool) -> void:
	if mh == null or ink or mh.smooth == on:
		return
	if on and mh.surface.is_empty():
		mh.surface = Relief.build(mh, state)
	mh.smooth = on
	_tile_sig = -1
	_last_sig = ""
	_paint_sig = -1
	_ridge_sig = 0
	_reseat()


## Things placed once (names, signs, pieces) move to the new ground.
func _reseat() -> void:
	_corner_y.clear()
	if labels != null:
		for l in labels.get_children():
			l.position.y = height_at(Vector2(l.position.x, l.position.z - 0.28)) + 0.32
	if type_icons != null:
		for sp in type_icons.get_children():
			sp.position.y = height_at(Vector2(sp.position.x, sp.position.z)) + 0.01
	for id in _army_nodes:
		_army_nodes[id].queue_free()
	_army_nodes.clear()
	for id in _squads:
		for sq in _squads[id]:
			sq.queue_free()
	_squads.clear()


func _build_ridges(owners: Dictionary) -> void:
	if not mh.smooth:
		if ridge_mi != null:
			ridge_mi.visible = false
		return
	var flat_y := 0.02           # tile.gdshader flat_y
	var tex: ImageTexture = mh.surface.get("tex")
	var img := Relief.data_image(mh, fog_vals, flat_y)
	if tex == null:
		mh.surface["tex"] = ImageTexture.create_from_image(img)
		_relief_params(_tile_mat)
	else:
		tex.update(img)
	if ridge_mi == null:
		ridge_mi = MeshInstance3D.new()
		ridge_mi.material_override = Materials.prop(Color.WHITE, {"base_shade": 0.0})
		world.add_child(ridge_mi)
	ridge_mi.visible = true
	var sig := hash([fog_vals, _clear, owners, state.TT])
	if sig != _ridge_sig:
		_ridge_sig = sig
		ridge_mi.mesh = Ridges.build(mh, state, fog_vals, _clear, owners)


func _relief_params(material: ShaderMaterial) -> void:
	material.set_shader_parameter("relief_on", 1.0 if mh.smooth else 0.0)
	if mh.smooth:
		if not mh.surface.has("tex"):
			mh.surface["tex"] = ImageTexture.create_from_image(Relief.data_image(mh, fog_vals, 0.02))
		material.set_shader_parameter("relief_tex", mh.surface["tex"])
		material.set_shader_parameter("relief_lo", Vector2(mh.lo))
		material.set_shader_parameter("relief_r", mh.r)
		material.set_shader_parameter("relief_plateau", Relief.PLATEAU)


## The grid of small hexes, on request: pen lines on the ground, cut as the land is.
const GRID_TO := Vector2(17.0, 25.0)     # camera distances over which it fades out: beyond, the hexes are too small
var hex_grid := false

## V6.6. Says how the land is painted: {"wash": {territory: [Color, strength]}, "over": {territory: [pattern, second Color]},
## "lens": bool}. Set by the game screen.
var realm_paint := Callable()
var realm: RealmMarks             # its plaques, links and arrows
var traffic: Traffic              # goods on the move along its links


func set_realm_map(paint: Callable) -> void:
	realm_paint = paint
	realm = RealmMarks.new()
	realm.map = self
	add_child(realm)
	traffic = Traffic.new()
	traffic.map = self
	world.add_child(traffic)
	set_campaign_map(true)
	if yields != null:
		yields.on = false
	labels.hide()                   # the plaques carry the names
	_paint_sig = 0

func set_campaign_map(enabled: bool) -> void:
	if flow != null:
		flow.ground_mat.set_shader_parameter("campaign_map", enabled)
	if yields != null:
		yields.campaign = enabled


func set_hex_grid(on: bool) -> void:
	hex_grid = on
	_fade_grid()


func _fade_grid() -> void:
	if flow != null:
		flow.ground_mat.set_shader_parameter("hex_grid", 1.0 - smoothstep(GRID_TO.x, GRID_TO.y, dist) if hex_grid else 0.0)


func explored_count() -> int:
	var n := 0
	for v in fog_vals:
		n += 1 if v > 0 else 0
	return n


## Where a region's signs appear: the middle of its hexes (a point on the ground).
func region_spot(rn: String) -> Variant:
	if mh == null or not state.regions.has(rn):
		return null
	var sum := Vector2.ZERO
	var n := 0
	for t in state.regions[rn]["terr"]:
		for i in mh.hexes_of.get(t, []):
			sum += mh.centre[i]
			n += 1
	if n == 0:
		return null
	var c := sum / n
	return Vector3(c.x, height_at(c), c.y)


func ping(at: Vector3, colour: Color, radius := 0.55) -> void:
	Feedback.ping(world, at, colour, radius)


var _rising: Array = []         # notes now floating up, see rise()


func rise(at: Vector3, items: Array, colour := Color("#1d1912")) -> void:
	# drawn flat over the map, so icons and figures sit side by side at any zoom
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)
	for item in items:
		if item[0] != null:
			var pic := TextureRect.new()
			pic.texture = item[0]
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.custom_minimum_size = Vector2(24, 24)
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(pic)
		var l := FM.label(item[1], 17, colour, "strong")
		l.add_theme_color_override("font_outline_color", FM.PAPER)
		l.add_theme_constant_override("outline_size", 6)
		row.add_child(l)
	overlay2d.add_child(row)
	var from := cam.unproject_position(at) - Vector2(row.get_combined_minimum_size().x * 0.5, 30)
	# notes that go up from the same place at once are stacked, not printed over each other
	var size_ := row.get_combined_minimum_size()
	for other in _rising.filter(func(o): return is_instance_valid(o) and not o.is_queued_for_deletion()):
		if Rect2(from, size_).intersects(Rect2(other.position, other.get_combined_minimum_size())):
			from.y = other.position.y + size_.y
	_rising = _rising.filter(func(o): return is_instance_valid(o) and not o.is_queued_for_deletion())
	_rising.append(row)
	row.position = from
	var t := row.create_tween()
	t.tween_property(row, "position:y", from.y - 60.0, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(row, "modulate:a", 0.0, 0.6).set_delay(1.2)
	t.tween_callback(row.queue_free)


## Structures and terrain tiles. Tiles are only recomposed when roads, rails, cleared hexes or terrain change.
func _rebuild_board() -> void:
	var clear := _layout_items()
	_clear = clear
	var tsig := hash([clear, mh.smooth, state.TT, state.TTYPE])
	if tile_root == null or tsig != _tile_sig:
		_tile_sig = tsig
		if tile_root != null:
			tile_root.queue_free()
		var batch := Tiles.compose_map(mh, state, {}, {}, clear)
		batch.erase("wave")        # the sea shader draws its own water lines
		var tile_mat := Materials.tile(_tile_params)
		_relief_params(tile_mat)
		_tile_mat = tile_mat
		tile_root = Tiles.build_batch(batch, tile_mat)
		world.add_child(tile_root)
		Lighting.trim_shadows(tile_root)

	road_ribbons.mesh = Ribbons.build(mh, state, fog_vals)
	river_ribbons.mesh = Ribbons.rivers(mh, state, fog_vals)
	_build_structures()


## What stands where (_items), and the hexes that must stay free of trees.
func _layout_items() -> Dictionary:
	_items = []
	var clear := {}
	for t in state.T:
		_items += Structures.layout(state, mh, t)
	for it in _items:
		clear[it["hex_index"]] = true
	for a in state.armies:
		if not a["units"].is_empty():
			for k in mh.footprint(a):
				clear[mh.index[k]] = true
	# keep trees and tufts off the roads
	if state.mhex != null:
		for si in state.road:
			var i: int = mh.index.get(state.mhex.keys[si], -1)
			if i >= 0:
				clear[i] = true
		for si in state.rail:
			var i: int = mh.index.get(state.mhex.keys[si], -1)
			if i >= 0:
				clear[i] = true
	return clear


func _build_structures() -> void:
	if structure_root != null:
		structure_root.queue_free()
	structure_root = Structures.build(mh, _items, func(it): return fog_vals.is_empty() or fog_vals[it["hex_index"]] > 0)
	for c in structure_root.get_children():
		if c is GeometryInstance3D and c.material_override == null:      # the outlines of plots bring their own
			c.material_override = _structure_mat if ink else Materials.prop(Color.WHITE)
	structure_root.visible = _plan < TOWNS_GONE
	world.add_child(structure_root)


## Where an army piece stands, or null when its place can't be found.
func _army_spot(a: Dictionary) -> Variant:
	var i: int = mh.index.get(mh.army_key(a), -1)      # the hex it marched to, else the middle of its territory
	if i >= 0:
		return mh.centre[i]
	var reg: String = a.get("reg", "")
	var id: int = om.names.find(state.regions[reg].get("geo", reg) if state.regions.has(reg) else reg)
	return null if id < 0 else centroid[id] + Vector2(-0.3, 0.05)


## One point per mini-hex, so a march climbs over the ground instead of cutting through it.
func _path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array([from])
	# along the plotted way, when both ends lie on it
	var i0 := -1
	var i1 := -1
	for n in _route.size():
		if _route[n].distance_to(Vector2(from.x, from.z)) < mh.r * 0.8:
			i0 = n
		if _route[n].distance_to(Vector2(to.x, to.z)) < mh.r * 0.8:
			i1 = n
	if i0 >= 0 and i1 > i0:
		for n in range(i0 + 1, i1):
			out.append(Vector3(_route[n].x, height_at(_route[n]), _route[n].y))
		out.append(to)
		return out
	var steps := maxi(1, int(ceil(Vector2(to.x - from.x, to.z - from.z).length() / (mh.r * 1.5))))
	for k in range(1, steps):
		var p := from.lerp(to, float(k) / steps)
		p.y = height_at(Vector2(p.x, p.z))
		out.append(p)
	out.append(to)
	return out


## The height a piece's base rests at: on the ground, clear of any slope around it.
func _stand(c: Vector2) -> float:
	var y := height_at(c)
	for k in 6:
		y = maxf(y, height_at(c + Vector2.from_angle(TAU * k / 6.0) * 0.11) - 0.012)
	return y


## Pieces persist between updates so that they can march to their new places.
func _sync_armies() -> void:
	var alive := {}
	var crowd := {}
	for a in state.armies:
		if a["units"].is_empty():
			continue
		var spot: Variant = _army_spot(a)
		if spot == null:
			continue
		var c: Vector2 = spot
		var k: int = crowd.get(c, 0)
		crowd[c] = k + 1
		c += Vector2(0.33 * k, 0.0)
		var to := Vector3(c.x, _stand(c), c.y)
		var id = a["id"]
		alive[id] = true
		if _replay.holds(id):
			continue
		_last_seen[id] = a.duplicate(true)      # deep: the round changes the units in place
		var piece: Node3D = _piece(a, to)
		var seen: bool = a["owner"] == viewer or fog_at(c) >= 2
		if piece.get_meta("goal") != to:
			piece.set_meta("goal", to)
			if seen and piece.visible:
				var from := piece.position
				piece.march(_path(from, to), clampf(from.distance_to(to) * 0.8, 0.5, 2.5))
				_sync_squads(a, c, from, piece)
			else:
				piece.position = to
				_sync_squads(a, c)
		else:
			_sync_squads(a, c)
		piece.visible = seen
		piece.set_count(a["units"].size())
	for id in _army_nodes.keys():
		if not alive.has(id) and not _replay.holds(id):
			drop_piece(id)


## The lead piece of army a, made at `at` if there is none yet.
func _piece(a: Dictionary, at: Vector3) -> Node3D:
	var id = a["id"]
	if not _army_nodes.has(id):
		var made: Node3D = ArmyModel.create(state.players[a["owner"]].color, ArtMap.crest(state.players[a["owner"]].civ))
		made.ground = height_at
		markers.add_child(made)
		made.position = at
		made.set_meta("goal", at)
		_army_nodes[id] = made
	_army_nodes[id].set_units(_shares(a, mh.footprint(a).size())[0])
	return _army_nodes[id]


## Which units stand on each of an army's n hexes, by kind of figure: foot first, then horse, then guns and machines,
## dealt out evenly. Every unit stands somewhere once, so a hex may be left empty.
## Rivals can count an army's units but not tell them apart, so theirs are all plain infantry.
func _shares(a: Dictionary, n: int) -> Array:
	var kinds: Array = []
	for u in a["units"]:
		var kind: String = UnitBodies.kind_of(u["t"]) if viewer < 0 or a["owner"] == viewer else "line"
		kinds.append(kind if kind != "" else "line")
	kinds.sort_custom(func(x, y): return UnitBodies.KINDS.find(x) < UnitBodies.KINDS.find(y))
	var out: Array = []
	var at := 0
	for i in n:
		var here := ceili(float(kinds.size() - at) / (n - i))
		out.append(kinds.slice(at, at + here))
		at += here
	return out


# ------------------------------------------------------------------ acting out a round
var _replay := RoundPlay.new()
var _last_seen := {}              # army id -> the army as last shown
var _played := ""                 # the round and viewer last acted out
var _turn_shown := -1
var _fog_of := -2                 # whose fog fog_vals is
var hold_play := false            # something covers the map (the handover): play_round() is called once it is gone


## Act out the round behind this state, once for each viewer. show_state does it on its own.
func play_round(events: Array) -> void:
	var key := "%d|%d" % [state.turn, viewer]
	if key == _played or mh == null:
		return
	_played = key
	if not events.is_empty():
		_replay.play(events, _last_seen.duplicate(), _last_ships.duplicate())


func is_playing() -> bool:
	return _replay.running


## What the viewer sees of a hex once the fog has settled.
func sight(k: Vector2i) -> int:
	var i: int = mh.index.get(k, -1)
	if i < 0:
		return 0
	var vals := _fog_next if not _fog_next.is_empty() else fog_vals
	return 2 if vals.is_empty() else vals[i]


## Stand army a (as it was, or is) on its hexes at once.
func put_piece(a: Dictionary) -> void:
	var c: Vector2 = _army_spot(a)
	var at := Vector3(c.x, _stand(c), c.y)
	var piece := _piece(a, at)
	piece.position = at
	piece.set_meta("goal", at)
	piece.visible = true
	piece.set_count(a["units"].size())
	for sq in _squads.get(a["id"], []):
		sq.position = at
		sq.set_meta("goal", at)


## March army a's piece along these hexes to where `a` stands.
func move_piece(a: Dictionary, way: Array, seconds: float) -> void:
	var c: Vector2 = _army_spot(a)
	var to := Vector3(c.x, _stand(c), c.y)
	var piece := _piece(a, to)
	var pts := PackedVector3Array([piece.position])
	for k in way.slice(1, -1):
		var i: int = mh.index.get(k, -1)
		if i >= 0:
			pts.append(Vector3(mh.centre[i].x, height_at(mh.centre[i]), mh.centre[i].y))
	pts.append(to)
	piece.visible = true
	piece.set_meta("goal", to)
	var from := piece.position
	piece.march(pts, seconds)
	_sync_squads(a, c, from, piece)


func count_piece(a: Dictionary) -> void:
	if _army_nodes.has(a["id"]):
		_army_nodes[a["id"]].set_count(a["units"].size())


func drop_piece(id) -> void:
	if _army_nodes.has(id):
		_army_nodes[id].queue_free()
		_army_nodes.erase(id)
	for sq in _squads.get(id, []):
		sq.queue_free()
	_squads.erase(id)
	_last_seen.erase(id)


## The replay is over: every piece to its place.
func settle_pieces() -> void:
	if state != null and mh != null:
		_sync_armies()
		_sync_fleets()


# ------------------------------------------------------------------ orders waiting for the round to resolve
var _order_mi: MeshInstance3D
var _order_sig := 0
var _ordered := {}                # hexes that waiting orders will hold


## The viewer's planned marches: an arrow in the nation's colour and the hexes the army will hold ruled out in pale.
## Drawn with the pieces, so nothing needs to call it; `armies` is there for callers who want it now.
func show_orders(armies: Array) -> void:
	var mine: Array = armies.filter(func(a): return a["owner"] == viewer and a.get("order", {}).get("kind", "") == "march")
	var sail: Array = state.fleets.filter(func(f): return f["owner"] == viewer and f.get("order", {}).get("path", []).size() > 1)
	var sig := hash([viewer, mine.map(func(a): return [a["id"], a["order"]["path"], a["order"]["cover"]]), sail.map(func(f): return [f["id"], f["order"]["path"]])])
	if sig == _order_sig or mh == null:
		return
	_order_sig = sig
	if _order_mi == null:
		_order_mi = _pen_mesh(true, 1)
	_order_mi.mesh = null
	var had: bool = not _ordered.is_empty()
	_ordered = {}
	if mine.is_empty() and sail.is_empty():
		if had:
			_mark()
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in mine:
		var pts: Array[Vector2] = []
		for k in a["order"]["path"]:
			pts.append(mh.centre[mh.index[RoundPlay._key(k)]])
		var col: Color = state.players[viewer].color.darkened(0.25)
		for k in a["order"]["cover"]:
			if flow != null:
				_ordered[RoundPlay._key(k)] = true
			else:
				_tile(st, RoundPlay._key(k), TILE, Color(col, 0.16), Color(col, 0.85), 0.013)
		if pts.size() > 1:
			_arrow(st, pts, col)
	for f in sail:
		var stops: Array = f["order"]["path"].map(func(sea): return _sea_spot(sea)).filter(func(c): return c != Vector2.INF)
		stops[0] = _berth(f)
		var pts := _course(stops)
		if pts.size() > 1:
			_arrow(st, pts, state.players[viewer].color.darkened(0.25))
	_order_mi.mesh = st.commit()
	if had or not _ordered.is_empty():
		_mark()


## A pen arrow that swells toward its head: pale edge, ink line, the colour inside.
func _arrow(st: SurfaceTool, pts: Array[Vector2], col: Color) -> void:
	const SUB := 10
	var last := (pts.size() - 1) * SUB
	var goal := pts[-1]
	var back := (goal - _on_curve(pts, maxf(0.0, pts.size() - 1 - 0.35))).normalized()
	var stop := last
	while stop > 4 and _on_curve(pts, float(stop) / SUB).distance_to(goal) < 0.11:
		stop -= 1
	back = (goal - _on_curve(pts, float(stop) / SUB)).normalized()
	stop = mini(stop + 1, last)
	for pass_ in [[0.046, Color(0.96, 0.94, 0.88, 0.9)], [0.026, Color("#1c1a19")], [0.0, col]]:
		var more: float = pass_[0]
		for n in range(3, stop):
			var w := lerpf(0.022, 0.062, float(n) / last)
			_path_quad(st, _on_curve(pts, float(n) / SUB), _on_curve(pts, float(n + 1) / SUB), w + more, pass_[1])
		st.set_color(pass_[1])
		var grow := more * 0.5
		var tip := goal + back * (0.03 + grow * 1.6)
		var root := goal - back * (0.125 + grow)
		var side := back.orthogonal() * (0.085 + grow * 1.5)
		for p in [tip, root + side, root - side]:
			st.add_vertex(Vector3(p.x, height_at(p) + 0.012, p.y))


var _squads := {}                 # army id -> [the men on the other hexes it covers]


## The men on the hexes an army covers besides its own (`c`). With `lead` on the march from `from` they go along,
## each keeping his place beside it and closing on his new one.
func _sync_squads(a: Dictionary, c: Vector2, from := Vector3.INF, lead: Node3D = null) -> void:
	var goals: Array = []
	for k in mh.footprint(a).slice(1):
		goals.append(mh.centre[mh.index[k]])
	var have: Array = _squads.get(a["id"], [])
	var next: Array = []
	var kinds := _shares(a, goals.size() + 1)
	for g in goals:
		var to := Vector3(g.x, _stand(g), g.y)
		var sq: Node3D = null
		for x in have:            # the nearest squad takes the place
			if sq == null or x.position.distance_to(to) < sq.position.distance_to(to):
				sq = x
		have.erase(sq)
		if sq == null:
			sq = ArmyModel.create(state.players[a["owner"]].color, null, true)
			sq.ground = height_at
			markers.add_child(sq)
			var start := from if from != Vector3.INF else (Vector3(c.x, _stand(c), c.y) if _army_nodes[a["id"]].has_meta("squads") else to)
			sq.position = start
			sq.set_meta("goal", start)
		if sq.get_meta("goal") != to:
			sq.set_meta("goal", to)
			var way := PackedVector3Array()
			if lead != null:
				var walk: PackedVector3Array = lead.way()
				for n in walk.size():
					var side := (sq.position - walk[0]).lerp(to - walk[-1], float(n) / maxi(1, walk.size() - 1))
					var p := Vector2(walk[n].x + side.x, walk[n].z + side.z)
					way.append(Vector3(p.x, height_at(p), p.y))
				way[0] = sq.position
				way[-1] = to
			else:
				way = PackedVector3Array([sq.position, to])
			sq.march(way, lead.walk_time() if lead != null else 0.6)
		sq.set_units(kinds[next.size() + 1])
		sq.visible = a["owner"] == viewer or fog_at(g) >= 2
		next.append(sq)
	for x in have:
		x.queue_free()
	_squads[a["id"]] = next
	_army_nodes[a["id"]].squads = next
	_army_nodes[a["id"]].set_meta("squads", true)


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
	if mh != null:
		_sync_armies()
		show_orders(state.armies)
		_draw_signs()
	_sync_fleets()


# ------------------------------------------------------------------ occupied land, unrest and trade
var _sign_mi: MeshInstance3D
var _sign_nodes: Array = []
var _sign_sig := 0


var _claim_flags := {}             # colour -> a leaning pennant, drawn once


func _claim_flag(col: Color) -> Texture2D:
	if _claim_flags.has(col):
		return _claim_flags[col]
	var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	var ink := Color("#241f1d")
	var foot := Vector2(30, 90)
	var head := Vector2(52, 8)
	var cloth := PackedVector2Array([head, Vector2(92, 26), Vector2(70, 30), Vector2(84, 46), Vector2(43, 41)])
	var edge := cloth.duplicate()
	edge.append(cloth[0])
	for y in 96:
		for x in 96:
			var at := Vector2(x, y)
			var pole := at.distance_to(Geometry2D.get_closest_point_to_segment(at, foot, head))
			var rim := 99.0
			for i in edge.size() - 1:
				rim = minf(rim, at.distance_to(Geometry2D.get_closest_point_to_segment(at, edge[i], edge[i + 1])))
			var mound := Vector2((x - foot.x) / 20.0, (y - foot.y) / 6.0).length()
			if pole < 3.2 or rim < 2.6:
				img.set_pixel(x, y, ink)
			elif Geometry2D.is_point_in_polygon(at, cloth):
				img.set_pixel(x, y, col)
			elif mound <= 1.0:
				img.set_pixel(x, y, ink if mound > 0.72 else Color("#8a6648"))
	img.generate_mipmaps()
	_claim_flags[col] = ImageTexture.create_from_image(img)
	return _claim_flags[col]


## Occupied territories are hatched in the occupier's colour, Restless ones carry a flame, and trade routes are drawn as
## a gilded line (dashed when cut) with the merchant on it during his first trip. A rival's route shows only in sight.
func _draw_signs() -> void:
	var claiming: Array = state.armies.filter(func(a): return a.get("order", {}).get("kind", "") == "claim" and (viewer < 0 or a["owner"] == viewer))
	var sig := hash([state.occ, state.restless, state.trade, viewer, fog_vals, claiming.map(func(a): return [a["id"], a["ter"]])])
	if sig == _sign_sig:
		return
	_sign_sig = sig
	for n in _sign_nodes:
		n.queue_free()
	_sign_nodes.clear()
	if _sign_mi == null:
		_sign_mi = _pen_mesh(false, 0)
	_sign_mi.mesh = null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var drawn := false
	for tid in state.occ if realm == null else {}:
		var by: int = state.occ[tid]
		var col: Color = state.players[by].color if by >= 0 else Color("#3a3436")
		for i in mh.hexes_of.get(tid, []):
			if sight(mh.keys[i]) < 1:
				continue
			drawn = true
			for k in 3:            # slanting strokes that run on from hex to hex
				var c: Vector2 = mh.centre[i] + Vector2((k - 1) * 0.105, 0.0)
				var d := Vector2(0.045, -0.085)
				_path_quad(st, c - d, c, 0.017, Color(col.darkened(0.15), 0.85))
				_path_quad(st, c, c + d, 0.017, Color(col.darkened(0.15), 0.85))
	for a in claiming:            # a flag being planted where an army is to claim the land
		var k: Vector2i = mh.army_key({"ter": a["ter"]})
		var c: Vector2 = mh.centre[mh.index[k]]
		var flag := _sprite(_claim_flag(state.players[a["owner"]].color), Vector3(c.x - 0.55, height_at(c) + 0.05, c.y - 0.1), 0.55)
		flag.no_depth_test = true
		flag.render_priority = 3
		markers.add_child(flag)
		_sign_nodes.append(flag)
	for tid in state.restless:
		var k: Vector2i = mh.army_key({"ter": tid})
		if sight(k) < 1:
			continue
		var c: Vector2 = mh.centre[mh.index[k]]
		var sp := _sprite(FM.icon("restless"), Vector3(c.x + 0.16, height_at(c) + 0.02, c.y + 0.12), 0.3)
		sp.no_depth_test = true
		sp.render_priority = 2
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		markers.add_child(sp)
		_sign_nodes.append(sp)
	for r in state.trade:
		var ours: bool = viewer < 0 or r["owner"] == viewer
		var pts: Array[Vector2] = []
		for k in r["path"]:
			pts.append(mh.centre[mh.index[RoundPlay._key(k)]])
		if pts.size() < 2:
			continue
		var col := Color("#c08a1e") if ours else state.players[r["owner"]].color.darkened(0.1)
		var walking: bool = r["state"] == "journey"
		# halfway along the stretch it crosses this round
		var gone := (pts.size() - 1) * clampf(1.0 - (float(r["left"]) - 0.5) / maxf(1.0, ceilf(pts.size() / 10.0)), 0.0, 1.0)
		for pass_ in [[0.034, Color("#2a2119")], [0.018, col]]:
			for n in (pts.size() - 1) * 4:
				if not ours and sight(mh.keys[maxi(0, mh.index_at(pts[n / 4]))]) < 2:
					continue
				if (r["cut"] or walking) and n % 4 >= 2:
					continue
				drawn = true
				_path_quad(st, _on_curve(pts, n / 4.0), _on_curve(pts, (n + 1) / 4.0), pass_[0], pass_[1])
		if not walking:
			continue
		var at := _on_curve(pts, minf(gone, pts.size() - 1.001))
		if not ours and fog_at(at) < 2:
			continue
		var mi := MeshInstance3D.new()
		var nation: Color = state.players[r["owner"]].color
		mi.mesh = ShipBodies.body_mesh("transport", nation) if r["sea"] else UnitBodies.body_mesh("caravan", nation)
		mi.material_override = InkLook.prop({"mute": 0.12, "lift": 0.22, "body": 1.0})
		mi.position = Vector3(at.x, 0.0 if r["sea"] else height_at(at) - UnitBodies.BASE_H, at.y)
		var way := _on_curve(pts, minf(gone + 0.5, pts.size() - 1.001)) - at
		mi.rotation.y = atan2(way.x, way.y)
		markers.add_child(mi)
		_sign_nodes.append(mi)
	if drawn:
		_sign_mi.mesh = st.commit()


## People against room in the nation's own land: a row of pips over each settlement, seen from near by.
## who: {territory: [people, capacity, likely arrivals]}.
func show_people(who: Dictionary) -> void:
	var held := {}                 # where an army is shown: its flag flies there, so the pips go underneath
	for id in _army_nodes:
		if _army_nodes[id].visible:
			for x in [_army_nodes[id]] + _squads.get(id, []):
				var goal: Vector3 = x.get_meta("goal")
				held[Vector2(goal.x, goal.z)] = true
	var sig := hash([who, held.keys()])
	if sig == _people_sig or mh == null:
		return
	_people_sig = sig
	if _people_root == null:
		_people_root = Node3D.new()
		world.add_child(_people_root)
		_people_root.visible = dist < PIPS_FROM
	for c in _people_root.get_children():
		c.queue_free()
	for tid in who:
		var home := Structures.army_hex(mh, tid)
		for it in Structures.layout(state, mh, tid):
			if it["kind"] == "settlement":
				home = it["hex_index"]
		if home < 0:
			continue
		var tex := _pips(who[tid][0], who[tid][1], who[tid][2])
		var c: Vector2 = mh.centre[home]
		var sp := _sprite(tex, Vector3(c.x, height_at(c) + 0.27, c.y), tex.get_width() * 0.0021)
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.no_depth_test = true
		sp.render_priority = 3
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		if held.keys().any(func(q): return q.distance_to(c) < 0.6):
			sp.offset.y = -0.46 / sp.pixel_size
		_people_root.add_child(sp)


const PIPS_FROM := 13.0            # camera distance from which the pips are out of sight
const PIP := 26                    # pixels from pip to pip
const PIP_ROW := 8
var _people_root: Node3D
var _people_sig := 0
static var _pip_tex := {}


## Filled = people, half = who will likely come next, open = room; people beyond the room are red.
static func _pips(people: int, room: int, coming: int) -> Texture2D:
	var key := Vector3i(people, room, coming)
	if _pip_tex.has(key):
		return _pip_tex[key]
	var n := maxi(maxi(people + coming, room), 1)
	var rows := ceili(n / float(PIP_ROW))
	var img := Image.create(mini(n, PIP_ROW) * PIP, rows * PIP, false, Image.FORMAT_RGBA8)
	var ink_ := Color("#1d1712")
	for i in n:
		var fill := Color("#f6efdc")
		if i < people:
			fill = Color("#a8322a") if i >= room else Color("#3f5f86")
		elif i < people + coming:
			fill = Color("#a9bdd4")
		var mid := Vector2((i % PIP_ROW + 0.5) * PIP, (i / PIP_ROW + 0.5) * PIP)
		for y in PIP:
			for x in PIP:
				var at := Vector2i(i % PIP_ROW * PIP + x, i / PIP_ROW * PIP + y)
				var d := mid.distance_to(Vector2(at) + Vector2(0.5, 0.5))
				var c := ink_.lerp(fill, clampf(8.6 - d, 0.0, 1.0))
				c.a = clampf(11.6 - d, 0.0, 1.0)
				img.set_pixelv(at, c)
	img.generate_mipmaps()
	_pip_tex[key] = ImageTexture.create_from_image(img)
	return _pip_tex[key]


func _sync_fleets() -> void:
	var alive := {}
	for f in state.fleets:
		var c := _berth(f)
		if c == Vector2.INF or f["ships"].is_empty():
			continue
		alive[f["id"]] = true
		if _replay.holds("f%s" % f["id"]):
			continue
		_last_ships[f["id"]] = f.duplicate(true)
		var piece := _ship_piece(f)
		piece.position = Vector3(c.x, 0.0, c.y)
		piece.visible = f["owner"] == viewer or fog_at(c) >= 2
	for id in _fleet_nodes.keys():
		if not alive.has(id) and not _replay.holds("f%s" % id):
			_fleet_nodes[id].queue_free()
			_fleet_nodes.erase(id)
			_last_ships.erase(id)


var _last_ships := {}             # fleet id -> the fleet as last shown


var _chart: AStar2D               # the open water: a point for each water hex, dearer along the shore
var _depth := {}                  # water hex index -> hexes from land
var _berths := {}                 # sea -> [Vector2]: places in open water where fleets lie


func _draw_chart() -> void:
	_chart = AStar2D.new()
	var ring: Array = []
	for sea in mh.sea_of:
		for i in mh.sea_of[sea]:
			_depth[i] = 0
	for i in _depth:
		if MiniHex.neighbours(mh.keys[i]).any(func(nb): return mh.index.has(nb) and not _depth.has(mh.index[nb])):
			_depth[i] = 1
			ring.append(i)
	while not ring.is_empty():
		var next: Array = []
		for i in ring:
			for nb in MiniHex.neighbours(mh.keys[i]):
				var j: int = mh.index.get(nb, -1)
				if _depth.get(j, -1) == 0:
					_depth[j] = _depth[i] + 1
					next.append(j)
		ring = next
	for i in _depth:
		_chart.add_point(i, mh.centre[i], [5.0, 5.0, 2.0][_depth[i]] if _depth[i] < 3 else 1.0)
	for i in _depth:
		for nb in MiniHex.neighbours(mh.keys[i]):
			var j: int = mh.index.get(nb, -1)
			if j > i and _depth.has(j):
				_chart.connect_points(i, j)


## The k-th place for a fleet in a sea: open water near its middle, clear of the other places. INF if there is no such sea.
func _sea_spot(sea: String, k := 0) -> Vector2:
	if mh == null or not mh.sea_of.has(sea) or mh.sea_of[sea].is_empty():
		return Vector2.INF
	if _chart == null:
		_draw_chart()
	if not _berths.has(sea):
		_berths[sea] = []
	var mid: Vector2 = centroid[om.names.find(sea)]
	while _berths[sea].size() <= k:
		var best := Vector2.INF
		var score := -INF
		for i in mh.sea_of[sea]:
			var c: Vector2 = mh.centre[i]
			var v := 0.6 * minf(_depth[i], 4.0) - c.distance_to(mid) * 0.5
			for o in _berths[sea]:
				v -= maxf(0.0, 1.1 - c.distance_to(o)) * 20.0
			if v > score:
				score = v
				best = c
		_berths[sea].append(best)
	return _berths[sea][k]


## The way over water through these places.
func _course(stops: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for n in stops.size():
		if n > 0:
			var leg := _chart.get_point_path(_chart.get_closest_point(stops[n - 1]), _chart.get_closest_point(stops[n]))
			for k in range(3, leg.size() - 2, 3):
				out.append(leg[k])
		out.append(stops[n])
	return out


## Where a fleet lies in its sea, beside the others there.
func _berth(f: Dictionary) -> Vector2:
	var k := 0
	for o in state.fleets:
		if o["id"] == f["id"]:
			break
		if o["sea"] == f["sea"] and not o["ships"].is_empty():
			k += 1
	return _sea_spot(f["sea"], k)


## Bring a fleet into view for its battle, where it lies.
func show_fleet(f: Dictionary) -> void:
	var c := _berth(f)
	if c == Vector2.INF or f["ships"].is_empty():
		return
	var piece := _ship_piece(f)
	if not piece.visible or not _last_ships.has(f["id"]):
		piece.position = Vector3(c.x, 0.0, c.y)
		piece.visible = true


func _ship_piece(f: Dictionary) -> Node3D:
	var kinds: Array = f["ships"].map(func(x): return ShipBodies.kind_of(x["t"])).filter(func(x): return x != "")
	if kinds.is_empty() or (viewer >= 0 and f["owner"] != viewer):
		kinds = range(f["ships"].size()).map(func(_i): return "frigate")
	if not _fleet_nodes.has(f["id"]):
		var p: PlayerState = state.players[f["owner"]] if f["owner"] >= 0 else null
		var made: Node3D = ArmyModel.fleet(p.color if p != null else Color("#202020"), ArtMap.crest(p.civ) if p != null else null, kinds)
		markers.add_child(made)
		made.face(Vector3(0.7, 0, 0.7))
		_fleet_nodes[f["id"]] = made
	_fleet_nodes[f["id"]].set_ships(kinds)
	_fleet_nodes[f["id"]].set_count(f["ships"].size())
	return _fleet_nodes[f["id"]]


## Sail fleet f's piece through these seas.
func sail_piece(f: Dictionary, seas: Array, seconds: float) -> void:
	var fresh: bool = not _fleet_nodes.has(f["id"])
	var piece := _ship_piece(f)
	var stops: Array = seas.map(func(sea): return _sea_spot(sea)).filter(func(c): return c != Vector2.INF)
	if stops.size() < 2:
		return
	if not fresh:
		stops[0] = Vector2(piece.position.x, piece.position.z)
	if f["sea"] == seas[-1]:
		stops[-1] = _berth(f)
	var pts := PackedVector3Array()
	for c in _course(stops):
		pts.append(Vector3(c.x, 0.0, c.y))
	piece.visible = true
	piece.march(pts, seconds)


# ------------------------------------------------------------------ camera and input
## 0 at the closest zoom, 1 at the farthest (logarithmic, so every wheel notch moves the arc evenly).
func zoom01() -> float:
	return clampf(log(dist / DIST_MIN) / log(DIST_MAX / DIST_MIN), 0.0, 1.0)


const NAMES_WITHIN := 11.0      # beyond this distance only capitals are named, or the names bury the map


func _declutter() -> void:
	var near := dist < NAMES_WITHIN
	if labels == null or near == _names_near:
		return
	_names_near = near
	_name_visibility()


func _name_visibility() -> void:
	for l in labels.get_children():
		l.visible = l.get_meta("known", true) and (_names_near or l.text.begins_with("★") or l.text.begins_with("◆"))


## 0 close by, 1 where the map is a plan: washes, borders and signs instead of country and models.
func plan01() -> float:
	return smoothstep(PLAN_FROM, PLAN_FULL, dist) if ink else 0.0


func bird01() -> float:
	return smoothstep(0.0, 1.0, _bird01)


func _show_plan() -> void:
	var k := plan01()
	if k == _plan or flow == null:
		return
	_plan = k
	flow.set_plan(k)
	_structure_mat.set_shader_parameter("sink", smoothstep(0.0, TOWNS_GONE, k))
	markers.visible = k < 0.6
	if structure_root != null:
		structure_root.visible = k < TOWNS_GONE


## Swing to the view from straight above, or back.
func set_bird(on: bool, at_once := false) -> void:
	bird = on
	pitch_bias = 0.0
	if at_once:
		_bird01 = float(on)
		_place_camera()


func _place_camera() -> void:
	if flow == null:
		_rule_lit()
	_declutter()
	_show_plan()
	if auto_pitch:
		pitch = clampf(lerpf(PITCH_LOW, PITCH_HIGH, zoom01()) + pitch_bias, PITCH_LOW, 85.0)
	pitch = lerpf(pitch, 90.0, bird01())
	var pr := deg_to_rad(pitch)
	var yr := deg_to_rad(yaw)
	var off := Vector3(sin(yr) * cos(pr), sin(pr), cos(yr) * cos(pr)) * dist
	cam.position = target + off
	cam.look_at(target, Vector3(-sin(yr) * sin(pr), cos(pr), -cos(yr) * sin(pr)))      # holds straight down too
	if ink:
		InkLook.update(_sun, dist)
	else:
		Lighting.update(zoom01())
	if labels:
		labels.visible = realm == null and (plan01() < 0.5 if ink else dist < 30.0)
	_fade_grid()
	if _people_root:
		_people_root.visible = dist < PIPS_FROM


func _process(delta: float) -> void:
	if flow != null:
		flow.poll()
	if cam == null or not is_visible_in_tree():
		return
	for id in _army_nodes:
		for x in [_army_nodes[id]] + _squads.get(id, []):
			x.chosen = id == chosen_army
	_lift_fog(delta)
	var moved := false
	if zoom_goal > 0.0:
		var before := dist
		dist = exp(lerpf(log(dist), log(zoom_goal), 1.0 - exp(-8.0 * delta)))
		if absf(dist / zoom_goal - 1.0) < 0.002:
			dist = zoom_goal
			zoom_goal = 0.0
		if dist < before:
			target = target.lerp(_zoom_anchor, 1.0 - dist / before)
			_clamp_target()
		moved = true
	if _bird01 != float(bird):
		_bird01 = move_toward(_bird01, float(bird), delta * 2.2)
		moved = true
	var mv := Vector2.ZERO
	if _key(KEY_A) or _key(KEY_LEFT): mv.x -= 1
	if _key(KEY_D) or _key(KEY_RIGHT): mv.x += 1
	if _key(KEY_W) or _key(KEY_UP): mv.y -= 1
	if _key(KEY_S) or _key(KEY_DOWN): mv.y += 1
	var turn := 0.0
	if _key(KEY_Q): turn -= 1
	if _key(KEY_E): turn += 1
	if mv != Vector2.ZERO or turn != 0.0:
		_pan(mv.normalized() * delta * dist * 0.9)
		yaw += turn * delta * 70.0
		moved = true
	if moved:
		_place_camera()
	_pace(moved)


# ------------------------------------------------------------------ how often the picture is drawn
const AWAKE := 1000             # ms at full speed after the last touch of mouse or keys, or a change of state
const SWAY := 33                # ms between pictures when only a flag moves
const REST := 120               # ms when nothing does; also how late an overlooked change can show
var _awake_till := 0
var _drawn_at := 0


## Draw the map at full speed again: something on it is about to change.
func wake() -> void:
	_awake_till = Time.get_ticks_msec() + AWAKE


func _input(_ev: InputEvent) -> void:
	wake()


## Drawing the map is most of what a frame costs, and while the player reads or thinks nothing on it moves. Then the
## last picture is kept and only renewed now and again.
func _pace(moved: bool) -> void:
	var now := Time.get_ticks_msec()
	if moved or zoom_goal > 0.0 or is_playing() or not _fog_next.is_empty() or (traffic != null and traffic.on) \
			or (flow != null and flow.busy()) or _army_nodes.values().any(func(n): return n.is_marching()):
		wake()
	if now < _awake_till or not ink:
		vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		_drawn_at = now
	elif now - _drawn_at >= (SWAY if chosen_army >= 0 else REST):
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		_drawn_at = now
	elif vp.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE:
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## Is the picture standing still? What is drawn over it each frame can wait too.
func resting() -> bool:
	return Time.get_ticks_msec() >= _awake_till


## Physical keys too, so WASD still works on non-Latin keyboard layouts.
func _key(k: Key) -> bool:
	return keys_on and (Input.is_key_pressed(k) or Input.is_physical_key_pressed(k))


func _pan(d: Vector2) -> void:
	var yr := deg_to_rad(yaw)
	var right := Vector3(cos(yr), 0, -sin(yr))
	var fwd := Vector3(sin(yr), 0, cos(yr))
	target += right * d.x + fwd * d.y
	_clamp_target()


func _clamp_target() -> void:
	var lo := om.origin
	var hi := om.origin + Vector2(om.nx, om.nz) * om.step
	target.x = clampf(target.x, lo.x, hi.x)
	target.z = clampf(target.z, lo.y, hi.y)


## The point of the ground plane under a screen position, or null above (or very near) the horizon.
func _ground_at(screen: Vector2) -> Variant:
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	if d.y > -0.08:
		return null
	return o + d * ((0.1 - o.y) / d.y)


## Grab-the-map panning: the ground under the cursor stays under the cursor.
func _drag(from: Vector2, to: Vector2) -> void:
	var a: Variant = _ground_at(from)
	var b: Variant = _ground_at(to)
	if a == null or b == null:
		_pan(-(to - from) * dist * 0.0016)
	else:
		target += Vector3(a.x - b.x, 0, a.z - b.z)
		_clamp_target()
	_place_camera()


## `notches` may be fractional: trackpads and smooth wheels send many small steps.
func _zoom(notches: float, screen: Vector2) -> void:
	zoom_goal = clampf((zoom_goal if zoom_goal > 0.0 else dist) * pow(ZOOM_STEP, notches), DIST_MIN, DIST_MAX)
	var hit: Variant = _ground_at(screen)
	_zoom_anchor = target if hit == null else Vector3(hit.x, 0, hit.z)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			_zoom(-_notch(ev), ev.position)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			_zoom(_notch(ev), ev.position)
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_replay.stop()          # a click ends the round's replay
				_press = ev.position
				_dragging = false
				_held = true
			else:
				if _held and not _dragging:
					var at: Vector2 = marks.aim(ev.position) if marks != null else ev.position
					if realm != null:
						at = realm.aim(at)
					if pick(at) >= 0:
						hex_clicked.emit(hex_at(_last_hit))
					_click(at)
				_held = false
				mouse_default_cursor_shape = Control.CURSOR_ARROW
	elif ev is InputEventMagnifyGesture:
		_zoom(-log(maxf(ev.factor, 0.1)) / log(ZOOM_STEP), ev.position)
	elif ev is InputEventPanGesture:    # trackpad two-finger scroll zooms, like the wheel
		_zoom(clampf(ev.delta.y, -3.0, 3.0) * 0.6, ev.position)
	elif ev is InputEventMouseMotion:
		var left: bool = _held and ev.button_mask & MOUSE_BUTTON_MASK_LEFT
		var other: bool = ev.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE)
		if left and not _dragging and ev.position.distance_to(_press) >= 6.0:
			_dragging = true
		mouse_default_cursor_shape = Control.CURSOR_MOVE if (left and _dragging) or other else Control.CURSOR_ARROW
		if hover_hexes and not left and not other:
			_hover(ev.position)
		if other and ev.alt_pressed:
			yaw -= ev.relative.x * 0.3
			if not bird:
				pitch_bias = clampf(pitch_bias + ev.relative.y * 0.2, -30.0, 40.0)
			_place_camera()
		elif (left and _dragging) or other:
			_drag(ev.position - ev.relative, ev.position)


func _notch(ev: InputEventMouseButton) -> float:
	return ev.factor if ev.factor > 0.0 and ev.factor < 1.0 else 1.0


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


## The mini-hex (grid key, the same as in state.mhex.keys) at a point of the drawn map; NO_HEX off the grid.
func hex_at(p: Vector2) -> Vector2i:
	var i: int = mh.index_at(p) if mh != null else -1
	return mh.keys[i] if i >= 0 else NO_HEX


func _hover(screen: Vector2) -> void:
	var k := hex_at(_last_hit) if pick(screen) >= 0 else NO_HEX
	if k != _hover_hex:
		_hover_hex = k
		hex_hovered.emit(k)


# ------------------------------------------------------------------ marching orders
## Hexes an army can reach this round (grid keys), shaded on the ground. {} clears them.
func show_range(keys: Dictionary) -> void:
	if keys == _range:
		return
	_range = keys
	if flow != null:
		_mark()
		return
	if _range_mi == null:
		_range_mi = _pen_mesh(false, 1)
		var behind := _pen_mesh(true, 0)       # the same grid, faint, where trees and hills stand in front
		behind.material_override.albedo_color = Color(1, 1, 1, 0.3)
		behind.reparent(_range_mi, false)
	_range_mi.mesh = null
	if not _range.is_empty() and mh != null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in _range:
			_tile(st, k, TILE, Color(0.40, 0.55, 0.76, 0.17), Color("#2f4f7f"), 0.011)
		_range_mi.mesh = st.commit()
		var lines := SurfaceTool.new()
		lines.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in _range:
			_tile(lines, k, TILE, Color.TRANSPARENT, Color("#2f4f7f"), 0.008)
		_range_mi.get_child(0).mesh = lines.commit()
	else:
		_range_mi.get_child(0).mesh = null


const TILE := 0.92                # width of a planning tile, of its hex
const FLOAT := 0.055              # how high the planning grid of the old tiles hovers, and the route
var _corner_y := {}               # (hex, corner) of the planning grid -> its height


## A planning tile: the hex as a clean six-sided plate hovering over the ground, `size` of its full width.
func _tile(st: SurfaceTool, k: Vector2i, size: float, fill: Color, line: Color, width: float, lift := 0.0) -> void:
	var c := _grid_spot(k)
	var ring := PackedVector3Array()
	var mid := Vector3.ZERO
	for n in 6:
		var q := c + Vector2.from_angle(PI / 6.0 + n * PI / 3.0) * mh.r
		var p := _plan_spot(q)
		var v := Vector3(p.x, _corner(k, n, p) + lift, p.y)
		ring.append(v)
		mid += v / 6.0
	for n in 6:
		ring[n] = mid.lerp(ring[n], size)
	st.set_color(fill)
	for n in (6 if fill.a > 0.0 else 0):
		for v in [mid, ring[n], ring[(n + 1) % 6]]:
			st.add_vertex(v)
	for pass_ in [[width + 0.016, Color(0.97, 0.95, 0.90, 0.75)], [width, line]]:
		var inner := PackedVector3Array()
		var outer := PackedVector3Array()
		for v in ring:
			var d: float = mid.distance_to(v)
			inner.append(mid.lerp(v, 1.0 - pass_[0] * 0.5 / d))
			outer.append(mid.lerp(v, 1.0 + pass_[0] * 0.5 / d))
		st.set_color(pass_[1])
		for n in 6:
			var m := (n + 1) % 6
			for v in [inner[n], outer[n], outer[m], inner[n], outer[m], inner[m]]:
				st.add_vertex(v)


## Where a point of the regular grid lies on the drawn ground.
func _plan_spot(q: Vector2) -> Vector2:
	return q if flow == null else flow.unwarp(q)


## The height of corner n of hex k: the mean of the ground in the three hexes that meet there, so the grid floats
## smoothly over crags, but never under the ground at the corner itself.
func _corner(k: Vector2i, n: int, at: Vector2) -> float:
	var key := Vector3i(k.x, k.y, n)
	if _corner_y.has(key):
		return _corner_y[key]
	var q := _grid_spot(k) + Vector2.from_angle(PI / 6.0 + n * PI / 3.0) * mh.r
	var sum := 0.0
	var count := 0
	for h in [k] + Array(MiniHex.neighbours(k)):
		var i: int = mh.index.get(h, -1)
		if i >= 0 and _grid_spot(h).distance_to(q) < mh.r * 1.1:
			sum += maxf(0.0, height_at(mh.centre[i]))
			count += 1
	_corner_y[key] = maxf(sum / maxi(1, count), height_at(at)) + FLOAT
	return _corner_y[key]


# ------------------------------------------------------------------ choosing a place
var _sites: Array = []            # territories on offer
var _site_lit := ""
var _site_mi: MeshInstance3D
var _site_ghosts: Node3D
var _site_sig := 0
var drop_preview := false
var _picked_sites = null            # null: choosing one place; else the settlers' picks so far
var _site_spots := {}             # the hexes where the development itself would stand
var _ghost_mat: ShaderMaterial = InkLook.prop({"body": 0.35, "mute": 0.35, "lift": 0.35})


## Floating tiles over every territory that can be chosen, the one under the pointer (`lit`) filled in. `dev`: the
## development to be built, shown pale where it would stand. [] clears them.
func show_sites(tids: Array, dev := "", lit := "", picked = null, dropping := false) -> void:
	if mh == null or (tids.is_empty() and _sites.is_empty()):
		return
	var sig := hash([tids, dev, picked, dropping, lit if dropping and dev != "" else ""])
	if drop_preview != dropping and yields != null:
		yields.queue_redraw()
	drop_preview = dropping
	if sig == _site_sig and lit == _site_lit:
		return
	_picked_sites = null if picked == null else picked.duplicate()
	if _site_mi == null:
		_site_mi = _pen_mesh(true, 1)
	_site_mi.mesh = null
	if flow != null:
		_mark.call_deferred()
	_site_lit = lit
	_sites = tids
	if sig != _site_sig:
		_site_sig = sig
		if _site_ghosts != null:
			_site_ghosts.queue_free()
			_site_ghosts = null
		_site_spots = {}
		var model_sites: Array = ([lit] if lit != "" else []) if dropping else tids
		if dev != "" and not model_sites.is_empty():
			var items: Array = []
			for tid in model_sites:
				items += Structures.preview(state, mh, tid, dev)
			for it in items:
				_site_spots[mh.keys[it["hex_index"]]] = true
			_site_ghosts = Structures.build(mh, items)
			for c in _site_ghosts.get_children():
				if c is GeometryInstance3D and c.material_override == null:
					c.material_override = _ghost_mat if ink else Materials.prop(Color.WHITE)
			world.add_child(_site_ghosts)
	if tids.is_empty() or flow != null:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for on in [false, true]:             # the lit one last, so that its rim lies on top
		for tid in tids:
			if (tid == lit) != on:
				continue
			for i in mh.hexes_of.get(tid, []):
				var spot: bool = _site_spots.has(mh.keys[i])
				if dropping:
					var tint := Color("#a76525") if on else Color("#297d72")
					_tile(st, mh.keys[i], TILE, Color(tint, 0.4 if on else 0.2), tint, 0.02, 0.012)
				elif on:
					_tile(st, mh.keys[i], TILE, Color(0.64, 0.16, 0.11, 0.34), Color("#a3281c"), 0.034 if spot else 0.018, 0.012)
				else:
					_tile(st, mh.keys[i], TILE, Color(0.40, 0.55, 0.76, 0.42 if spot else 0.18), Color("#2f4f7f"), 0.030 if spot else 0.011)
	_site_mi.mesh = st.commit()


var _under := ""                  # the territory lit up under the pointer
var _chosen := ""

## Light up a territory in its true shape, as the pointer is on it here or in a panel; "" for none.
func show_territory(tid: String) -> void:
	_under = tid
	_light()


## The territory the player has chosen stays lit.
func choose_territory(tid: String) -> void:
	_chosen = tid
	_light()


## Light up a whole region as well: the one under the pointer and the chosen one.
func light_region(under: String, chosen: String) -> void:
	if under != _under_region or chosen != _chosen_region:
		_under_region = under
		_chosen_region = chosen
		_light()


var _under_region := ""
var _chosen_region := ""

func _light() -> void:
	if flow != null:
		flow.light(_under, _chosen, _under_region, _chosen_region)
	else:
		_rule_lit()


var _rim_mi: MeshInstance3D
var _rim_sig := []

## On the old stepped tiles only: the outline of the lit territories, as wide on the screen at any distance.
func _rule_lit() -> void:
	if mh == null or state == null:
		return
	var wide := snappedf(log(dist) / log(2.0), 0.25)
	var sig := [_under, _chosen, wide]
	if sig == _rim_sig:
		return
	_rim_sig = sig
	if _rim_mi == null:
		_rim_mi = _pen_mesh(true, 3)
	_rim_mi.mesh = null
	var w := pow(2.0, wide) * 0.0035
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for tid in ([_chosen] if _chosen == _under else [_chosen, _under]):
		if not state.T.has(tid):
			continue
		for loop in Shapes.shapes(state, [state.T[tid]["h"]], flow)["polys"].get(tid, []):
			for pass_ in [[w * 2.1, Color(0.97, 0.95, 0.89, 0.85)], [w, Color("#a3281c")]]:
				for i in loop.size():
					var a: Vector2 = loop[i]
					var b: Vector2 = loop[(i + 1) % loop.size()]
					if a.distance_squared_to(b) < 1e-8 or fog_at(a) == 0 or fog_at(b) == 0:
						continue
					var more := (b - a).normalized() * w * 0.3      # so that the bends close
					_path_quad(st, a - more, b + more, pass_[0], pass_[1], 0.02)
					any = true
	if any:
		_rim_mi.mesh = st.commit()


## Are any of these territories in the middle part of the screen?
func in_view(tids: Array) -> bool:
	var inner := Rect2(Vector2.ZERO, size).grow_individual(-size.x * 0.1, -size.y * 0.16, -size.x * 0.27, -size.y * 0.24)
	return tids.any(func(tid): return mh.hexes_of.get(tid, []).any(func(i):
		var at := Vector3(mh.centre[i].x, height_at(mh.centre[i]), mh.centre[i].y)
		return not cam.is_position_behind(at) and inner.has_point(cam.unproject_position(at))))


## The hexes an army is to cover (grid keys), ruled round in red, with a cross on each it could still take in.
## `chosen` false: only a suggestion, drawn lightly. [] clears it.
func show_cover(cover: Array, more := {}, chosen := true) -> void:
	if _cover_mi == null:
		_cover_mi = _pen_mesh(true, 2)
	_cover_mi.mesh = null
	if mh == null:
		return
	if flow != null:
		var now := {}
		for k in more:
			now[k] = "more"
		for k in cover:
			now[k] = "cover" if chosen else "maybe"
		if now != _covered:
			_covered = now
			_mark()
	if cover.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var red := Color("#a3281c")
	for k in ([] if flow != null else cover):
		_tile(st, k, TILE, Color(0.64, 0.16, 0.11, 0.42 if chosen else 0.2), red if chosen else Color(red, 0.75), 0.022 if chosen else 0.014, 0.012)
	for k in more:
		var i: int = mh.index.get(k, -1)
		if i < 0:
			continue
		if flow == null:
			_tile(st, k, TILE, Color(0.64, 0.16, 0.11, 0.08), Color("#2f4f7f"), 0.014, 0.012)
		for pass_ in [[0.040, Color(0.96, 0.94, 0.88, 0.9)], [0.020, Color("#2f4f7f")]]:
			for d in [Vector2(0.05, 0.0), Vector2(0.0, 0.05)]:
				_path_quad(st, _plan_spot(_grid_spot(k)) - d, _plan_spot(_grid_spot(k)) + d, pass_[0], pass_[1], FLOAT + 0.02)
	_cover_mi.mesh = st.commit() if flow == null or not more.is_empty() else null


var _covered := {}                # hexes of show_cover() -> their mark

## Everything marked on the ground while planning, from the least to the most pressing.
func _mark() -> void:
	if flow == null or mh == null:
		return
	var marks := {}
	for k in _ordered:
		marks[k] = "order"
	for k in _range:
		marks[k] = "range"
	for tid in _sites:
		for i in mh.hexes_of.get(tid, []):
			var k: Vector2i = mh.keys[i]
			marks[k] = "lit" if tid == _site_lit else "site"
			if _picked_sites != null:      # settling: the picks stay lit, the pointed-at one a little less
				marks[k] = "picked" if _picked_sites.has(tid) else marks[k]
			elif _site_spots.has(k) and not drop_preview:
				marks[k] = "lit_spot" if tid == _site_lit else "spot"
	for k in _covered:
		marks[k] = _covered[k]
	if viewer >= 0 and not _ordered.is_empty():
		var c: Color = state.players[viewer].color.darkened(0.25)
		flow.ground_mat.set_shader_parameter("mark_own", Vector3(c.r, c.g, c.b))
	flow.mark(marks)


func _grid_spot(k: Vector2i) -> Vector2:
	return Vector2(1.7320508 * mh.r * (k.x + 0.5 * (k.y & 1)), 1.5 * mh.r * k.y)


func _pen_mesh(on_top: bool, priority: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = on_top
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = priority
	mi.material_override = mat
	world.add_child(mi)
	return mi


## The way to a hex, from the army's own hex on. The first `reach` steps can be marched this round and are drawn
## bold, the rest pale. `pinned`: the order waits to be confirmed, so the goal gets a full marker. [] clears it.
func show_path(keys: Array, reach := 0, pinned := false) -> void:
	if _path_mi == null:
		_path_mi = _pen_mesh(true, 3)
	_path_mi.mesh = null
	if pinned:
		_route.clear()
	if keys.size() < 2 or mh == null:
		return
	var pts: Array[Vector2] = []
	for k in keys:
		var i: int = mh.index.get(k, -1)
		if i >= 0:
			pts.append(mh.centre[i] if pts.is_empty() else _plan_spot(_grid_spot(k)))
	if pts.size() < 2:
		return
	if pinned:
		_route = pts.duplicate()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SUB := 12
	var last := (pts.size() - 1) * SUB
	for pass_ in [[0.056, Color(0.96, 0.94, 0.88, 0.95)], [0.030, Color("#a3281c")]]:      # a pale edge under a red pen
		for n in last:
			var step := n / SUB
			if pass_[0] < 0.05 and n % 6 >= 4 and n < last - 2:    # dashes of red on one unbroken pale line
				continue
			var a := _on_curve(pts, float(n) / SUB)
			var b := _on_curve(pts, float(n + 1) / SUB)
			var col: Color = pass_[1]
			if step >= reach:
				col = Color(col, col.a * 0.45)
			_path_quad(st, a, b, pass_[0], col, FLOAT + 0.02)
	var goal: Vector2 = pts[-1]
	var gcol := Color("#8c2f23") if reach >= pts.size() - 1 else Color(0.55, 0.18, 0.14, 0.5)
	for ring in ([[0.105, 0.030, Color(0.96, 0.94, 0.88, 0.85)], [0.100, 0.016, gcol]] if not pinned else [[0.125, 0.044, Color(0.96, 0.94, 0.88, 0.9)], [0.118, 0.028, gcol], [0.030, 0.060, gcol]]):
		for n in 28:
			var u := Vector2.from_angle(TAU * n / 28.0) * float(ring[0])
			var v := Vector2.from_angle(TAU * (n + 1) / 28.0) * float(ring[0])
			_path_quad(st, goal + u, goal + v, ring[1], ring[2], FLOAT + 0.02)
	_path_mi.mesh = st.commit()


func _on_curve(pts: Array[Vector2], t: float) -> Vector2:
	var k := mini(int(t), pts.size() - 2)
	return pts[k].cubic_interpolate(pts[k + 1], pts[maxi(k - 1, 0)], pts[mini(k + 2, pts.size() - 1)], t - k)


## The height of what is drawn at a point: unexplored land lies flat as blank paper, whatever is really there.
func _lie(p: Vector2) -> float:
	return -0.02 if flow != null and fog_at(p) == 0 else height_at(p)


func _path_quad(st: SurfaceTool, a: Vector2, b: Vector2, w: float, col: Color, lift := 0.012) -> void:
	var s := (b - a).orthogonal().normalized() * w * 0.5
	var ends := []
	for p in [a + s, b + s, b - s, a - s]:
		ends.append(Vector3(p.x, _lie(p) + lift, p.y))
	st.set_color(col)
	for k in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(ends[k])


## Where an army's piece stands on the screen (its base), for plates drawn beside it. null when it isn't shown.
func army_on_screen(id) -> Variant:
	var piece: Node3D = _army_nodes.get(id)
	if piece == null or not piece.visible or cam.is_position_behind(piece.global_position):
		return null
	return cam.unproject_position(piece.global_position)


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
	if mat != null:
		mat.set_shader_parameter("style", i)
	if i == 6:
		_woodify(self)
	if i == 7:
		_inkify(self)
		for l in labels.get_children():
			l.font = FM.font("italic")
			l.font_size = 44
			l.fixed_size = true
			l.pixel_size = 0.0004
			l.modulate = Color("#2b2418")
			l.outline_modulate = Color("#fbf6e8")
		var env: WorldEnvironment = world.get_child(0)
		if not ink:
			env.environment.background_color = Color("#d9d3c4")


## Field-manual look: pieces turn into muted, paper-toned painted miniatures.
func _inkify(n: Node) -> void:
	for c in n.get_children():
		if c is GeometryInstance3D and c.material_override is StandardMaterial3D and c != self and c.material_override.albedo_color.a > 0.0:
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
	var later := _turn_shown >= 0 and s.turn > _turn_shown      # the rules change the state in place
	_turn_shown = s.turn
	state = s
	wake()
	# a round has passed: the fog lifts along the marches it acts out, instead of all at once
	var act: bool = later and ink and mh != null and not s.playback.is_empty() and not fog_vals.is_empty() and _fog_of == viewer
	if act:
		_follow_fog()
	else:
		update_fog()
	_fog_of = viewer
	if later or _played == "":
		if _played == "" and not later:
			_played = "%d|%d" % [s.turn, viewer]       # the game was opened here: nothing to act out
		elif not hold_play:
			play_round(s.playback)
	if mh == null:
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


## The mini-hex drawn under a screen point (NO_HEX off the land), leaving the click's own point as it was.
func peek_hex(screen: Vector2, aim_pieces := true) -> Vector2i:
	var was := _last_hit
	var k := NO_HEX
	if pick(marks.aim(screen) if aim_pieces and marks != null else screen) >= 0:
		k = hex_at(_last_hit)
	_last_hit = was
	return k
