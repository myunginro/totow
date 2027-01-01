## Draws the hex map from the game state: seas, land by owner, voyages, selection and legal targets.
class_name MapView
extends Node2D

const Names := preload("res://ui/names.gd")

signal region_clicked(name: String)
signal territory_clicked(region: String, territory: String)
signal sea_clicked(name: String)

const SQ3 := 1.7320508
var hex_size := 30.0
var state: GameState
var campaign := false
var seat := 0
var fog := PackedByteArray()
var land_sight := {}
var site_targets := {}
var site_marks := {}
var selected_site := ""
var hovered_site := ""

func show_fog(pid: int, enabled: bool) -> void:
	seat = pid
	fog = state.mhex.fog(state, pid) if enabled and state.mhex != null else PackedByteArray()
	land_sight.clear()
	if not fog.is_empty():
		for tid in state.mhex.hexes_of:
			var level := 0
			for i in state.mhex.hexes_of[tid]:
				level = maxi(level, fog[i])
			land_sight[tid] = level

func sight_of(tid: String) -> int:
	return 2 if fog.is_empty() else land_sight.get(tid, 0)

func sea_visible(sea: String, level: int) -> bool:
	return fog.is_empty() or state.mhex.sea_of.get(sea, []).any(func(i): return fog[i] >= level)

var selected := ""
var targets: Dictionary = {}      # region -> true (highlighted legal targets)
var attack_targets: Dictionary = {}
var sea_targets: Dictionary = {}
var selected_sea := ""
var sea_center: Dictionary = {}
var font: Font

const SEA := Color("#c9d6e0")
const SEA_FAR := Color("#dde4e8")
const TERRAIN_COL := {"plains": Color("#e0dcae"), "steppe": Color("#e6d7a8"), "urban": Color("#cdc0ae"), "forest": Color("#a3b98e"),
	"hills": Color("#c6b890"), "marsh": Color("#adbba2"), "jungle": Color("#8aab86"), "mountains": Color("#b5afa9")}
const LAKE := Color("#9fbdd2")
const RIVER := Color("#5b82a8")
const NEUTRAL := {"wild": Color("#e8dfc4"), "kingdom": Color("#c3c4bd"), "militarist": Color("#b6ada5"),
	"city": Color("#b9a5b4"), "gp": Color("#a29e9a"), "lordship": Color("#d8cdab"), "capital": Color("#ffffff")}


func _ready() -> void:
	font = ThemeDB.fallback_font


func center(cell: Vector2i) -> Vector2:
	return Vector2(SQ3 * hex_size * (cell.x + 0.5 * (cell.y % 2)) + hex_size, 1.5 * hex_size * cell.y + hex_size)


