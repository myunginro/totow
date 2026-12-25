## Contact sheets of the unit pieces with the map's own ink look.
## Run:  godot --path . --resolution 1600x900 --quit-after 400 -s res://map3d/pieces/preview/preview_units.gd -- --out=/some/dir/sheet.png
## Options: --kinds=line,lancer  (default: every kind)   --set=land|ships   --cols=6   --yaw=30  --pitch=32
##   --dist=0 (0: fit the sheet)   --banner=1 (as army_model shows them)   --focus=x,y,z
extends SceneTree

const InkLook := preload("res://map3d/ink/ink_look.gd")
const ArmyBase := preload("res://map3d/pieces/army_base.gd")
const COLORS := ["#a8322d", "#2f5d8c", "#4a7a45", "#c8912f", "#6d4a86", "#2f7f7c", "#8c5a34", "#b8b2a2"]

var opt := {"kinds": "", "set": "land", "cols": "6", "yaw": "28", "pitch": "30", "dist": "0", "banner": "0", "out": "", "focus": "",
	"turn": "0", "color": "-1", "gap": "0.42", "layout": "0"}


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	_run.call_deferred()


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	world.add_child(sun)
	InkLook.apply(world, env.environment, sun)
	var ships: bool = opt["set"] == "ships"
	var bodies: GDScript = load("res://map3d/pieces/%s.gd" % ("ship_bodies" if ships else "unit_bodies"))
	var kinds: Array = Array(String(opt["kinds"]).split(",", false)) if opt["kinds"] != "" else bodies.KINDS
	var cols := mini(int(opt["cols"]), kinds.size())
	var rows := ceili(kinds.size() / float(cols))
	var gap := float(opt["gap"]) * (1.35 if ships else 1.0)
	_floor(world, Color("#9fb9bf") if ships else Color("#cfc795"))
	for i in kinds.size():
		var c := Color(COLORS[(i if int(opt["color"]) < 0 else int(opt["color"])) % COLORS.size()])
		var at := Vector3((i % cols - (cols - 1) * 0.5) * gap, 0.0, (i / cols - (rows - 1) * 0.5) * gap * (0.8 if ships else 1.0))
		var piece: Node3D
		if opt["banner"] == "1" and not ships:
			var model: GDScript = load("res://map3d/pieces/army_model.gd")
			model.figures = "ww1"
			piece = model.create(c, null, false, int(opt["layout"]), kinds[i])
		else:
			var mi := MeshInstance3D.new()
			mi.mesh = bodies.body_mesh(kinds[i], c) if ships else bodies.body_mesh(kinds[i], c, "adrian", int(opt["layout"]))
			mi.material_override = InkLook.prop({"mute": 0.12, "lift": 0.22, "body": 1.0})
			mi.rotation.y = deg_to_rad(float(opt["turn"]))
			piece = mi
			print("%-14s %6d tris  %s" % [kinds[i], mi.mesh.surface_get_array_index_len(0) / 3, _extent(mi.mesh)])
			if not ships:
				var base := ArmyBase.create(c)
				world.add_child(base)
				base.lay(PackedVector3Array([at]), func(_q: Vector2) -> float: return 0.0)
		world.add_child(piece)
		piece.position = at
	var cam := Camera3D.new()
	cam.fov = 40
	cam.near = 0.02
	world.add_child(cam)
	var p := deg_to_rad(float(opt["pitch"]))
	var y := deg_to_rad(float(opt["yaw"]))
	var d := float(opt["dist"])
	if d <= 0.0:
		d = maxf(cols * gap / 1.12, rows * gap * 1.1) + 0.25
	var mid := Vector3(0, 0.1, 0)
	if opt["focus"] != "":
		var f := String(opt["focus"]).split_floats(",")
		mid = Vector3(f[0], f[1], f[2])
	cam.position = mid + Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * d
	cam.look_at(mid, Vector3.UP)
	InkLook.update(sun, d)
	for i in 6:
		await process_frame
	RenderingServer.force_draw()
	if opt["out"] != "":
		root.get_texture().get_image().save_png(opt["out"])
		print("saved ", opt["out"])
	quit()


## How far the model reaches from its middle, how near it comes to the banner pole, and its lowest and highest points.
func _extent(mesh: ArrayMesh) -> String:
	var far := 0.0
	var near := 1.0
	for v in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		far = maxf(far, Vector2(v.x, v.z).length())
		near = minf(near, Vector2(v.x, v.z).length())
	var box := mesh.get_aabb()
	return "reach %.3f  pole %.3f  y %.3f .. %.3f" % [far, near, box.position.y, box.end.y]


func _floor(world: Node3D, tone: Color) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	var arr := plane.get_mesh_arrays()
	var cols := PackedColorArray()
	cols.resize(arr[Mesh.ARRAY_VERTEX].size())
	cols.fill(tone)
	arr[Mesh.ARRAY_COLOR] = cols
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = InkLook.prop({"body": 0.3})
	world.add_child(mi)
