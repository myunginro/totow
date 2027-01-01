## V6.6: what the map says in signs, flat over the picture and always the same size. One plaque for each region, the links
## between them, and the arrows of the lens in use. From far off only alerts and Prizes are left; close by the plaque
## shrinks to its name and the places inside the region speak for themselves. Design: context/V66_DESIGN.md, section 18.
## It knows no rules: what to write comes from the callables below, which the game screen sets.
extends Control

const INK := Color("#241f1d")
const PAPER := Color("#f7f3e8")
const GOLD := Color("#c8972f")
const ALARM := Color("#a3281c")
const NEAR := Vector2(7.5, 9.0)        # camera distances between which a plaque opens up from a mere name
const FAR := Vector2(20.0, 24.0)       # and between which it gives way to the map of nations
const TITLE := 15
const NUMBER := 14
const PIC := 18.0
const RING := 7.5
const LINK_COL := {"track": Color("#7d6a4d"), "road": Color("#8a5a2c"), "rail": Color("#241f1d"), "barge": Color("#3d6f96"), "sea": Color("#3d6f96")}

var map: Map3D
## (region) -> {"title", "ring", "progress", "icon", "number", "alert", "tone", "faded", "prize"}, {} for nothing to say
var ask := Callable()
## () -> [{"key", "a", "b", "kind", "used", "cap", "full", "cut", "loud"}]: `loud` ones are drawn whatever the lens
var ask_links := Callable()
## (territory) -> {"icon", "words", "progress": 0..1 or -1, "bad", "free"}: a place seen from close by, {} for nothing
var ask_site := Callable()
var show_links := false                # the lens in use is about links: all of them, with their load
var arrows: Array = []                 # [from region, to region, words]
var chosen := ""
var glow := {}                         # region or territory -> words: lit because something pointed at depends on it

var _known := {}
var _sites := {}
var _links = null
var _spots := {}                       # region or territory -> Vector2 on the map
var _spot_sig := 0
var _boxes: Array = []                 # as drawn: [Rect2, kind, id]
var _was := Transform3D()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


## The state, the lens or the viewer changed: ask again.
func forget() -> void:
	_known.clear()
	_sites.clear()
	_links = null
	queue_redraw()


func _process(_delta: float) -> void:
	if map.cam != null and (map.cam.global_transform != _was or map.is_playing()):
		_was = map.cam.global_transform
		queue_redraw()


## What lies under a point of the screen: ["region", name], ["site", territory], ["link", key], or [].
func under(at: Vector2) -> Array:
	for i in range(_boxes.size() - 1, -1, -1):
		if _boxes[i][0].has_point(at):
			return [_boxes[i][1], _boxes[i][2]]
	return []


## Where a click really goes: a plaque stands for its region.
func aim(screen: Vector2) -> Vector2:
	var hit := under(screen)
	if hit.is_empty() or hit[0] == "link" or not _spots.has(hit[1]):
		return screen
	var v: Variant = _screen(_spots[hit[1]])
	return screen if v == null else v


# ------------------------------------------------------------------ places
func _find_spots() -> void:
	var s: GameState = map.state
	var sig := hash([s.T.size(), s.regions.size(), map.fog_vals, map.viewer])
	if sig == _spot_sig:
		return
	_spot_sig = sig
	_spots.clear()
	for rn in s.region_names:
		var all: Array = []
		for tid in s.regions[rn]["terr"]:
			# only over ground the viewer has seen: a sign on blank paper would point at nothing
			var list: Array = Array(map.mh.hexes_of.get(tid, [])).filter(func(i): return map.sight(map.mh.keys[i]) > 0)
			if not list.is_empty():
				_spots[tid] = _middle(list)
				all.append_array(list)
		if not all.is_empty():
			_spots[rn] = _middle(all)


## The hex nearest to the middle of these, so that a sign never stands outside a bent region.
func _middle(list: Array) -> Vector2:
	var mid := Vector2.ZERO
	for i in list:
		mid += map.mh.centre[i] / list.size()
	var best: Vector2 = map.mh.centre[list[0]]
	for i in list:
		if map.mh.centre[i].distance_squared_to(mid) < best.distance_squared_to(mid):
			best = map.mh.centre[i]
	return best


