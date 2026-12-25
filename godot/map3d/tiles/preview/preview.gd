## Preview of the modular terrain kit. Run from godot/:
##   godot --path . -s res://map3d/tiles/preview/preview.gd
## SHOT_DIR=/some/dir saves the views as PNG and quits; without it, keys 1-4 switch views.
extends SceneTree

const Tiles := preload("res://map3d/tiles/terrain_tiles.gd")
const MH := preload("res://map3d/minihex.gd")

const PARTS := ["base:plains", "wall", "cliff", "coast", "coast_tail_a", "beach", "river", "road_arm", "road_arm_worn", "road_hub", "road_step",
	"rail_arm", "rail_arm_worn", "rail_hub", "bridge", "tree_round", "tree_pine", "palm", "rock", "peak", "hill",
	"tuft", "reed", "pool", "field", "plot", "speck", "dryline", "wave"]


class FakeOM:
	var is_sea := [true, false]
	var names := ["Sea", "Land"]


class FakeMap:
	var keys: Array[Vector2i] = []
	var index := {}
	var centre := PackedVector2Array()
	var water := PackedByteArray()
	var tid: Array[String] = []
	var rid := PackedInt32Array()
	var heights := PackedFloat32Array()
	var om := FakeOM.new()

	func height(i: int) -> float:
		return heights[i]


class FakeState:
	var TT := {}
	var T := {}
	var rivers := {}
	var regions := {}
	var players := []
	var seas := {"Sea": {"far": false}}


var cam: Camera3D
var views: Array = []          # [Node3D, target, distance, pitch]
var frame := 0
var current := 0
var shot_dir := OS.get_environment("SHOT_DIR")


func _initialize() -> void:
	root.size = Vector2i(1600, 900)
	root.msaa_3d = Viewport.MSAA_4X
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#d9d3c4")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#ffffff")
	env.environment.ambient_light_energy = 0.62
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -45, 0)
	sun.light_energy = 0.5
	root.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 40
	cam.near = 0.1
	root.add_child(cam)
	views = [_parts_view(), _terrain_view(), _patch_view()]
	var p: Array = views[2]
	views.append([p[0], p[1] + Vector3(-0.15, 0, 0.1), 1.5, 40.0])
	_show(0)


