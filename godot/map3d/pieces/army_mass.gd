## One hex's share of an army: ranks of small men, or a stack of counters (the player's "army_style" setting), with
## the line round them that holds the whole army together (army_ring.gdshader). Made by army_model.gd.
extends Node3D

const InkLook := preload("res://map3d/ink/ink_look.gd")
const UnitBodies := preload("unit_bodies.gd")
const MEN := preload("res://map3d/ink/ink_men.gdshader")
const RING := preload("army_ring.gdshader")

static var style := "men"       # or "counters"

const FEET := 0.024             # the figures' feet, as made (UnitBodies.BASE_H)
const FAR := 9.0                # from this camera distance the men are drawn with fewer triangles
## Where the copies of a scene stand in the hex, and their size: ranks of three men, pairs of riders, guns; a big machine alone.
const FOOT := [0.55, [Vector2(0, -0.1), Vector2(-0.0825, -0.035), Vector2(0.0825, -0.035), Vector2(-0.0825, 0.03), Vector2(0.0825, 0.03), Vector2(0, 0.095)]]
const HORSE := [0.62, [Vector2(-0.075, -0.075), Vector2(0.075, -0.075), Vector2(-0.075, 0.075), Vector2(0.075, 0.075)]]
const GUNS := [0.66, [Vector2(-0.082, -0.05), Vector2(0.082, -0.05), Vector2(0, 0.085)]]
const ALONE := [1.0, [Vector2.ZERO]]
const PLACES := {"lancer": HORSE, "cuirassier": HORSE, "dragoon": HORSE, "camel": HORSE, "field_gun": GUNS, "horse_gun": GUNS, "mortar": GUNS,
	"machine_gun": GUNS, "caravan": GUNS, "balloon": GUNS, "train": ALONE, "landship": ALONE, "walker": ALONE, "burrower": ALONE, "flyer": ALONE, "horror": ALONE}
const COUNTER_ICON := {"militia": "militia", "marines": "marine", "sappers": "engineer", "mages": "mage", "lancer": "cavalry", "cuirassier": "cavalry",
	"dragoon": "cavalry", "camel": "cavalry", "field_gun": "guns", "horse_gun": "guns", "mortar": "guns", "machine_gun": "guns",
	"train": "engine", "landship": "engine", "walker": "engine", "burrower": "engine", "clockwork": "engine"}
const TILE := 0.235             # a counter's width
const THICK := 0.036

static var _mats := {}          # colour -> [men, pale edge, coloured line]; those on the march have their own
static var _tiles := {}         # colour|height -> a stack of counters

var _color := Color.WHITE
var _kind := "line"
var _units := 1
var _shown := ""                # what the meshes were made for
var _far := false
var _march := 0.0
var _mm := MultiMesh.new()
var _ring_mm := MultiMesh.new()
var _men := MultiMeshInstance3D.new()
var _rings: Array = []
var _face: Node3D               # a counter's icon and number
var _stood := []


static func create(color: Color) -> Node3D:
	var m: Node3D = load("res://map3d/pieces/army_mass.gd").new()
	m.top_level = true
	m._color = color
	for mm in [m._mm, m._ring_mm]:
		mm.transform_format = MultiMesh.TRANSFORM_3D
	m._men.multimesh = m._mm
	m.add_child(m._men)
	for n in 2:
		var r := MultiMeshInstance3D.new()
		r.multimesh = m._ring_mm
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_child(r)
		m._rings.append(r)
	m._dress(_shared(color))
	return m


static func _shared(color: Color) -> Array:
	if not _mats.has(color):
		_mats[color] = _materials(color)
	return _mats[color]


static func _materials(color: Color) -> Array:
	var strong := Color.from_hsv(color.h, minf(1.0, color.s * 1.1), clampf(color.v * 1.12, 0.35, 0.92))
	var out := [InkLook.make(MEN, {"mute": 0.0, "lift": 0.25, "body": 1.0})]
	for ring in [[Color("#fbf7ea"), 0.0165, 2.5, 1, 8.0], [strong, 0.0105, 1.5, 2, 5.0]]:
		var mat := ShaderMaterial.new()
		mat.shader = RING
		mat.set_shader_parameter("pigment", ring[0])
		mat.set_shader_parameter("wide", ring[1])
		mat.set_shader_parameter("least", ring[2])
		mat.set_shader_parameter("most", ring[4])
		mat.render_priority = ring[3]
		out.append(mat)
	return out


