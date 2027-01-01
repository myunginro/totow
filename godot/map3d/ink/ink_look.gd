## The field-manual look in 3D: paper background, one low sun, ink-and-wash materials, pen outlines over everything.
##   const InkLook = preload("res://map3d/ink/ink_look.gd")
##   InkLook.apply(world, environment, sun)        once
##   mesh.material_override = InkLook.prop()       pieces and props (vertex colours, sRGB)
extends RefCounted

const Materials := preload("res://map3d/fx/materials.gd")
const GROUND := preload("res://map3d/ink/ink_ground.gdshader")
const PROP := preload("res://map3d/ink/ink_prop.gdshader")
const POST := preload("res://map3d/ink/ink_post.gdshader")
const EDGE := preload("res://map3d/ink/ink_edge.gdshader")
const PAPER := Color(0.945, 0.930, 0.890)

## The player's "shadows" setting. Set on the main thread only (App.apply_graphics), never while rules run.
static var shadows := true
static var grain := false          # the paper's tooth and stains laid over the whole picture
const GRAIN := 0.5


static func apply(world: Node3D, env: Environment, sun: DirectionalLight3D) -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = PAPER
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = false
	sun.rotation_degrees = Vector3(-37, -62, 0)
	sun.light_color = Color.WHITE
	sun.light_energy = 1.0
	sun.shadow_enabled = shadows
	sun.shadow_bias = 0.06            # any less and gentle slopes shade themselves in fine stripes
	sun.shadow_normal_bias = 2.0
	sun.shadow_blur = 1.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 16.0
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	world.add_child(outlines())


## Bare paper at the height the drawing settles to, out past the horizon.
static func sheet(y: float) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.position.y = y - 0.002
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = PAPER
	plane.material = m           # on the mesh, so that map3d's re-dressing passes it by
	return mi


## Shadow detail follows the camera distance.
static func update(sun: DirectionalLight3D, dist: float) -> void:
	sun.directional_shadow_max_distance = clampf(dist * 2.2, 9.0, 70.0)
	sun.shadow_enabled = shadows and dist < 34.0


## For a map that is already up, when the setting is changed.
static func set_grain(world: Node) -> void:
	var over: MeshInstance3D = world.get_node_or_null("InkOutlines")
	if over != null:
		over.material_override.set_shader_parameter("paper_amount", GRAIN if grain else 0.0)


static func outlines() -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var mi := MeshInstance3D.new()
	mi.name = "InkOutlines"
	mi.mesh = quad
	var m := make(POST, {"paper_amount": GRAIN if grain else 0.0})
	m.render_priority = -100        # before labels and other see-through things, which stay crisp
	mi.material_override = m
	mi.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func ground(params: Dictionary = {}) -> ShaderMaterial:
	return make(GROUND, params)


static func prop(params: Dictionary = {}) -> ShaderMaterial:
	return make(PROP, params)


static func make(shader: Shader, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("grain_tex", Materials.grain())
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


## The pen line for ribbons made by edge_mesh(): even in width at any distance.
static func edge() -> ShaderMaterial:
	if _edge_mat == null:
		_edge_mat = ShaderMaterial.new()
		_edge_mat.shader = EDGE
	return _edge_mat


## Closed outlines as ribbons for edge(): two points lie on each corner and the shader moves them apart.
static func edge_mesh(loops: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var runs := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for l in loops:
		var from := v.size()
		var n: int = l.size()
		for i in n:
			var run: Vector3 = (l[(i + 1) % n] - l[(i + n - 1) % n]).normalized()
			for side in [-1.0, 1.0]:
				v.append(l[i])
				runs.append(run)
				uv.append(Vector2(side, 0.0))
			var a := from + i * 2
			var b := from + ((i + 1) % n) * 2
			idx.append_array(PackedInt32Array([a, a + 1, b, b, a + 1, b + 1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = runs
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static var _edge_mat: ShaderMaterial
