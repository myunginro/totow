## Every structure, labelled, in the ink look of the map.
##   godot --path . --resolution 1600x900 -s res://map3d/structures/preview/preview.gd -- [outdir]
## With an outdir it saves a picture of each page there and quits. Without, keys 1-5 switch pages.
extends SceneTree

const Structures := preload("res://map3d/structures/structures.gd")
const InkLook := preload("res://map3d/ink/ink_look.gd")

const COLS := 6
const STEP := Vector2(0.42, 0.46)

var out_dir := ""
var world: Node3D
var shelf: Node3D          # the page on show
var cam: Camera3D
var pages: Array = []      # [name, [[kind, variant], ...]]
var page := 0
var frames := 0
var mat: ShaderMaterial


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if not a.is_empty():
		out_dir = a[0]
	root.msaa_3d = Viewport.MSAA_4X
	world = Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	world.add_child(sun)
	InkLook.apply(world, env.environment, sun)
	mat = InkLook.prop({"body": 0.6, "mute": 0.1})
	cam = Camera3D.new()
	cam.fov = 25
	cam.near = 0.1
	world.add_child(cam)
	world.add_child(_ground())
	_sort_pages()
	_show(0)


## Types, developments and wonders come from their tables, so a new one shows up by itself.
func _sort_pages() -> void:
	var types: Array = Structures.TYPE_KIND.values() + ["settlement", "fort", "rail_station"]
	var commons: Array = []
	var others: Array = []
	for d in Content.table("DEVELOPMENTS").values():
		(commons if d["rarity"] == "common" else others).append(d["model"])
	var wonders: Array = Content.table("WONDERS4").values().map(func(w): return w["model"])
	var sites: Array = Structures.kinds().filter(func(k): return not (types + commons + others + wonders).has(k))
	var ones := func(l: Array) -> Array: return l.map(func(k): return [k, 1])
	pages = [["1_types", ones.call(types)], ["2_developments", ones.call(commons)], ["3_developments", ones.call(others)], ["4_wonders", []], ["5_sites", ones.call(sites)]]
	for w in wonders:
		pages[3][1] += [[w, 1], [w, 2]]


func _ground() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector3(-9, 0, -9), Vector3(9, 0, -9), Vector3(9, 0, 9), Vector3(-9, 0, -9), Vector3(9, 0, 9), Vector3(-9, 0, 9)]:
		st.set_color(Color("#c9bf8c"))
		st.set_normal(Vector3.UP)
		st.add_vertex(p)
	return _put(st.commit(), InkLook.prop())


func _put(mesh: Mesh, m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	return n


func _show(i: int) -> void:
	page = i
	frames = 0
	if shelf != null:
		shelf.queue_free()
	shelf = Node3D.new()
	world.add_child(shelf)
	var items: Array = pages[i][1]
	var rows := ceili(items.size() / float(COLS))
	for j in items.size():
		var kind: String = items[j][0]
		var v: int = items[j][1]
		var stand := Node3D.new()
		stand.position = Vector3((j % COLS - (COLS - 1) * 0.5) * STEP.x, 0.004, (j / COLS - (rows - 1) * 0.5) * STEP.y)
		stand.rotation.y = 0.25
		shelf.add_child(stand)
		stand.add_child(_put(Structures.mesh(kind, v), mat))
		if Structures.has_plot(kind):
			var plot: Array = Structures.plot(kind, v)
			stand.add_child(_put(plot[0], mat))
			stand.add_child(_put(plot[1], InkLook.edge()))
		var l := Label3D.new()
		l.text = kind + (" (restored)" if v == 2 else "")
		l.font_size = 40
		l.pixel_size = 0.0005
		l.modulate = Color("#2b2418")
		l.outline_modulate = Color("#efe6d2")
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.position = stand.position + Vector3(0, 0, 0.21)
		shelf.add_child(l)
	var far := maxf(COLS * STEP.x / 1.75, rows * STEP.y * 0.88) / (2.0 * tan(deg_to_rad(cam.fov * 0.5))) + 0.2
	cam.look_at_from_position(Vector3(0, sin(0.85) * far, cos(0.85) * far), Vector3(0, 0.05, 0.03))


func _process(_d: float) -> bool:
	frames += 1
	if out_dir == "":
		for k in pages.size():
			if Input.is_key_pressed(KEY_1 + k) and k != page:
				_show(k)
		return false
	if frames == 8:
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png(out_dir.path_join(pages[page][0] + ".png"))
		if page + 1 >= pages.size():
			return true
		_show(page + 1)
	return false
