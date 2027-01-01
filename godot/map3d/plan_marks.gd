## What the map says from afar (Map3D.plan01() > 0): a crest and a name on each nation's land, names of the old kingdoms,
## and flags with numbers in place of the armies and fleets. Drawn flat over the picture, always the same size.
extends Control

const ArmyModel := preload("res://map3d/pieces/army_model.gd")
const Names := preload("res://ui/names.gd")
const INK := Color("#241f1d")
const PALE := Color("#f4efe3")
const CREST := 58.0
const FLAG := Vector2(27, 19)
const POLE := 34.0
const NAMES_TO := 33.0           # camera distance beyond which only the nations are named
const NEAR := 26.0               # flags of one nation closer than this on the screen become one

var map: Map3D
## nation -> "m_war", "m_ally" or "" for how it stands with the player: the sign beside a rival's crest. Set by the game screen.
var relation := Callable()

var _far := 0.0                  # how far the nations' signs have come up
var _spots: Array = []           # [player or -1, name, Vector2 place, width in the world]
var _spots_sig := 0
var _flags: Array = []           # as drawn: {rect, foot, at (Vector3), fleet, owner, n, more}


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	if map.state == null or map.flow == null:
		return
	_far = smoothstep(0.35, 0.8, map.plan01())
	var over: float = smoothstep(0.5, 0.9, map.bird01())      # from straight above a figure says nothing: flags at any zoom
	ArmyModel.overhead = over > 0.5
	modulate.a = maxf(_far, over)
	var was := visible
	visible = modulate.a > 0.0
	if visible and (not was or not map.resting() or Engine.get_process_frames() % 8 == 0):
		queue_redraw()


## Where a click really goes: a flag stands for the place its army or fleet is in.
func aim(screen: Vector2) -> Vector2:
	if visible and modulate.a > 0.5:
		for f in _flags:
			if f["rect"].has_point(screen):
				return map.cam.unproject_position(f["at"])
	return screen


# ------------------------------------------------------------------ nations
## The middle of each realm: the hex deepest inside its largest piece of land that the viewer knows.
func _find_spots() -> void:
	var s: GameState = map.state
	var owner := {}                    # region -> whose it is, or its own name
	for n in s.region_names:
		var r: Dictionary = s.regions[n]
		if r["owner"] >= 0:
			owner[n] = r["owner"]
		elif r["kind"] in ["kingdom", "militarist", "gp"]:
			owner[n] = n
		elif r["kind"] == "city":
			owner[n] = r["npc"]
	var sig := hash([owner, s.T, map.fog_vals])
	if sig == _spots_sig:
		return
	_spots_sig = sig
	_spots.clear()
	var land := {}                     # whose -> {grid key: true}
	for t in s.T:
		var h: String = s.T[t]["h"]
		if not owner.has(h):
			continue
		if not land.has(owner[h]):
			land[owner[h]] = {}
		for i in map.mh.hexes_of.get(t, []):
			if map.sight(map.mh.keys[i]) > 0:
				land[owner[h]][map.mh.keys[i]] = true
	for who in land:
		var best := {}
		var left: Dictionary = land[who].duplicate()
		while left.size() > best.size():
			var part := {}
			var todo: Array = [left.keys()[0]]
			left.erase(todo[0])
			while not todo.is_empty():
				var k: Vector2i = todo.pop_back()
				part[k] = true
				for nb in MiniHex.neighbours(k):
					if left.erase(nb):
						todo.append(nb)
			if part.size() > best.size():
				best = part
		if best.is_empty():
			continue
		var mid := Vector2.ZERO
		var lo := INF
		var hi := -INF
		for k in best:
			var c: Vector2 = map.mh.centre[map.mh.index[k]]
			mid += c / best.size()
			lo = minf(lo, c.x)
			hi = maxf(hi, c.x)
		var ring := best.duplicate()       # peeled from the outside in; the last ring is the deepest
		while true:
			var inner := {}
			for k in ring:
				if MiniHex.neighbours(k).all(func(nb): return ring.has(nb)):
					inner[k] = true
			if inner.is_empty():
				break
			ring = inner
		var at := Vector2.INF
		for k in ring:
			var c: Vector2 = map.mh.centre[map.mh.index[k]]
			if at == Vector2.INF or c.distance_squared_to(mid) < at.distance_squared_to(mid):
				at = c
		_spots.append([who if who is int else -1, s.players[who].civ if who is int else Names.place(who).trim_prefix("the "), at, hi - lo])


