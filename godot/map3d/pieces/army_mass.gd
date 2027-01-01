## One hex's share of an army: a small group of figures for each unit, or a stack of counters (the player's "army_style"
## setting). The army in hand has a line round it (army_ring.gdshader). Made by army_model.gd.
extends Node3D

const InkLook := preload("res://map3d/ink/ink_look.gd")
const UnitBodies := preload("unit_bodies.gd")
const MEN := preload("res://map3d/ink/ink_men.gdshader")
const RING := preload("army_ring.gdshader")

static var style := "men"       # or "counters"

const FEET := 0.024             # the figures' feet, as made (UnitBodies.BASE_H)
const FAR := 9.0                # from this camera distance the men are drawn with fewer triangles
## One scene stands for one unit: three men, two riders, or one gun or machine. Its size on the map:
const FOOT := 0.66
const SIZES := {"lancer": 0.54, "cuirassier": 0.54, "dragoon": 0.54, "camel": 0.54, "field_gun": 0.52, "horse_gun": 0.52, "mortar": 0.52,
	"machine_gun": 0.52, "caravan": 0.52, "balloon": 0.6, "train": 0.6, "landship": 0.6, "walker": 0.66, "burrower": 0.66, "flyer": 0.66, "horror": 0.8}
## Where the units of one hex stand, by how many there are: apart, so that they can be counted. More than six close up in rows.
const SPOTS := [[], [Vector2(0, 0)], [Vector2(-0.106, 0.012), Vector2(0.106, -0.012)], [Vector2(-0.106, 0.072), Vector2(0.106, 0.06), Vector2(0, -0.108)],
	[Vector2(-0.112, 0.102), Vector2(0.101, 0.114), Vector2(-0.101, -0.108), Vector2(0.112, -0.096)],
	[Vector2(-0.134, 0.12), Vector2(0.129, 0.126), Vector2(0, 0), Vector2(-0.129, -0.12), Vector2(0.134, -0.12)],
	[Vector2(-0.174, 0.096), Vector2(0, 0.114), Vector2(0.174, 0.096), Vector2(-0.174, -0.096), Vector2(0, -0.102), Vector2(0.174, -0.096)]]
const COUNTER_ICON := {"militia": "militia", "marines": "marine", "sappers": "engineer", "mages": "mage", "lancer": "cavalry", "cuirassier": "cavalry",
	"dragoon": "cavalry", "camel": "cavalry", "field_gun": "guns", "horse_gun": "guns", "mortar": "guns", "machine_gun": "guns",
	"train": "engine", "landship": "engine", "walker": "engine", "burrower": "engine", "clockwork": "engine"}
const TILE := 0.235             # a counter's width
const THICK := 0.036

static var _mats := {}          # colour -> [men, pale edge, coloured line]; those on the march have their own
static var _tiles := {}         # colour|height -> a stack of counters

var _color := Color.WHITE
var _units: Array = ["line"]    # the kind of each unit here
var _shown := ""                # what the meshes were made for
var _ringed := false
var _march := 0.0
var _groups: Array = []         # one for each kind here: {"mm", "men", "ring_mm", "rings", "kind", "of": [place among _units]}
var _face: Node3D               # a counter's icon and number
var _stood := []


static func create(color: Color) -> Node3D:
	var m: Node3D = load("res://map3d/pieces/army_mass.gd").new()
	m.top_level = true
	m._color = color
	return m


static func _shared(color: Color) -> Array:
	if not _mats.has(color):
		_mats[color] = _materials(color)
	return _mats[color]


static func _materials(color: Color) -> Array:
	var strong := Color.from_hsv(color.h, minf(1.0, color.s * 1.1), clampf(color.v * 1.12, 0.35, 0.92))
	var out := [InkLook.make(MEN, {"mute": 0.0, "lift": 0.25, "body": 1.0})]
	for ring in [[Color("#fbf7ea"), 0.0125, 2.8, 1, 5.0], [strong, 0.0065, 1.4, 2, 2.6]]:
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
	for g in _groups:
		g["men"].material_override = mats[0]
		for n in g["rings"].size():
			g["rings"][n].material_override = mats[n + 1]


## Which units stand here, each by its kind of figure.
func show_units(kinds: Array) -> void:
	_units = kinds


## The line round the army, for the one the player has in hand.
func show_ring(on: bool) -> void:
	_ringed = on


## 0 standing .. 1 marching.
func set_march(amount: float) -> void:
	if amount == _march:
		return
	if amount == 0.0:
		_dress(_shared(_color))
	else:
		if _march == 0.0:
			_dress(_materials(_color))
		_step(amount)
	_march = amount


