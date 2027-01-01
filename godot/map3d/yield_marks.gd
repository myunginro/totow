## The land's worth, over the map (switched on by the player): on every territory what it gives each round and what ails
## it, as icons; from further off the same for each region as a whole. Drawn flat over the picture, always the same size.
extends Control

const Bits := preload("res://ui/bits.gd")

const INK := Color("#241f1d")
const PAPER := Color("#f7f3e8")
const JOIN := Vector2(9.5, 12.0)       # camera distances between which the territories give way to their region
const GOODS := [["gold", "gold"], ["works", "works"], ["Grain", "grain"], ["Materiel", "steel"], ["Luxuries", "lux"], ["Fuel", "fuel"], ["reputation", "reputation"]]
const PX := 19.0                       # height of an icon
const PAD := 5.0

var map: Map3D
var campaign := false
var on := false:
	set(v):
		on = v
		visible = v
		queue_redraw()
## tid -> {"goods": {good: n}, "pic": Texture2D, "marks": [icon names], "mine": bool}, {} for land that isn't known.
## Set by the game screen, asked once for each territory after every forget().
var ask := Callable()

var _known := {}                       # tid -> what ask() said
var _spots := {}                       # tid or region -> the place it is written at
var _spot_sig := 0
var _areas := {}                       # region -> its territories
var _seen_at := Transform3D()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	visible = false


## The state changed: ask again.
func forget() -> void:
	_known.clear()
	if on:
		queue_redraw()


func _process(_delta: float) -> void:
	if on and map.cam != null and (map.cam.global_transform != _seen_at or map.is_playing()):
		_seen_at = map.cam.global_transform
		queue_redraw()


func _find_spots() -> void:
	var s: GameState = map.state
	var sig := hash([s.T.size(), s.regions.size(), s.epoch])
	if sig == _spot_sig:
		return
	_spot_sig = sig
	_spots.clear()
	_areas.clear()
	for tid in s.T:
		var list: Array = map.mh.hexes_of.get(tid, [])
		if list.is_empty():
			continue
		var h: String = s.T[tid]["h"]
		if not _areas.has(h):
			_areas[h] = []
		_areas[h].append(tid)
		_spots[tid] = _middle(list)
	for h in _areas:
		var all: Array = []
		for tid in _areas[h]:
			all.append_array(map.mh.hexes_of[tid])
		_spots["r|" + h] = _middle(all)


## The hex nearest to the middle of these.
func _middle(list: Array) -> Vector2:
	var mid := Vector2.ZERO
	for i in list:
		mid += map.mh.centre[i] / list.size()
	var best: Vector2 = map.mh.centre[list[0]]
	for i in list:
		if map.mh.centre[i].distance_squared_to(mid) < best.distance_squared_to(mid):
			best = map.mh.centre[i]
	return best


func _of(tid: String) -> Dictionary:
	if not _known.has(tid):
		_known[tid] = ask.call(tid) if ask.is_valid() else {}
	return _known[tid]


func _draw() -> void:
	if not on or map.state == null or map.mh == null:
		return
	_find_spots()
	if map.drop_preview:
		return
	var whole := smoothstep(14.0, 22.0, map.dist) if campaign else smoothstep(JOIN.x, JOIN.y, map.dist)
	var plates: Array = []             # [foot, what, mine, strength]
	for h in _areas:
		if whole < 1.0:
			for tid in _areas[h]:
				_plate(plates, _spots[tid], _of(tid), 1.0 - whole)
		if whole > 0.0:
			_plate(plates, _spots["r|" + h], _sum(_areas[h]), whole)
	# one's own land is written first, then what is nearest; what finds no room is left out
	plates.sort_custom(func(a, b):
		if campaign and a[1].get("economy", []).size() != b[1].get("economy", []).size():
			return a[1].get("economy", []).size() > b[1].get("economy", []).size()
		return a[0].y > b[0].y if a[2] == b[2] else a[2])
	var taken: Array = map.marks.written.duplicate() if map.marks != null and map.marks.visible else []
	taken.append_array(_names())
	for p in plates:
		_write(p, taken)


## A region: its territories' goods together, and each trouble once.
func _sum(tids: Array) -> Dictionary:
	var out := {"goods": {}, "pic": null, "marks": [], "mine": false}
	var known := false
	var tags := {}
	for tid in tids:
		var one := _of(tid)
		if one.is_empty():
			continue
		known = true
		out["mine"] = out["mine"] or one["mine"]
		for k in one["goods"]:
			out["goods"][k] = int(out["goods"].get(k, 0)) + int(one["goods"][k])
		for tag in one.get("economy", []):
			if not tags.has(tag[0]):
				tags[tag[0]] = tag.duplicate()
			elif tag[1] != "":
				tags[tag[0]][1] = str(int(tags[tag[0]][1]) + int(tag[1]))
		for m in one["marks"]:
			if not out["marks"].has(m):
				out["marks"].append(m)
	out["economy"] = tags.values()
	return out if known else {}


