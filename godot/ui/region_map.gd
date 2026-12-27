## A region seen from straight above, in its true drawn shape: each territory a watercolour patch with its place picture
## and its numeral, an ink line round the region, dashes between territories and water-lines along the sea, and round it
## a scrap of parchment map that fades into the panel.
## The outlines are the sides of the territory's small hexes, smoothed and (with the ink map) taken through the same bent
## lens as the ground, so they match what the big map shows. Neighbours share the very same points.
extends Control

const Names := preload("res://ui/names.gd")
const RegionParts := preload("res://ui/region_parts.gd")
const LandMarks := preload("res://ui/land_marks.gd")
const SHUT := Color("#d3cfc4")     # land of the region that is not of the holding
const SHADES := [1.0, 0.84, 1.14, 0.92, 0.76, 1.2]
const PIC := 34.0
const PAD := 17.0
const BLEED := 12.0        # how far the parchment may run above and below the control
const CELL := 3.0          # the grain of the parchment's picture, in interface units
const GROUND := preload("res://ui/region_ground.gdshader")
const INK := Color("#1c1a19")
const WATER := Color("#a9bcbd")

signal pointed(tid: String)        # the pointer is over a patch, or ""
signal chosen_patch(tid: String)

static var _kept := {}             # region and grid -> its outlines, in map coordinates
static var _grounds := {}          # region, grid and size -> the parchment's picture (UI thread only)

var geo := {}
var _state
var base := Color("#d9cfae")
var numerals := {}                 # tid -> "I"
var locked := {}                   # tid -> its entry of ui/region_parts.gd
var lit := ""
var chosen := ""
var _fit := Transform2D.IDENTITY
var _ground: Control


## `flow`: map3d's flowing ground, or null (the flat map: the hexes are only smoothed). `others`: the rest of the
## geographic region, as ui/region_parts.gd gives it, drawn locked (unexplored land is left off).
func setup(state, rn: String, colour: Color, flow, others: Array = []) -> void:
	base = colour
	locked = {}
	for e in others:
		if e["known"]:
			locked[e["tid"]] = e
	geo = outlines(state, rn, flow, locked.keys())
	_state = state
	custom_minimum_size = Vector2(0, 190)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_exited.connect(func(): _point(""))
	resized.connect(queue_redraw)
	if state.mhex != null and not geo.get("loops", {}).is_empty():
		_ground = Control.new()
		_ground.name = "Ground"
		_ground.show_behind_parent = true
		_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var paint := ShaderMaterial.new()
		paint.shader = GROUND
		_ground.material = paint
		_ground.draw.connect(_draw_ground.bind(state, rn, flow))
		add_child(_ground)
		resized.connect(_ground.queue_redraw)


func _draw_ground(state, rn: String, flow) -> void:
	if size.x <= 2.0 * PAD or size.y <= 2.0 * PAD:
		return
	_layout()
	var rect := Rect2(0, -BLEED, size.x, size.y + 2.0 * BLEED)
	var sig := "%d %s %s %d %s" % [state.world_seed, rn, flow != null, hash(geo["tids"].map(func(t): return state.mhex.hexes_of.get(t, []))), Vector2i(rect.size)]
	if not _grounds.has(sig):
		if _grounds.size() > 40:
			_grounds.clear()
		_grounds[sig] = _paint_ground(state.mhex, rect, flow)
	(_ground.material as ShaderMaterial).set_shader_parameter("px", rect.size)
	_ground.draw_texture_rect(_grounds[sig], rect, false)


