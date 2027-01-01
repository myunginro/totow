## A hand-ruled ink frame, drawn as lines so that it stays sharp at any size. Plates (double frames) get a scratchy,
## gone-over outer rule, a thin inner one and knotted scroll corners; a `tint` lays a watercolour wash over the fill.
extends StyleBox

const Ink := preload("res://ui/ink.gd")

var fill := Color("#f7f6f2")
var ink := Color("#1c1a19")
var double := false
var width := 1.4
var corners := false
var tint := Color(0, 0, 0, 0)


func _draw(canvas: RID, rect: Rect2) -> void:
	if fill.a > 0.0:
		RenderingServer.canvas_item_add_rect(canvas, rect.grow(-1.0), fill)
	if tint.a > 0.0:
		if rect.size.y > 90.0:      # the brush stroke is made for low, wide boxes; a tall one is filled evenly
			RenderingServer.canvas_item_add_rect(canvas, rect.grow(-2.0), Color(tint, tint.a * 0.75))
		else:
			Ink.wash(canvas, rect.grow(-3.0), tint, int(rect.size.x))
	var ornate := corners and rect.size.x > 90.0 and rect.size.y > 60.0
	var pen := Ink.Strokes.new()
	_frame(canvas, rect.grow(-2.0 if ornate else -1.5), width, 0, double, pen)
	if double:
		_frame(canvas, rect.grow(-6.0), 0.8, 7, false, pen)
	pen.draw(canvas)
	if ornate:
		var s := clampf(minf(rect.size.x, rect.size.y) * 0.09, 8.0, 17.0)
		Ink.corners(canvas, rect.grow(-2.0), s, ink)


func _frame(canvas: RID, r: Rect2, w: float, salt: int, rough: bool, pen: Ink.Strokes) -> void:
	var c := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for s in 4:
		var a: Vector2 = c[s]
		var b: Vector2 = c[(s + 1) % 4]
		var d := (b - a).normalized()
		if rough:
			Ink.scratch(canvas, a - d * 1.5, b + d * 1.5, ink, w, salt * 4 + s, pen)
		else:
			Ink.line(canvas, a - d * 1.5, b + d * 1.5, ink, w, salt * 4 + s, 1.1, pen)
