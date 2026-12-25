## Sun, ambient, sky, haze, shadows and the paper overlay. Load with preload("res://map3d/fx/lighting.gd").
##   apply(world, env, sun)   once, after they exist
##   update(zoom01)           whenever the camera moves: Map3D.zoom01(), 0 = closest, 1 = furthest (logarithmic)
extends RefCounted

const Materials := preload("res://map3d/fx/materials.gd")
const SKY := preload("res://map3d/fx/sky.gdshader")
const OVERLAY := preload("res://map3d/fx/overlay.gdshader")

const DIST_MIN := 2.2    # the camera distances zoom01 runs between (as in map3d.gd)
const DIST_MAX := 45.0

const HAZE := Color(0.955, 0.945, 0.915)        # = paper_col, so the sheet runs into the horizon
const SUN_COL := Color(1.0, 0.92, 0.78)
const AMBIENT_COL := Color(0.70, 0.76, 0.90)    # cool fill, so shadows read blue-grey against the warm sun

static var _env: Environment
static var _sun: DirectionalLight3D


static func apply(world: Node3D, env: Environment, sun: DirectionalLight3D) -> void:
	_env = env
	_sun = sun

	var sm := ShaderMaterial.new()
	sm.shader = SKY
	sm.set_shader_parameter("horizon_col", HAZE)
	sm.set_shader_parameter("grain_tex", Materials.grain())
	var sky := Sky.new()
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = AMBIENT_COL
	env.ambient_light_energy = 0.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	# linear keeps the painted colours as authored; filmic curves turn the paper grey
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = HAZE
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.0
	env.fog_density = 1.0
	env.fog_depth_curve = 1.0
	env.fog_sky_affect = 0.0

	sun.rotation_degrees = Vector3(-36, -62, 0)    # low from the left: shadows fall right and a little back
	sun.light_color = SUN_COL
	sun.light_energy = 0.64
	sun.light_specular = 0.0
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.9
	sun.shadow_bias = 0.02
	sun.shadow_normal_bias = 0.6
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_fade_start = 0.85
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)

	if world.get_node_or_null("FxOverlay") == null:
		var layer := CanvasLayer.new()
		layer.name = "FxOverlay"
		var rect := ColorRect.new()
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var om := ShaderMaterial.new()
		om.shader = OVERLAY
		om.set_shader_parameter("grain_tex", Materials.grain())
		rect.material = om
		layer.add_child(rect)
		world.add_child(layer)

	update(0.5)


## Shadow tidy-up for the node terrain_tiles.build_batch() returns: flat ink marks, roads and grid lines stop
## going through the shadow pass, and the open wall / cliff strips cast from both faces so raised hexes throw shadows.
static func trim_shadows(root: Node, min_height: float = 0.03) -> void:
	for c in root.get_children():
		if c is MultiMeshInstance3D and c.multimesh != null and c.multimesh.mesh != null:
			var part: String = c.get_meta("part", "")
			if part == "wall" or part == "cliff":
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			elif c.multimesh.mesh.get_aabb().size.y < min_height:
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trim_shadows(c, min_height)


static func update(camera_zoom01: float) -> void:
	if not is_instance_valid(_sun) or _env == null:
		return
	var z := clampf(camera_zoom01, 0.0, 1.0)
	var dist := DIST_MIN * pow(DIST_MAX / DIST_MIN, z)
	z = (dist - DIST_MIN) / (DIST_MAX - DIST_MIN)    # the rest scales with distance, not wheel notches
	# haze starts beyond what is being looked at, and closes in near the ground to soften the horizon
	_env.fog_depth_begin = dist + lerpf(6.0, 12.0, z)
	_env.fog_depth_end = dist + lerpf(34.0, 75.0, z)
	# shadow resolution is spent where the camera can see it
	_sun.directional_shadow_max_distance = lerpf(14.0, 75.0, z)
	_sun.directional_shadow_split_1 = lerpf(0.12, 0.45, z)
