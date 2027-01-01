## An army on the map: a group of small men for each unit, or a stack of counters (army_mass.gd). The `chosen` one stands
## under a flag with the nation's crest and the number of units. With figures = "line", the old look: a small formation of box soldiers on a base.
## Load with preload (no class_name):
##   const ArmyModel = preload("res://map3d/pieces/army_model.gd")
##   var a := ArmyModel.create(player.color, ArtMap.crest(civ))
##   parent.add_child(a); a.position = p; a.set_count(5)
##   a.march(PackedVector3Array([p, q, r]), 1.5); await a.arrived
## The origin is on the ground. The flag's top is at 0.45, and the flag and count grow with camera distance so they stay readable when zoomed out.
extends Node3D

signal arrived

const BODY_SHADER := preload("army_body.gdshader")
const BANNER_SHADER := preload("army_banner.gdshader")
const ShipBodies := preload("ship_bodies.gd")
const InkLook := preload("res://map3d/ink/ink_look.gd")
const ArmyMass := preload("army_mass.gd")

const BASE_R := 0.165
const BASE_H := 0.024
const POLE_TOP := 0.45
const CROSS_Y := 0.43
const CLOTH_W := 0.18
const CLOTH_H := 0.2
const LABEL_PX := 0.0019
const FLAG := Vector2(0.29, 0.165)      # the wide flag of the ww1 look; as in army_banner.gdshader

static var overhead := false     # seen from straight above: plan_marks.gd draws flat flags, so the banner is put away
static var figures := "line"    # "line" (box soldiers in shakos) or "ww1" (army_mass.gd, ship_bodies.gd)

static var _body_meshes := {}   # colour html -> ArrayMesh
static var _banner_mesh: ArrayMesh
static var _crests := {}        # source texture -> mipmapped copy

var _body: MeshInstance3D
var _banner: MeshInstance3D
var _label: Label3D
var _count := 0
var _body_mat: ShaderMaterial
var _banner_mat: ShaderMaterial

var _path := PackedVector3Array()
var _lengths := PackedFloat32Array()  # distance along the path at each point
var _duration := 0.0
var _elapsed := 0.0
var _marching := false
var _march_amount := 0.0
var _heading := 0.0
var _march_id := 0
var ground := Callable()  # height of the land at a map point; unset = flat
var squads: Array = []   # the men on the army's other hexes, who turn as it does
var _mass: Node3D
var _squad := false
var chosen := false      # the army in hand: only it has its flag and the line round its men
var _color := Color.WHITE
var _ships: Array = []   # a fleet's ship kinds


## squad: only men, for the other hexes of a wide army: no banner, no count.
static func create(color: Color, crest: Texture2D, squad := false) -> Node3D:
	var a: Node3D = load("res://map3d/pieces/army_model.gd").new()
	a._squad = squad
	a._build(color, crest)
	return a


## A fleet: up to three ships in line abreast under one banner. The waterline is at the origin.
static func fleet(color: Color, crest: Texture2D, kinds: Array) -> Node3D:
	var f: Node3D = load("res://map3d/pieces/army_model.gd").new()
	f._ships = kinds.slice(0, 3)
	f._color = color
	f._build(color, crest)
	return f


func set_ships(kinds: Array) -> void:
	kinds = kinds.slice(0, 3)
	if kinds == _ships and _body.get_child_count() == kinds.size():
		return
	_ships = kinds
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	for n in kinds.size():
		var mi := MeshInstance3D.new()
		mi.mesh = ShipBodies.body_mesh(kinds[n], _color)
		mi.material_override = _body_mat
		mi.position = [Vector3(0, 0, 0.16), Vector3(-0.3, 0, -0.2), Vector3(0.3, 0, -0.2)][n]
		_body.add_child(mi)


## Which units stand here: the figures of each (UnitBodies.kind_of(unit)).
func set_units(kinds: Array) -> void:
	if _mass != null:
		_mass.show_units(kinds)


func set_kind(kind: String, units := 1) -> void:
	set_units(range(units).map(func(_i): return kind))