## Which small hex lies under each point of `rect`, as three channels: distance from the region, sea, other borders.
func _paint_ground(mh, rect: Rect2, flow) -> Texture2D:
	var w := ceili(rect.size.x / CELL)
	var h := ceili(rect.size.y / CELL)
	var r: float = mh.r
	var back := _fit.affine_inverse()
	var mine := {}
	for tid in geo["tids"]:
		mine[tid] = true
	var numbers := {}
	var label := PackedInt32Array()      # -1 sea, 0 the region, else another territory
	label.resize(w * h)
	var dist := PackedFloat32Array()
	dist.resize(w * h)
	for y in h:
		for x in w:
			var at: Vector2 = back * (rect.position + Vector2(x + 0.5, y + 0.5) * rect.size / Vector2(w, h))
			if flow != null:
				at = flow.warp(at)
			# the nearest centre among the two rows round the point
			var best := -1
			var near := INF
			var row := floori(at.y / (1.5 * r))
			for j in [row, row + 1]:
				var col := roundi(at.x / (1.7320508 * r) - 0.5 * (j & 1))
				var d := at.distance_squared_to(Vector2(1.7320508 * r * (col + 0.5 * (j & 1)), 1.5 * r * j))
				if d < near:
					near = d
					best = mh.index.get(Vector2i(col, j), -1)
			var i := y * w + x
			var tid: String = mh.tid[best] if best >= 0 else ""
			if best >= 0 and mh.water[best] != 0:
				label[i] = -1
			elif mine.has(tid):
				label[i] = 0
			else:
				if not numbers.has(tid):
					numbers[tid] = numbers.size() + 1
				label[i] = numbers[tid]
			dist[i] = 0.0 if label[i] == 0 else 1000.0
	# two sweeps give every cell its distance from the region
	for y in h:
		for x in w:
			var i := y * w + x
			if x > 0:
				dist[i] = minf(dist[i], dist[i - 1] + 1.0)
			if y > 0:
				dist[i] = minf(dist[i], dist[i - w] + 1.0)
				if x > 0:
					dist[i] = minf(dist[i], dist[i - w - 1] + 1.414)
				if x < w - 1:
					dist[i] = minf(dist[i], dist[i - w + 1] + 1.414)
	for y in range(h - 1, -1, -1):
		for x in range(w - 1, -1, -1):
			var i := y * w + x
			if x < w - 1:
				dist[i] = minf(dist[i], dist[i + 1] + 1.0)
			if y < h - 1:
				dist[i] = minf(dist[i], dist[i + w] + 1.0)
				if x < w - 1:
					dist[i] = minf(dist[i], dist[i + w + 1] + 1.414)
				if x > 0:
					dist[i] = minf(dist[i], dist[i + w - 1] + 1.414)
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var i := y * w + x
			var wet := 0.0
			var edge := 0.0
			for dy in [-1, 0, 1]:        # softened, to take the saw teeth off
				for dx in [-1, 0, 1]:
					var k := clampi(y + dy, 0, h - 1) * w + clampi(x + dx, 0, w - 1)
					wet += float(label[k] == -1)
					if label[k] > 0 and label[i] > 0 and label[k] != label[i]:
						edge += 1.0
			img.set_pixel(x, y, Color(minf(dist[i] * CELL / 64.0, 1.0), wet / 9.0, minf(edge / 3.0, 1.0)))
	return ImageTexture.create_from_image(img)


func tone(tid: String) -> Color:
	var list: Array = geo.get("tids", [])
	var v: float = SHADES[maxi(0, list.find(tid)) % SHADES.size()]
	var c := base.lerp(Color("#f1ead6"), 0.28)
	return Color(minf(c.r * v, 1.0), minf(c.g * v, 1.0), minf(c.b * v, 1.0))


## Where a territory's picture stands, in this control's coordinates.
func spot(tid: String) -> Vector2:
	_layout()
	return _fit * Vector2(geo["spot"].get(tid, Vector2.ZERO))


## Where a territory stands on the map, to order things by.
func place_of(tid: String) -> Vector2:
	return geo.get("spot", {}).get(tid, Vector2.ZERO)


func light(tid: String) -> void:
	if lit != tid:
		lit = tid
		queue_redraw()


