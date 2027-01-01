## The figures on an army's base, one small scene for each kind of land unit. Load with preload (no class_name).
##   body_mesh(kind, color, helmet, layout)   one surface, cached; feet at BASE_H, facing +Z, inside a circle of radius 0.145.
##                                            Use with InkLook.prop, as ww1_infantry.gd. Layout 0 keeps x = z = 0 free for the banner pole.
##   kind_of(unit)                            the kind for a unit of UNITS4 in data/v4/war.json; "" for a ship (see ship_bodies.gd).
extends RefCounted

const WW1 := preload("ww1_infantry.gd")
const Parts := preload("body_parts.gd")
const Fig := preload("figures.gd")
const Machines := preload("machines.gd")

const BASE_H := 0.024
const REACH := 0.143         # how far from the middle a figure may reach
const MAN := 0.1056          # as WW1.SCALE
const HORSE := 0.086         # horses are drawn a little smaller, so that two fit on a base
const KINDS := ["line", "militia", "light", "guard", "marines", "sappers", "lancer", "cuirassier", "dragoon", "camel",
	"field_gun", "horse_gun", "mortar", "machine_gun", "balloon", "train", "landship", "walker", "clockwork", "mages", "burrower", "flyer", "caravan", "horror"]

const RANKS := ["line", "militia", "light", "guard", "marines", "sappers"]      # kinds that can also stand in a rank (layout 3) or close together (4)

static var _cache := {}
static var _light_cache := {}


## The same figures with about `tris` triangles, for the many small men of army_mass.gd.
static func light_mesh(kind: String, color: Color, tris: int) -> ArrayMesh:
	var key := "%s|%s|%d" % [kind, color.to_html(), tris]
	if not _light_cache.has(key):
		var full := body_mesh(kind, color, "adrian", 4 if RANKS.has(kind) else 0)
		var arr := full.surface_get_arrays(0)
		if arr[Mesh.ARRAY_INDEX].size() / 3 <= tris:
			_light_cache[key] = full
			return full
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
		im.generate_lods(60.0, 25.0, [])
		for n in im.get_surface_lod_count(0):
			var idx := im.get_surface_lod_indices(0, n)
			arr[Mesh.ARRAY_INDEX] = idx
			if idx.size() / 3 <= tris:
				break
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_light_cache[key] = m
	return _light_cache[key]


static func body_mesh(kind: String, color: Color, helmet := "adrian", layout := 0) -> ArrayMesh:
	if kind == "line" or not KINDS.has(kind):
		return WW1.body_mesh(color, helmet, layout)
	layout = layout % (5 if RANKS.has(kind) else 3)
	var key := "%s|%s|%s|%d" % [kind, color.to_html(), helmet, layout]
	if not _cache.has(key):
		var out := Parts.mesh()
		match kind:
			"militia": _militia(out, color, layout)
			"light": _light(out, color, layout)
			"guard": _guard(out, color, layout)
			"marines": _marines(out, color, layout)
			"sappers": _sappers(out, color, helmet, layout)
			"lancer", "cuirassier", "dragoon", "camel": _riders(out, kind, color, layout)
			"field_gun": _field_gun(out, color, helmet, layout)
			"horse_gun": _horse_gun(out, color, layout)
			"mortar": _mortar(out, color, helmet, layout)
			"machine_gun": _machine_gun(out, color, helmet, layout)
			"balloon": _balloon(out, color, layout)
			"train": _fill(out, Machines.train(color))
			"landship": _fill(out, Machines.landship(color))
			"walker": _fill(out, Machines.walker(color))
			"burrower": _fill(out, Machines.burrower(color))
			"flyer": _put(out, Machines.flyer(color), 0.034, 0.018, -4.0, -1.0, 0.062)
			"horror": _put(out, Machines.horror(color), 0.0, 0.048, 0.0, 0.0, 0.088)
			"clockwork": _clockwork(out, color, layout)
			"mages": _mages(out, color, layout)
			"caravan": _caravan(out, color, layout)
		_cache[key] = out.commit()
	return _cache[key]