func _on_screen(p: Vector3) -> Variant:
	if map.cam.is_position_behind(p):
		return null
	var v: Vector2 = map.cam.unproject_position(p)
	return v if Rect2(Vector2.ZERO, size).grow(60.0).has_point(v) else null


func _ground(c: Vector2) -> Vector3:
	return Vector3(c.x, map.height_at(c), c.y)


var written: Array = []            # where the nations' arms and names stand, for yield_marks.gd to keep clear of

func _draw() -> void:
	var taken: Array = []              # rectangles already written on
	written = taken
	if _far > 0.0:
		_find_spots()
	for sp in _spots if _far > 0.0 else []:
		if sp[0] >= 0:
			_nation(sp, taken)
	_gather(taken)
	for f in _flags:
		taken.append(f["rect"])
	for sp in _spots if _far > 0.0 and map.dist < NAMES_TO else []:      # the small print goes where there is room
		if sp[0] < 0:
			_kingdom(sp, taken)
	for f in _flags:
		_flag(f)


func _nation(sp: Array, taken: Array) -> void:
	var at: Variant = _on_screen(_ground(sp[2]))
	if at == null:
		return
	var p: PlayerState = map.state.players[sp[0]]
	var tex: Texture2D = ArtMap.crest(p.civ)
	var room := _px(sp[2]) * float(sp[3])
	var big := clampf(room * 0.42, CREST * 0.7, CREST * 1.35)
	var box := Rect2(at - Vector2(big * 0.42, big * 0.5) - Vector2(0, 8), Vector2(big * 0.84, big))
	if tex != null:
		var k := minf(big / tex.get_width(), big / tex.get_height())
		var sz := tex.get_size() * k
		box = Rect2(at - sz * 0.5 - Vector2(0, 8), sz)
		draw_texture_rect(tex, box, false)
	else:
		_shield(box, p)
	taken.append(box)
	# the name spreads with the realm
	var name_: String = sp[1]
	var font := FM.font("title")
	var fs := int(clampf(room / maxf(1.0, name_.length()) * 1.5, 15.0, 26.0))
	var gap := clampf((room * 0.7 - font.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) / maxf(1.0, name_.length() - 1), 0.0, 7.0)
	var w := font.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + gap * (name_.length() - 1)
	var pen := Vector2(at.x - w * 0.5, box.end.y + fs * 0.95)
	taken.append(Rect2(pen - Vector2(0, fs * 0.85), Vector2(w, fs * 1.1)))
	_spaced(font, pen, name_, fs, gap, p.color.darkened(0.55))
	if relation.is_valid():
		var sign_: String = relation.call(sp[0])
		if sign_ != "":
			var c := Vector2(box.end.x - 4, box.position.y + 10)
			draw_circle(c, 13.0, INK, true, -1.0, true)
			draw_circle(c, 11.5, PALE, true, -1.0, true)
			draw_texture_rect(FM.icon(sign_), Rect2(c - Vector2(10, 10), Vector2(20, 20)), false)