func _screen(c: Vector2) -> Variant:
	var p := Vector3(c.x, map.height_at(c), c.y)
	if map.cam.is_position_behind(p):
		return null
	var v: Vector2 = map.cam.unproject_position(p)
	return v if Rect2(Vector2.ZERO, size).grow(80.0).has_point(v) else null


func _plaque(rn: String) -> Dictionary:
	if not _known.has(rn):
		_known[rn] = ask.call(rn) if ask.is_valid() else {}
	return _known[rn]


# ------------------------------------------------------------------ drawing
func _draw() -> void:
	_boxes.clear()
	if map.state == null or map.mh == null or map.cam == null:
		return
	_find_spots()
	var open := smoothstep(NEAR.x, NEAR.y, map.dist)
	var far := smoothstep(FAR.x, FAR.y, map.dist)
	var taken: Array = map.marks.written.duplicate() if map.marks != null and map.marks.visible else []
	if far < 0.5:                          # the armies' own flags, which are pieces on the map
		for id in map._army_nodes:
			var node: Node3D = map._army_nodes[id]
			if node.visible and not map.cam.is_position_behind(node.position):
				var foot: Vector2 = map.cam.unproject_position(node.position)
				var up: float = foot.distance_to(map.cam.unproject_position(node.position + map.cam.global_basis.y * 0.55))
				taken.append(Rect2(foot + Vector2(-up * 0.2, -up), Vector2(up * 1.5, up)))
	_draw_links(far, taken)
	for a in arrows:
		_arrow(a)
	if open < 0.5:
		for rn in map.state.region_names:
			for tid in map.state.regions[rn]["terr"]:
				_site(tid, taken)
	# what is wrong is written first, then one's own land, then what is nearest; the rest gives way
	var list: Array = []
	for rn in map.state.region_names:
		if not _spots.has(rn):
			continue
		var at: Variant = _screen(_spots[rn])
		if at == null:
			continue
		var what := _plaque(rn)
		if what.is_empty():
			continue
		var weight := 0.0
		if rn == chosen or glow.has(rn):
			weight += 8.0
		if what.get("alert", "") != "":
			weight += 4.0
		if what.get("tone", "") == "own":
			weight += 2.0
		if what.get("prize", "") != "":
			weight += 1.0
		list.append([weight, at, rn, what])
	list.sort_custom(func(x, y): return x[1].y > y[1].y if x[0] == y[0] else x[0] > y[0])
	for e in list:
		if far >= 0.5:
			_far_sign(e, taken)
		else:
			_near_sign(e, taken, open >= 0.5)


## Clear of what is written already: a step down, then up; null if there is no room near its place.
func _room(box: Rect2, taken: Array, must: bool) -> Variant:
	for dy in [0.0, 1.0, -1.0, 1.7, -1.7]:
		var b := Rect2(box.position + Vector2(0, dy * (box.size.y + 3.0)), box.size)
		if not taken.any(func(o): return o.intersects(b)):
			return b
	return box if must else null