# ------------------------------------------------------------------ placing
## Put a finished figure on the ground at (x, z) in world units, turned by `yaw` degrees.
static func _put(out: WW1._Mesh, fig: WW1._Mesh, x: float, z: float, yaw := 0.0, phase := 0.0, scale := MAN) -> void:
	fig.paint_pass()
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * scale), Vector3(x, BASE_H, z))
	out.append(fig, xf.translated(_nudge(fig, xf)), phase)


## How to move a figure so that nothing of it, a bayonet say, sticks out past the ground it has.
static func _nudge(fig: WW1._Mesh, xf: Transform3D) -> Vector3:
	var by := Vector2.ZERO
	for n in 16:
		var worst := Vector2.ZERO
		for v in fig.verts:
			var p := xf * v
			var q := Vector2(p.x, p.z) + by
			if q.length_squared() > worst.length_squared():
				worst = q
		if worst.length() <= REACH:
			break
		by -= worst.normalized() * (worst.length() - REACH + 0.001)
	return Vector3(by.x, 0, by.y)


## A machine that fills the base by itself: made as large as fits. It does not bob on the march.
static func _fill(out: WW1._Mesh, fig: WW1._Mesh, largest := 0.1) -> void:
	fig.paint_pass()
	var far := 0.0
	for v in fig.verts:
		far = maxf(far, Vector2(v.x, v.z).length())
	out.append(fig, Transform3D(Basis().scaled(Vector3.ONE * minf(largest, REACH / far)), Vector3(0, BASE_H, 0)), -1.0)


## Where three men stand: [x, z, yaw] each. Layout 0 leaves the middle free.
const TRIO := [
	[[0.004, 0.078, -4.0], [-0.088, -0.020, -7.0], [0.090, -0.026, 12.0]],
	[[0.086, 0.046, -6.0], [-0.080, 0.036, 5.0], [0.010, -0.052, 2.0]],
	[[-0.078, -0.036, -10.0], [0.018, 0.066, 5.0], [0.080, -0.034, 8.0]],
	[[-0.1, 0.0, -3.0], [0.0, 0.0, 2.0], [0.1, 0.0, 4.0]],        # a rank
	[[0.006, 0.040, -3.0], [-0.044, -0.026, 5.0], [0.046, -0.022, -4.0]],        # shoulder to shoulder, for army_mass.gd
]


static func _trio(out: WW1._Mesh, men: Array, layout: int) -> void:
	for i in 3:
		var at: Array = TRIO[layout][i]
		_put(out, Fig.man(men[(i + layout) % 3]), at[0], at[1], at[2], [0.0, 0.37, 0.71][i])


## A nation's colour as cloth: greyed, as the line infantry's coats.
static func _cloth(color: Color) -> Color:
	return color.lerp(Color("#8a8f86"), 0.45).lightened(0.04)


# ------------------------------------------------------------------ foot
static func _militia(out: WW1._Mesh, color: Color, layout: int) -> void:
	var brown := Color("#94795a")
	var grey := Color("#8b9091")
	_trio(out, [
		{"pose": "slope", "coat": brown, "trim": color, "trousers": Color("#7c7a70"), "shin": "loose", "hat": "cap", "hat_color": _cloth(color), "pack": "roll", "variant": 1},
		{"pose": "aim", "coat": grey, "trim": color, "trousers": Color("#8a6f4e"), "shin": "loose", "hat": "slouch", "hat_color": Fig.FELT, "variant": 0, "beard": true},
		{"pose": "guard", "coat": _cloth(color), "trim": brown, "trousers": Color("#99876a"), "shin": "loose", "hat": "cap", "hat_color": brown, "pack": "roll", "variant": 2},
	], layout)


static func _light(out: WW1._Mesh, color: Color, layout: int) -> void:
	var c := _cloth(color)
	var man := {"coat": c, "trim": color, "trousers": Color("#a4946f"), "shin": "puttee", "hat_color": Fig.FELT, "hat": "slouch"}
	_trio(out, [
		man.merged({"pose": "stalk", "variant": 0}),
		man.merged({"pose": "kneel", "variant": 1, "beard": true}),
		man.merged({"pose": "kneel" if layout == 1 else "stalk", "variant": 2, "hat": "cap", "hat_color": c.darkened(0.1)}),
	], layout)


