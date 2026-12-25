## A building drawn as a picture for the interface: its model from the map in the same ink and light, on bare paper.
##   box.add_child(ModelPic.of("watermill", 150))       a building model (the "model" of a development or wonder)
## The first one of each kind is drawn in a small viewport of its own, which is then put away: the picture is kept.
extends Control

const Structures := preload("res://map3d/structures/structures.gd")
const InkLook := preload("res://map3d/ink/ink_look.gd")
const SHARP := 2                   # picture pixels to an interface unit

static var _kept := {}             # "model:px" -> Texture2D

var model := ""
var px := 0
var _vp: SubViewport


static func of(model_: String, px_: int) -> Control:
	var c: Control = load("res://ui/model_pic.gd").new()
	c.model = model_
	c.px = px_
	c.custom_minimum_size = Vector2(px_, px_)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _ready() -> void:
	if model == "" or _kept.has(_key()):
		return
	_vp = _studio()
	add_child(_vp)
	# drawn twice: a shader may not be ready for the first
	for i in 2:
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
	var img := _vp.get_texture().get_image()
	if img != null and not img.is_empty():
		_kept[_key()] = ImageTexture.create_from_image(img)
	_vp.queue_free()
	_vp = null
	queue_redraw()


func _key() -> String:
	return "%s:%d" % [model, px]


func _draw() -> void:
	if _kept.has(_key()):
		var side := minf(size.x, size.y)
		draw_texture_rect(_kept[_key()], Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side)), false)


func _studio() -> SubViewport:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.size = Vector2i(px, px) * SHARP
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var world := Node3D.new()
	vp.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var sun := DirectionalLight3D.new()
	world.add_child(env)
	world.add_child(sun)
	InkLook.apply(world, env.environment, sun)
	env.environment.background_color = FM.PAPER
	var mat := InkLook.prop({"body": 0.6, "mute": 0.1})      # as on the map
	var thing := Node3D.new()
	world.add_child(thing)
	var box := AABB()
	for p in Structures.parts_of(model):
		if p["wet"]:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = p["mesh"]
		mi.transform = p["transform"]
		mi.material_override = mat
		thing.add_child(mi)
		var b: AABB = mi.transform * mi.mesh.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	if Structures.has_plot(model):
		var plot: Array = Structures.plot(model, 1)
		for i in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = plot[i]
			mi.material_override = InkLook.edge() if i == 1 else mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			thing.add_child(mi)
	thing.rotation.y = -0.42
	# paper at ground level: a plot's foundations go far into the ground
	var plane := PlaneMesh.new()
	plane.size = Vector2(20, 20)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = FM.PAPER
	plane.material = m
	var sheet := MeshInstance3D.new()
	sheet.mesh = plane
	sheet.position.y = -0.012
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(sheet)
	var cam := Camera3D.new()
	cam.fov = 24
	cam.near = 0.05
	world.add_child(cam)
	var r := maxf(box.size.length() * 0.5, 0.05)
	var mid := thing.transform * box.get_center()
	var away := Vector3(0, sin(0.52), cos(0.52)) * (r * 1.02 / sin(deg_to_rad(12.0)))
	cam.look_at_from_position(mid + away, mid)
	return vp