func hex_points(c: Vector2, size: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 6:
		var a := deg_to_rad(60.0 * i - 30.0)
		pts.append(c + Vector2(cos(a), sin(a)) * size)
	return pts


func _draw() -> void:
	if state == null:
		return
	for sz in state.seas:
		var sea: Dictionary = state.seas[sz]
		var sea_tint := SEA_FAR if sea["far"] else SEA
		if not sea_visible(sz, 1):
			sea_tint = Color("#b4b9b7")
		for cell in sea["cells"]:
			draw_colored_polygon(hex_points(center(cell), hex_size), sea_tint)
	if not state.T.is_empty():
		_draw_territories()
	for n in state.region_names:
		var r: Dictionary = state.regions[n]
		var c := center(r["cell"])
		if not state.T.is_empty():
			if targets.has(n) or n == selected or attack_targets.has(n):
				var colr: Color = Color.WHITE if n == selected else (Color("#ff4a3d") if attack_targets.has(n) else Color("#ffe27a"))
				for t in r["terr"]:
					if sight_of(t) > 0 and not (campaign and (selected_site != "" or n != selected)):
						draw_polyline(_closed(wedge(t, hex_size - 3.0)), colr, 2.5)
			continue
		var col: Color = NEUTRAL.get(r["kind"], Color.GRAY)
		if r["owner"] >= 0:
			col = state.players[r["owner"]].color
		draw_colored_polygon(hex_points(c, hex_size - 1.0), col)
		if r["cut_off"]:
			draw_line(c + Vector2(-10, -10), c + Vector2(10, 10), Color("#d33"), 2.5)
			draw_line(c + Vector2(-10, 10), c + Vector2(10, -10), Color("#d33"), 2.5)
		if targets.has(n):
			draw_polyline(_closed(hex_points(c, hex_size - 3.0)), Color("#ffe27a"), 3.0)
		if n == selected:
			draw_polyline(_closed(hex_points(c, hex_size - 3.0)), Color.WHITE, 3.0)
		# tier pips and a short label
		var label: String = Names.place(n).substr(0, 8) if r["kind"] != "capital" else "★"
		draw_string(font, c + Vector2(-hex_size * 0.8, 4), label, HORIZONTAL_ALIGNMENT_CENTER, hex_size * 1.6, 10, Color(0, 0, 0, 0.85))
		for i in int(r["level"]):
			draw_circle(c + Vector2(-8 + 8 * i, 14), 2.5, Color(0, 0, 0, 0.8))
		if r["good"] != "" and r["kind"] != "capital":
			draw_string(font, c + Vector2(-hex_size * 0.8, -8), r["good"].substr(0, 1), HORIZONTAL_ALIGNMENT_CENTER, hex_size * 1.6, 10, Color(0, 0, 0, 0.6))
	for sz in sea_targets:
		draw_arc(sea_pos(sz), hex_size * 0.6, 0, TAU, 24, Color("#7fd3ff"), 2.5)
	for n in attack_targets:
		draw_polyline(_closed(hex_points(center(state.regions[n]["cell"]), hex_size - 3.0)), Color("#ff4a3d"), 3.5)
	for t in site_targets:
		var poly := wedge(t, hex_size - 2.0)
		var tint := Color("#bf7027") if t == hovered_site else Color("#297d72")
		draw_colored_polygon(poly, Color(tint, 0.4 if t == hovered_site else 0.25))
		draw_polyline(_closed(poly), tint, 3.5 if t == hovered_site else 2.4)
	if selected_site != "" and sight_of(selected_site) > 0:
		draw_polyline(_closed(wedge(selected_site, hex_size - 3.0)), Color.WHITE, 3.0)
	# armies: a disc in the owner's colour with the unit count
	for a in state.armies:
		if a["units"].is_empty():
			continue
		if not fog.is_empty() and a["owner"] != seat and not state.mhex.footprint(a).any(func(k): return fog[state.mhex.index[k]] == 2):
			continue
		var c := center(state.regions[a["reg"]]["cell"]) + Vector2(hex_size * 0.42, -hex_size * 0.42)
		if state.T.has(a.get("ter", "")):
			c = wedge_center(a["ter"])
		var col: Color = state.players[a["owner"]].color
		draw_circle(c, hex_size * 0.32, Color.BLACK)
		draw_circle(c, hex_size * 0.27, col.lightened(0.15))
		draw_string(font, c + Vector2(-hex_size * 0.3, 4), str(a["units"].size()), HORIZONTAL_ALIGNMENT_CENTER, hex_size * 0.6, 11, Color.BLACK)
	# fleets: a hull shape in the sea zone
	var stack := {}
	for f in state.fleets:
		if f["ships"].is_empty() or (f["owner"] != seat and not sea_visible(f["sea"], 2)):
			continue
		var k: int = stack.get(f["sea"], 0)
		stack[f["sea"]] = k + 1
		var c2 := sea_pos(f["sea"]) + Vector2(k * hex_size * 0.7, 0)
		var col2: Color = Color("#222") if f["owner"] < 0 else state.players[f["owner"]].color
		var hull := PackedVector2Array([c2 + Vector2(-13, -2), c2 + Vector2(13, -2), c2 + Vector2(8, 7), c2 + Vector2(-8, 7)])
		draw_colored_polygon(hull, col2)
		draw_line(c2 + Vector2(0, -2), c2 + Vector2(0, -14), Color.WHITE, 1.5)
		draw_colored_polygon(PackedVector2Array([c2 + Vector2(1, -13), c2 + Vector2(9, -5), c2 + Vector2(1, -5)]), Color.WHITE if f["owner"] >= 0 else Color("#111"))
		draw_string(font, c2 + Vector2(-10, 18), str(f["ships"].size()), HORIZONTAL_ALIGNMENT_CENTER, 20, 10, Color.WHITE)
		if f["sea"] == selected_sea and f["owner"] == seat:
			draw_arc(c2, 16, 0, TAU, 20, Color.WHITE, 2.0)
	for v in state.voyages:
		if not fog.is_empty() and v["pid"] != seat:
			continue
		var a := center(state.regions[v["from"]]["cell"])
		var b := center(state.regions[v["target"]]["cell"])
		draw_dashed_line(a, b, state.players[v["pid"]].color.lightened(0.4), 2.0, 8.0)


## The polygon of territory tid: the hex centre plus the corners of the sides it owns.
func wedge(tid: String, size: float = -1.0) -> PackedVector2Array:
	if size < 0:
		size = hex_size
	var parts: PackedStringArray = tid.split("#")
	var geo := parts[0]
	var j := int(parts[1])
	var c := center(state.regions[geo]["cell"]) if state.regions.has(geo) else Vector2.ZERO
	var k: int = int(state.orig_size.get(geo, 3))
	var sides: Array = []
	for d in 6:
		if Territories.SIDES[k][d] == j:
			sides.append(d)
	var mid := Vector2.ZERO
	for d in sides:
		mid += Vector2(cos(deg_to_rad(-60.0 * d)), sin(deg_to_rad(-60.0 * d)))
	var ma := mid.angle()
	var angs := {}
	for d in sides:
		for o in [-30.0, 30.0]:
			angs[fposmod(-60.0 * d + o, 360.0)] = true
	var lst: Array = angs.keys()
	lst.sort_custom(func(a, b): return fposmod(deg_to_rad(a) - ma + PI, TAU) < fposmod(deg_to_rad(b) - ma + PI, TAU))
	var pts := PackedVector2Array([c])
	for an in lst:
		pts.append(c + Vector2(cos(deg_to_rad(an)), sin(deg_to_rad(an))) * size)
	return pts


func wedge_center(tid: String) -> Vector2:
	var pts := wedge(tid)
	var m := Vector2.ZERO
	for p in pts:
		m += p
	return m / pts.size()


func side_points(cell: Vector2i, d: int) -> Array:
	var c := center(cell)
	return [c + Vector2(cos(deg_to_rad(-60.0 * d - 30)), sin(deg_to_rad(-60.0 * d - 30))) * hex_size,
		c + Vector2(cos(deg_to_rad(-60.0 * d + 30)), sin(deg_to_rad(-60.0 * d + 30))) * hex_size]


func _draw_territories() -> void:
	var lakes := {}
	for L in state.lakes:
		for x in L:
			lakes[x] = true
	var geos: Array = state.orig_size.keys()
	for geo in geos:
		if not state.regions.has(geo):
			continue
		var k: int = state.orig_size[geo]
		for j in k:
			var tid := "%s#%d" % [geo, j]
			var col := LAKE
			if not lakes.has(tid) and state.T.has(tid):
				col = TERRAIN_COL.get(state.TT.get(tid, "plains"), Color.GRAY)
				var h: Dictionary = state.regions[state.T[tid]["h"]]
				if h["owner"] >= 0:
					col = col.lerp(state.players[h["owner"]].color, 0.6)
				elif h["kind"] in ["kingdom", "militarist"]:
					col = col.lerp(Color("#8a8f99"), 0.4)
				elif h["kind"] == "city":
					col = col.lerp(Color("#8d6f86"), 0.5)
				elif h["kind"] == "gp":
					col = col.lerp(Color("#5e5a57"), 0.5)
			var poly := wedge(tid)
			var visibility := sight_of(tid)
			if visibility == 0 and state.T.has(tid):
				col = Color("#c6c2b4")
			elif visibility == 1:
				col = col.lerp(Color("#d4d0c5"), 0.6)
			draw_colored_polygon(poly, col)
			if visibility > 0 and state.TT.get(tid, "") == "mountains":
				var wc := wedge_center(tid)
				draw_colored_polygon(PackedVector2Array([wc + Vector2(-5, 4), wc + Vector2(0, -5), wc + Vector2(5, 4)]), Color("#4a4440"))
			var edge := Color(0, 0, 0, 0.18)
			if campaign and visibility > 0:
				edge = Color("#82705a")
			draw_polyline(_closed(poly), edge, 1.2 if campaign else 1.0)
			if campaign and visibility == 2 and site_marks.has(tid) and not site_marks[tid].is_empty():
				_draw_site_mark(tid, site_marks[tid][0])
		var c := center(state.regions[geo]["cell"])
		draw_polyline(_closed(hex_points(c, hex_size)), Color(0.15, 0.12, 0.1, 0.9), 1.6)
		if not range(k).any(func(j): return sight_of("%s#%d" % [geo, j]) > 0):
			continue
		var r0: Dictionary = state.regions[geo]
		var label: String = Names.place(geo).substr(0, 8) if r0["kind"] != "capital" else "★"
		draw_string(font, c + Vector2(-hex_size * 0.8, 4), label, HORIZONTAL_ALIGNMENT_CENTER, hex_size * 1.6, 9, Color(0, 0, 0, 0.8))
	# rivers and passes lie on hex sides between regions
	for e in state.rivers:
		var seg := _shared_side(e) if Array(e.split("|")).all(func(t): return sight_of(t) > 0) else []
		if not seg.is_empty():
			draw_line(seg[0], seg[1], RIVER, max(2.0, hex_size * 0.16))
	for e in state.passes:
		if state.blocked.has(e) or Array(e.split("|")).any(func(t): return sight_of(t) == 0):
			continue
		var seg2 := _shared_side(e)
		if not seg2.is_empty():
			draw_circle((seg2[0] + seg2[1]) * 0.5, max(2.0, hex_size * 0.1), Color("#f0e6c8"))


func _draw_site_mark(tid: String, mark: Array) -> void:
	var p := wedge_center(tid) + Vector2(0, hex_size * 0.12)
	var side := clampf(hex_size * 0.58, 10.0, 18.0)
	var col: Color = mark[2]
	draw_circle(p, side * 0.63, FM.LIGHT)
	draw_arc(p, side * 0.63, 0.0, TAU, 20, col, 1.3, true)
	draw_texture_rect(FM.icon(mark[0]), Rect2(p - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)


func _shared_side(e: String) -> Array:
	var ab: PackedStringArray = e.split("|")
	var ga: String = ab[0].split("#")[0]
	var gb: String = ab[1].split("#")[0]
	if ga == gb or not state.regions.has(ga) or not state.regions.has(gb):
		return []
	var ca: Vector2i = state.regions[ga]["cell"]
	var nbs: Array = OrganicMap.neighbours(ca)
	for d in 6:
		if nbs[d] == state.regions[gb]["cell"]:
			return side_points(ca, d)
	return []


func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	out.append(pts[0])
	return out


func sea_pos(sz: String) -> Vector2:
	if not sea_center.has(sz):
		var cells: Array = state.seas[sz]["cells"]
		var m := Vector2.ZERO
		for c in cells:
			m += center(c)
		m /= max(1, cells.size())
		var best: Vector2 = center(cells[0])
		for c in cells:
			if center(c).distance_squared_to(m) < best.distance_squared_to(m):
				best = center(c)
		sea_center[sz] = best
	return sea_center[sz]


func sea_at(pos: Vector2) -> String:
	for sz in state.seas:
		for c in state.seas[sz]["cells"]:
			if center(c).distance_squared_to(pos) < hex_size * hex_size * 0.8 and sea_visible(sz, 1):
				return sz
	return ""


func territory_at(pos: Vector2) -> String:
	var best := ""
	var bd := hex_size * hex_size
	for geo in state.orig_size:
		if not state.regions.has(geo):
			continue
		var distance := center(state.regions[geo]["cell"]).distance_squared_to(pos)
		if distance < bd:
			bd = distance
			best = geo
	if best == "":
		return ""
	var c := center(state.regions[best]["cell"])
	var ang := fposmod(-rad_to_deg((pos - c).angle()), 360.0)
	var side := int(fposmod(ang + 30.0, 360.0) / 60.0) % 6
	var tid := "%s#%d" % [best, Territories.SIDES[int(state.orig_size[best])][side]]
	return tid if state.T.has(tid) and (sight_of(tid) > 0 or site_targets.has(tid)) else ""


func region_at(pos: Vector2) -> String:
	if not state.T.is_empty():
		var tid := territory_at(pos)
		return state.T[tid]["h"] if tid != "" else ""
	var best := ""
	var bd := hex_size * hex_size
	for n in state.region_names:
		var d := center(state.regions[n]["cell"]).distance_squared_to(pos)
		if d < bd:
			bd = d
			best = n
	return best


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var at := to_local(ev.position)
		if campaign:
			var tid := territory_at(at)
			if tid != "":
				territory_clicked.emit(state.T[tid]["h"], tid)
				return
		var n := region_at(at)
		if n != "":
			region_clicked.emit(n)
			return
		var sz := sea_at(to_local(ev.position))
		if sz != "":
			sea_clicked.emit(sz)