static func _guard(out: WW1._Mesh, color: Color, layout: int) -> void:
	var man := {"coat": color.lerp(Color("#8a8f86"), 0.22), "trim": Color("#e4d9c0"), "trousers": Color("#d9cfb6"), "shin": "gaiter", "hat": "bearskin", "hat_color": Fig.FUR,
		"dress": "coat", "belt": Color("#e0d6be"), "weapon": "bayonet"}
	_trio(out, [
		man.merged({"pose": "slope", "variant": 0}),
		man.merged({"pose": "guard", "variant": 1}),
		man.merged({"pose": "guard" if layout != 1 else "slope", "variant": 2}),
	], layout)


static func _marines(out: WW1._Mesh, color: Color, layout: int) -> void:
	var man := {"coat": Color("#5f7488").lerp(color, 0.25), "trim": color, "trousers": Color("#ddd3bb"), "shin": "gaiter", "hat": "sailor", "hat_color": Color("#e8dfc9"), "weapon": "bayonet"}
	_trio(out, [
		man.merged({"pose": "advance", "variant": 2}),
		man.merged({"pose": "kneel", "variant": 0}),
		man.merged({"pose": "advance" if layout != 1 else "aim", "variant": 1, "pack": "roll"}),
	], layout)


static func _sappers(out: WW1._Mesh, color: Color, helmet: String, layout: int) -> void:
	var c := _cloth(color)
	var man := {"coat": c, "trim": color, "trousers": Color("#8f8468"), "shin": "boot", "hat": helmet, "hat_color": c.lerp(Color("#737a80"), 0.5)}
	# one digs, one carries a plank, one stands with a pick
	var dig: Dictionary = Fig.pose("walk")
	var low := Vector3(0.10, 0.62, 0.62)
	var high := Vector3(-0.20, 1.02, 0.28)
	dig.merge({"lean": 26.0, "yaw": 8.0, "head": Vector3(8, 0, 0), "right": high, "left": low, "right_free": false, "left_free": false, "elbow_r": Vector3(-1, 0.2, -0.6), "elbow_l": Vector3(1, -0.3, -0.2)}, true)
	dig.erase("right_free")
	dig.erase("left_free")
	var digger := Fig.man(man.merged({"pose": dig, "variant": 1}))
	var u := (low - high).normalized()
	_shovel(digger, high - u * 0.22, u)
	var carry: Dictionary = Fig.pose("walk")
	carry.merge({"right": Vector3(-0.30, 1.56, 0.26), "elbow_r": Vector3(-1, -0.6, 0.4)}, true)
	carry.erase("right_free")
	var bearer := Fig.man(man.merged({"pose": carry, "variant": 0}))
	Parts.box(bearer, Vector3(-0.235, 1.50, 0.10), Vector3(0.095, 0.028, 0.92), Color("#c09a63"), Vector3(-0.07, 0.0, 0.0))
	Parts.box(bearer, Vector3(-0.250, 1.555, 0.08), Vector3(0.080, 0.026, 0.84), Color("#ab8450"), Vector3(-0.07, 0.03, 0.0))
	var rest: Dictionary = Fig.pose("stand")
	rest.merge({"right": Vector3(-0.30, 0.98, 0.20), "elbow_r": Vector3(-0.7, -0.4, -0.7)}, true)
	rest.erase("right_free")
	var third := Fig.man(man.merged({"pose": rest, "variant": 2, "pack": "pack"}))
	Parts.rod(third, [Vector3(-0.31, 0.02, 0.20), Vector3(-0.30, 1.10, 0.20)], 0.022, WW1.WOOD, 6)
	third.metal = 0.7
	Parts.rod(third, [Vector3(-0.30, 0.98, -0.12), Vector3(-0.30, 1.08, 0.04), Vector3(-0.30, 1.11, 0.20), Vector3(-0.30, 1.08, 0.36), Vector3(-0.30, 0.98, 0.52)], [0.006, 0.030, 0.038, 0.030, 0.006], WW1.STEEL, 5)
	third.metal = 0.0
	var men := [digger, bearer, third]
	for i in 3:
		var at: Array = TRIO[layout][i]
		var digs := (i + layout) % 3 == 0        # turned, so that the spade stays on the base
		_put(out, men[(i + layout) % 3], at[0] + (0.022 if digs else 0.0), at[1], at[2] - (48.0 if digs else 0.0), [0.0, 0.37, 0.71][i])


