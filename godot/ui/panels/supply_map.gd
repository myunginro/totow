## The shortage screen's map: our own land in its true drawn shape with the neighbouring land pale round it, and on it
## a box of toggles over each territory that wants the scarce goods. Boxes are moved apart so that none covers
## another, and a moved one is tied to its place by an ink line. What has no place stands in a strip along the foot.
extends Control

const RegionMap := preload("res://ui/region_map.gd")
const Names := preload("res://ui/names.gd")

const INK := Color("#1c1a19")
const SEA := Color("#a9bcbd")
const FAR := Color("#e7e1d0")        # other people's land
const GAP := 3.0
const INSET_W := 210.0

var g
var frames: Array = []               # [{rect, fit: Transform2D, regions: [rn]}]: the main one first
var boxes: Array = []                # [{node, rect, anchor: Vector2 or null, tid, frame}]
var lit := ""
var _strip := 0.0                    # the height of the foot strip
var _names: Array = []               # [at, text]
var _geo := {}                       # region -> outlines
var _others: Array = []              # neighbouring regions
var _base := Color.WHITE


## `groups`: [{tid, node: Control, size: Vector2, at: Vector2 in map units or null}].
func setup(game, groups: Array, extent: Vector2) -> void:
	g = game
	custom_minimum_size = extent
	size = extent
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	var s: GameState = g.m.state
	_base = s.players[g.me].color.lightened(0.35)
	var flow = g.map3d.flow if g.map3d != null and g.map3d.ink else null
	var own: Array = []
	for tid in g.m.rules.territories_of(g.me):
		var rn: String = s.T[tid]["h"]
		if not own.has(rn):
			own.append(rn)
	own.sort()
	for rn in own:
		_geo[rn] = RegionMap.outlines(s, rn, flow)
		for tid in s.regions[rn]["terr"]:
			for t in s.T.get(tid, {}).get("adj", {}):
				var n: String = s.T[t]["h"]
				if not own.has(n) and not _others.has(n):
					_others.append(n)
	for rn in _others:
		_geo[rn] = RegionMap.outlines(s, rn, flow)
	# a second pass with the foot strip, if some box finds no room on the map
	for attempt in 2:
		var loose: Array = groups.filter(func(x): return x["at"] == null)
		if loose.is_empty() and attempt == 0:
			_strip = 0.0
		else:
			_strip = 0.0
			for x in groups:
				_strip = maxf(_strip, x["size"].y + 10.0)
		_frames(own, extent - Vector2(0, _strip))
		if _place(groups) or attempt == 1:
			break
	for b in boxes:
		var node: Control = b["node"]
		add_child(node)
		node.position = b["rect"].position
		node.size = b["rect"].size
	mouse_exited.connect(func(): light(""))
	queue_redraw()


## Own regions that lie near each other share a frame; far lands get small frames of their own down the right side.
func _frames(own: Array, room: Vector2) -> void:
	var s: GameState = g.m.state
	var sets: Array = []             # [{box: Rect2, regions}]
	for rn in own:
		var r: Rect2 = _geo[rn].get("box", Rect2())
		var one := {"box": r, "regions": [rn]}
		var reach := maxf(r.size.x, r.size.y) * 0.9
		for other in sets.duplicate():
			if other["box"].grow(reach).intersects(one["box"]):
				one["box"] = one["box"].merge(other["box"])
				one["regions"].append_array(other["regions"])
				sets.erase(other)
		sets.append(one)
	var lands := func(x): return x["regions"].reduce(func(n, rn): return n + s.regions[rn]["terr"].size(), 0)
	sets.sort_custom(func(a, b): return lands.call(a) > lands.call(b))
	if sets.is_empty():
		frames = []
		return
	# all in one picture if that does not make the main land much smaller
	var all: Rect2 = sets[0]["box"]
	for x in sets:
		all = all.merge(x["box"])
	if _scale(all, room) > _scale(sets[0]["box"], room) * 0.8:
		sets = [{"box": all, "regions": own.duplicate()}]
	frames = []
	var column := INSET_W if sets.size() > 1 else 0.0
	for i in sets.size():
		var rect := Rect2(Vector2.ZERO, Vector2(room.x - column, room.y))
		if i > 0:
			var tall := room.y / float(sets.size() - 1)
			rect = Rect2(room.x - column + 4.0, tall * (i - 1) + 2.0, column - 6.0, tall - 4.0)
		var box: Rect2 = sets[i]["box"]
		var k := _scale(box, rect.size)
		var off := rect.position + (rect.size - box.size * k) * 0.5 - box.position * k
		frames.append({"rect": rect, "fit": Transform2D(Vector2(k, 0), Vector2(0, k), off), "regions": sets[i]["regions"]})