func _dress(mats: Array) -> void:
	_men.material_override = mats[0]
	_rings[0].material_override = mats[1]
	_rings[1].material_override = mats[2]


## Which figures stand here, and how many units a counter stands for.
func show_kind(kind: String, units := 1) -> void:
	_kind = kind
	_units = units


## 0 standing .. 1 marching.
func set_march(amount: float) -> void:
	if amount == _march:
		return
	if amount == 0.0:
		_dress(_shared(_color))
	else:
		if _march == 0.0:
			_dress(_materials(_color))
		for x in [_men] + _rings:
			x.material_override.set_shader_parameter("march", amount)
	_march = amount


## Stand at `at`, facing `heading`; each group of men on the ground under it. `yaw`: the camera's, which counters turn to.
func stand(at: Vector3, heading: float, ground: Callable, far: bool, yaw: float) -> void:
	var counters := style == "counters"
	var want := "%s|%s|%d|%s" % [style, _kind, _units if counters else 0, far]
	var new := want != _shown
	if new:
		_shown = want
		_make(far)
	var now := [at, yaw if counters else heading]
	if not new and now == _stood:
		return
	_stood = now
	if counters:
		var xf := Transform3D(Basis(Vector3.UP, yaw), at + Vector3(0, 0.012, 0))
		for mm in [_mm, _ring_mm]:
			mm.set_instance_transform(0, xf)
		_face.global_transform = xf.translated(Vector3(0, _tall(), 0))
		return
	var places: Array = PLACES.get(_kind, FOOT)
	var turn := Basis(Vector3.UP, heading)
	for i in places[1].size():
		var off := turn * Vector3(places[1][i].x, 0, places[1][i].y)
		var q := Vector2(at.x + off.x, at.z + off.z)
		var y := at.y
		var tip := turn
		if ground.is_valid():        # level with the land from one end of the rank to the other
			var side := turn.x * (0.055 if places[1].size() > 1 else 0.08)
			var l: float = ground.call(q - Vector2(side.x, side.z))
			var r: float = ground.call(q + Vector2(side.x, side.z))
			y = maxf(ground.call(q), (l + r) * 0.5)
			var along := (side * 2.0 + Vector3(0, clampf(r - l, -0.06, 0.06), 0)).normalized()
			tip = Basis(along, Vector3.UP, along.cross(Vector3.UP).normalized())
		var xf := Transform3D(tip * Basis.from_scale(Vector3.ONE * places[0]), Vector3(q.x, y - FEET * places[0] + 0.003, q.y))
		_mm.set_instance_transform(i, xf)
		_ring_mm.set_instance_transform(i, xf)


func _tall() -> float:
	return THICK * clampi(_units, 1, 5)


func _make(far: bool) -> void:
	if _face != null:
		_face.queue_free()
		_face = null
	var count := 1
	if style == "counters":
		_mm.instance_count = 0
		_ring_mm.instance_count = 0
		_mm.mesh = _stack(_color, clampi(_units, 1, 5))
		_ring_mm.mesh = _stack(_color, clampi(_units, 1, 5), true)
		_make_face()
	else:
		count = PLACES.get(_kind, FOOT)[1].size()
		var cloth := Color.from_hsv(_color.h, minf(1.0, _color.s * 1.15), minf(1.0, _color.v * 1.25))      # small men need stronger coats
		_mm.mesh = UnitBodies.light_mesh(_kind, cloth, 1500 if far else 3000)
		_ring_mm.mesh = _hull(_kind, UnitBodies.light_mesh(_kind, cloth, 1500 if far else 9000), far)      # a coarser body loses limbs, and their line
	if _mm.instance_count != count:
		_mm.instance_count = count
		_ring_mm.instance_count = count
	_stood = []


static var _hulls := {}         # kind|far -> its body for the ring