func territory_at(at: Vector2) -> String:
	_layout()
	var p := _fit.affine_inverse() * at
	var best := ""
	var small := INF
	for tid in geo.get("loops", {}):
		for loop in geo["loops"][tid]:
			if not loop["hole"] and loop["area"] < small and Geometry2D.is_point_in_polygon(p, loop["pts"]):
				small = loop["area"]
				best = tid
	return best


func _point(tid: String) -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if tid != "" else Control.CURSOR_ARROW
	if tid != lit:
		light(tid)
		pointed.emit(tid)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_point(territory_at(ev.position))
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
		var tid := territory_at(ev.position)
		if tid != "":
			accept_event()
			chosen_patch.emit(tid)


func _get_tooltip(at: Vector2) -> String:
	var tid := territory_at(at)
	if locked.has(tid):
		return "%s\n%s" % [Names.territory(_state, tid), locked[tid]["said"]]
	return "" if tid == "" else "%s. %s" % [numerals.get(tid, ""), Names.territory(_state, tid)]


func _layout() -> void:
	var box: Rect2 = geo.get("box", Rect2())
	if box.size.x <= 0.0 or box.size.y <= 0.0 or size.x <= 0.0:
		return
	var k := minf((size.x - 2 * PAD) / box.size.x, (size.y - 2 * PAD) / box.size.y)
	var off := (size - box.size * k) * 0.5 - box.position * k
	_fit = Transform2D(Vector2(k, 0), Vector2(0, k), off)