func _flagged() -> bool:
	return not overhead and (chosen or _mass == null)


func set_count(n: int) -> void:
	_label.text = str(n)
	_count = n
	_label.visible = n > 0 and not _squad and _flagged()


func is_marching() -> bool:
	return _marching


## Turn the formation to face a world-space direction (the banner always faces the camera).
func face(dir: Vector3) -> void:
	if Vector2(dir.x, dir.z).length_squared() > 0.000001:
		_heading = atan2(dir.x, dir.z)
		_body.rotation.y = _heading


## Walk through world-space points at constant speed, taking `duration` seconds in all, then emit `arrived`.
## The first point is where the walk starts (the piece jumps there if it is elsewhere); with a single point it
## walks from where it stands. A new march replaces the one under way (whose `arrived` is never emitted).
func march(path: PackedVector3Array, duration: float) -> void:
	_march_id += 1
	_path = path.duplicate()
	if _path.size() == 1:
		_path.insert(0, _get_pos())
	_lengths = PackedFloat32Array()
	var total := 0.0
	for i in _path.size():
		if i > 0:
			total += _path[i - 1].distance_to(_path[i])
		_lengths.append(total)
	_duration = duration
	_elapsed = 0.0
	if total <= 0.0001 or duration <= 0.0:
		_marching = false
		if not _path.is_empty():
			_set_pos(_path[-1])
		_emit_arrived.call_deferred(_march_id)
		return
	_set_pos(_path[0])
	_marching = true


## The march under way, for squads that go along with it.
func way() -> PackedVector3Array:
	return _path


func walk_time() -> float:
	return _duration


func _emit_arrived(id: int) -> void:
	if id == _march_id:
		arrived.emit()


func _get_pos() -> Vector3:
	return global_position if is_inside_tree() else position


func _set_pos(p: Vector3) -> void:
	if is_inside_tree():
		global_position = p
	else:
		position = p


func _process(delta: float) -> void:
	if _marching:
		_elapsed += delta
		var d: float = minf(_elapsed / _duration, 1.0) * _lengths[-1]
		var i := 1
		while i < _path.size() - 1 and _lengths[i] < d:
			i += 1
		var a := _path[i - 1]
		var b := _path[i]
		var seg := _lengths[i] - _lengths[i - 1]
		_set_pos(a.lerp(b, clampf((d - _lengths[i - 1]) / seg, 0.0, 1.0) if seg > 0.0 else 1.0))
		var dir := b - a
		if Vector2(dir.x, dir.z).length_squared() > 0.000001:
			_heading = lerp_angle(_heading, atan2(dir.x, dir.z), 1.0 - exp(-12.0 * delta))
			_body.rotation.y = _heading
		if _elapsed >= _duration:
			_marching = false
			_set_pos(_path[-1])
			_emit_arrived(_march_id)
	var goal := 1.0 if _marching else 0.0
	if _march_amount != goal:
		_march_amount = move_toward(_march_amount, goal, delta * 6.0)
		if _mass != null:
			_mass.set_march(_march_amount)
		else:
			_body_mat.set_shader_parameter("march", _march_amount)
		_banner_mat.set_shader_parameter("march", _march_amount)
	if not _marching:
		for q in squads:
			if is_instance_valid(q) and not q._marching:      # the army stands in one order
				q._heading = _heading
	_fit_to_camera()