## The body with one normal at each point, the mean of its faces': swollen, it stays whole instead of coming apart at
## every hard edge.
static func _hull(kind: String, body: ArrayMesh, far: bool) -> ArrayMesh:
	var key := "%s|%s" % [kind, far]
	if _hulls.has(key):
		return _hulls[key]
	var out := ArrayMesh.new()
	for n in body.get_surface_count():
		var arr := body.surface_get_arrays(n)
		var at: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var way: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var sum := {}
		for i in at.size():
			var k := Vector3i((at[i] * 2000.0).round())
			sum[k] = sum.get(k, Vector3.ZERO) + way[i]
		for i in at.size():
			var mean: Vector3 = sum[Vector3i((at[i] * 2000.0).round())]
			if mean.length_squared() > 1e-6:
				way[i] = mean.normalized()
		arr[Mesh.ARRAY_NORMAL] = way
		for x in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR]:
			arr[x] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_hulls[key] = out
	return out


# ------------------------------------------------------------------ counters
func _make_face() -> void:
	_face = Node3D.new()
	add_child(_face)
	var icon: Texture2D = FM.icon(COUNTER_ICON.get(_kind, "infantry"))
	var many := _units > 1
	var q := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * TILE * (0.62 if many else 0.76)
	q.mesh = quad
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_texture = icon
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mt.render_priority = 3
	q.material_override = mt
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.rotation.x = -PI / 2
	q.position = Vector3(-TILE * 0.13 if many else 0.0, 0.004, -TILE * 0.06 if many else 0.0)
	_face.add_child(q)
	if many:
		var l := Label3D.new()
		l.text = str(_units)
		l.font = FM.font("strong")
		l.font_size = 72
		l.outline_size = 0
		l.pixel_size = TILE * 0.5 / 72.0
		l.modulate = Color("#1c1a19")
		l.render_priority = 3
		l.rotation.x = -PI / 2
		l.position = Vector3(TILE * 0.27, 0.005, TILE * 0.2)
		_face.add_child(l)


## round: normals pointing out from the middle, for the line round the stack.
static func _stack(color: Color, high: int, round_ := false) -> ArrayMesh:
	var key := "%s|%d|%s" % [color.to_html(), high, round_]
	if _tiles.has(key):
		return _tiles[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if round_:
		_tile(st, Transform3D(), TILE * 0.5, 0.0, THICK * high, color, true)
	for n in (0 if round_ else high):
		var turn := Transform3D(Basis(Vector3.UP, 0.05 * sin(n * 2.4 + high)), Vector3(0.006 * (n % 2), THICK * n, 0))
		if n == high - 1:
			turn = Transform3D(Basis(), Vector3(0, THICK * n, 0))
		_tile(st, turn, TILE * 0.5, 0.0, THICK * 0.94, color.lightened(0.08) if n % 2 == 0 else color.darkened(0.12))
		if n == high - 1:
			_tile(st, turn, TILE * 0.425, THICK * 0.94, THICK, Color("#f1ead6"))
	_tiles[key] = st.commit()
	return _tiles[key]


## A flat square block.
static func _tile(st: SurfaceTool, xf: Transform3D, r: float, y0: float, y1: float, color: Color, round_ := false) -> void:
	var c := [Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r)]
	var faces := []
	for i in 4:
		var a: Vector2 = c[i]
		var b: Vector2 = c[(i + 1) % 4]
		faces.append([Vector3(a.x, y1, a.y), Vector3(b.x, y1, b.y), Vector3(b.x, y0, b.y), Vector3(a.x, y0, a.y)])
	faces.append([Vector3(-r, y1, r), Vector3(r, y1, r), Vector3(r, y1, -r), Vector3(-r, y1, -r)])
	for f in faces:
		var n: Vector3 = (f[2] - f[0]).cross(f[1] - f[0]).normalized()
		var mid: Vector3 = (f[0] + f[2]) * 0.5
		var flip: bool = n.dot(mid - Vector3(0, y0 - 0.001, 0)) < 0.0
		if flip:
			n = -n
		for k in ([0, 1, 2, 0, 2, 3] if not flip else [0, 2, 1, 0, 3, 2]):
			st.set_color(color)
			st.set_uv(Vector2(-1.0, 0.0))
			st.set_normal((f[k] - Vector3(0, (y0 + y1) * 0.5, 0)).normalized() if round_ else xf.basis * n)
			st.add_vertex(xf * f[k])