static func _scale(box: Rect2, room: Vector2) -> float:
	return minf((room.x - 70.0) / maxf(box.size.x, 0.01), (room.y - 60.0) / maxf(box.size.y, 0.01))


func _frame_of(rn: String) -> int:
	for i in frames.size():
		if frames[i]["regions"].has(rn):
			return i
	return -1


## Where each box goes. False if one found no room.
func _place(groups: Array) -> bool:
	var s: GameState = g.m.state
	boxes = []
	_names = []
	var taken: Array = []
	for i in range(1, frames.size()):
		taken.append(frames[i]["rect"])
	var font := FM.font("italic")
	for i in frames.size():
		for rn in frames[i]["regions"]:
			var spots: Array = _geo[rn]["spot"].values()
			if spots.is_empty():
				continue
			var mid := Vector2.ZERO
			for p in spots:
				mid += p
			var at: Vector2 = frames[i]["fit"] * (mid / spots.size())
			var said := Names.place(rn)
			var wide := font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			_names.append([at - Vector2(wide * 0.5, -5.0), said])
	var strip_x := 6.0
	var room := true
	var list: Array = groups.duplicate()
	# those in the thick of it first, so that the outer ones give way outwards
	var heart := Vector2.ZERO
	for x in list:
		if x["at"] != null:
			heart += Vector2(x["at"]) / list.size()
	var depth := func(x): return 1e9 if x["at"] == null else Vector2(x["at"]).distance_to(heart)
	list.sort_custom(func(a, b): return depth.call(a) < depth.call(b) if depth.call(a) != depth.call(b) else str(a["tid"]) < str(b["tid"]))
	var names: Array = _names.map(func(n): return Rect2(n[0] - Vector2(2, 14), Vector2(font.get_string_size(n[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 4, 18)))
	for x in list:
		var want: Vector2 = x["size"]
		var frame := -1
		var anchor = null
		if x["at"] != null:
			frame = _frame_of(s.T[x["tid"]]["h"]) if s.T.has(x["tid"]) else -1
			if frame < 0 and not frames.is_empty():
				frame = 0
			if frame >= 0:
				anchor = frames[frame]["fit"] * Vector2(x["at"])
				if not frames[frame]["rect"].has_point(anchor):
					anchor = null          # abroad: off this map
		var rect := Rect2()
		var found := false
		if anchor != null:
			var area: Rect2 = frames[frame]["rect"]
			var blocks: Array = taken if frame == 0 else boxes.filter(func(b): return b["anchor"] != null).map(func(b): return b["rect"])
			for pass_ in [blocks + names, blocks]:
				var spot = _free_spot(anchor, want, area, pass_)
				if spot != null:
					rect = Rect2(spot, want)
					found = true
					break
		if not found:
			if anchor != null:
				room = false
			rect = Rect2(Vector2(strip_x, size.y - want.y - 4.0), want)
			strip_x += want.x + 10.0
			anchor = null
		if strip_x > size.x + 10.0:
			room = false
		taken.append(rect)
		boxes.append({"node": x["node"], "rect": rect, "anchor": anchor, "tid": x["tid"], "frame": frame})
	return room


## The free place for a box nearest to where it wants to be, on rings round it; null if there is none.
static func _free_spot(anchor: Vector2, want: Vector2, area: Rect2, taken: Array) -> Variant:
	var best := anchor - want * 0.5
	var high := area.end - want - Vector2(2, 2)
	var low := area.position + Vector2(2, 2)
	if high.x < low.x or high.y < low.y:
		return null
	for ring in 90:
		var radius := ring * 8.0
		var steps := maxi(1, int(TAU * radius / 10.0))
		for n in steps:
			var at := (best + Vector2.from_angle(PI * 0.5 + TAU * n / steps) * radius).clamp(low, high)
			var rect := Rect2(at, want).grow(GAP)
			if not taken.any(func(t): return rect.intersects(t)):
				return at.round()
	return null


func light(tid: String) -> void:
	if lit == tid:
		return
	lit = tid
	queue_redraw()
	if g.map3d != null:
		var s: GameState = g.m.state
		g.map3d.highlight({}, {}, {}, s.T[tid]["h"] if s.T.has(tid) else "")


func _get_tooltip(at: Vector2) -> String:
	for f in frames:
		if not f["rect"].has_point(at):
			continue
		var p: Vector2 = f["fit"].affine_inverse() * at
		for rn in f["regions"]:
			for tid in _geo[rn]["loops"]:
				for loop in _geo[rn]["loops"][tid]:
					if not loop["hole"] and Geometry2D.is_point_in_polygon(p, loop["pts"]):
						return "%s of %s" % [g.m.state.TTYPE.get(tid, "Land"), Names.place(rn)]
	return ""


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#f4f1e8"))
	for i in frames.size():
		var f: Dictionary = frames[i]
		if i > 0:
			draw_rect(f["rect"], Color("#f4f1e8"))
		for rn in _others:
			_region(f["fit"], rn, false)
		for rn in frames[0]["regions"] if i == 0 else f["regions"]:
			_region(f["fit"], rn, true)
		if i > 0:
			_frame_line(f["rect"])
	for n in _names:
		draw_string_outline(FM.font("italic"), n[0], n[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color("#f7f6f2", 0.85))
		draw_string(FM.font("italic"), n[0], n[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	for b in boxes:
		if b["anchor"] == null or b["rect"].has_point(b["anchor"]):
			continue
		var rect: Rect2 = b["rect"]
		var from: Vector2 = b["anchor"]
		draw_line(from, from.clamp(rect.position, rect.end), INK, 1.6, true)
		draw_circle(from, 4.0, INK)
	if _strip > 0.0:
		var y := size.y - _strip - 1.0
		FM.Ink.line(get_canvas_item(), Vector2(4, y), Vector2(size.x - 4, y), Color(INK, 0.6), 1.0, 3)
	_frame_line(Rect2(Vector2.ZERO, size))


func _frame_line(r: Rect2) -> void:
	r = r.grow(-1.0)
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position])
	FM.Ink.poly(get_canvas_item(), pts, INK, 1.2)


func _region(fit: Transform2D, rn: String, ours: bool) -> void:
	var geo: Dictionary = _geo[rn]
	var fills: Array = []
	for tid in geo.get("loops", {}):
		for loop in geo["loops"][tid]:
			fills.append([loop["area"], tid, loop])
	fills.sort_custom(func(a, b): return a[0] > b[0])
	var tids: Array = geo.get("tids", [])
	for f in fills:
		var tid: String = f[1]
		var loop: Dictionary = f[2]
		var pts: PackedVector2Array = fit * PackedVector2Array(loop["pts"])
		var col := FAR
		if ours:
			var mine: bool = g.m.rules.owner_of(tid) == g.me
			var v: float = RegionMap.SHADES[maxi(0, tids.find(tid)) % RegionMap.SHADES.size()]
			col = _base.lerp(Color("#f1ead6"), 0.35) if mine else FAR
			col = Color(minf(col.r * v, 1.0), minf(col.g * v, 1.0), minf(col.b * v, 1.0))
		if loop["hole"]:
			if loop["other"] == "~sea":
				col = SEA
			elif loop["other"] == "~land":
				col = Color("#f4f1e8")
			else:
				continue
		elif tid == lit:
			col = col.lightened(0.35)
		RegionMap.fill(self, pts, col)
	for arc in geo.get("arcs", []):
		var pts: PackedVector2Array = fit * PackedVector2Array(arc["pts"])
		if arc["sea"]:
			var away: float = arc["away"]
			for line in [[3.0, 6.0, 0.5], [9.0, 1.0, 0.7]]:
				var out := PackedVector2Array()
				for i in pts.size():
					var along := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
					out.append(pts[i] + along.orthogonal() * away * float(line[0]))
				draw_polyline(out, Color(SEA.darkened(0.15), line[2]), line[1], true)
		if arc["inner"]:
			if ours:
				for i in range(0, pts.size() - 1, 2):
					draw_line(pts[i], pts[i + 1], Color(INK, 0.7), 1.2, true)
		else:
			draw_polyline(pts, Color(INK, 1.0 if ours else 0.3), 2.0 if ours else 1.0, true)
	if ours and geo["loops"].has(lit):
		for loop in geo["loops"][lit]:
			if not loop["hole"]:
				var ring: PackedVector2Array = fit * PackedVector2Array(loop["pts"])
				ring.append(ring[0])
				draw_polyline(ring, FM.SLATE, 3.5, true)