func _fit_to_camera() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if not _squad:
		_banner.visible = _flagged()
		_label.visible = _count > 0 and _flagged()
	var d := cam.global_position.distance_to(global_position)
	var s := clampf(d / 11.0, 1.0, 1.8)
	var k := clampf(d / 8.0, 1.0, 3.2)
	if figures == "ww1":
		var eye := cam.global_basis
		if _mass != null:
			_mass.show_ring(chosen)
			_mass.stand(_get_pos(), _heading, ground, d > ArmyMass.FAR, atan2(eye.z.x, eye.z.z))
		if not _squad:      # the number stands on the right half of the cloth, which leans back as in the shader
			s = clampf(d / 6.5, 1.0, 3.2)
			_banner.position.y = 0.0
			_banner.scale = Vector3.ONE * s
			var right := Vector3(eye.x.x, 0, eye.x.z).normalized()
			var fwd := right.cross(Vector3.UP)
			var tilt := clampf(asin(clampf(eye.z.y, -1.0, 1.0)) * 0.65, 0.0, 1.0)
			_label.position = s * (Vector3.UP * (CROSS_Y - BASE_H) + right * FLAG.x * 0.74 + (fwd * sin(tilt) - Vector3.UP * cos(tilt)) * FLAG.y * 0.5 + fwd * 0.03)
			_label.pixel_size = FLAG.y * 0.9 * s / 72.0
		return
	_banner.scale = Vector3.ONE * s
	_label.pixel_size = LABEL_PX * k
	_label.position.y = _banner.position.y + (CROSS_Y - BASE_H - 0.06) * s
	# offset is in screen-aligned label pixels: just right of the cloth, whatever the camera's yaw
	_label.offset.x = (CLOTH_W * 0.5 * s + 0.02 * k) / (LABEL_PX * k)


# ------------------------------------------------------------------ building
func _build(color: Color, crest: Texture2D) -> void:
	_color = color
	var phase := randf() * TAU
	if figures == "ww1":
		_body_mat = InkLook.prop({"mute": 0.12, "lift": 0.22, "body": 1.0})
	else:
		_body_mat = ShaderMaterial.new()
		_body_mat.shader = BODY_SHADER
	_body = MeshInstance3D.new()
	if not _ships.is_empty():
		var kinds := _ships
		_ships = []
		set_ships(kinds)
	elif figures == "ww1":
		_mass = ArmyMass.create(color)
		add_child(_mass)
	else:
		_body.mesh = _body_mesh(color)
	_body.material_override = _body_mat
	add_child(_body)

	_banner_mat = ShaderMaterial.new()
	_banner_mat.shader = BANNER_SHADER
	_banner_mat.set_shader_parameter("nation", color)
	_banner_mat.set_shader_parameter("pivot_y", CROSS_Y - BASE_H)
	if figures == "ww1":
		_banner_mat.set_shader_parameter("wide", 1.0)
		_banner_mat.set_shader_parameter("wash", 0.2)
	_banner_mat.set_shader_parameter("phase", phase)
	if crest != null:
		_banner_mat.set_shader_parameter("crest", _mipmapped(crest))
		_banner_mat.set_shader_parameter("has_crest", true)
	_banner = MeshInstance3D.new()
	_banner.mesh = _get_banner_mesh()
	_banner.material_override = _banner_mat
	_banner.position.y = BASE_H
	_banner.visible = not _squad
	_banner.custom_aabb = AABB(Vector3(-0.36, 0.0, -0.36), Vector3(0.72, POLE_TOP + 0.02, 0.72))
	_banner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_banner)

	_label = Label3D.new()
	_label.font_size = 56
	_label.pixel_size = LABEL_PX
	_label.outline_size = 18
	_label.modulate = Color("#f4ead2")
	_label.outline_modulate = Color("#2a1e14")
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.render_priority = 4
	_label.outline_render_priority = 3
	_label.position = Vector3(0.0, 0.36, 0.0)
	_label.offset = Vector2(64, 0)
	_label.visible = false
	if figures == "ww1":
		_label.font = load("res://ui/fm.gd").font("strong")
		_label.font_size = 72
		_label.outline_size = 14
		_label.modulate = Color("#fbfaf6")
		_label.outline_modulate = Color(0.11, 0.10, 0.10, 0.75)
		_label.offset = Vector2.ZERO
	add_child(_label)


static func _mipmapped(tex: Texture2D) -> Texture2D:
	if not _crests.has(tex):
		var img := tex.get_image()
		if img == null:
			_crests[tex] = tex
		else:
			if img.is_compressed():
				img.decompress()
			img.generate_mipmaps()
			_crests[tex] = ImageTexture.create_from_image(img)
	return _crests[tex]