## For a nation whose arms are not painted yet: its colour and its initial.
func _shield(box: Rect2, p: PlayerState) -> void:
	var pts := PackedVector2Array()
	for v in [Vector2(0, 0.04), Vector2(0.5, 0.0), Vector2(1, 0.04), Vector2(1, 0.55), Vector2(0.86, 0.80), Vector2(0.5, 1.0), Vector2(0.14, 0.80), Vector2(0, 0.55), Vector2(0, 0.04)]:
		pts.append(box.position + v * box.size)
	draw_colored_polygon(pts.slice(0, -1), p.color.darkened(0.1))
	draw_polyline(pts, INK, 2.4, true)
	var font := FM.font("title")
	var fs := int(box.size.y * 0.62)
	var w := font.get_string_size(p.civ[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, box.position + Vector2((box.size.x - w) * 0.5, box.size.y * 0.67), p.civ[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, PALE)


func _spaced(font: Font, pen: Vector2, text: String, fs: int, gap: float, col: Color) -> void:
	for pass_ in 2:
		var x := pen.x
		for i in text.length():
			if pass_ == 0:
				draw_string_outline(font, Vector2(x, pen.y), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 7, Color(PALE, 0.95))
			else:
				draw_string(font, Vector2(x, pen.y), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
			x += font.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + gap


## Interface units per world unit at a place on the map.
func _px(c: Vector2) -> float:
	var right: Vector3 = map.cam.global_basis.x * 0.5
	var p := _ground(c)
	return map.cam.unproject_position(p - right).distance_to(map.cam.unproject_position(p + right))


func _kingdom(sp: Array, taken: Array) -> void:
	var at: Variant = _on_screen(_ground(sp[2]))
	if at == null:
		return
	var font := FM.font("heading")
	var w := font.get_string_size(sp[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var box := Rect2(at.x - w * 0.5, at.y - 9, w, 18)
	for o in taken:
		if o.intersects(box):
			return
	taken.append(box)
	var pen := Vector2(box.position.x, at.y + 5)
	draw_string_outline(font, pen, sp[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(PALE, 0.8))
	draw_string(font, pen, sp[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#55504b"))


# ------------------------------------------------------------------ armies and fleets
## Flags follow the pieces themselves, so they also march when a round is acted out.
func _gather(taken: Array) -> void:
	_flags.clear()
	for set_ in [[map._army_nodes, map._last_seen, "units"], [map._fleet_nodes, map._last_ships, "ships"]]:
		var fleet: bool = set_[2] == "ships"
		for id in set_[0]:
			var node: Node3D = set_[0][id]
			var a: Dictionary = set_[1].get(id, {})
			if a.is_empty() or not node.visible:
				continue
			var at: Variant = _on_screen(node.position)
			if at == null:
				continue
			var n: int = a[set_[2]].size()
			var joined := false
			for f in _flags:
				if f["owner"] == a["owner"] and f["fleet"] == fleet and f["foot"].distance_to(at) < NEAR:
					f["n"] += n
					f["more"] = true
					joined = true
					break
			if not joined:
				_flags.append({"foot": at, "at": node.position, "fleet": fleet, "owner": a["owner"], "n": n, "more": false})
	_flags.sort_custom(func(a, b): return a["foot"].y < b["foot"].y)
	var used := taken.duplicate()
	for f in _flags:
		var box := Rect2(f["foot"] - Vector2(3, POLE), Vector2(FLAG.x + 6, POLE + 3))
		for _try in 4:                 # step aside for a crest or another flag
			var hit := used.filter(func(o): return o.intersects(box))
			if hit.is_empty():
				break
			box.position.x = hit[0].end.x + 1.0
		f["foot"] = box.position + Vector2(3, POLE)
		f["rect"] = box
		used.append(box)


func _flag(f: Dictionary) -> void:
	var col: Color = map.state.players[f["owner"]].color if f["owner"] >= 0 else Color("#3a3436")
	col = col.lerp(Color(col.get_luminance(), col.get_luminance(), col.get_luminance()), 0.2)
	var foot: Vector2 = f["foot"]
	var top := foot - Vector2(0, POLE)
	if f["more"]:
		_cloth(top + Vector2(5, 5), col.darkened(0.25))
	draw_line(foot + Vector2(0, -4 if f["fleet"] else 0), top - Vector2(0, 2), INK, 2.4, true)
	_cloth(top, col)
	if f["fleet"]:                     # a hull under the mast
		var hull := PackedVector2Array([foot + Vector2(-12, -6), foot + Vector2(15, -6), foot + Vector2(10, 2), foot + Vector2(-8, 2)])
		draw_colored_polygon(hull, Color("#8a6648"))
		hull.append(hull[0])
		draw_polyline(hull, INK, 1.8, true)
	else:
		draw_circle(foot, 2.6, INK, true, -1.0, true)
	var text := str(f["n"])
	var font := FM.font("strong")
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var light: bool = col.get_luminance() > 0.55
	draw_string(font, top + Vector2((FLAG.x - 4 - w) * 0.5, 15), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK if light else Color.WHITE)


func _cloth(top: Vector2, col: Color) -> void:
	var pts := PackedVector2Array([top, top + Vector2(FLAG.x, 1), top + Vector2(FLAG.x - 6, FLAG.y * 0.5), top + Vector2(FLAG.x, FLAG.y), top + Vector2(0, FLAG.y - 1)])
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, INK, 1.8, true)
