## Preview of the army piece: several nations marching over a patch of mini-hexes. Lighting as in map3d.gd.
## Run:  godot --path . res://map3d/pieces/preview/preview.tscn
## Screenshots then quit:  ... -- --shot=/some/dir   (saves army_near/map/far/top.png there)
extends Node3D

const ArmyModel = preload("res://map3d/pieces/army_model.gd")
const R := 0.19
const NATIONS := ["Savona", "Aurebor", "Qolla", "Khasadar", "Pashar Empire", "Kahedriya", "Amoridad", "Mari Dorion"]

var cam: Camera3D
var armies: Array = []


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#2f4a5c")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#8890a0")
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 1.1
	add_child(sun)
	_ground()
	cam = Camera3D.new()
	cam.fov = 40
	add_child(cam)
	for i in NATIONS.size():
		var a := ArmyModel.create(GameState.NATION_COLORS[i], ArtMap.crest(NATIONS[i]))
		add_child(a)
		a.set_count([3, 7, 1, 12, 5, 2, 9, 4][i])
		var home := Vector3((i % 4 - 1.5) * 0.66, 0.0, (i / 4) * 0.9 - 0.55)
		a.position = home
		armies.append(a)
		if i != 1 and i != 6:      # two stand still
			_patrol(a, home, i)
	_view(3.0, 42.0, 0.0)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shoot(arg.trim_prefix("--shot="))


func _patrol(a: Node3D, home: Vector3, i: int) -> void:
	var w := R * sqrt(3.0)
	var out := PackedVector3Array([home, home + Vector3(w * 0.5, 0, 0.29), home + Vector3(-w * 0.5, 0, 0.29), home])
	while true:
		a.march(out, 3.0 + i * 0.2)
		await a.arrived
		await get_tree().create_timer(0.6).timeout


func _view(dist: float, pitch: float, yaw: float) -> void:
	var p := deg_to_rad(pitch)
	var y := deg_to_rad(yaw)
	cam.position = Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * dist
	cam.look_at(Vector3(0, 0.1, 0), Vector3.UP)


func _ground() -> void:
	var cols := [Color("#b8b46a"), Color("#cbb886"), Color("#a9a866"), Color("#b3a48a")]
	var mats := []
	for c in cols:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		mats.append(m)
	var hex := CylinderMesh.new()
	hex.top_radius = R * 0.97
	hex.bottom_radius = R * 0.97
	hex.height = 0.04
	hex.radial_segments = 6
	hex.rings = 0
	for row in range(-9, 10):
		for col in range(-10, 11):
			var mi := MeshInstance3D.new()
			mi.mesh = hex
			mi.material_override = mats[absi(row * 7 + col * 3) % 4]
			mi.position = Vector3((col + 0.5 * absi(row % 2)) * R * sqrt(3.0), -0.02, row * R * 1.5)
			add_child(mi)


func _shoot(dir: String) -> void:
	get_window().size = Vector2i(1600, 900)
	for v in [["near", 2.2, 30.0, 0.0], ["map", 7.0, 55.0, 40.0], ["far", 22.0, 62.0, 0.0], ["top", 4.0, 85.0, 0.0]]:
		_view(v[1], v[2], v[3])
		await get_tree().create_timer(1.3).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/army_%s.png" % [dir, v[0]])
		print(v[0], " draw calls: ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	# march check: an L-shaped walk seen from close by, shot mid-way, then `arrived`
	for a in armies:
		a.visible = false
	var m: Node3D = ArmyModel.create(GameState.NATION_COLORS[1], ArtMap.crest("Aurebor"))
	add_child(m)
	m.set_count(6)
	m.position = Vector3(-0.5, 0, 0)
	_view(1.6, 28.0, 0.0)
	var got := [false]
	m.arrived.connect(func(): got[0] = true)
	m.march(PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.3, 0, 0), Vector3(0.3, 0, 0.3)]), 2.0)
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/army_march.png" % dir)
	await get_tree().create_timer(1.6).timeout
	print("arrived: ", got[0], " at ", m.position, " marching: ", m.is_marching())
	got[0] = false
	m.march(PackedVector3Array([Vector3.ZERO]), 0.0)
	await get_tree().create_timer(0.2).timeout
	print("zero-length arrived: ", got[0], " at ", m.position)
	get_tree().quit()