static func _body_mesh(color: Color) -> ArrayMesh:
	var key := color.to_html()
	if _body_meshes.has(key):
		return _body_meshes[key]
	var m := _Builder.new()
	var walnut := Color("#4a3222")
	var ground_col := Color("#a8975f")
	# base: walnut foot, a band of the nation's colour, a map-coloured top
	m.frustum(Vector3.ZERO, BASE_R, BASE_R * 0.98, BASE_H * 0.4, 16, walnut, false)
	m.frustum(Vector3(0, BASE_H * 0.4, 0), BASE_R * 0.98, BASE_R * 0.93, BASE_H * 0.6, 16, color, false)
	m.disc(Vector3(0, BASE_H, 0), BASE_R * 0.93, 16, color)
	m.disc(Vector3(0, BASE_H + 0.0008, 0), BASE_R * 0.8, 16, ground_col)
	# three ranks of three; the middle man carries the banner
	var i := 0
	for row in [1, 0, -1]:
		for col in [-1, 0, 1]:
			var at := Vector3(col * 0.075, BASE_H, row * 0.072)
			var bearer: bool = row == 0 and col == 0
			if bearer:
				at.z = -0.028
			_soldier(m, at, color, fmod(i * 0.37, 1.0), not bearer)
			i += 1
	_body_meshes[key] = m.mesh()
	return _body_meshes[key]


static func _soldier(m: _Builder, at: Vector3, coat: Color, phase: float, rifle: bool) -> void:
	var trousers := Color("#e3d6b4")
	var boot := Color("#2b211a")
	var skin := Color("#e0ac82")
	var shako := Color("#2a2633")
	m.phase = phase
	coat = coat.lightened(0.1)
	for side in [-1.0, 1.0]:
		m.leg = side
		m.swing_from = at.y + 0.042
		m.box(at + Vector3(side * 0.01, 0.027, 0), Vector3(0.013, 0.034, 0.016), trousers)
		m.box(at + Vector3(side * 0.01, 0.0055, 0.003), Vector3(0.015, 0.011, 0.022), boot)
	m.leg = 0.0
	m.frustum(at + Vector3(0, 0.043, 0), 0.025, 0.019, 0.044, 6, coat, false)
	m.box(at + Vector3(0, 0.051, 0), Vector3(0.042, 0.007, 0.04), trousers)     # belt
	for side in [-1.0, 1.0]:
		m.box(at + Vector3(side * 0.027, 0.065, 0), Vector3(0.01, 0.037, 0.014), coat.darkened(0.2))
	m.frustum(at + Vector3(0, 0.087, 0), 0.0135, 0.0135, 0.022, 6, skin, true)
	m.frustum(at + Vector3(0, 0.107, 0), 0.0165, 0.019, 0.028, 6, shako, true)
	m.box(at + Vector3(0, 0.109, 0.02), Vector3(0.022, 0.004, 0.012), shako)     # visor: shows which way he faces
	m.box(at + Vector3(0, 0.068, -0.027), Vector3(0.032, 0.03, 0.017), Color("#8a6a45"))   # knapsack
	m.box(at + Vector3(0, 0.087, -0.027), Vector3(0.036, 0.009, 0.019), Color("#d9cfb4"))  # rolled blanket
	m.frustum(at + Vector3(0, 0.107, 0), 0.0174, 0.0177, 0.007, 6, coat.lightened(0.2), false)
	m.box(at + Vector3(0, 0.141, 0.012), Vector3(0.007, 0.014, 0.007), Color("#f4ead2"))   # plume
	if rifle:
		m.box(at + Vector3(0.031, 0.09, -0.004), Vector3(0.007, 0.075, 0.009), Color("#5b3a24"))
		m.box(at + Vector3(0.031, 0.14, -0.004), Vector3(0.004, 0.028, 0.004), Color("#b9bcc0"))
	m.phase = -1.0