static func _shovel(m: WW1._Mesh, top: Vector3, u: Vector3) -> void:
	Parts.rod(m, [top, top + u * 1.12], 0.022, WW1.WOOD, 6)
	Parts.rod(m, [top - Vector3(0.07, 0, 0), top + Vector3(0.07, 0, 0)], 0.022, WW1.WOOD, 5)
	m.metal = 0.7
	Parts.block(m, Parts.along(top + u * 1.24, u), Vector3(0.105, 0.15, 0.014), WW1.STEEL, Vector2(0.55, 1.0))
	m.metal = 0.0


# ------------------------------------------------------------------ mounted
const HIDES := ["#9a6238", "#b5aea2", "#84583a", "#b39867", "#a5683f", "#c4bcae"]


## A pair of riders side by side; the banner stands between them.
static func _riders(out: WW1._Mesh, kind: String, color: Color, layout: int) -> void:
	var gaits: Array = {"lancer": ["canter", "trot", "trot"], "cuirassier": ["trot", "walk", "canter"], "dragoon": ["walk", "stand", "trot"], "camel": ["walk", "stand", "walk"]}[kind]
	for i in 2:
		var gait: String = gaits[(i + layout) % 3]
		var rider := _rider(kind, color, gait, i + layout * 2)
		var side := -1.0 if i == 0 else 1.0
		var ahead: float = [0.012, -0.016, 0.004][layout] * -side
		_put(out, rider, side * 0.066, -0.022 + ahead, [3.0, -4.0, 0.0][layout] * side, i * 0.45 + layout * 0.17, HORSE)


static func _rider(kind: String, color: Color, gait: String, n: int) -> WW1._Mesh:
	var camel := kind == "camel"
	var hide := Color(HIDES[n % HIDES.size()]) if not camel else Color(["#c9a66d", "#b8935f"][n % 2])
	var c := _cloth(color)
	var tilt := Fig.horse_tilt(gait)
	var up := Vector3(0, 0.32, 0) if camel else Vector3.ZERO
	var P: Dictionary = Fig.pose("ride")
	var man := {"coat": c, "trim": color, "trousers": Color("#d5cab0"), "shin": "boot", "variant": n % 3}
	var hand: Vector3 = P["right"]
	match kind:
		"lancer":
			P["right"] = hand + Vector3(-0.06, 0.05, -0.05)
			P["lean"] = 9.0
			man.merge({"hat": "czapka", "hat_color": color, "weapon": ""}, true)
		"cuirassier":
			P["right"] = hand + (Vector3(-0.10, 0.42, 0.02) if n % 2 == 0 else Vector3(-0.08, 0.02, 0.0))
			P["elbow_r"] = Vector3(-1.0, -0.8, 0.2)
			man.merge({"hat": "crest", "hat_color": Color("#a9adae"), "cuirass": Color("#a9adae"), "coat": color.lerp(Color("#8a8f86"), 0.25)}, true)
		"dragoon":
			man.merge({"hat": "kepi", "hat_color": c, "pack": "roll"}, true)
		"camel":
			man.merge({"hat": "slouch", "hat_color": Color("#cbb994"), "coat": c.lerp(Color("#c0aa7c"), 0.35), "trousers": Color("#b9a67c"), "pack": "roll"}, true)
	man["pose"] = P
	var body := Fig.man(man)
	match kind:
		"lancer":
			Fig.lance(body, P["right"], Vector3(-0.03, 1.0, 0.10), 0.95, 1.20, color, Vector3(-0.18, 0.05, -1.0))
		"cuirassier":
			if n % 2 == 0:
				Fig.sabre(body, P["right"], Vector3(-0.10, 0.80, 0.55), Vector3(0, -0.55, 0.80))
			else:
				Fig.sabre(body, P["right"], Vector3(-0.08, 0.95, -0.12), Vector3(0, 0.12, 0.95))
		"dragoon", "camel":      # a carbine slung across the back
			var u := Vector3(-0.55, -0.80, 0.02).normalized()
			Fig.rifle(body, Vector3(0.02, Fig.SEAT + 0.32, -0.25), -u, Vector3(0, 0.03, -1.0))
	var m := Parts.mesh()
	var T := Transform3D(tilt.basis, tilt.origin + tilt.basis * up)
	m.append(Fig.horse({"hide": hide, "gait": gait, "camel": camel, "rider": true, "cloth": color if not camel else color.lerp(Color("#b08a55"), 0.25),
		"trim": Color("#e2cf96"), "socks": 0.5 if n % 3 == 0 and not camel else 0.0, "reins": T * P["left"]}), Transform3D(), 0.0)
	m.append(body, T, 0.0)
	return m