func _near_sign(e: Array, taken: Array, open: bool) -> void:
	var what: Dictionary = e[3]
	var rn: String = e[2]
	var name_font := FM.font("heading")
	var strong := FM.font("strong")
	var title: String = what["title"]
	var lit: bool = rn == chosen or glow.has(rn)
	var ring: int = what.get("ring", 0)
	var has_ring: bool = ring > 0 or float(what.get("progress", 0.0)) > 0.0
	var top := name_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE).x + (RING * 2.0 + 5.0 if has_ring else 0.0)
	var number: String = glow.get(rn, what.get("number", ""))
	var low := 0.0
	var alert: String = what.get("alert", "")
	if open:
		low += PIC + 3.0 if what.get("icon", "") != "" else 0.0
		low += strong.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER).x + 5.0 if number != "" else 0.0
		low += PIC + 2.0 if alert != "" else 0.0
	var two: bool = open and low > 0.0
	var wide := maxf(top, low) + 14.0
	var room: Variant = _room(Rect2(e[1] - Vector2(wide * 0.5, 20.0 if two else 10.0), Vector2(wide, 42.0 if two else 21.0)), taken, lit or alert != "")
	if room == null:
		return
	var box: Rect2 = room
	taken.append(box)
	_boxes.append([box, "region", rn])
	var fade := 0.55 if what.get("faded", false) else 1.0
	draw_style_box(_paper(what.get("tone", ""), alert != "", lit, fade), box)
	var x := box.get_center().x - top * 0.5
	if has_ring:
		_ring(Vector2(x + RING, box.position.y + 11.0), ring, float(what.get("progress", 0.0)), fade)
		x += RING * 2.0 + 5.0
	draw_string(name_font, Vector2(x, box.position.y + 16.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE, Color(INK, fade))
	if two:
		x = box.get_center().x - low * 0.5
		var y := box.position.y + 21.0
		if what.get("icon", "") != "":
			draw_texture_rect(FM.icon(what["icon"]), Rect2(x, y, PIC, PIC), false, Color(1, 1, 1, fade))
			x += PIC + 3.0
		if number != "":
			draw_string(strong, Vector2(x, y + 14.0), number, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER, Color(ALARM if number.begins_with("-") else INK, fade))
			x += strong.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, NUMBER).x + 5.0
		if alert != "":
			_warning(Vector2(x + PIC * 0.5, y + PIC * 0.5), alert, PIC * 0.5)
	if what.get("prize", "") != "":
		_seal(Vector2(box.end.x - 1.0, box.position.y + 1.0))


func _far_sign(e: Array, taken: Array) -> void:
	var what: Dictionary = e[3]
	var alert: String = what.get("alert", "") if what.get("tone", "") == "own" else ""
	if alert == "" and what.get("prize", "") == "" and not glow.has(e[2]):
		return
	var room: Variant = _room(Rect2(e[1] - Vector2(12, 12), Vector2(24, 24)), taken, alert != "")
	if room == null:
		return
	taken.append(room)
	_boxes.append([room, "region", e[2]])
	var mid: Vector2 = (room as Rect2).get_center()
	if alert != "":
		_warning(mid, alert, 11.0)
	else:
		_seal(mid, 8.0)


## How firmly the region is held: three parts of a ring, and the way to the next one in paler ink.
func _ring(at: Vector2, parts: int, progress: float, fade: float) -> void:
	for i in 3:
		var from := -PI / 2.0 + TAU / 3.0 * i + 0.16
		var to := from + TAU / 3.0 - 0.32
		draw_arc(at, RING - 1.5, from, to, 10, Color(INK, 0.22 * fade), 2.0, true)
		if i < parts:
			draw_arc(at, RING - 1.5, from, to, 10, Color(INK, fade), 3.4, true)
		elif i == parts and progress > 0.0:
			draw_arc(at, RING - 1.5, from, lerpf(from, to, clampf(progress, 0.0, 1.0)), 8, Color(GOLD, fade), 3.4, true)


func _warning(at: Vector2, icon: String, r: float) -> void:
	draw_circle(at, r + 1.6, ALARM, true, -1.0, true)
	draw_circle(at, r, PAPER, true, -1.0, true)
	draw_texture_rect(FM.icon(icon), Rect2(at - Vector2(r, r) * 0.86, Vector2(r, r) * 1.72), false)


func _seal(at: Vector2, r := 5.5) -> void:
	draw_circle(at, r + 1.4, INK, true, -1.0, true)
	draw_circle(at, r, GOLD, true, -1.0, true)
	draw_circle(at, r * 0.45, PAPER, true, -1.0, true)