## A filled outline. At some sizes a drawn border crosses itself by a hair and can't be filled as it is: then it is
## redrawn a touch wider, which undoes the knots.
static func fill(on: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if not Geometry2D.triangulate_polygon(pts).is_empty():
		on.draw_colored_polygon(pts, col)
		return
	for more in [0.15, 0.6]:
		var any := false
		for q in Geometry2D.offset_polygon(pts, more):
			if not Geometry2D.is_polygon_clockwise(q) and not Geometry2D.triangulate_polygon(q).is_empty():
				on.draw_colored_polygon(q, col)
				any = true
		if any:
			return


func _draw() -> void:
	if geo.get("loops", {}).is_empty():
		return
	_layout()
	var fills: Array = []
	for tid in geo["loops"]:
		for loop in geo["loops"][tid]:
			fills.append([loop["area"], tid, loop])
	fills.sort_custom(func(a, b): return a[0] > b[0])
	for f in fills:
		var tid: String = f[1]
		var pts: PackedVector2Array = _fit * PackedVector2Array(f[2]["pts"])
		var col := SHUT if locked.has(tid) else tone(tid)
		if f[2]["hole"]:
			if f[2]["other"] == "~sea":
				col = WATER
			elif not geo["tids"].has(f[2]["other"]):
				col = Color("#ded3ae")
			else:
				continue            # another patch is drawn over it
		if tid == lit and not f[2]["hole"]:
			col = col.lightened(0.28)
		fill(self, pts, col)
		# the wash gathers at its edge
		var ring := pts.duplicate()
		ring.append(pts[0])
		draw_polyline(ring, Color(col.darkened(0.4), 0.22), 6.0, true)
	for arc in geo["arcs"]:
		var pts: PackedVector2Array = _fit * PackedVector2Array(arc["pts"])
		if arc["inner"] and locked.has(arc["sides"][0]) == locked.has(arc["sides"][1]):
			_dashes(pts, Color(INK, 0.85), 1.5)
			continue
		if arc["sea"]:
			_water(pts, arc["away"])
		elif arc["inner"]:        # where the holding ends inside its region
			draw_polyline(pts, INK, 1.6, true)
			continue
		draw_polyline(pts, INK, 2.3, true)
		draw_polyline(Transform2D(0.0, Vector2(0.7, 0.5)) * pts, Color(INK, 0.35), 1.0, true)
	for tid in [chosen, lit]:
		if tid == "" or not geo["loops"].has(tid):
			continue
		for loop in geo["loops"][tid]:
			if not loop["hole"]:
				var ring: PackedVector2Array = _fit * PackedVector2Array(loop["pts"])
				ring.append(ring[0])
				draw_polyline(ring, FM.SLATE if tid == chosen else Color(INK, 0.8), 3.0 if tid == chosen else 2.0, true)
	for tid in geo["tids"]:
		if not geo["spot"].has(tid):
			continue
		var at := spot(tid)
		var s := clampf(float(geo["room"][tid]) * _fit.x.x * 2.3, 26.0, PIC)
		if locked.has(tid):
			_draw_shut(at, minf(s, 22.0), locked[tid])
			continue
		_draw_given(tid, at, s)


## What the patch gives on a slip of paper, its place's emblem above, its numeral at the slip's end.
func _draw_given(tid: String, at: Vector2, s: float) -> void:
	var parts := LandMarks.pieces(LandMarks.goods_of(_state, tid))
	var px := clampf(s * 0.52, 14.0, 17.0)
	var w := LandMarks.goods_width(parts, px)
	var em := LandMarks.emblem(_state, tid)
	var up := at + Vector2(0, -px * 0.6 if em != null else 0.0)
	if em != null:
		var e := clampf(s * 0.8, 22.0, 26.0)
		draw_texture_rect(em, Rect2(up + Vector2(-e * 0.5, -e * 0.5), Vector2.ONE * e), false)
	var slip := Rect2(at.x - w * 0.5 - 3.0, at.y + (px * 0.25 if em != null else -px * 0.5) - 2.0, w + 6.0, px + 4.0)
	draw_rect(slip, Color(FM.LIGHT, 0.88))
	draw_rect(slip, Color(INK, 0.55), false, 1.0)
	LandMarks.draw_goods(self, slip.get_center(), parts, px)
	numeral(self, Vector2(slip.position.x - 8.0, slip.get_center().y), numerals.get(tid, ""), tone(tid))


## A lock on land that is not the holding's, its main good, and its holder's crest or an empty ring.
func _draw_shut(at: Vector2, s: float, e: Dictionary) -> void:
	var emblem = e["emblem"]
	draw_texture_rect(FM.icon("locked"), Rect2(at - Vector2(s * 1.5, s * 0.5), Vector2.ONE * s), false)
	draw_texture_rect(FM.icon(e["good"]), Rect2(at - Vector2(s * 0.5, s * 0.5), Vector2.ONE * s), false)
	var mid := at + Vector2(s, 0)
	if e["city"]:
		LandMarks.draw_city(self, Rect2(mid - Vector2.ONE * s * 0.5, Vector2.ONE * s))
		return
	if emblem == null:
		RegionParts.ring(self, mid, s * 0.34)
		return
	var wide := Vector2(emblem.get_size()) * (s / maxf(emblem.get_width(), emblem.get_height()))
	draw_texture_rect(emblem, Rect2(mid - wide * 0.5, wide), false)


## The shared key: a roman numeral on a disc of the patch's own tone.
static func numeral(c: CanvasItem, at: Vector2, text: String, col: Color) -> void:
	if text == "":
		return
	c.draw_circle(at, 9.0, col.lightened(0.25))
	c.draw_arc(at, 9.0, 0, TAU, 24, INK, 1.2, true)
	var f := FM.font("strong")
	var wide := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	c.draw_string(f, at + Vector2(-wide * 0.5, 4.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK)


func _dashes(pts: PackedVector2Array, col: Color, width: float) -> void:
	var run := 0.0
	var dash := PackedVector2Array()
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var long := a.distance_to(b)
		var t := 0.0
		while t < long:
			var phase := fmod(run + t, 9.0)
			var on := phase < 5.5
			var step := minf((5.5 - phase) if on else (9.0 - phase), long - t)
			step = maxf(step, 0.05)
			if on:
				draw_line(a.lerp(b, t / long), a.lerp(b, minf(1.0, (t + step) / long)), col, width, true)
			t += step
		run += long


## Two fine lines following the shore, out to sea.
func _water(pts: PackedVector2Array, away: float) -> void:
	for line in [[4.0, 0.6], [8.0, 0.3]]:
		var out := PackedVector2Array()
		for i in pts.size():
			var along := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			out.append(pts[i] + along.orthogonal() * away * float(line[0]))
		draw_polyline(out, Color(FM.SLATE, line[1]), 1.1, true)


# ------------------------------------------------------------------ the outlines
## The real shapes of any regions, for any minimap (UI thread only; each region is worked out once and kept):
##   var sh := preload("res://ui/region_map.gd").shapes(state, ["Ylimaa", "Skarland"], flow)
##   flow: g.map3d.flow when g.map3d != null and g.map3d.ink, else null (the hexes are then only smoothed)
## Returns, all in the same map coordinates (y down = south), so one Transform2D fitted to "box" places everything:
##   "polys":   {tid: [PackedVector2Array]}   fill these
##   "order":   [tid]                         largest first; fill in this order, so an enclosed territory stays on top
##   "borders": {rn: [PackedVector2Array]}    lines round the region (not closed one by one)
##   "inner":   {rn: [PackedVector2Array]}    lines between its territories
##   "spot":    {tid: Vector2}                a clear point inside, for an icon
##   "box":     Rect2
## A territory with no ground on the map is in none of them.
static func shapes(state, rns: Array, flow = null) -> Dictionary:
	var out := {"polys": {}, "order": [], "borders": {}, "inner": {}, "spot": {}, "box": Rect2()}
	var area := {}
	for rn in rns:
		var one := outlines(state, rn, flow)
		if one.get("loops", {}).is_empty():
			continue
		out["box"] = one["box"] if area.is_empty() else out["box"].merge(one["box"])
		out["borders"][rn] = []
		out["inner"][rn] = []
		for arc in one["arcs"]:
			out["inner" if arc["inner"] else "borders"][rn].append(arc["pts"])
		for tid in one["loops"]:
			out["polys"][tid] = []
			area[tid] = 0.0
			for loop in one["loops"][tid]:
				if not loop["hole"]:
					out["polys"][tid].append(loop["pts"])
					area[tid] = maxf(area[tid], loop["area"])
			out["spot"][tid] = one["spot"].get(tid, Vector2.ZERO)
	out["order"] = area.keys()
	out["order"].sort_custom(func(a, b): return area[a] > area[b])
	return out


## {"tids", "loops": {tid: [{pts, area, hole, other}]}, "arcs": [{pts, inner, sea, away}], "spot": {tid: point},
## "room": {tid: how far the spot is from the border}, "box"}: in map units, computed once per region.
static func outlines(state, rn: String, flow, extra: Array = []) -> Dictionary:
	var mh = state.mhex
	if mh == null or not state.regions.has(rn):
		return {}
	var tids: Array = state.regions[rn].get("terr", {}).keys()
	tids.sort()
	var more := extra.duplicate()      # after the holding's own, so that their tones stay as they were
	more.sort()
	tids.append_array(more)
	var sig := "%d %s %s %d %d" % [state.world_seed, rn, flow != null, mh.keys.size(), hash(tids.map(func(t): return mh.hexes_of.get(t, [])))]
	if _kept.has(sig):
		return _kept[sig]

	# every side of a small hex where one label meets another
	var r: float = mh.r
	var edges := {}          # [a, b] sorted -> {a, b, pair: [left, right]}
	var verts := {}          # vertex key -> raw point
	var own := {}            # tid -> [[from, to]]
	for tid in tids:
		own[tid] = []
		for i in mh.hexes_of.get(tid, []):
			var key: Vector2i = mh.keys[i]
			var centre := Vector2(1.7320508 * r * (key.x + 0.5 * (key.y & 1)), 1.5 * r * key.y)
			var nb: Array = mh.get_script().neighbours(key)
			for d in 6:
				var j: int = mh.index.get(nb[d], -1)
				var other: String = mh.tid[j] if j >= 0 and mh.water[j] == 0 else "~sea"
				if other == tid:
					continue
				var ends: Array = []
				for half in [-30.0, 30.0]:
					var p := centre + Vector2.from_angle(deg_to_rad(-60.0 * d + half)) * r
					var v := Vector2i(roundi(p.x / (r * 0.8660254)), roundi(p.y / (r * 0.5)))
					verts[v] = p
					ends.append(v)
				own[tid].append(ends)
				var id := _edge_id(ends[0], ends[1])
				if not edges.has(id):
					edges[id] = {"a": ends[0], "b": ends[1], "pair": [tid, other]}

	# join the sides into arcs, which end where three kinds of ground meet
	var at := {}             # vertex -> [edge ids]
	for id in edges:
		for v in [edges[id]["a"], edges[id]["b"]]:
			if not at.has(v):
				at[v] = []
			at[v].append(id)
	var joint := func(v: Vector2i) -> bool:
		var l: Array = at[v]
		if l.size() != 2:
			return true
		var a: Array = edges[l[0]]["pair"]
		var b: Array = edges[l[1]]["pair"]
		return not (a == b or (a[0] == b[1] and a[1] == b[0]))
	var arcs: Array = []     # {path: [vertex], edges: [id], closed}
	var done := {}
	var starts: Array = at.keys().filter(joint)
	starts.append_array(at.keys())
	for start in starts:
		for first in at[start]:
			if done.has(first):
				continue
			var arc := {"path": [start], "edges": [], "closed": false}
			var v: Vector2i = start
			var id: Array = first
			while true:
				done[id] = true
				arc["edges"].append(id)
				v = edges[id]["b"] if edges[id]["a"] == v else edges[id]["a"]
				arc["path"].append(v)
				if v == start and not joint.call(v):
					arc["closed"] = true
					break
				if joint.call(v):
					break
				var next: Array = at[v].filter(func(e): return not done.has(e))
				if next.is_empty():
					arc["closed"] = v == start
					break
				id = next[0]
			arcs.append(arc)

	var out := {"tids": tids, "loops": {}, "arcs": [], "spot": {}, "room": {}, "box": Rect2()}
	var arc_of := {}         # edge id -> arc number
	var begun := false
	for n in arcs.size():
		var arc: Dictionary = arcs[n]
		for id in arc["edges"]:
			arc_of[id] = n
		var raw := PackedVector2Array()
		for v in arc["path"]:
			raw.append(verts[v])
		arc["pts"] = _smooth(raw, arc["closed"], r, flow)
		for p in arc["pts"]:
			out["box"] = Rect2(p, Vector2.ZERO) if not begun else out["box"].expand(p)
			begun = true
		var pair: Array = edges[arc["edges"][0]]["pair"]
		var first: Dictionary = edges[arc["edges"][0]]
		# which side of the line the sea is on: the territory's sides run one way round it
		var forward: bool = arc["path"][0] == first["a"] and arc["path"][1] == first["b"]
		out["arcs"].append({"pts": arc["pts"], "inner": tids.has(pair[1]), "sides": pair, "sea": pair[1] == "~sea",
			"away": 1.0 if forward else -1.0})

	# the loops of each territory, out of its arcs
	for tid in tids:
		var pieces := {}     # start vertex -> [[arc, forward]]
		var used := {}
		var loops: Array = []
		for ends in own[tid]:
			var id := _edge_id(ends[0], ends[1])
			var n: int = arc_of[id]
			if used.has(n):
				continue
			used[n] = true
			var path: Array = arcs[n]["path"]
			var k: int = arcs[n]["edges"].find(id)
			var forward: bool = path[k] == ends[0] and path[k + 1] == ends[1]
			var other: String = edges[id]["pair"][1] if edges[id]["pair"][0] == tid else edges[id]["pair"][0]
			var from: Vector2i = path[0] if forward else path[-1]
			var to: Vector2i = path[-1] if forward else path[0]
			var pts: PackedVector2Array = arcs[n]["pts"].duplicate()
			if not forward:
				pts.reverse()
			if arcs[n]["closed"]:
				loops.append({"pts": pts, "other": other})
				continue
			if not pieces.has(from):
				pieces[from] = []
			pieces[from].append({"pts": pts, "to": to, "other": other})
		while not pieces.is_empty():
			var start: Vector2i = pieces.keys()[0]
			var v := start
			var pts := PackedVector2Array()
			var other := ""
			while pieces.has(v):
				var piece: Dictionary = pieces[v].pop_back()
				if pieces[v].is_empty():
					pieces.erase(v)
				other = piece["other"]
				pts.append_array(piece["pts"].slice(0, -1))
				v = piece["to"]
				if v == start:
					break
			if pts.size() >= 3:
				loops.append({"pts": pts, "other": other})
		var biggest := 0.0
		for loop in loops:
			var a := _area(loop["pts"])
			loop["signed"] = a
			loop["area"] = absf(a)
			if absf(a) > absf(biggest):
				biggest = a
		for loop in loops:
			loop["hole"] = signf(loop["signed"]) != signf(biggest)
		if loops.is_empty():
			continue
		out["loops"][tid] = loops
		_spot_of(out, mh, tid, loops, flow, r)
	_kept[sig] = out
	return out


static func _edge_id(a: Vector2i, b: Vector2i) -> Array:
	return [a, b] if a < b else [b, a]


## The middle of the largest open part: the hex of the territory farthest from its border.
static func _spot_of(out: Dictionary, mh, tid: String, loops: Array, flow, r: float) -> void:
	var sum := Vector2.ZERO
	var spots: Array = []
	for i in mh.hexes_of.get(tid, []):
		var key: Vector2i = mh.keys[i]
		var p := Vector2(1.7320508 * r * (key.x + 0.5 * (key.y & 1)), 1.5 * r * key.y)
		if flow != null:
			p = flow.unwarp(p)
		spots.append(p)
		sum += p
	if spots.is_empty():
		return
	var mid := sum / spots.size()
	var best := mid
	var score := -INF
	var room := 0.0
	for p in spots:
		var near := INF
		for loop in loops:
			var pts: PackedVector2Array = loop["pts"]
			for k in pts.size():
				near = minf(near, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[k], pts[(k + 1) % pts.size()])))
		var v: float = near - p.distance_to(mid) * 0.12
		if v > score:
			score = v
			best = p
			room = near
	out["spot"][tid] = best
	out["room"][tid] = room