# ------------------------------------------------------------------ guns and their crews
const CREW := 0.092         # gunners, to go with guns that have to fit the base


static func _gunner(color: Color, helmet: String, pose, variant: int, more := {}) -> WW1._Mesh:
	var c := _cloth(color)
	return Fig.man({"pose": pose, "coat": c, "trim": color, "trousers": Color("#9a8f72"), "shin": "puttee", "hat": helmet, "hat_color": c.lerp(Color("#737a80"), 0.5), "variant": variant}.merged(more, true))


## A pose with the hands put somewhere.
static func _hands(kind: String, right: Vector3, left: Vector3, lean := -1.0) -> Dictionary:
	var P := Fig.pose(kind)
	P.erase("rifle")
	P.erase("right_free")
	P.erase("left_free")
	P.merge({"right": right, "left": left, "elbow_r": Vector3(-1, -0.6, -0.3), "elbow_l": Vector3(1, -0.6, -0.3)}, true)
	if lean >= 0.0:
		P["lean"] = lean
	return P


static func _loader(color: Color, helmet: String, variant: int, shell: float) -> WW1._Mesh:
	var man := _gunner(color, helmet, _hands("walk", Vector3(-0.15, 1.12, 0.30), Vector3(0.15, 1.12, 0.30), 6.0), variant)
	Machines.shell(man, Vector3(-0.24, 1.17, 0.33), Vector3.RIGHT, shell)
	return man


static func _spotter(color: Color, helmet: String, variant: int) -> WW1._Mesh:
	var man := _gunner(color, helmet, _hands("stand", Vector3(-0.055, 1.60, 0.24), Vector3(0.055, 1.60, 0.24)), variant)
	for sx in [-0.032, 0.032]:
		Parts.rod(man, [Vector3(sx, 1.635, 0.13), Vector3(sx, 1.635, 0.20), Vector3(sx * 1.15, 1.635, 0.27)], [0.020, 0.024, 0.034], WW1.LEATHER_DK, 7)
	return man


static func _mirror(layout: int) -> float:
	return -1.0 if layout == 1 else 1.0


static func _field_gun(out: WW1._Mesh, color: Color, helmet: String, layout: int) -> void:
	var s := _mirror(layout)
	_put(out, Machines.gun(color, true), s * 0.060, 0.030, 0.0, -1.0, 0.086)
	_put(out, _gunner(color, helmet, "crew", 1), s * 0.006, -0.062, s * 24.0, -1.0, CREW)
	_put(out, _loader(color, helmet, 0, 0.42), s * -0.062, -0.052, s * 38.0, 0.3, CREW)
	_put(out, _spotter(color, helmet, 2), s * -0.066, 0.046, s * -6.0, 0.6, CREW)


static func _horse_gun(out: WW1._Mesh, color: Color, layout: int) -> void:
	var s := _mirror(layout)
	_put(out, Machines.gun(color, false), s * 0.066, 0.026, 0.0, -1.0, 0.080)
	_put(out, _rider("dragoon", color, "trot" if layout != 2 else "canter", 3 + layout), s * -0.062, -0.018, s * 3.0, 0.2, HORSE)
	_put(out, _gunner(color, "kepi", "crew", 1, {"hat_color": _cloth(color)}), s * 0.022, -0.072, s * 20.0, -1.0, CREW)