## A place seen from close by, and only if it has something to say: idle and why, being built, free, damaged.
func _site(tid: String, taken: Array) -> void:
	if not _spots.has(tid):
		return
	if not _sites.has(tid):
		_sites[tid] = ask_site.call(tid) if ask_site.is_valid() else {}
	var what: Dictionary = _sites[tid]
	if what.is_empty() and not glow.has(tid):
		return
	var at: Variant = _screen(_spots[tid])
	if at == null:
		return
	var words: String = glow.get(tid, what.get("words", ""))
	var strong := FM.font("strong")
	var wide := 28.0 + (strong.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 5.0 if words != "" else 0.0)
	var room: Variant = _room(Rect2(at + Vector2(-wide * 0.5, 12.0), Vector2(wide, 26.0)), taken, what.get("bad", false))
	if room == null:
		return
	var box: Rect2 = room
	taken.append(box)
	_boxes.append([box, "site", tid])
	draw_style_box(_paper("free" if what.get("free", false) else "own", what.get("bad", false), glow.has(tid), 1.0), box)
	var mid := box.position + Vector2(14.0, 13.0)
	var done := float(what.get("progress", -1.0))
	if done >= 0.0:
		draw_arc(mid, 10.5, 0.0, TAU, 24, Color(INK, 0.2), 2.4, true)
		draw_arc(mid, 10.5, -PI / 2.0, -PI / 2.0 + TAU * clampf(done, 0.0, 1.0), 24, GOLD, 2.8, true)
	if what.get("icon", "") != "":
		var half := 7.0 if done >= 0.0 else 9.0
		draw_texture_rect(FM.icon(what["icon"]), Rect2(mid - Vector2(half, half), Vector2(half, half) * 2.0), false)
	if words != "":
		draw_string(strong, Vector2(box.position.x + 27.0, box.position.y + 18.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ALARM if what.get("bad", false) else INK)


# ------------------------------------------------------------------ links and arrows
## Working links say nothing, since the road is on the ground; full and cut ones show in any lens.
## A link that carries nothing is a faint line with a dot to point at; its number shows beside the chosen region only.
func _draw_links(far: float, flags: Array) -> void:
	if _links == null:
		_links = ask_links.call() if ask_links.is_valid() else []
	for l in _links:
		var bad: bool = l["full"] or l["cut"]
		if not show_links and not (bad and l.get("loud", false) and far < 0.5):
			continue
		if not _spots.has(l["a"]) or not _spots.has(l["b"]):
			continue
		var a: Variant = _screen(_spots[l["a"]])
		var b: Variant = _screen(_spots[l["b"]])
		if a == null or b == null:
			continue
		var pts := _bow(a, b, 0.0 if l["kind"] != "sea" else 0.16)
		# what carries goods follows the road itself; in the trade lens traffic.gd draws it, and only the number is added here
		var course: PackedVector3Array = map.traffic.course(l["key"]) if map.traffic != null and not l["cut"] else PackedVector3Array()
		if not course.is_empty():
			pts = PackedVector2Array()
			for i in 21:
				var p: Vector3 = course[i * (course.size() - 1) / 20]
				pts.append(map.cam.unproject_position(p) if not map.cam.is_position_behind(p) else a)
		var col: Color = ALARM if bad else LINK_COL.get(l["kind"], INK)
		var w := 2.5 + 4.0 * clampf(float(l["used"]) / maxf(1.0, l["cap"]), 0.0, 1.0)
		var idle: bool = not bad and int(l["used"]) == 0
		if idle:
			col.a = 0.45
			w = 1.5
		if not show_links:      # only the troubled stretch, across the border
			pts = pts.slice(6, 15)
		if not course.is_empty() and (bad or map.traffic.on):
			if bad:                       # a full one is still ruled in red
				draw_polyline(pts, Color(col, 0.55), 3.0, true)
		elif l["cut"]:
			_dashes(pts.slice(0, pts.size() / 2 - 1), 1, w, col)
			_dashes(pts.slice(pts.size() / 2 + 2), 1, w, col)
		else:
			_dashes(pts, 2 if l["kind"] == "track" else 1, w, col)
		var mid: Vector2 = pts[pts.size() / 2]
		if l["cut"]:
			for d in [Vector2(6, 6), Vector2(6, -6)]:
				draw_line(mid - d, mid + d, PAPER, 6.0, true)
				draw_line(mid - d, mid + d, ALARM, 3.0, true)
			_boxes.append([Rect2(mid - Vector2(12, 12), Vector2(24, 24)), "link", l["key"]])
			continue
		if idle and chosen != l["a"] and chosen != l["b"]:
			draw_circle(mid, 4.0, PAPER, true, -1.0, true)
			draw_circle(mid, 4.0, INK, false, 1.2, true)
			_boxes.append([Rect2(mid - Vector2(10, 10), Vector2(20, 20)), "link", l["key"]])
			continue
		var words := "%d/%d" % [l["used"], l["cap"]]
		var font := FM.font("strong")
		var tw := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var box := Rect2(mid - Vector2(tw * 0.5 + 5.0, 10.0), Vector2(tw + 10.0, 20.0))
		for i in [0, 3, -3, 5, -5]:         # along the line, out from under an army's flag
			var spot := Rect2(pts[clampi(pts.size() / 2 + i, 0, pts.size() - 1)] - box.size * 0.5, box.size)
			if not flags.any(func(o): return o.intersects(spot)):
				box = spot
				break
		draw_style_box(_paper("own", bad, false, 1.0), box)
		draw_string(font, Vector2(box.position.x + 5.0, box.position.y + 15.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ALARM if bad else INK)
		_boxes.append([box, "link", l["key"]])


func _bow(a: Vector2, b: Vector2, bend: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var mid := (a + b) * 0.5 + (b - a).orthogonal() * bend
	for i in 21:
		var t := i / 20.0
		out.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
	return out


## every 1: a whole line, 2: every second stretch of it. A pale edge keeps it apart from the drawing below.
func _dashes(pts: PackedVector2Array, every: int, w: float, col: Color) -> void:
	if pts.size() < 2:
		return
	if every == 1:
		draw_polyline(pts, Color(PAPER, 0.85), w + 3.0, true)
		draw_polyline(pts, col, w, true)
		return
	for i in range(0, pts.size() - 1, every):
		draw_line(pts[i], pts[i + 1], Color(PAPER, 0.85), w + 3.0, true)
		draw_line(pts[i], pts[i + 1], col, w, true)


func _arrow(a: Array) -> void:
	if not _spots.has(a[0]) or not _spots.has(a[1]):
		return
	var from: Variant = _screen(_spots[a[0]])
	var to: Variant = _screen(_spots[a[1]])
	if from == null or to == null:
		return
	var pts := _bow(from, to, 0.22).slice(3, 18)
	draw_polyline(pts, PAPER, 8.0, true)
	draw_polyline(pts, FM.SLATE, 4.0, true)
	var tip := pts[pts.size() - 1]
	var along := (tip - pts[pts.size() - 3]).normalized()
	var side := along.orthogonal()
	draw_colored_polygon(PackedVector2Array([tip + along * 12.0, tip + side * 8.0, tip - side * 8.0]), FM.SLATE)
	var words: String = a[2] if a.size() > 2 else ""
	if words != "":
		var font := FM.font("strong")
		var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var pen: Vector2 = pts[pts.size() / 2] - Vector2(w * 0.5, 8.0)
		draw_string_outline(font, pen, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 6, PAPER)
		draw_string(font, pen, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)


var _papers := {}
func _paper(tone: String, bad: bool, lit: bool, fade: float) -> StyleBoxFlat:
	var key := [tone, bad, lit, fade]
	if not _papers.has(key):
		var b := StyleBoxFlat.new()
		b.set_corner_radius_all(3)
		b.anti_aliasing = true
		b.set_border_width_all(3 if lit else (2 if tone == "own" or bad else 1))
		b.bg_color = Color(PAPER, fade * (0.95 if tone == "own" or lit else 0.82))
		b.border_color = Color(GOLD if lit else (ALARM if bad else INK), fade * (1.0 if tone == "own" or bad or lit else 0.45))
		_papers[key] = b
	return _papers[key]
