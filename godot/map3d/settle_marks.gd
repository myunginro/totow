## Settling, over the map while planning: where the homesteaders go next, the land marked for them, and, while a
## region card is settling, the picks and the rivals who border the same land.
extends Control

const INK := Color("#241f1d")
const PAPER := Color("#f7f3e8")

var map: Map3D
## tid -> {"wagon": n (parties), "flag": bool, "pick": n (1, 2; 0 none), "rivals": [Texture2D]}
var marks := {}

var _seen_at := Transform3D()


func _init(map_: Map3D) -> void:
	map = map_
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


func show_marks(what: Dictionary) -> void:
	if what == marks:
		return
	marks = what
	queue_redraw()


func _process(_delta: float) -> void:
	if not marks.is_empty() and map.cam != null and (map.cam.global_transform != _seen_at or map.is_playing()):
		_seen_at = map.cam.global_transform
		queue_redraw()


## Where a territory's mark stands: over the hex nearest its middle, or null off the picture.
func spot(tid: String) -> Variant:
	var list: Array = map.mh.hexes_of.get(tid, [])
	if list.is_empty():
		return null
	var mid := Vector2.ZERO
	for i in list:
		mid += map.mh.centre[i] / list.size()
	var best: Vector2 = map.mh.centre[list[0]]
	for i in list:
		if map.mh.centre[i].distance_squared_to(mid) < best.distance_squared_to(mid):
			best = map.mh.centre[i]
	var p := Vector3(best.x, map.height_at(best), best.y)
	return null if map.cam.is_position_behind(p) else map.cam.unproject_position(p)


func _draw() -> void:
	if map == null or map.mh == null or map.cam == null or map.is_playing():
		return
	for tid in marks:
		var at = spot(tid)
		if at == null:
			continue
		var m: Dictionary = marks[tid]
		var bits: Array = []               # textures on one slip of paper
		if int(m.get("wagon", 0)) > 0:
			bits.append(FM.icon("settlers"))
		if m.get("flag", false):
			bits.append(FM.icon("pin"))
		bits.append_array(m.get("rivals", []))
		var above: Vector2 = at + Vector2(0, -22)      # clear of the goods written below the middle
		if not bits.is_empty():
			var w := 26.0 * bits.size() + 4.0
			var box := Rect2(above - Vector2(w * 0.5, 15), Vector2(w, 30))
			draw_rect(box, Color(PAPER, 0.93))
			draw_rect(box, INK, false, 1.4)
			var x := box.position.x + 2.0
			for t in bits:
				var k: float = 24.0 / maxf(t.get_width(), t.get_height())
				var sz: Vector2 = t.get_size() * k
				draw_texture_rect(t, Rect2(Vector2(x + 13.0, above.y) - sz * 0.5, sz), false)
				x += 26.0
		var n := int(m.get("pick", 0))
		if n > 0:
			var c := above + Vector2(0, -28 if not bits.is_empty() else 0)
			draw_circle(c, 13.0, FM.RED)
			draw_arc(c, 13.0, 0, TAU, 24, INK, 1.5, true)
			draw_string(FM.font("strong"), c + Vector2(-13, 6), str(n), HORIZONTAL_ALIGNMENT_CENTER, 26, 17, PAPER)