func _step(amount: float) -> void:
	for g in _groups:
		for x in [g["men"]] + g["rings"]:
			x.material_override.set_shader_parameter("march", amount)


## Stand at `at`, facing `heading`; each unit on the ground under it. `yaw`: the camera's, which counters turn to.
func stand(at: Vector3, heading: float, ground: Callable, far: bool, yaw: float) -> void:
	var counters := style == "counters"
	var want := "%s|%s|%s|%s" % [style, _units, far, _ringed]
	var new := want != _shown
	if new:
		_shown = want
		_make(far)
	var now := [at, yaw if counters else heading]
	if _groups.is_empty() or (not new and now == _stood):
		return
	_stood = now
	if counters:
		var xf := Transform3D(Basis(Vector3.UP, yaw), at + Vector3(0, 0.012, 0))
		_groups[0]["mm"].set_instance_transform(0, xf)
		if _ringed:
			_groups[0]["ring_mm"].set_instance_transform(0, xf)
		_face.global_transform = xf.translated(Vector3(0, _tall(), 0))
		return
	var turn := Basis(Vector3.UP, heading)
	for g in _groups:
		var size: float = SIZES.get(g["kind"], FOOT)
		for i in g["of"].size():
			var spot := _spot(g["of"][i])
			var off := turn * Vector3(spot.x, 0, spot.y)
			var q := Vector2(at.x + off.x, at.z + off.z)
			var y := at.y
			var tip := turn
			if ground.is_valid():        # level with the land from one side of the unit to the other
				var side := turn.x * 0.055
				var l: float = ground.call(q - Vector2(side.x, side.z))
				var r: float = ground.call(q + Vector2(side.x, side.z))
				y = maxf(ground.call(q), (l + r) * 0.5)
				var along := (side * 2.0 + Vector3(0, clampf(r - l, -0.06, 0.06), 0)).normalized()
				tip = Basis(along, Vector3.UP, along.cross(Vector3.UP).normalized())
			var xf := Transform3D(tip * Basis.from_scale(Vector3.ONE * size), Vector3(q.x, y - FEET * size + 0.003, q.y))
			g["mm"].set_instance_transform(i, xf)
			if _ringed:
				g["ring_mm"].set_instance_transform(i, xf)


func _spot(n: int) -> Vector2:
	var all := _units.size()
	if all < SPOTS.size():
		return SPOTS[all][n]
	var rows := ceili(all / 4.0)
	var row := n / 4
	var here := mini(4, all - row * 4)
	return Vector2((n % 4 - (here - 1) * 0.5) * 0.125, ((rows - 1) * 0.5 - row) * 0.13)


func _tall() -> float:
	return THICK * clampi(_units.size(), 1, 5)


func _make(far: bool) -> void:
	if _face != null:
		_face.queue_free()
		_face = null
	for g in _groups:
		for x in [g["men"]] + g["rings"]:
			x.queue_free()
	_groups.clear()
	_stood = []
	if _units.is_empty():
		return
	if style == "counters":
		var high := clampi(_units.size(), 1, 5)
		_group(_units[0], [0], _stack(_color, high), _stack(_color, high, true) if _ringed else null)
		_make_face()
	else:
		var cloth := Color.from_hsv(_color.h, minf(1.0, _color.s * 1.15), minf(1.0, _color.v * 1.25))      # small men need stronger coats
		var of := {}
		for i in _units.size():
			if not of.has(_units[i]):
				of[_units[i]] = []
			of[_units[i]].append(i)
		for kind: String in of:
			_group(kind, of[kind], UnitBodies.light_mesh(kind, cloth, 1500 if far else 6000),
				_hull(kind, UnitBodies.light_mesh(kind, cloth, 1500 if far else 9000), far) if _ringed else null)      # a coarser body loses limbs, and their line
	_dress(_shared(_color) if _march == 0.0 else _materials(_color))
	if _march > 0.0:
		_step(_march)


func _group(kind: String, of: Array, body: Mesh, hull: Mesh) -> void:
	var g := {"kind": kind, "of": of, "mm": _many(body, of.size()), "ring_mm": null, "rings": []}
	g["men"] = MultiMeshInstance3D.new()
	g["men"].multimesh = g["mm"]
	add_child(g["men"])
	if hull != null:
		g["ring_mm"] = _many(hull, of.size())
		for n in 2:
			var r := MultiMeshInstance3D.new()
			r.multimesh = g["ring_mm"]
			r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(r)
			g["rings"].append(r)
	_groups.append(g)


static func _many(mesh: Mesh, n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n
	return mm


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
	var icon: Texture2D = FM.icon(COUNTER_ICON.get(_units[0], "infantry"))
	var many := _units.size() > 1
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
		l.text = str(_units.size())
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