func _plate(into: Array, at: Vector2, what: Dictionary, strength: float) -> void:
	if what.is_empty() or strength < 0.02:
		return
	var p := Vector3(at.x, map.height_at(at), at.y)
	if map.cam.is_position_behind(p):
		return
	var v: Vector2 = map.cam.unproject_position(p)
	if Rect2(Vector2.ZERO, size).grow(40.0).has_point(v):
		into.append([v, what, what["mine"], strength])


## Where the regions' names stand on the picture.
func _names() -> Array:
	var out: Array = []
	if map.labels == null or not map.labels.visible:
		return out
	for l in map.labels.get_children():
		if not l.visible or map.cam.is_position_behind(l.position):
			continue
		var at: Vector2 = map.cam.unproject_position(l.position)
		if not Rect2(Vector2.ZERO, size).has_point(at):
			continue
		var k: float = map.cam.unproject_position(l.position + map.cam.global_basis.x).distance_to(at)
		var s: Vector2 = Vector2(l.get_aabb().size.x, l.get_aabb().size.y) * k * 0.9
		out.append(Rect2(at - s * 0.5, s))
	return out


func _write(p: Array, taken: Array) -> void:
	var what: Dictionary = p[1]
	var font := FM.font("strong")
	var bits: Array = []               # [texture, number or ""]
	for g in GOODS:
		var n := int(what["goods"].get(g[0], 0))
		if n != 0:
			bits.append([FM.icon(g[1]), str(n)])
	for m in what["marks"]:
		if m.begins_with("mood:"):      # a sullen or mutinous region: its flag, drawn below
			bits.append([int(m.trim_prefix("mood:")), ""])
		else:
			bits.append([FM.icon(m) if not m.begins_with("place:") else FM.place(m.trim_prefix("place:")), ""])
	var economy: Array = what.get("economy", [])
	var pic: Texture2D = what["pic"] if not campaign else null
	if campaign:
		if not economy.is_empty():
			for tag in economy:
				bits.append([FM.icon(tag[0]), tag[1], tag[2]])
		elif what["pic"] != null:
			pic = what["pic"]
	if bits.is_empty() and pic == null:
		return
	var tall := PX * 1.35 if pic != null else PX
	var w := PAD * 2.0 + (tall + 3.0 if pic != null else 0.0)
	for b in bits:
		w += PX + (font.get_string_size(b[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 1.0 if b[1] != "" else 0.0) + 4.0
	if not bits.is_empty():
		w -= 4.0
	var box := Rect2(p[0] + Vector2(-w * 0.5, 9.0), Vector2(w, tall + 6.0))
	for _try in 3:                     # step down from one already written
		var hit := taken.filter(func(o): return o.intersects(box))
		if hit.is_empty():
			break
		box.position.y = hit[0].end.y + 2.0
	if taken.any(func(o): return o.intersects(box)) or box.position.y > p[0].y + (70.0 if what["mine"] else 38.0):
		return
	taken.append(box)
	var a: float = p[3]
	draw_style_box(_paper(what["mine"], a), box)
	var tint := Color(1, 1, 1, a)
	if campaign:
		var stripe := Color(economy[0][2], a) if not economy.is_empty() else Color("#9a876c", a)
		draw_rect(Rect2(box.position + Vector2(2, 3), Vector2(2, box.size.y - 6)), stripe)
	var x := box.position.x + PAD
	var mid := box.get_center().y
	if pic != null:
		draw_texture_rect(pic, Rect2(x, mid - tall * 0.5, tall, tall), false, tint)
		x += tall + 3.0
	for b in bits:
		if b[0] is int:
			Bits.draw_mood(self, Rect2(x, mid - PX * 0.5, PX, PX), b[0], a)
		else:
			draw_texture_rect(b[0], Rect2(x, mid - PX * 0.5, PX, PX), false, tint)
		x += PX
		if b[1] != "":
			draw_string(font, Vector2(x + 1.0, mid + 5.0), b[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(b[2] if b.size() > 2 else (FM.RED if b[1].begins_with("-") else INK), a))
			x += font.get_string_size(b[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 1.0
		x += 4.0


var _boxes := {}
func _paper(mine: bool, a: float) -> StyleBoxFlat:
	if not _boxes.has(mine):
		var b := StyleBoxFlat.new()
		b.set_corner_radius_all(4)
		b.set_border_width_all(2 if mine else 1)
		b.anti_aliasing = true
		_boxes[mine] = b
	_boxes[mine].bg_color = Color(PAPER, a * (0.94 if mine else 0.8))
	_boxes[mine].border_color = Color(INK, a * (0.95 if mine else 0.5))
	return _boxes[mine]
