## Tries the fx look on the current Map3D + terrain.gdshader path by patching a COPY of the shader in memory,
## exactly as the integration notes describe. World setup only: no rounds are played.
##   SHOT_DIR=/tmp/fx Godot --path . -s res://map3d/fx/preview/terrain_patch.gd
extends SceneTree

const Lighting := preload("res://map3d/fx/lighting.gd")
const Materials := preload("res://map3d/fx/materials.gd")

var map
var frame := 0
var step := 0
var steps: Array = []


static func patch(code: String) -> String:
	var inc := ""
	for f in ["paper", "sea", "edge"]:
		inc += "#include \"res://map3d/fx/%s.gdshaderinc\"\n" % f
	code = _sub(code, "render_mode unshaded, cull_back;\n", "render_mode unshaded, cull_back;\n" + inc)
	# relief settles into the sheet near the edge
	code = _sub(code, "\tif (fog_on == 1 && hexmode == 1) {", "\tif (VERTEX.y > 0.02) VERTEX.y = mix(VERTEX.y, 0.02, smoothstep(0.05, 0.75, fx_edge(wpos.xz)));\n\tif (fog_on == 1 && hexmode == 1) {")
	# field-manual sea: replace the flat wash and the repeating ripple rings
	var a := code.find("col = mix(paper, vec3(0.60, 0.68, 0.72)")
	var tail := "col = mix(col, ink, ripple * 0.45);"
	var b := code.find(tail, a) + tail.length()
	assert(a > 0 and b > a)
	code = code.substr(0, a) + "col = fx_sea(p, TIME, true);" + code.substr(b)
	# the old screen vignette goes (lighting.gd's overlay does it); the sheet's edge goes in its place
	a = code.find("\tif (style == 7) { vec2 sc = SCREEN_UV - 0.5;")
	b = code.find("\n", a)
	assert(a > 0)
	return code.substr(0, a) + "\tcol = mix(col, fx_edge_paper(p), fx_edge(p));" + code.substr(b)


static func _sub(s: String, what: String, with_: String) -> String:
	assert(s.contains(what), what)
	return s.replace(what, with_)


func _setup() -> void:
	root.size = Vector2i(1600, 900)
	Content.load_all()
	var s := GameState.new()
	s.load_world(WorldGen.generate(6, 11, {"size": "standard"}))
	Rules.new(s).setup([], [])
	map = load("res://map3d/map3d.gd").new()
	map.size = Vector2(1600, 900)
	root.add_child(map)
	map.setup(s)

	var origin: Vector2 = map.om.origin
	var size: Vector2 = Vector2(map.om.nx, map.om.nz) * map.om.step
	var env: WorldEnvironment
	var sun: DirectionalLight3D
	for c in map.world.get_children():
		if c is WorldEnvironment:
			env = c
		elif c is DirectionalLight3D:
			sun = c
	Lighting.apply(map.world, env.environment, sun)
	Materials.set_map_rect(origin, size)
	map.world.add_child(Materials.paper_sheet(-0.2))

	var sh := Shader.new()
	sh.code = patch(load("res://map3d/terrain.gdshader").code)
	map.mat.shader = sh
	var mh = map.mh
	var params: Dictionary = Materials.shore_texture(func(p): var i: int = mh.index_at(p); return i >= 0 and mh.water[i] == 0, origin, size)
	params.merge({"map_origin": origin, "map_size": size, "grain_tex": Materials.grain(), "style": 7})
	for k in params:
		map.mat.set_shader_parameter(k, params[k])

	var mid := Vector3(origin.x + size.x * 0.5, 0, origin.y + size.y * 0.5)
	var land := Vector3(origin.x + size.x * 0.3, 0, origin.y + size.y * 0.5)
	steps = [["terrain_far", mid, 70.0, 45.0], ["terrain_mid", land, 50.0, 11.0], ["terrain_low", Vector3(origin.x + 3.0, 0, mid.z), 24.0, 8.0]]
	_go()


func _go() -> void:
	var s: Array = steps[step]
	map.target = s[1]
	map.pitch = s[2]
	map.dist = s[3]
	map._place_camera()
	Lighting.update(map.zoom01())
	frame = 0


func _process(_d: float) -> bool:
	if map == null:
		_setup()    # not in _initialize: the camera has to be inside the tree
		return false
	frame += 1
	if frame < 15:
		return false
	root.get_texture().get_image().save_png(OS.get_environment("SHOT_DIR").path_join(steps[step][0] + ".png"))
	print("saved ", steps[step][0])
	step += 1
	if step >= steps.size():
		return true
	_go()
	return false
