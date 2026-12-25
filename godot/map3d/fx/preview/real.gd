## The fx look on the real generated map, using map3d/tiles. World setup only: no rounds are played.
##   Godot --path . -s res://map3d/fx/preview/real.gd        env: SHOT_DIR, BENCH=1
extends SceneTree

const Lighting := preload("res://map3d/fx/lighting.gd")
const Materials := preload("res://map3d/fx/materials.gd")

var frame := 0
var cam: Camera3D
var om
var sun: DirectionalLight3D
var tiles: Node3D
var dir := ""
var steps: Array = []
var step := 0


func _initialize() -> void:
	dir = OS.get_environment("SHOT_DIR")
	var Tiles = load("res://map3d/tiles/terrain_tiles.gd")
	root.size = Vector2i(1600, 900)
	root.msaa_3d = Viewport.MSAA_4X
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Content.load_all()
	var s := GameState.new()
	s.load_world(WorldGen.generate(6, 11, {"size": "standard"}))
	Rules.new(s).setup([], [])
	om = OrganicMap.new()
	om.minihex = 0.19
	om.build(s, s.world_seed)
	var mh := MiniHex.new()
	mh.build(om, s, 0.19)
	var origin: Vector2 = om.origin
	var size: Vector2 = Vector2(om.nx, om.nz) * om.step

	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	world.add_child(env)
	sun = DirectionalLight3D.new()
	world.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 40
	cam.near = 0.1
	world.add_child(cam)
	Lighting.apply(world, env.environment, sun)
	if OS.get_environment("NOSHADOW") == "1":
		sun.shadow_enabled = false
	Materials.set_map_rect(origin, size)
	world.add_child(Materials.paper_sheet())

	var shore: Dictionary = Materials.shore_texture(func(p): var i: int = mh.index_at(p); return i >= 0 and mh.water[i] == 0, origin, size)
	var batch: Dictionary = Tiles.compose_map(mh, s)
	batch.erase("wave")        # one mark per hex reads as a pattern; the sea shader draws its own
	tiles = Tiles.build_batch(batch, Materials.tile(shore))
	var fog := PackedByteArray()
	fog.resize(mh.keys.size())
	var owners := {}
	for i in mh.keys.size():
		var x: float = (mh.centre[i].x - origin.x) / size.x
		fog[i] = 2 if x < 0.66 else (1 if x < 0.8 else 0)
		var h: String = s.T.get(mh.tid[i], {}).get("h", "")
		if h != "" and s.regions[h]["owner"] >= 0:
			owners[i] = s.players[s.regions[h]["owner"]].color
	Tiles.update_instances(tiles, fog, owners)
	Lighting.trim_shadows(tiles)
	world.add_child(tiles)
	var border := MeshInstance3D.new()
	border.mesh = Tiles.border_mesh(mh, s, fog)
	border.material_override = Materials.ink()
	border.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(border)

	var mid := Vector3(origin.x + size.x * 0.5, 0, origin.y + size.y * 0.5)
	var land := Vector3(origin.x + size.x * 0.3, 0, origin.y + size.y * 0.5)
	# name, target, pitch, distance
	steps = [["real_far", mid, 70.0, 45.0], ["real_mid", land, 52.0, 11.0], ["real_near", land, 24.0, 3.5], ["real_edge", Vector3(origin.x + 3.0, 0, mid.z), 30.0, 12.0],
		["real_coast", Vector3(origin.x + size.x * 0.42, 0, origin.y + size.y * 0.75), 40.0, 7.0]]
	_go(0)


func _go(i: int) -> void:
	var s: Array = steps[i]
	var p := deg_to_rad(s[2])
	cam.look_at_from_position(s[1] + Vector3(0, sin(p), cos(p)) * s[3], s[1], Vector3.UP)
	Lighting.update(log(s[3] / 2.2) / log(45.0 / 2.2))
	frame = 0


func _time(label: String) -> void:
	if frame == 30:
		set_meta("t", Time.get_ticks_usec())
	if frame == 150:
		print("%s %s: %.2f ms" % [steps[step][0], label, (Time.get_ticks_usec() - int(get_meta("t"))) / 120000.0])


func _process(_d: float) -> bool:
	frame += 1
	var bench := OS.get_environment("BENCH") == "1"
	var phases := ["full", "no shadows", "no material", "no material, no shadows"] if bench else [""]
	var phase := int(get_meta("phase", 0))
	if bench:
		_time(phases[phase])
	if frame < (151 if bench else 12):
		return false
	if not bench:
		root.get_texture().get_image().save_png(dir.path_join(steps[step][0] + ".png"))
		print("saved ", steps[step][0])
	if phase + 1 < phases.size():
		phase += 1
		sun.shadow_enabled = phase % 2 == 0
		if phase == 2:
			var m: Material = load("res://map3d/tiles/terrain_tiles.gd").placeholder_material()
			set_meta("mat", tiles.get_child(0).material_override)
			for c in tiles.get_children():
				c.material_override = m
		set_meta("phase", phase)
		frame = 0
		return false
	if bench:
		for c in tiles.get_children():
			c.material_override = get_meta("mat")
		sun.shadow_enabled = true
		set_meta("phase", 0)
	step += 1
	if step >= steps.size():
		return true
	_go(step)
	return false