static func _mortar(out: WW1._Mesh, color: Color, helmet: String, layout: int) -> void:
	var s := _mirror(layout)
	_put(out, Machines.mortar(color), s * 0.071, 0.018, 0.0, -1.0, 0.090)
	_put(out, _loader(color, helmet, 1, 0.55), s * -0.064, -0.062, s * 30.0, 0.3, CREW)
	var ram := _gunner(color, helmet, _hands("stand", Vector3(-0.26, 1.02, 0.24), Vector3(-0.10, 1.38, 0.30)), 0)
	Parts.rod(ram, [Vector3(-0.37, 0.72, 0.21), Vector3(0.10, 1.90, 0.36)], 0.020, WW1.WOOD)
	Parts.rod(ram, [Vector3(0.10, 1.90, 0.36), Vector3(0.18, 2.08, 0.385)], 0.062, WW1.BLANKET, 8)
	_put(out, ram, s * -0.068, 0.044, s * 20.0, 0.6, CREW)


static func _machine_gun(out: WW1._Mesh, color: Color, helmet: String, layout: int) -> void:
	var s := _mirror(layout)
	_put(out, Machines.maxim(color), s * 0.036, 0.066, 0.0, -1.0, CREW)
	_put(out, _gunner(color, helmet, _hands("crew", Vector3(-0.09, 0.80, 0.50), Vector3(0.09, 0.80, 0.50), 14.0), 0), s * 0.038, 0.006, 0.0, -1.0, CREW)
	_put(out, _gunner(color, helmet, _hands("crew", Vector3(-0.24, 0.72, 0.44), Vector3(-0.02, 0.70, 0.48), 16.0), 2), s * 0.098, 0.016, s * -12.0, -1.0, CREW)
	_put(out, _gunner(color, helmet, "kneel" if layout != 1 else "guard", 1, {"pack": "pack"}), s * -0.074, -0.030, 0.0, 0.4, CREW)


static func _balloon(out: WW1._Mesh, color: Color, layout: int) -> void:
	var s := _mirror(layout)
	_put(out, Machines.balloon(color), s * -0.066, 0.0, 0.0, -1.0, 0.086)
	_put(out, _spotter(color, "kepi", 2), s * 0.052, 0.052, s * 14.0, 0.2, CREW)
	var paper := _gunner(color, "kepi", _hands("stand", Vector3(-0.17, 1.16, 0.33), Vector3(0.17, 1.16, 0.33)), 0)
	Parts.box(paper, Vector3(0, 1.20, 0.36), Vector3(0.19, 0.006, 0.13), Color("#efe6cf"), Vector3(-0.6, 0, 0))
	_put(out, paper, s * 0.070, -0.050, s * -20.0, 0.6, CREW)


# ------------------------------------------------------------------ the odd ones
static func _clockwork(out: WW1._Mesh, color: Color, layout: int) -> void:
	var poses := ["advance", "guard", "slope"]
	for i in 3:
		var at: Array = TRIO[layout][i]
		_put(out, Machines.automaton(color, poses[(i + layout) % 3]), at[0], at[1], at[2], [0.0, 0.5, 0.25][i])


static func _mages(out: WW1._Mesh, color: Color, layout: int) -> void:
	var robe := color.lerp(Color("#77717f"), 0.45)
	for i in 3:
		var n := (i + layout) % 3
		var P: Dictionary = _hands("stand", Vector3(-0.30, 1.16, 0.26), Vector3(0.22, 1.12, 0.30))
		if n == 0:       # casting: the free hand held out, palm up
			P["left"] = Vector3(0.24, 1.34, 0.46)
		else:
			P["left_free"] = true
			P["left"] = Vector3(0.29, 0.88, 0.08)
		var man := Fig.man({"pose": P, "coat": [robe, Color("#a59a84"), robe.lightened(0.08)][n], "trim": Color("#d9c58c") if n != 1 else color, "dress": "robe", "hat": ["hood", "tall", "hood"][n],
			"hat_color": [robe, robe, robe.lightened(0.08)][n], "belt": Color("#c9b27a"), "variant": n, "beard": n == 1})
		if n < 2:
			Machines.lamp_staff(man, Vector3(-0.30, 0.03, 0.27), 2.05)
		else:
			Machines.lamp_staff(man, Vector3(-0.30, 0.03, 0.27), 1.75)
		var at: Array = TRIO[layout][i]
		_put(out, man, at[0], at[1], at[2], [0.0, 0.37, 0.71][i])