func _label(parent: Node3D, text: String, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 40
	l.pixel_size = 0.0007
	l.outline_size = 0
	l.modulate = Color("#2b2418")
	l.rotation_degrees = Vector3(-90, 0, 0)
	l.position = pos
	parent.add_child(l)


func _parts_view() -> Array:
	var v := Node3D.new()
	root.add_child(v)
	for i in PARTS.size():
		var pos := Vector3((i % 8) * 0.5, 0, (i / 8) * 0.5)
		if PARTS[i] != "base:plains":
			_add(v, Tiles.part_mesh("base:sea" if PARTS[i].begins_with("coast") or PARTS[i] == "wave" else "base:plains"), pos)
		_add(v, Tiles.part_mesh(PARTS[i]), pos)
		var m := Tiles.part_mesh(PARTS[i])
		var tris: int = 0 if m.get_surface_count() == 0 else m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() / 3
		_label(v, "%s (%d)" % [PARTS[i], tris], pos + Vector3(0, 0.01, 0.235))
	return [v, Vector3(1.75, 0, 0.8), 4.2, 66.0]


func _add(parent: Node3D, mesh: Mesh, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)


## Every terrain: four seeds, then the same hex kept clear and with a road through it.
func _terrain_view() -> Array:
	var v := Node3D.new()
	root.add_child(v)
	var batch := {}
	var row := 0
	for t in Tiles.TERRAIN:
		var x0 := float(row / 6) * 3.0
		var z := float(row % 6) * 0.40
		_label(v, t, Vector3(x0 - 0.38, 0.01, z))
		for k in 6:
			var info := {"terrain": t, "seed": k * 37 + 5, "clear": k == 4}
			if k == 5 and not Tiles.is_water(t):
				info["road"] = 1 | 8
			Tiles.add_hex(batch, Tiles.compose(info), Vector3(x0 + k * 0.38, 0, z), k)
		row += 1
	v.add_child(Tiles.build_batch(batch))
	return [v, Vector3(2.45, 0, 1.0), 4.6, 64.0]


func _patch_view() -> Array:
	var v := Node3D.new()
	root.add_child(v)
	var mh := FakeMap.new()
	var st := FakeState.new()
	st.players = [{"color": Color("#8d5f9c")}, {"color": Color("#4a72a8")}]
	# territory: [centre in cells, terrain, level, holding]
	var seeds := [["a", Vector2i(3, 2), "plains", 0, "west"], ["b", Vector2i(7, 1), "forest", 1, "west"],
		["c", Vector2i(12, 2), "mountains", 3, "north"], ["d", Vector2i(10, 5), "hills", 2, "north"],
		["e", Vector2i(4, 7), "urban", 0, "south"], ["f", Vector2i(8, 9), "steppe", 0, "south"],
		["g", Vector2i(13, 8), "jungle", 1, "east"], ["h", Vector2i(2, 11), "marsh", 0, "east"]]
	st.regions = {"west": {"owner": 0}, "north": {"owner": 1}, "south": {"owner": null}, "east": {"owner": null}}
	for s in seeds:
		st.TT[s[0]] = s[2]
		st.T[s[0]] = {"h": s[4]}
	for y in 13:
		for x in 17:
			var c := Vector2i(x, y)
			var p := OrganicMap.hex_center(c) * Tiles.R
			var edge := Vector2((p.x - 2.7) / 2.75, (p.y - 1.7) / 1.95).length() + 0.08 * sin(x * 1.7 + y * 0.9)
			var lake := Vector2(x - 6, y - 5).length() < 1.2
			var wet := edge > 1.0 or lake
			var best := ""
			var bd := INF
			var lvl := 0
			for s in seeds:
				var d: float = p.distance_to(OrganicMap.hex_center(s[1]) * Tiles.R)
				if d < bd:
					bd = d
					best = s[0]
					lvl = s[3]
			mh.index[c] = mh.keys.size()
			mh.keys.append(c)
			mh.centre.append(p)
			mh.water.append(1 if wet else 0)
			mh.tid.append("" if wet else best)
			mh.rid.append(1 if lake else (0 if wet else 1))
			var relief := 0.035 * absf(sin(x * 2.3 + y)) if best in ["c", "d"] else 0.0
			mh.heights.append(Tiles.WATER_Y if wet else 0.05 + Tiles.LEVEL_H * lvl + relief)
	for pair in [["a", "b"], ["d", "e"], ["d", "f"], ["b", "d"]]:
		st.rivers[Terrain.ekey(pair[0], pair[1])] = true
	var road := {}
	var rail := {}
	for x in range(2, 15):
		var i: int = mh.index[Vector2i(x, 6 if x < 9 else 5)]
		if mh.water[i] == 0:
			road[i] = 2 if x >= 13 else 0
	for y in range(1, 11):
		var i: int = mh.index[Vector2i(3 + y / 2, y)]
		if mh.water[i] == 0:
			rail[i] = 0
	v.add_child(Tiles.build_batch(Tiles.compose_map(mh, st, road, rail)))
	var b := MeshInstance3D.new()
	b.mesh = Tiles.border_mesh(mh, st)
	v.add_child(b)
	return [v, Vector3(2.7, 0, 1.85), 6.0, 55.0]


func _show(i: int) -> void:
	current = i
	for k in views.size():
		views[k][0].visible = false
	views[i][0].visible = true
	var pr := deg_to_rad(views[i][3])
	var tgt: Vector3 = views[i][1]
	cam.position = tgt + Vector3(0, sin(pr), cos(pr)) * float(views[i][2])
	cam.look_at_from_position(cam.position, tgt, Vector3.UP)


func _process(_delta: float) -> bool:
	if shot_dir == "":
		for k in views.size():
			if Input.is_key_pressed(KEY_1 + k):
				_show(k)
		return false
	frame += 1
	if frame % 20 == 0:
		root.get_texture().get_image().save_png("%s/tiles_%d.png" % [shot_dir, current])
		if current + 1 >= views.size():
			return true
		_show(current + 1)
	return false