## From the middles of the sides (which takes the saw teeth off), corners cut twice, then bent as the ground is.
static func _smooth(raw: PackedVector2Array, closed: bool, r: float, flow) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if closed:
		for i in raw.size() - 1:
			pts.append((raw[i] + raw[i + 1]) * 0.5)
		pts.append(pts[0])
	else:
		pts.append(raw[0])
		for i in raw.size() - 1:
			pts.append((raw[i] + raw[i + 1]) * 0.5)
		pts.append(raw[-1])
	for _pass in 2:
		var next := PackedVector2Array()
		if not closed:
			next.append(pts[0])
		for i in pts.size() - 1:
			next.append(pts[i].lerp(pts[i + 1], 0.25))
			next.append(pts[i].lerp(pts[i + 1], 0.75))
		next.append(next[0] if closed else pts[-1])
		pts = next
	var out := PackedVector2Array()
	for i in pts.size() - 1:
		var many := maxi(1, ceili(pts[i].distance_to(pts[i + 1]) / (r * 0.45)))
		for n in many:
			out.append(pts[i].lerp(pts[i + 1], float(n) / many))
	out.append(pts[-1])
	if flow != null:
		for i in out.size():
			out[i] = flow.unwarp(out[i])
	return out


static func _area(pts: PackedVector2Array) -> float:
	var a := 0.0
	for i in pts.size():
		a += pts[i].cross(pts[(i + 1) % pts.size()])
	return a * 0.5