static func _caravan(out: WW1._Mesh, color: Color, layout: int) -> void:
	var s := _mirror(layout)
	for i in 2:
		var camel := Fig.horse({"hide": Color(["#c9a66d", "#b8935f"][i]), "gait": ["walk", "stand"][i], "camel": true, "cloth": color.lerp(Color("#b08a55"), 0.2), "trim": Color("#e2cf96"), "rider": i == 0})
		Machines.bales(camel, color, i)
		_put(out, camel, s * [0.066, -0.044][i], [0.0, -0.040][i], s * [4.0, -3.0][i], i * 0.5, 0.080)
	var led := _hands("walk", Vector3(-0.29, 1.20, 0.05), Vector3(0.30, 0.90, 0.12))
	led["left_free"] = true
	_put(out, Fig.man({"pose": led, "coat": Color("#b7a27a"), "trim": color, "dress": "robe", "hat": "slouch", "hat_color": Color("#cbb994"), "beard": true, "variant": 0}), s * -0.030, 0.092, s * 3.0, 0.3, 0.088)


# ------------------------------------------------------------------ which unit is which
## Units whose looks their role does not tell.
const SPECIAL := {
	"Dragoons": "dragoon", "Rail Dragoons": "dragoon", "Pass Dragoons": "dragoon", "Royal Messengers": "dragoon", "Dispatch Riders": "dragoon", "Range Herdsmen": "dragoon",
	"Clan Riders": "dragoon", "Collection Riders": "dragoon", "Old Volunteers": "dragoon", "Light Brigade Dragoons": "dragoon",
	"Camel Corps": "camel", "Seed Riders": "camel", "Towpath Cavalry": "camel",
	"Iron Lancers": "lancer", "Treaty Lancers": "lancer", "Charged Lancers": "lancer", "Banner Lancers": "lancer",
	"Horse Artillery": "horse_gun", "Saddle Guns": "horse_gun", "Flying Batteries": "horse_gun",
	"Siege Mortars": "mortar", "Pack Mortars": "mortar", "Mountain Batteries": "mortar", "Grand Bombard": "mortar", "Thunder Cannon": "mortar",
	"Machine Gun Company": "machine_gun", "Balloon Corps": "balloon", "Armoured Train": "train", "Armoured Treasury": "train",
	"Strider Lancers": "walker", "Saint-Engine": "walker", "Storm Carriage": "walker", "Null Engine": "walker", "Quarry Tractors": "burrower", "Iron Burrower": "burrower", "Harvester": "burrower",
	"Clockwork Legion": "clockwork", "Brass Boarders": "clockwork", "Encoding Guard": "clockwork",
	"Interpreter Cadre": "mages", "Veil Templars": "guard", "Aerokorps": "flyer", "Bound Horror": "horror", "Carnival Troupe": "caravan", "Commissioners": "militia",
}
const BY_ROLE := {"Militia": "militia", "Line": "line", "Light": "light", "Guard": "guard", "Marine": "marines", "Engineer": "sappers", "Scout": "lancer", "Horse": "cuirassier",
	"Gun": "field_gun", "Engine": "landship", "Mage": "mages", "Specialist": "light"}

static var _units := {}


## The body for a unit of UNITS4; "" for a ship and "line" for a name nobody knows.
static func kind_of(unit: String) -> String:
	if SPECIAL.has(unit):
		return SPECIAL[unit]
	if _units.is_empty():
		_units = JSON.parse_string(FileAccess.get_file_as_string("res://data/v4/war.json"))["UNITS4"]
	var def: Dictionary = _units.get(unit, {})
	return "" if def.get("sea", false) else BY_ROLE.get(def.get("role", ""), "line")