static func _get_banner_mesh() -> ArrayMesh:
	if _banner_mesh != null:
		return _banner_mesh
	# in the banner node's space: y = 0 is the top of the base
	var m := _Builder.new()
	var wood := Color("#3b2c20", 0.0)
	var gold := Color("#d8ac45", 0.0)
	var top := POLE_TOP - BASE_H
	var cross := CROSS_Y - BASE_H
	m.box(Vector3(0, (top - 0.02) * 0.5, 0), Vector3(0.011, top - 0.02, 0.011), wood)
	m.frustum(Vector3(0, top - 0.024, 0), 0.015, 0.0, 0.024, 6, gold, false)
	m.box(Vector3(0, cross, 0.008), Vector3(CLOTH_W + 0.026, 0.01, 0.01), wood)
	for side in [-1.0, 1.0]:
		m.box(Vector3(side * (CLOTH_W * 0.5 + 0.016), cross, 0.008), Vector3(0.016, 0.017, 0.017), gold)
	var nx := 8
	var ny := 9
	for y in ny:
		for x in nx:
			var q := []
			for c in [Vector2(x, y + 1), Vector2(x + 1, y + 1), Vector2(x + 1, y), Vector2(x, y)]:
				var uv := Vector2(c.x / nx, c.y / ny)
				q.append([Vector3((uv.x - 0.5) * CLOTH_W, cross - uv.y * CLOTH_H, 0.016), uv])
			for k in [0, 2, 1, 0, 3, 2]:
				m.vertex(q[k][0], Vector3.BACK, Color(1, 1, 1, 1), q[k][1])
	_banner_mesh = m.mesh()
	return _banner_mesh


## Flat-shaded vertex-coloured geometry gathered into one surface.
class _Builder:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var phase := -1.0        # bob phase of what is being added (< 0: static)
	var leg := 0.0           # -1 / +1 for a swinging leg
	var swing_from := 0.0    # hip height

	func vertex(p: Vector3, n: Vector3, c: Color, uv: Vector2, uv2 := Vector2.ZERO) -> void:
		verts.append(p)
		norms.append(n)
		cols.append(c)
		uvs.append(uv)
		uv2s.append(uv2)

	## Corners counter-clockwise as seen from outside (d == c gives a triangle).
	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
		var n := (b - a).cross(c - a).normalized()
		for p in [a, c, b, a, d, c]:
			var w := clampf((swing_from - p.y) / 0.042, 0.0, 1.0) if leg != 0.0 else 0.0
			vertex(p, n, col, Vector2(phase, w), Vector2(leg, 0.0))

	func box(at: Vector3, size: Vector3, col: Color) -> void:
		var h := size * 0.5
		var p := []
		for i in 8:
			p.append(at + Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
		for f in [[4, 5, 7, 6], [1, 0, 2, 3], [5, 1, 3, 7], [0, 4, 6, 2], [6, 7, 3, 2], [0, 1, 5, 4]]:
			quad(p[f[0]], p[f[1]], p[f[2]], p[f[3]], col)

	func frustum(at: Vector3, r0: float, r1: float, h: float, sides: int, col: Color, cap: bool) -> void:
		var up := Vector3(0, h, 0)
		for i in sides:
			var a := TAU * i / sides
			var b := TAU * (i + 1) / sides
			var da := Vector3(sin(a), 0, cos(a))
			var db := Vector3(sin(b), 0, cos(b))
			quad(at + da * r0, at + db * r0, at + up + db * r1, at + up + da * r1, col)
		if cap:
			disc(at + up, r1, sides, col)

	func disc(at: Vector3, radius: float, sides: int, col: Color) -> void:
		for i in sides:
			var a := TAU * i / sides
			var b := TAU * (i + 1) / sides
			var pa := at + Vector3(sin(a), 0, cos(a)) * radius
			var pb := at + Vector3(sin(b), 0, cos(b)) * radius
			quad(at, pa, pb, pb, col)

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_TEX_UV2] = uv2s
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return am
